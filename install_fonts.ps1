# St. Mary School - Standard Thai Fonts Auto-Installer
# Run: irm http://172.16.0.3/printer/fonts.ps1 | iex

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[!] Elevating privileges to Administrator..." -ForegroundColor Yellow
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm http://172.16.0.3/printer/fonts.ps1 | iex`""
    Exit
}

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls

Write-Host "============================================================" -ForegroundColor Green
Write-Host "  St. Mary School - Standard Thai Fonts Auto-Installer" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Green

$fontsZipUrl = "http://172.16.0.3/printer/font.zip"
$tempDir = "$env:TEMP\SM_Fonts_Install"
$zipPath = "$tempDir\font.zip"

if (Test-Path $tempDir) { Remove-Item $tempDir -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

Write-Host "[*] Downloading fonts package from School Server (172.16.0.3)..." -ForegroundColor Yellow
Invoke-WebRequest -Uri $fontsZipUrl -OutFile $zipPath

Write-Host "[*] Extracting fonts package..." -ForegroundColor Yellow
Expand-Archive -Path $zipPath -DestinationPath "$tempDir\extracted" -Force

$fontFiles = Get-ChildItem -Path "$tempDir\extracted" -Recurse | Where-Object { $_.Extension -match '^\.(ttf|otf)$' }
Write-Host "[+] Found $($fontFiles.Count) font files to install." -ForegroundColor Green

$targetFontDir = "$env:SystemRoot\Fonts"
$regKey = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts"

$csharpSource = @"
using System;
using System.Runtime.InteropServices;
public class FontInstaller {
    [DllImport("gdi32.dll", EntryPoint = "AddFontResourceW", SetLastError = true)]
    public static extern int AddFontResource([In, MarshalAs(UnmanagedType.LPWStr)] string lpFileName);

    [DllImport("user32.dll")]
    public static extern int SendMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);

    public const uint WM_FONTCHANGE = 0x001D;
    public static readonly IntPtr HWND_BROADCAST = new IntPtr(0xffff);

    public static void Notify() {
        SendMessage(HWND_BROADCAST, WM_FONTCHANGE, IntPtr.Zero, IntPtr.Zero);
    }
}
"@
Add-Type -TypeDefinition $csharpSource -ErrorAction SilentlyContinue

$shellApp = New-Object -ComObject Shell.Application
$installedCount = 0

foreach ($font in $fontFiles) {
    try {
        $destPath = Join-Path $targetFontDir $font.Name
        if (-not (Test-Path $destPath)) {
            Copy-Item -Path $font.FullName -Destination $destPath -Force
        }
        
        $folder = $shellApp.Namespace($font.DirectoryName)
        $fileItem = $folder.ParseName($font.Name)
        $fontTitle = $folder.GetDetailsOf($fileItem, 21)
        
        if ([string]::IsNullOrWhiteSpace($fontTitle)) {
            $fontTitle = [System.IO.Path]::GetFileNameWithoutExtension($font.Name)
        }
        
        $entryName = if ($font.Extension -eq '.otf') { "$fontTitle (OpenType)" } else { "$fontTitle (TrueType)" }
        Set-ItemProperty -Path $regKey -Name $entryName -Value $font.Name -Force -ErrorAction SilentlyContinue
        [FontInstaller]::AddFontResource($destPath) | Out-Null
        $installedCount++
    } catch {
        # ignore individual font errors
    }
}

[FontInstaller]::Notify()

Write-Host "============================================================" -ForegroundColor Green
Write-Host " [SUCCESS] Installed $installedCount fonts successfully!" -ForegroundColor Green
Write-Host " Cleaning up temporary files..." -ForegroundColor Gray
Remove-Item $tempDir -Recurse -Force -ErrorAction SilentlyContinue
Write-Host " Fonts are now ready to use in Word, Excel, and Photoshop." -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Green
Write-Host "Window will auto-close in 5 seconds..." -ForegroundColor Gray
Start-Sleep -Seconds 5
