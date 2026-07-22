# ============================================================
#  OPTIMIZADOR PARA NOTEBOOK DE BAJOS RECURSOS
#  Pensado para: Windows 10 Home, 4GB RAM, Intel Celeron N4020
#
#  FORMA DE USO (una sola linea, en PowerShell COMO ADMINISTRADOR):
#     irm https://xzykzii.github.io/optimizar-notebook.ps1 | iex
# ============================================================

# --- Verificar que se ejecuta como administrador ---
# (Al correr por 'irm | iex' no hay archivo fisico que relanzar,
#  asi que si no eres admin nos detenemos y avisamos.)
$esAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $esAdmin) {
    Write-Host ""
    Write-Host "  ATENCION: No estas ejecutando PowerShell como administrador." -ForegroundColor Red
    Write-Host "  Muchos ajustes fallaran en silencio." -ForegroundColor Red
    Write-Host ""
    Write-Host "  Cierra esta ventana y abre PowerShell asi:" -ForegroundColor Yellow
    Write-Host "    Clic derecho en el boton Inicio  ->  'Windows PowerShell (administrador)'" -ForegroundColor Yellow
    Write-Host "  y vuelve a pegar el mismo comando." -ForegroundColor Yellow
    Write-Host ""
    return
}

$ErrorActionPreference = "SilentlyContinue"
Write-Host ""
Write-Host "=== OPTIMIZANDO NOTEBOOK (4GB RAM / Celeron N4020) ===" -ForegroundColor Cyan
Write-Host ""

# ------------------------------------------------------------
# 1. EFECTOS VISUALES: modo "mejor rendimiento"
#    (lo que mas se nota en un Celeron)
# ------------------------------------------------------------
Write-Host "[1/9] Desactivando efectos visuales innecesarios..." -ForegroundColor Green
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" -Name VisualFXSetting -Value 2 -Type DWord
# Mascara de efectos: desactiva animaciones, sombras y transparencias pero
# conserva "suavizar bordes de fuentes" para que el texto se vea bien
Set-ItemProperty "HKCU:\Control Panel\Desktop" -Name UserPreferencesMask -Value ([byte[]](0x90,0x12,0x03,0x80,0x10,0x00,0x00,0x00))
Set-ItemProperty "HKCU:\Control Panel\Desktop" -Name DragFullWindows -Value "0"
Set-ItemProperty "HKCU:\Control Panel\Desktop" -Name MenuShowDelay -Value "0"
Set-ItemProperty "HKCU:\Control Panel\Desktop\WindowMetrics" -Name MinAnimate -Value "0"
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name TaskbarAnimations -Value 0 -Type DWord
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name ListviewAlphaSelect -Value 0 -Type DWord
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name ListviewShadow -Value 0 -Type DWord
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\DWM" -Name EnableAeroPeek -Value 0 -Type DWord
# Desactivar transparencias
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" -Name EnableTransparency -Value 0 -Type DWord

# ------------------------------------------------------------
# 2. PLAN DE ENERGIA: alto rendimiento
# ------------------------------------------------------------
Write-Host "[2/9] Activando plan de energia de alto rendimiento..." -ForegroundColor Green
powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c
if ($LASTEXITCODE -ne 0) {
    # Si no existe, lo duplicamos desde el plan oculto y lo activamos
    $salida = powercfg /duplicatescheme 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c
    $guid = ($salida | Select-String "([a-f0-9-]{36})").Matches.Value
    if ($guid) { powercfg /setactive $guid }
}

# ------------------------------------------------------------
# 3. APPS EN SEGUNDO PLANO: desactivarlas (gran ahorro de RAM)
# ------------------------------------------------------------
Write-Host "[3/9] Desactivando apps en segundo plano..." -ForegroundColor Green
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications" -Name GlobalUserDisabled -Value 1 -Type DWord
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" -Name BackgroundAppGlobalToggle -Value 0 -Type DWord

# ------------------------------------------------------------
# 4. SERVICIOS PESADOS QUE NO HACEN FALTA EN ESTE EQUIPO
#    (se ponen en Manual/Deshabilitado, reversible con services.msc)
# ------------------------------------------------------------
Write-Host "[4/9] Ajustando servicios..." -ForegroundColor Green

# SysMain (Superfetch): en equipos con disco lento y poca RAM suele empeorar el rendimiento
Stop-Service "SysMain" -Force
Set-Service "SysMain" -StartupType Disabled

# Windows Search (indexador): consume mucho CPU/disco en un Celeron.
# Se deshabilita; la busqueda de archivos sigue funcionando, solo mas lenta.
Stop-Service "WSearch" -Force
Set-Service "WSearch" -StartupType Disabled

# Telemetria / experiencias del usuario conectado
Stop-Service "DiagTrack" -Force
Set-Service "DiagTrack" -StartupType Disabled
Stop-Service "dmwappushservice" -Force
Set-Service "dmwappushservice" -StartupType Disabled

# Fax, si existiera
Set-Service "Fax" -StartupType Disabled

# Servicios de Xbox (inutiles si no se juega con servicios Xbox)
foreach ($s in "XblAuthManager","XblGameSave","XboxGipSvc","XboxNetApiSvc") {
    Stop-Service $s -Force
    Set-Service $s -StartupType Disabled
}

# Mapas descargados
Set-Service "MapsBroker" -StartupType Disabled

# Escritorio remoto no usado en un notebook hogareño
Set-Service "RemoteRegistry" -StartupType Disabled

# ------------------------------------------------------------
# 5. TELEMETRIA Y PUBLICIDAD DE WINDOWS (libera CPU/red)
# ------------------------------------------------------------
Write-Host "[5/9] Reduciendo telemetria y sugerencias..." -ForegroundColor Green
New-Item "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Force | Out-Null
Set-ItemProperty "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Name AllowTelemetry -Value 0 -Type DWord
# Sugerencias, consejos y apps promocionadas
$cdm = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
foreach ($n in "SubscribedContent-338388Enabled","SubscribedContent-338389Enabled","SubscribedContent-353694Enabled","SubscribedContent-353696Enabled","SystemPaneSuggestionsEnabled","SilentInstalledAppsEnabled","SoftLandingEnabled") {
    Set-ItemProperty $cdm -Name $n -Value 0 -Type DWord
}
# Cortana / busqueda web en el menu inicio
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" -Name BingSearchEnabled -Value 0 -Type DWord
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" -Name CortanaConsent -Value 0 -Type DWord

# ------------------------------------------------------------
# 6. ONEDRIVE: quitar del inicio (no lo desinstala)
# ------------------------------------------------------------
Write-Host "[6/9] Quitando OneDrive del arranque..." -ForegroundColor Green
Remove-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "OneDrive"

# ------------------------------------------------------------
# 7. LIMPIEZA DE ARCHIVOS TEMPORALES
# ------------------------------------------------------------
Write-Host "[7/9] Limpiando archivos temporales..." -ForegroundColor Green
Remove-Item "$env:TEMP\*" -Recurse -Force
Remove-Item "C:\Windows\Temp\*" -Recurse -Force
Remove-Item "C:\Windows\SoftwareDistribution\Download\*" -Recurse -Force
Remove-Item "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\thumbcache_*.db" -Force
# Vaciar papelera
Clear-RecycleBin -Force

# ------------------------------------------------------------
# 8. MEMORIA VIRTUAL: fija en 4096-6144 MB
#    (evita que Windows la redimensione todo el tiempo con 4GB de RAM)
# ------------------------------------------------------------
Write-Host "[8/9] Configurando memoria virtual (4096-6144 MB)..." -ForegroundColor Green
$cs = Get-WmiObject Win32_ComputerSystem -EnableAllPrivileges
$cs.AutomaticManagedPagefile = $false
$cs.Put() | Out-Null
$pf = Get-WmiObject Win32_PageFileSetting | Where-Object { $_.Name -like "C:*" }
if ($pf) {
    $pf.InitialSize = 4096
    $pf.MaximumSize = 6144
    $pf.Put() | Out-Null
} else {
    Set-WmiInstance Win32_PageFileSetting -Arguments @{Name="C:\pagefile.sys"; InitialSize=4096; MaximumSize=6144} | Out-Null
}

# ------------------------------------------------------------
# 9. PROGRAMAS DE INICIO: mostrar lo que arranca con Windows
# ------------------------------------------------------------
Write-Host "[9/9] Programas que arrancan con Windows (revisalos y desactiva lo que no uses):" -ForegroundColor Green
Get-CimInstance Win32_StartupCommand | Select-Object Name, Command | Format-Table -AutoSize
Write-Host "Para desactivarlos: Ctrl+Shift+Esc -> pestaña 'Inicio'" -ForegroundColor Yellow

# ------------------------------------------------------------
# FIN
# ------------------------------------------------------------
Write-Host ""
Write-Host "=== LISTO. Reinicia el equipo para aplicar todos los cambios. ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Consejos extra para este equipo:" -ForegroundColor Yellow
Write-Host " - Usa un solo antivirus (Windows Defender ya alcanza; dos a la vez matan el rendimiento)."
Write-Host " - En el navegador, manten pocas pestañas abiertas (cada una consume RAM)."
Write-Host " - Si puedes, cambiar el disco por un SSD es LA mejora mas grande posible en este equipo."
Write-Host ""
