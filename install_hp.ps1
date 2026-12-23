# St. Mary School - HP LaserJet Pro MFP M428fdw (172.16.40.254) Auto-Installer
# Run: irm http://110.164.183.222/printer/hp.ps1 | iex

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[!] Elevating privileges to Administrator..." -ForegroundColor Yellow
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm http://110.164.183.222/printer/install_hp.ps1 | iex`""
    Exit
}

$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls

$printerName = "HP LaserJet Pro MFP M428fdw"
$driverName  = "HP Universal Printing PCL 6"
$targetIP    = "172.16.40.254"
$portName    = "HP_$targetIP"

Write-Host "============================================================" -ForegroundColor Green
Write-Host "  St. Mary School - HP LaserJet Pro MFP M428fdw Installer" -ForegroundColor Cyan
Write-Host "  Target IP: $targetIP | Port: 9100 (RAW)" -ForegroundColor Gray
Write-Host "============================================================" -ForegroundColor Green
Write-Host ""

$spooler = Get-Service -Name "Spooler" -ErrorAction SilentlyContinue
if ($spooler -and $spooler.Status -ne "Running") {
    Start-Service -Name "Spooler"
    Start-Sleep -Seconds 2
}

$workDir = "$env:TEMP\SM_HP_M428_Install"
$zipPath = "$workDir\HP_M428fdw.zip"
$url     = "http://110.164.183.222/printer/HP_M428fdw.zip"

if (Test-Path $workDir) { Remove-Item $workDir -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Path $workDir -Force | Out-Null

Write-Host "[*] 1/5 Downloading HP Driver Package (18 MB) from Server..." -ForegroundColor Yellow
$wc = New-Object System.Net.WebClient
$wc.DownloadFile($url, $zipPath)
Write-Host "    [OK] Downloaded HP_M428fdw.zip" -ForegroundColor Green

Write-Host "[*] 2/5 Extracting driver files..." -ForegroundColor Yellow
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::ExtractToDirectory($zipPath, $workDir)

$infFile = Join-Path $workDir "hpcu196u.inf"
Write-Host "[*] 3/5 Staging driver into Windows DriverStore..." -ForegroundColor Yellow
Start-Process -FilePath "pnputil.exe" -ArgumentList "/add-driver `"$infFile`" /install" -Wait -NoNewWindow

if (-not (Get-PrinterDriver -Name $driverName -ErrorAction SilentlyContinue)) {
    Add-PrinterDriver -Name $driverName
}
Write-Host "    [OK] Driver '$driverName' registered." -ForegroundColor Green

Write-Host "[*] 4/5 Configuring Standard TCP/IP Port ($portName -> $targetIP)..." -ForegroundColor Yellow
if (-not (Get-PrinterPort -Name $portName -ErrorAction SilentlyContinue)) {
    Add-PrinterPort -Name $portName -PrinterHostAddress $targetIP -PortNumber 9100
}

Write-Host "[*] 5/5 Adding Printer '$printerName'..." -ForegroundColor Yellow
$existing = Get-Printer -Name $printerName -ErrorAction SilentlyContinue
if ($existing) {
    Set-Printer -Name $printerName -DriverName $driverName -PortName $portName
} else {
    Add-Printer -Name $printerName -DriverName $driverName -PortName $portName
}

# Set A4 and 2-sided Duplex by default
Set-PrintConfiguration -PrinterName $printerName -PaperSize A4 -DuplexingMode TwoSidedLongEdge -ErrorAction SilentlyContinue

Write-Host "[*] Cleaning up temporary files..." -ForegroundColor Gray
Remove-Item $workDir -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host " [SUCCESS] $printerName installed and ready!" -ForegroundColor Green
Write-Host " Window will auto-close in 6 seconds..." -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Green
Start-Sleep -Seconds 6
