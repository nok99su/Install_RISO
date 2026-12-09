# St. Mary School - Windows Thai Keyboard & Timezone Auto Setup
# Run: irm http://110.164.183.222/printer/thai.ps1 | iex

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[!] Elevating privileges to Administrator..." -ForegroundColor Yellow
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm http://110.164.183.222/printer/thai.ps1 | iex`""
    Exit
}

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls

Write-Host "============================================================" -ForegroundColor Green
Write-Host " St. Mary School - Thai Keyboard (~) & Timezone Setup" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Green

# 1. Setting Timezone
Write-Host "[*] 1. Setting Timezone to Thailand (UTC+07:00 Bangkok)..." -ForegroundColor Yellow
try {
    tzutil /s "SE Asia Standard Time"
    Start-Process w32tm -ArgumentList "/resync /force" -NoNewWindow -Wait -ErrorAction SilentlyContinue
    Write-Host "    [OK] Timezone set to UTC+07:00 Bangkok successfully." -ForegroundColor Green
} catch {
    Write-Host "    [!] Warning setting timezone: $_" -ForegroundColor Red
}

# 2. Add Thai Language if missing
Write-Host "[*] 2. Checking and Adding Thai (TH) Keyboard Layout..." -ForegroundColor Yellow
try {
    $langs = Get-WinUserLanguageList
    if (-not ($langs | Where-Object { $_.LanguageTag -eq "th" })) {
        $langs.Add("th")
        Set-WinUserLanguageList $langs -Force
        Write-Host "    [OK] Added Thai language to user profile." -ForegroundColor Green
    } else {
        Write-Host "    [OK] Thai language already exists in profile." -ForegroundColor Green
    }
} catch {
    Write-Host "    [!] Note: Set-WinUserLanguageList skipped, proceeding with Registry settings." -ForegroundColor Gray
}

# 3. Configure Grave Accent (~) Toggle
Write-Host "[*] 3. Configuring Grave Accent (~) Toggle for Language Switching..." -ForegroundColor Yellow
$regToggle = "HKCU:\Keyboard Layout\Toggle"
if (-not (Test-Path $regToggle)) { New-Item -Path $regToggle -Force | Out-Null }
Set-ItemProperty -Path $regToggle -Name "Hotkey" -Value "4" -Force -ErrorAction SilentlyContinue
Set-ItemProperty -Path $regToggle -Name "Language Hotkey" -Value "4" -Force -ErrorAction SilentlyContinue
Set-ItemProperty -Path $regToggle -Name "Layout Hotkey" -Value "3" -Force -ErrorAction SilentlyContinue

# Apply to Default Profile
$null = reg add "HKEY_USERS\.DEFAULT\Keyboard Layout\Toggle" /v "Hotkey" /t REG_SZ /d "4" /f 2>&1
$null = reg add "HKEY_USERS\.DEFAULT\Keyboard Layout\Toggle" /v "Language Hotkey" /t REG_SZ /d "4" /f 2>&1
$null = reg add "HKEY_USERS\.DEFAULT\Keyboard Layout\Toggle" /v "Layout Hotkey" /t REG_SZ /d "3" /f 2>&1

# Apply to System Control Panel
$regInt = "HKCU:\Control Panel\International\User Profile"
if (Test-Path $regInt) {
    Set-ItemProperty -Path $regInt -Name "HttpAcceptLanguageOptOut" -Value 1 -Force -ErrorAction SilentlyContinue
}

# Broadcast Setting Change
$csharpSource = @"
using System;
using System.Runtime.InteropServices;
public class WinSettings {
    [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Auto)]
    public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
    public static readonly IntPtr HWND_BROADCAST = new IntPtr(0xffff);
    public const uint WM_SETTINGCHANGE = 0x001A;
    public static void Notify() {
        UIntPtr result;
        SendMessageTimeout(HWND_BROADCAST, WM_SETTINGCHANGE, UIntPtr.Zero, "Keyboard Layout", 2, 1000, out result);
        SendMessageTimeout(HWND_BROADCAST, WM_SETTINGCHANGE, UIntPtr.Zero, "intl", 2, 1000, out result);
    }
}
"@
Add-Type -TypeDefinition $csharpSource -ErrorAction SilentlyContinue
[WinSettings]::Notify()

Write-Host "    [OK] Grave Accent (~) configured for switching TH/EN." -ForegroundColor Green

Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host " [SUCCESS] Thai Keyboard (~) & Timezone configured successfully!" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Green
Write-Host "Window will auto-close in 5 seconds..." -ForegroundColor Gray
Start-Sleep -Seconds 5
