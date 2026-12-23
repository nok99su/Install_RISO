# St. Mary School - Clean Printer & Driver Removal Utility
# Run: irm http://110.164.183.222/printer/clean_printers.ps1 | iex

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[!] Elevating privileges to Administrator..." -ForegroundColor Yellow
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm http://110.164.183.222/printer/clean_printers.ps1 | iex`""
    Exit
}

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls

function Clear-PrintQueueAndRestartSpooler {
    Write-Host "[*] Stopping Print Spooler and clearing stuck jobs..." -ForegroundColor Yellow
    Stop-Service -Name "Spooler" -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1
    Remove-Item "$env:SystemRoot\System32\spool\PRINTERS\*" -Force -Recurse -ErrorAction SilentlyContinue
    Start-Service -Name "Spooler" -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    Write-Host "    [OK] Print Spooler restarted cleanly." -ForegroundColor Green
}

function Invoke-CleanRemove {
    param(
        [string]$Label,
        [string]$PrinterPattern,
        [string]$DriverName,
        [string]$IPAddress,
        [string]$InfPattern
    )

    Write-Host "`n------------------------------------------------------------" -ForegroundColor Cyan
    Write-Host "[*] Clean Removing: $Label" -ForegroundColor Yellow
    Write-Host "------------------------------------------------------------" -ForegroundColor Cyan

    # 1. Clear queue first so printers aren't locked by pending jobs
    Clear-PrintQueueAndRestartSpooler

    # 2. Remove matching printers
    $printers = Get-Printer -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -like $PrinterPattern -or $_.DriverName -eq $DriverName -or ($IPAddress -and $_.PortName -like "*$IPAddress*")
    }
    foreach ($p in $printers) {
        Write-Host "    [-] Removing Printer: $($p.Name)" -ForegroundColor Gray
        Remove-Printer -Name $p.Name -ErrorAction SilentlyContinue
    }

    # 3. Restart Spooler to release driver DLL handles
    Stop-Service -Name "Spooler" -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1
    Start-Service -Name "Spooler" -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2

    # 4. Remove matching TCP/IP ports
    if ($IPAddress) {
        $ports = Get-PrinterPort -ErrorAction SilentlyContinue | Where-Object {
            $_.Name -like "*$IPAddress*" -or $_.PrinterHostAddress -eq $IPAddress
        }
        foreach ($pt in $ports) {
            Write-Host "    [-] Removing Port: $($pt.Name)" -ForegroundColor Gray
            Remove-PrinterPort -Name $pt.Name -ErrorAction SilentlyContinue
        }
    }

    # 5. Remove Printer Driver from Spooler
    if (Get-PrinterDriver -Name $DriverName -ErrorAction SilentlyContinue) {
        Write-Host "    [-] Removing Driver: $DriverName" -ForegroundColor Gray
        Remove-PrinterDriver -Name $DriverName -RemoveFromDriverStore -ErrorAction SilentlyContinue
        if (Get-PrinterDriver -Name $DriverName -ErrorAction SilentlyContinue) {
            Start-Process -FilePath "rundll32.exe" -ArgumentList "printui.dll,PrintUIEntry /dd /m `"$DriverName`" /q" -Wait -NoNewWindow -ErrorAction SilentlyContinue
        }
    }

    # 6. Purge OEM INF package from Windows DriverStore via pnputil
    if ($InfPattern) {
        $pnpOut = pnputil.exe /enum-drivers 2>&1 | Out-String
        $blocks = $pnpOut -split "(\r?\n){2,}"
        foreach ($blk in $blocks) {
            if ($blk -match $InfPattern -and $blk -match 'oem\d+\.inf') {
                $oem = $matches[0]
                Write-Host "    [-] Purging DriverStore package: $oem" -ForegroundColor Gray
                pnputil.exe /delete-driver $oem /uninstall /force | Out-Null
            }
        }
    }

    Write-Host "[+] Clean removal completed for $Label!" -ForegroundColor Green
}

while ($true) {
    Clear-Host
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "  St. Mary School - Clean Printer & Driver Removal Tool" -ForegroundColor White
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  [1] Clean Remove RISO ORPHIS FW1230 (172.16.40.194)" -ForegroundColor Yellow
    Write-Host "  [2] Clean Remove Canon iR-ADV 4545i / 4745 (172.16.40.195)" -ForegroundColor Yellow
    Write-Host "  [3] Clean Remove HP LaserJet Pro M428fdw (172.16.40.254)" -ForegroundColor Yellow
    Write-Host "  [4] Clean Remove ALL School Printers (RISO + Canon + HP)" -ForegroundColor Red
    Write-Host "  [5] Clear Stuck Print Queue & Restart Spooler Only" -ForegroundColor Green
    Write-Host "  [0] Exit" -ForegroundColor Gray
    Write-Host ""
    $choice = Read-Host "  Select option [0-5]"

    switch ($choice) {
        "1" {
            Invoke-CleanRemove -Label "RISO ORPHIS FW1230" -PrinterPattern "*RISO*" -DriverName "RISO ORPHIS FW1230" -IPAddress "172.16.40.194" -InfPattern "risodrv\.inf"
            Read-Host "`nPress Enter to continue..."
        }
        "2" {
            Invoke-CleanRemove -Label "Canon iR-ADV 4545i/4745" -PrinterPattern "*Canon imageRUNNER*" -DriverName "Canon Generic Plus UFR II" -IPAddress "172.16.40.195" -InfPattern "cnlb0ma64\.inf"
            Read-Host "`nPress Enter to continue..."
        }
        "3" {
            Invoke-CleanRemove -Label "HP LaserJet Pro MFP M428fdw" -PrinterPattern "*HP LaserJet*M428*" -DriverName "HP Universal Printing PCL 6" -IPAddress "172.16.40.254" -InfPattern "hpcu196u\.inf"
            Read-Host "`nPress Enter to continue..."
        }
        "4" {
            Invoke-CleanRemove -Label "RISO ORPHIS FW1230" -PrinterPattern "*RISO*" -DriverName "RISO ORPHIS FW1230" -IPAddress "172.16.40.194" -InfPattern "risodrv\.inf"
            Invoke-CleanRemove -Label "Canon iR-ADV 4545i/4745" -PrinterPattern "*Canon imageRUNNER*" -DriverName "Canon Generic Plus UFR II" -IPAddress "172.16.40.195" -InfPattern "cnlb0ma64\.inf"
            Invoke-CleanRemove -Label "HP LaserJet Pro MFP M428fdw" -PrinterPattern "*HP LaserJet*M428*" -DriverName "HP Universal Printing PCL 6" -IPAddress "172.16.40.254" -InfPattern "hpcu196u\.inf"
            Write-Host "`n[+] ALL school printers & drivers cleanly removed!" -ForegroundColor Green
            Read-Host "`nPress Enter to continue..."
        }
        "5" {
            Clear-PrintQueueAndRestartSpooler
            Read-Host "`nPress Enter to continue..."
        }
        "0" {
            Exit
        }
    }
}
