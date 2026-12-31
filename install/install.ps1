# Downloads the leukemia setup program, checks it and opens it.
#   irm https://noelithub77.github.io/leukemia/install.ps1 | iex
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$site = 'https://github.com/Noelithub77/leukemia/releases/latest/download'
$file = Join-Path ([IO.Path]::GetTempPath()) 'leukemia-setup.exe'
Write-Host "`n  leukemia" -ForegroundColor Red -NoNewline
Write-Host "  8051 labs, without the virtual machine`n" -ForegroundColor DarkGray
Write-Host '  Downloading...'
Invoke-WebRequest "$site/leukemia-setup.exe" -OutFile $file -UseBasicParsing
$sums = (Invoke-WebRequest "$site/SHA256SUMS" -UseBasicParsing).Content
if ($sums -is [byte[]]) { $sums = [Text.Encoding]::UTF8.GetString($sums) }
if ($sums -notmatch "(?m)^$((Get-FileHash $file -Algorithm SHA256).Hash)\s+leukemia-setup\.exe") {
    Remove-Item $file
    throw 'The download does not match its checksum. Try again.'
}
Write-Host "  Opening the setup.`n"
Start-Process $file
