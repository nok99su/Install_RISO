# St. Mary School - Standard Thai Fonts Auto-Installer (Ultra-Fast Direct Export)
# Run: irm http://110.164.183.222/printer/fonts.ps1 | iex

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[!] Elevating privileges to Administrator..." -ForegroundColor Yellow
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm http://110.164.183.222/printer/fonts.ps1 | iex`""
    Exit
}

$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls

Write-Host "============================================================" -ForegroundColor Green
Write-Host "  St. Mary School - Standard Thai Fonts Auto-Installer" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Green

$fontsZipUrl = "http://110.164.183.222/printer/font.zip"
$tempZip = "$env:TEMP\font.zip"
$fontsDir = "$env:SystemRoot\Fonts"

if (Test-Path $tempZip) { Remove-Item $tempZip -Force -ErrorAction SilentlyContinue }

Write-Host "[*] 1/3 Downloading font package from Server (110.164.183.222)..." -ForegroundColor Yellow
$sw = [System.Diagnostics.Stopwatch]::StartNew()

$wc = New-Object System.Net.WebClient
$wc.DownloadFile($fontsZipUrl, $tempZip)
$dlTime = [Math]::Max(0.1, $sw.Elapsed.TotalSeconds)
Write-Host ("    [OK] Downloaded 406 MB in {0:N1} seconds ({1:N1} MB/s)!" -f $dlTime, (406 / $dlTime)) -ForegroundColor Green

Write-Host "[*] 2/3 Exporting fonts directly into Windows Fonts directory..." -ForegroundColor Yellow

$csharpCode = @"
using System;
using System.IO;
using System.IO.Compression;
using System.Runtime.InteropServices;
using Microsoft.Win32;

public class DirectFontInstaller {
    [DllImport("user32.dll")]
    public static extern int SendMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);

    public const uint WM_FONTCHANGE = 0x001D;
    public static readonly IntPtr HWND_BROADCAST = new IntPtr(0xffff);

    public static int Install(string zipPath, string targetFontsDir) {
        int count = 0;
        using (RegistryKey reg = Registry.LocalMachine.OpenSubKey(@"SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts", true)) {
            using (ZipArchive zip = ZipFile.OpenRead(zipPath)) {
                foreach (ZipArchiveEntry entry in zip.Entries) {
                    string ext = Path.GetExtension(entry.Name).ToLowerInvariant();
                    if (ext == ".ttf" || ext == ".otf") {
                        string destFile = Path.Combine(targetFontsDir, entry.Name);
                        try {
                            entry.ExtractToFile(destFile, true);
                            if (reg != null) {
                                string baseName = Path.GetFileNameWithoutExtension(entry.Name);
                                string regEntry = (ext == ".otf") ? (baseName + " (OpenType)") : (baseName + " (TrueType)");
                                reg.SetValue(regEntry, entry.Name);
                            }
                            count++;
                        } catch {
                            // in-use or access error
                        }
                    }
                }
            }
        }
        SendMessage(HWND_BROADCAST, WM_FONTCHANGE, IntPtr.Zero, IntPtr.Zero);
        return count;
    }
}
"@

Add-Type -TypeDefinition $csharpCode -ReferencedAssemblies "System.IO.Compression", "System.IO.Compression.FileSystem" -ErrorAction SilentlyContinue

$extractSw = [System.Diagnostics.Stopwatch]::StartNew()
$installedCount = [DirectFontInstaller]::Install($tempZip, $fontsDir)
$extractTime = [Math]::Max(0.1, $extractSw.Elapsed.TotalSeconds)

Write-Host ("    [OK] Exported & Registered {0} fonts directly into Windows in {1:N1} seconds!" -f $installedCount, $extractTime) -ForegroundColor Green

Write-Host "[*] 3/3 Cleaning up temporary files..." -ForegroundColor Yellow
Remove-Item $tempZip -Force -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host (" [SUCCESS] Completed! All {0} fonts are ready to use immediately." -f $installedCount) -ForegroundColor Green
Write-Host " Supported in Word, Excel, PowerPoint, Photoshop without reboot." -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Green
Write-Host "Window will auto-close in 5 seconds..." -ForegroundColor Gray
Start-Sleep -Seconds 5
