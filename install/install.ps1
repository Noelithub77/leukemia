# Downloads the leukemia setup program, checks it and opens it.
#   irm https://leukemia.allpyq.in/install.ps1 | iex
# The programs run this by themselves with LEUKEMIA_RUNNING set to their version; see pkg/studio/update.blood.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$releases = 'https://github.com/Noelithub77/leukemia/releases'

function Get-Setup($from, $file) {
    Invoke-WebRequest "$from/leukemia-setup.exe" -OutFile $file -UseBasicParsing
    $sums = (Invoke-WebRequest "$from/SHA256SUMS" -UseBasicParsing).Content
    if ($sums -is [byte[]]) { $sums = [Text.Encoding]::UTF8.GetString($sums) }
    if ($sums -notmatch "(?m)^$((Get-FileHash $file -Algorithm SHA256).Hash)\s+leukemia-setup\.exe") {
        Remove-Item $file
        throw 'The download does not match its checksum. Try again.'
    }
}

# Installs the newest version over this one, and tells the programs how it goes in one line.
function Update-Leukemia($running) {
    $home_ = Join-Path $env:LOCALAPPDATA 'leukemia'
    $state = Join-Path $home_ 'update'
    $bin = Join-Path $env:LOCALAPPDATA 'Programs\leukemia\bin'
    $script:latest = $running
    function Tell($stage) { [IO.File]::WriteAllText($state, "$stage $script:latest $([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())`n") }
    # Both programs may look at once. The second waits, then finds the work done.
    $lock = New-Object Threading.Mutex $false, 'leukemia-update'
    try { if (-not $lock.WaitOne(600000)) { return } } catch [Threading.AbandonedMutexException] { }
    $moved = @()
    try {
        $ask = [Net.HttpWebRequest]::Create("$releases/latest")
        $ask.AllowAutoRedirect = $false
        $answer = $ask.GetResponse()
        $found = ($answer.Headers['Location'] -split '/v')[-1]
        $answer.Close()
        if ($found -notmatch '^[0-9.]+$') { throw 'There is no release to read.' }
        $script:latest = $found
        if ($found -eq $running) { Tell 'latest'; return }
        $old = foreach ($n in 'beil', 'broteus') {
            $program = Join-Path $bin "$n.exe"
            if ((Test-Path $program) -and "$(& $program --version)".Trim() -ne "$n $found") { $n }
        }
        if (-not $old) { Tell 'ready'; return }
        Tell 'getting'
        $file = Join-Path ([IO.Path]::GetTempPath()) "leukemia-setup-$found.exe"
        Get-Setup "$releases/download/v$found" $file
        # Windows will not overwrite a program that is open, but it can be renamed.
        Get-ChildItem $bin -Filter '*.old' | Remove-Item -ErrorAction SilentlyContinue
        foreach ($f in Get-ChildItem $bin | Where-Object { $_.Extension -in '.exe', '.dll' }) {
            $aside = "$($f.FullName).$([DateTimeOffset]::UtcNow.ToUnixTimeSeconds()).old"
            Move-Item $f.FullName $aside
            $moved += , @($f.FullName, $aside)
        }
        $setup = Start-Process $file '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/NOCLOSEAPPLICATIONS', '/TASKS=""' -PassThru -Wait
        Remove-Item $file -ErrorAction SilentlyContinue
        if ($setup.ExitCode -ne 0) { throw "The setup stopped with $($setup.ExitCode)." }
        $moved = @()
        Tell 'ready'
    } catch {
        foreach ($m in $moved) { if (-not (Test-Path $m[0])) { Move-Item $m[1] $m[0] } }
        Tell 'failed'
        Write-Host $_
    } finally { $lock.ReleaseMutex() }
}

if ($env:LEUKEMIA_RUNNING) { Update-Leukemia $env:LEUKEMIA_RUNNING; return }

Write-Host "`n  leukemia" -ForegroundColor Red -NoNewline
Write-Host "  Keil and Proteus, but for every platform`n" -ForegroundColor DarkGray
Write-Host '  Downloading...'
$file = Join-Path ([IO.Path]::GetTempPath()) 'leukemia-setup.exe'
Get-Setup "$releases/latest/download" $file
Write-Host "  Opening the setup.`n"
Start-Process $file
