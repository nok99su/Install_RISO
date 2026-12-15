# St. Mary School - Official Microsoft Office C2R (All Versions TH/EN) 1-Click Installer
# Source: https://massgrave.dev/office_c2r_links (Official Microsoft CDN)

$appKey = if ($env:SM_APP) { $env:SM_APP.ToLower().Trim() } else { "o2024ppth" }

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[!] Elevating privileges to Administrator..." -ForegroundColor Yellow
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"`$env:SM_APP='$appKey'; irm http://110.164.183.222/printer/install_office_c2r.ps1 | iex`""
    Exit
}

$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls

$guidModern = "492350f6-3a01-4f97-b9c0-c7c6ddf67d60"
$guid2013   = "39168d7e-077b-48e7-872c-b232c3e72675"

$catalog = @{
    "o365pp"    = @{ Name = "Microsoft 365 ProPlus";         File = "O365ProPlusRetail.img";      Guid = $guidModern }
    "o365bus"   = @{ Name = "Microsoft 365 Business";        File = "O365BusinessRetail.img";     Guid = $guidModern }
    "o365home"  = @{ Name = "Microsoft 365 Home/Personal";   File = "O365HomePremRetail.img";     Guid = $guidModern }
    "o2024pp"   = @{ Name = "Office 2024 ProPlus";           File = "ProPlus2024Retail.img";      Guid = $guidModern }
    "o2024hb"   = @{ Name = "Office 2024 Home & Business";   File = "HomeBusiness2024Retail.img"; Guid = $guidModern }
    "o2024home" = @{ Name = "Office 2024 Home";              File = "Home2024Retail.img";         Guid = $guidModern }
    "o2024proj" = @{ Name = "Project Pro 2024";              File = "ProjectPro2024Retail.img";   Guid = $guidModern }
    "o2024visio"= @{ Name = "Visio Pro 2024";                File = "VisioPro2024Retail.img";     Guid = $guidModern }
    "o2021pp"   = @{ Name = "Office 2021 ProPlus";           File = "ProPlus2021Retail.img";      Guid = $guidModern }
    "o2021pro"  = @{ Name = "Office 2021 Professional";      File = "Professional2021Retail.img"; Guid = $guidModern }
    "o2021hb"   = @{ Name = "Office 2021 Home & Business";   File = "HomeBusiness2021Retail.img"; Guid = $guidModern }
    "o2021hs"   = @{ Name = "Office 2021 Home & Student";    File = "HomeStudent2021Retail.img";  Guid = $guidModern }
    "o2019pp"   = @{ Name = "Office 2019 ProPlus";           File = "ProPlus2019Retail.img";      Guid = $guidModern }
    "o2019pro"  = @{ Name = "Office 2019 Professional";      File = "Professional2019Retail.img"; Guid = $guidModern }
    "o2019hb"   = @{ Name = "Office 2019 Home & Business";   File = "HomeBusiness2019Retail.img"; Guid = $guidModern }
    "o2019hs"   = @{ Name = "Office 2019 Home & Student";    File = "HomeStudent2019Retail.img";  Guid = $guidModern }
    "o2016pp"   = @{ Name = "Office 2016 ProPlus";           File = "ProPlusRetail.img";          Guid = $guidModern }
    "o2016pro"  = @{ Name = "Office 2016 Professional";      File = "ProfessionalRetail.img";     Guid = $guidModern }
    "o2016hb"   = @{ Name = "Office 2016 Home & Business";   File = "HomeBusinessRetail.img";     Guid = $guidModern }
    "o2016hs"   = @{ Name = "Office 2016 Home & Student";    File = "HomeStudentRetail.img";      Guid = $guidModern }
    "o2013pro"  = @{ Name = "Office 2013 Professional";      File = "ProfessionalRetail.img";     Guid = $guid2013 }
    "o2013hb"   = @{ Name = "Office 2013 Home & Business";   File = "HomeBusinessRetail.img";     Guid = $guid2013 }
    "o2013hs"  = @{ Name = "Office 2013 Home & Student";    File = "HomeStudentRetail.img";      Guid = $guid2013 }
}

if ($appKey -match '^([a-z0-9]+?)(th|en)$') {
    $prodId = $matches[1]
    $lang   = if ($matches[2] -eq "th") { "th-th" } else { "en-us" }
} else {
    Write-Host "[ERROR] Invalid Office key: $appKey" -ForegroundColor Red
    Start-Sleep -Seconds 5
    Exit 1
}

if (-not $catalog.ContainsKey($prodId)) {
    Write-Host "[ERROR] Unknown Office product: $prodId" -ForegroundColor Red
    Start-Sleep -Seconds 5
    Exit 1
}

$info = $catalog[$prodId]
$url  = "https://officecdn.microsoft.com/db/$($info.Guid)/media/$lang/$($info.File)"

Write-Host "============================================================" -ForegroundColor Green
Write-Host "  St. Mary School - Official Microsoft Office Installer" -ForegroundColor Cyan
Write-Host "  Product : $($info.Name) ($lang)" -ForegroundColor White
Write-Host "  Source  : officecdn.microsoft.com (Official CDN)" -ForegroundColor DarkGray
Write-Host "============================================================" -ForegroundColor Green
Write-Host ""

$workDir = "$env:TEMP\SM_Office_C2R"
if (-not (Test-Path $workDir)) { New-Item -ItemType Directory -Path $workDir -Force | Out-Null }
$imgPath = Join-Path $workDir $info.File
if (Test-Path $imgPath) { Remove-Item $imgPath -Force -ErrorAction SilentlyContinue }

Write-Host "[*] 1/3 Downloading official Microsoft Office image..." -ForegroundColor Yellow
Write-Host "    URL: $url" -ForegroundColor DarkGray

try {
    $wc = New-Object System.Net.WebClient
    $script:lastPrint = [DateTime]::MinValue
    $doneEvent = Register-ObjectEvent -InputObject $wc -EventName DownloadProgressChanged -Action {
        $now = Get-Date
        if (($now - $script:lastPrint).TotalSeconds -ge 2) {
            $script:lastPrint = $now
            $rxMB = [Math]::Round($EventArgs.BytesReceived / 1MB, 1)
            $totMB = [Math]::Round($EventArgs.TotalBytesToReceive / 1MB, 1)
            $pct = $EventArgs.ProgressPercentage
            Write-Host ("`r    Downloading: {0} MB / {1} MB ({2}%)   " -f $rxMB, $totMB, $pct) -NoNewline -ForegroundColor Cyan
        }
    }
    $task = $wc.DownloadFileTaskAsync($url, $imgPath)
    while (-not $task.IsCompleted) { Start-Sleep -Milliseconds 250 }
    Unregister-Event -SourceIdentifier $doneEvent.Name -ErrorAction SilentlyContinue
    if ($task.IsFaulted) { throw $task.Exception.InnerException }
    Write-Host ""
    Write-Host "    [OK] Download complete!" -ForegroundColor Green
} catch {
    Write-Host ""
    Write-Host "    [ERROR] Download failed: $($_.Exception.Message)" -ForegroundColor Red
    Start-Sleep -Seconds 6
    Exit 1
}

Write-Host "[*] 2/3 Mounting Office image and launching Setup..." -ForegroundColor Yellow
$mount = $null
try {
    $mount = Mount-DiskImage -ImagePath $imgPath -PassThru
    $driveLetter = ($mount | Get-Volume).DriveLetter
    $setupExe = "${driveLetter}:\setup.exe"
    if (-not (Test-Path $setupExe)) {
        $setupExe = "${driveLetter}:\Office\Setup64.exe"
    }
    Write-Host "    [OK] Mounted at ${driveLetter}:\ -> Running $setupExe" -ForegroundColor Green
    Write-Host "    Please wait for Microsoft Office Setup to finish..." -ForegroundColor Cyan
    Start-Process -FilePath $setupExe -Wait
    Write-Host "    [SUCCESS] Office Setup finished!" -ForegroundColor Green
} catch {
    Write-Host "    [ERROR] Mount/Setup failed: $($_.Exception.Message)" -ForegroundColor Red
} finally {
    if ($mount) {
        Write-Host "[*] 3/3 Dismounting image and cleaning up..." -ForegroundColor Gray
        Dismount-DiskImage -ImagePath $imgPath -ErrorAction SilentlyContinue | Out-Null
    }
    Remove-Item $workDir -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "============================================================" -ForegroundColor Green
Write-Host " [DONE] Window will auto-close in 5 seconds..." -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Green
Start-Sleep -Seconds 5
