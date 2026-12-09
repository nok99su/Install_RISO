# St. Mary School - Windows Setup & Office 2016 Light Auto-Installer
# Run: irm http://110.164.183.222/printer/office2016.ps1 | iex

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[!] Relaunching as Administrator..." -ForegroundColor Yellow
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm http://110.164.183.222/printer/office2016.ps1 | iex`""
    Exit
}

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls

Write-Host "============================================================" -ForegroundColor Green
Write-Host "  St. Mary School - Windows 10/11 & Office 2016 Setup" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Green

# 1. Setting Timezone
Write-Host "[*] 1. Setting Timezone to Thailand (UTC+07:00 Bangkok)..." -ForegroundColor Yellow
try {
    tzutil /s "SE Asia Standard Time"
    Start-Process w32tm -ArgumentList "/resync /force" -NoNewWindow -Wait -ErrorAction SilentlyContinue
    Write-Host "    [OK] Timezone set successfully." -ForegroundColor Green
} catch {
    Write-Host "    [!] Warning setting timezone: $_" -ForegroundColor DarkGray
}

# 2. Setting Thai Keyboard and Grave Accent (~) Toggle
Write-Host "[*] 2. Setting Thai Keyboard & Grave Accent (~) Toggle..." -ForegroundColor Yellow
try {
    $langs = Get-WinUserLanguageList
    if (-not ($langs | Where-Object { $_.LanguageTag -eq "th" })) {
        $langs.Add("th")
        Set-WinUserLanguageList $langs -Force
    }
} catch {}

$regToggle = "HKCU:\Keyboard Layout\Toggle"
if (-not (Test-Path $regToggle)) { New-Item -Path $regToggle -Force | Out-Null }
Set-ItemProperty -Path $regToggle -Name "Hotkey" -Value "4" -Force -ErrorAction SilentlyContinue
Set-ItemProperty -Path $regToggle -Name "Language Hotkey" -Value "4" -Force -ErrorAction SilentlyContinue
Set-ItemProperty -Path $regToggle -Name "Layout Hotkey" -Value "3" -Force -ErrorAction SilentlyContinue

$null = reg add "HKEY_USERS\.DEFAULT\Keyboard Layout\Toggle" /v "Hotkey" /t REG_SZ /d "4" /f 2>&1
$null = reg add "HKEY_USERS\.DEFAULT\Keyboard Layout\Toggle" /v "Language Hotkey" /t REG_SZ /d "4" /f 2>&1
$null = reg add "HKEY_USERS\.DEFAULT\Keyboard Layout\Toggle" /v "Layout Hotkey" /t REG_SZ /d "3" /f 2>&1
Write-Host "    [OK] Thai layout and Grave Accent (~) configured." -ForegroundColor Green

# 3. Downloading and Installing Office 2016 Light
Write-Host "[*] 3. Preparing Office 2016 Light Setup..." -ForegroundColor Yellow
Write-Host "    (Includes: Word, Excel, PowerPoint - 32-bit TH/EN)" -ForegroundColor DarkGray

$workDir = "$env:TEMP\Office2016_Install"
if (Test-Path $workDir) { Remove-Item $workDir -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Path $workDir -Force | Out-Null

$zipPath = "$workDir\Office2016_Light.zip"
Write-Host "[*] Fetching installer package from School Server (110.164.183.222)..." -ForegroundColor Yellow
Invoke-WebRequest -Uri "http://110.164.183.222/printer/Office2016_Light.zip" -OutFile $zipPath

Write-Host "[*] Extracting setup files..." -ForegroundColor Yellow
Expand-Archive -Path $zipPath -DestinationPath $workDir -Force

Write-Host "[*] Launching Microsoft Office Setup..." -ForegroundColor Yellow
Write-Host "    Please wait while Microsoft Office installs on your system..." -ForegroundColor Cyan

$process = Start-Process -FilePath "$workDir\setup.exe" -ArgumentList "/configure `"$workDir\configuration.xml`"" -Wait -PassThru

if ($process.ExitCode -eq 0) {
    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Green
    Write-Host " [SUCCESS] Office 2016 Light installed successfully!" -ForegroundColor Green
    Write-Host "============================================================" -ForegroundColor Green
} else {
    Write-Host ""
    Write-Host "[!] Note: Office setup completed with exit code $($process.ExitCode)." -ForegroundColor Yellow
}

Write-Host " Cleaning up temporary files..." -ForegroundColor Gray
Remove-Item $workDir -Recurse -Force -ErrorAction SilentlyContinue
Write-Host " Setup complete. Window will auto-close in 8 seconds..." -ForegroundColor Gray
Start-Sleep -Seconds 8
