# Installs from the public one-line command as a person would: through the setup's own pages, by
# keyboard. Then uses the programs and removes them.
param([string]$Want)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$out = "$pwd\build\try"
New-Item -ItemType Directory -Force $out | Out-Null
$app = "$env:LOCALAPPDATA\Programs\leukemia"
$labs = "$env:LOCALAPPDATA\leukemia\labs"
function Picture($what) {
    $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $i = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($i)
    $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
    $i.Save("$out\setup-$what.png"); $g.Dispose(); $i.Dispose()
}
function Fail($why) {
    Picture 'failed'
    Get-ChildItem $env:TEMP -Filter 'Setup Log*.txt' | ForEach-Object { Copy-Item $_.FullName $out; Get-Content $_.FullName -Tail 25 }
    "FAIL  $why"
    exit 1
}
function Wizard { Get-Process | Where-Object { $_.MainWindowTitle -like 'Setup - Leukemia*' } | Select-Object -First 1 }
Add-Type -Namespace Seen -Name Screen -MemberDefinition '[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow(); [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr window, out uint process);'
$shell = New-Object -ComObject WScript.Shell
function InFront {
    [void]$shell.AppActivate('Setup - Leukemia'); Start-Sleep -Milliseconds 700
    $owner = [uint32]0
    [void][Seen.Screen]::GetWindowThreadProcessId([Seen.Screen]::GetForegroundWindow(), [ref]$owner)
    $w = Wizard
    $w -and $w.Id -eq $owner
}
# A fresh Windows 11 may show its own first pages or the Start menu over the setup. Escape closes
# the menu and Enter accepts the pages; neither may reach the setup, where Escape cancels.
function Front {
    for ($i = 0; $i -lt 30 -and (Wizard); $i++) {
        if (InFront) { return $true }
        [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 500
        if (InFront) { return $true }
        Picture 'covered'
        [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep 1
    }
    return $false
}

powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://leukemia.allpyq.in/install.ps1 | iex"
for ($i = 0; $i -lt 60 -and -not (Wizard); $i++) { Start-Sleep -Milliseconds 500 }
if (-not (Wizard)) { Fail 'the setup did not open' }
"ok    the command opens the setup"
# GitHub's ARM computers open a prompt of their own, which would take the keys.
Get-Process wsl -ErrorAction SilentlyContinue | Stop-Process -Force
# Programs, extras, summary: Enter is Next, then Install.
for ($page = 1; $page -le 12 -and -not (Test-Path "$app\bin"); $page++) {
    if (-not (Front)) { Fail 'the setup stays behind another window' }
    Picture $page
    [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep -Milliseconds 1300
}
# The setup also gets the compiler and ffmpeg, and then waits on its last page.
$started = Get-Date
while (-not ((Test-Path "$app\bin\broteus.exe") -and (Get-Command sdcc, 'C:\Program Files\SDCC\bin\sdcc.exe' -ErrorAction SilentlyContinue))) {
    [void]$shell.AppActivate('Setup - Leukemia'); Start-Sleep 1
    Picture 'working'
    if (((Get-Date) - $started).TotalSeconds -gt 420) { Fail 'the setup did not finish' }
    Start-Sleep 2
}
# Its last page offers to open broteus. Take it up on that.
for ($i = 0; $i -lt 120 -and (Wizard); $i++) {
    if (-not (Front)) { break }
    Picture 'last'
    [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep 1
}
if (Wizard) { Fail 'the setup stays open' }
Start-Sleep 4
Picture 'opened'
if (-not (Get-Process broteusw -ErrorAction SilentlyContinue)) { Fail 'broteus did not open at the end' }
Get-Process broteusw | Stop-Process
'ok    it installs by keyboard and opens broteus'

$got = "$(& "$app\bin\beil.exe" --version)".Trim()
if ($Want -and $got -ne "beil $Want") { Fail "it gave $got, not $Want" }
"ok    it is $got"
if ([Environment]::GetEnvironmentVariable('Path', 'User') -notlike "*$app\bin*") { Fail 'the programs are not in the path' }
$shown = & "$app\bin\broteus.exe" do "$labs\lab2-lcd-16x2" 'run 1s' lcd
if ("$shown" -notlike '*Hello, 8051!*') { Fail "lab 2 does not build and run: $shown" }
'ok    lab 2 builds, runs and shows its text'

Add-Content "$labs\lab1-led-blink\main.c" '// mine'
Start-Process "$app\unins000.exe" '/VERYSILENT', '/SUPPRESSMSGBOXES' -Wait
for ($i = 0; $i -lt 30 -and (Test-Path "$app\bin\beil.exe"); $i++) { Start-Sleep 1 }
if (Test-Path "$app\bin\beil.exe") { Fail 'removing left the programs' }
if ((Get-Content "$labs\lab1-led-blink\main.c" -Raw) -notlike '*// mine*') { Fail 'removing took the labs along' }
'ok    removing takes the programs and keeps the labs'
