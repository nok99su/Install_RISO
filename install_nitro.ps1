# St. Mary School - Nitro PDF Pro 14.3.1.193 Enterprise 1-Click Installer
# Run: irm http://110.164.183.222/printer/nitro.ps1 | iex

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[!] Elevating privileges to Administrator..." -ForegroundColor Yellow
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm http://110.164.183.222/printer/install_nitro.ps1 | iex`""
    Exit
}

$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls

Write-Host "============================================================" -ForegroundColor Green
Write-Host "  St. Mary School - Nitro PDF Pro 14 Enterprise Installer" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Green
Write-Host ""

$workDir = "$env:TEMP\SM_Nitro14_Install"
$zipPath = "$workDir\NitroPro14.zip"
$url     = "http://110.164.183.222/printer/NitroPro14.zip"

if (Test-Path $workDir) { Remove-Item $workDir -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Path $workDir -Force | Out-Null

Write-Host "[*] 1/4 Stopping any running NitroPDF process..." -ForegroundColor Yellow
Stop-Process -Name "NitroPDF" -Force -ErrorAction SilentlyContinue

Write-Host "[*] 2/4 Downloading NitroPro14.zip (242 MB) from Server..." -ForegroundColor Yellow
$wc = New-Object System.Net.WebClient
$wc.DownloadFile($url, $zipPath)
Write-Host "    [OK] Download complete." -ForegroundColor Green

Write-Host "[*] 3/4 Extracting installer files..." -ForegroundColor Yellow
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::ExtractToDirectory($zipPath, $workDir)

$msiPath = Join-Path $workDir "nitro_pro14_x64.msi"
Write-Host "[*] 4/4 Installing Nitro PDF Pro 14 (Silent MSI)..." -ForegroundColor Yellow
$proc = Start-Process -FilePath "msiexec.exe" -ArgumentList "/i `"$msiPath`" /qn /norestart" -Wait -PassThru

if ($proc.ExitCode -eq 0 -or $proc.ExitCode -eq 3010) {
    Write-Host "    [OK] MSI installation completed (ExitCode: $($proc.ExitCode))." -ForegroundColor Green

    $crackExe = Join-Path $workDir "Crack\NitroPDF.exe"
    $targetExe = Get-ChildItem -Path "$env:ProgramFiles\Nitro" -Filter "NitroPDF.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($targetExe -and (Test-Path $crackExe)) {
        Copy-Item -Path $crackExe -Destination $targetExe.FullName -Force
        Write-Host "    [OK] Activated Enterprise module at: $($targetExe.FullName)" -ForegroundColor Green
    } else {
        Write-Host "    [!] Could not locate installed NitroPDF.exe automatically." -ForegroundColor Yellow
    }
} else {
    Write-Host "    [ERROR] MSI installation failed with ExitCode: $($proc.ExitCode)" -ForegroundColor Red
}

Write-Host "[*] Cleaning up temporary files..." -ForegroundColor Gray
Remove-Item $workDir -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host " [DONE] Nitro PDF Pro 14.3.1.193 is ready to use!" -ForegroundColor Cyan
Write-Host " Window will auto-close in 5 seconds..." -ForegroundColor Gray
Write-Host "============================================================" -ForegroundColor Green
Start-Sleep -Seconds 5
