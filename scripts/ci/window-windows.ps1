# Opens an installed program on the runner's desktop, uses it by keyboard and saves what it shows.
param([string]$Name)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$out = "$pwd\build\try"
New-Item -ItemType Directory -Force $out | Out-Null
function Picture($what) {
    Start-Sleep -Milliseconds 700
    $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $i = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($i)
    $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
    $i.Save("$out\$Name-$what.png"); $g.Dispose(); $i.Dispose()
}
function Send($keys) { [System.Windows.Forms.SendKeys]::SendWait($keys); Start-Sleep -Milliseconds 500 }
$p = Start-Process "$env:LOCALAPPDATA\Programs\leukemia\bin\${Name}w.exe" "$pwd\labs\lab2-lcd-16x2" -PassThru
Start-Sleep 5
if ($p.HasExited) { "FAIL  $Name closed with $($p.ExitCode)"; exit 1 }
"ok    $Name opens"
Picture '1-hello'
Send '{ENTER}'; Picture '2-open'
Send '^{ENTER}'; Start-Sleep 2; Picture '3-running'
Send '^k'; Picture '4-find'
Send '{ESC}'; Send '^m'; Picture '5-legacy'
if ($p.HasExited) { "FAIL  $Name closed while it was used"; exit 1 }
"ok    $Name stays open"
Stop-Process $p
