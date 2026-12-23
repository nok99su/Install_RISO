# St. Mary School - Essential Software 1-Click Official Installer
# Downloads directly from official vendor CDNs and installs automatically.

$appKey = if ($env:SM_APP) { $env:SM_APP.ToLower().Trim() } else { "line" }

if ($appKey -eq "nitro") {
    irm http://110.164.183.222/printer/install_nitro.ps1 | iex
    Exit
}

if ($appKey -eq "hp") {
    irm http://110.164.183.222/printer/install_hp.ps1 | iex
    Exit
}

if ($appKey -eq "cleanprint") {
    irm http://110.164.183.222/printer/clean_printers.ps1 | iex
    Exit
}

if ($appKey -match '^o(365|2024|2021|2019|2016|2013)') {
    irm http://110.164.183.222/printer/install_office_c2r.ps1 | iex
    Exit
}

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[!] Elevating privileges to Administrator..." -ForegroundColor Yellow
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"`$env:SM_APP='$appKey'; irm http://110.164.183.222/printer/install_app.ps1 | iex`""
    Exit
}

$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls

$apps = @{
    "line" = @{
        Name = "LINE PC (Official)"
        Url  = "https://desktop.line-scdn.net/win/new/LineInst.exe"
        File = "LineInst.exe"
        Args = "/S"
    }
    "chrome" = @{
        Name = "Google Chrome (Official)"
        Url  = "https://dl.google.com/chrome/install/latest/chrome_installer.exe"
        File = "ChromeSetup.exe"
        Args = "/silent /install"
    }
    "vlc" = @{
        Name = "VLC media player 64-bit (Official)"
        Url  = "https://get.videolan.org/vlc/3.0.24/win64/vlc-3.0.24-win64.exe"
        File = "vlc-3.0.24-win64.exe"
        Args = "/S"
    }
    "zoom" = @{
        Name = "Zoom Workplace (Official)"
        Url  = "https://zoom.us/client/latest/ZoomInstallerFull.exe"
        File = "ZoomInstallerFull.exe"
        Args = "/silent"
    }
    "7zip" = @{
        Name = "7-Zip 64-bit (Official)"
        Url  = "https://www.7-zip.org/a/7z2409-x64.exe"
        File = "7z2409-x64.exe"
        Args = "/S"
    }
    "winrar" = @{
        Name = "WinRAR 64-bit (Official)"
        Url  = "https://www.win-rar.com/fileadmin/winrar-versions/winrar/winrar-x64-701.exe"
        File = "winrar-x64-701.exe"
        Args = "/S"
    }
    "malwarebytes" = @{
        Name = "Malwarebytes 5 (Official)"
        Url  = "https://downloads.malwarebytes.com/file/mb5-windows"
        File = "MBSetup.exe"
        Args = "/quiet"
    }
}

$targets = if ($appKey -eq "all" -or $appKey -eq "apps") {
    @("chrome", "line", "7zip", "vlc")
} elseif ($apps.ContainsKey($appKey)) {
    @($appKey)
} else {
    Write-Host "[ERROR] Unknown app key: $appKey" -ForegroundColor Red
    Start-Sleep -Seconds 5
    Exit 1
}

Write-Host "============================================================" -ForegroundColor Green
Write-Host "  St. Mary School - Essential Software 1-Click Installer" -ForegroundColor Cyan
Write-Host "  Source: Official Vendor Websites (Direct Download)" -ForegroundColor DarkGray
Write-Host "============================================================" -ForegroundColor Green
Write-Host ""

$workDir = "$env:TEMP\SM_Apps_Install"
if (-not (Test-Path $workDir)) { New-Item -ItemType Directory -Path $workDir -Force | Out-Null }

$wc = New-Object System.Net.WebClient
$wc.Headers.Add("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64)")

foreach ($key in $targets) {
    $item = $apps[$key]
    $outPath = Join-Path $workDir $item.File
    Write-Host "[*] Downloading $($item.Name)..." -ForegroundColor Yellow
    Write-Host "    URL: $($item.Url)" -ForegroundColor DarkGray
    try {
        $wc.DownloadFile($item.Url, $outPath)
        $sizeMB = [Math]::Round((Get-Item $outPath).Length / 1MB, 2)
        Write-Host "    [OK] Downloaded ($sizeMB MB). Installing..." -ForegroundColor Green

        $proc = Start-Process -FilePath $outPath -ArgumentList $item.Args -Wait -PassThru
        if ($proc.ExitCode -eq 0 -or $proc.ExitCode -eq 3010) {
            Write-Host "    [SUCCESS] $($item.Name) installed!" -ForegroundColor Green
        } else {
            Write-Host "    [NOTE] $($item.Name) setup exited with code $($proc.ExitCode)." -ForegroundColor Yellow
        }
    } catch {
        Write-Host "    [ERROR] Failed to install $($item.Name): $($_.Exception.Message)" -ForegroundColor Red
    }
    Write-Host ""
}

Write-Host "[*] Cleaning up temporary files..." -ForegroundColor Gray
Remove-Item $workDir -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "============================================================" -ForegroundColor Green
Write-Host " [DONE] Installation finished! Window will close in 5s..." -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Green
Start-Sleep -Seconds 5
