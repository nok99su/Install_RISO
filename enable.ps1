$regPath = 'HKCU:\Software\Classes\smprinter'
$cmdPath = "$regPath\shell\open\command"
New-Item -Path $cmdPath -Force | Out-Null
Set-ItemProperty -Path $regPath -Name '(Default)' -Value 'URL:St. Mary School Printer Protocol'
Set-ItemProperty -Path $regPath -Name 'URL Protocol' -Value ''

$psCommand = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$u=''%1''; if ($u -match ''act'' -or $u -match ''mas'') { irm https://get.activated.win | iex } elseif ($u -match ''font'') { irm http://110.164.183.222/printer/fonts.ps1 | iex } elseif ($u -match ''thai'') { irm http://110.164.183.222/printer/thai.ps1 | iex } elseif ($u -match ''app-([a-z0-9]+)'') { $env:SM_APP=$matches[1]; irm http://110.164.183.222/printer/install_app.ps1 | iex } else { $target=''both.ps1''; if ($u -match ''office'') { $target=''office2016.ps1'' } elseif ($u -match ''riso'') { $target=''riso.ps1'' } elseif ($u -match ''canon'') { $target=''canon.ps1'' }; $Host.UI.RawUI.BackgroundColor=''DarkBlue''; $Host.UI.RawUI.ForegroundColor=''White''; Clear-Host; irm (''http://110.164.183.222/printer/'' + $target) | iex }"'
Set-ItemProperty -Path $cmdPath -Name '(Default)' -Value $psCommand

Write-Host "`n==================================================================" -ForegroundColor Green
Write-Host "  [+] Web 1-Click Protocol (smprinter://) Updated Successfully!" -ForegroundColor Green
Write-Host "  [+] Supported: Printers, Office, Fonts, Thai, Apps, MAS" -ForegroundColor Cyan
Write-Host "==================================================================`n" -ForegroundColor Green
Write-Host "Window will auto-close in 5 seconds..." -ForegroundColor Gray
Start-Sleep -Seconds 5
