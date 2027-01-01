# Updates the installed programs while one of them is open, as the program itself does.
$ErrorActionPreference = 'Stop'
$bin = "$env:LOCALAPPDATA\Programs\leukemia\bin"
$state = "$env:LOCALAPPDATA\leukemia\update"
$env:LEUKEMIA_UPDATE = 'off'
$open = Start-Process "$bin\beilw.exe" "$pwd\labs\lab2-lcd-16x2" -PassThru
Start-Sleep 3
# Windows PowerShell, since that is what every computer has.
$env:LEUKEMIA_RUNNING = '0.0.1'
powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-Content install\install.ps1 -Raw | Invoke-Expression"
$words = (Get-Content $state -Raw).Trim() -split ' '
$is = "$(& "$bin\beil.exe" --version)".Trim()
if ($words[0] -ne 'ready' -or $is -ne "beil $($words[1])") { "FAIL  $words, and the program is $is"; exit 1 }
"ok    $is installed"
if ($open.HasExited) { 'FAIL  the open window closed'; exit 1 }
'ok    the open window stays open'
Stop-Process $open
$env:LEUKEMIA_RUNNING = $words[1]
powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-Content install\install.ps1 -Raw | Invoke-Expression"
if ((Get-Content $state -Raw) -notmatch "^latest $([regex]::Escape($words[1])) ") { "FAIL  $(Get-Content $state -Raw)"; exit 1 }
'ok    the new one knows it is the latest'
