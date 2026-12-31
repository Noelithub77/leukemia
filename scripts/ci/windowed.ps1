# Makes beilw.exe and broteusw.exe: the same programs without a console, for icons and menus.
foreach ($name in 'beil', 'broteus') {
    $bytes = [IO.File]::ReadAllBytes("$pwd\build\pack\leukemia\bin\$name.exe")
    $at = [BitConverter]::ToInt32($bytes, 0x3c) + 0x5c
    if ($bytes[$at] -ne 3) { throw "$name.exe is not a console program" }
    $bytes[$at] = 2
    [IO.File]::WriteAllBytes("$pwd\build\pack\leukemia\bin\${name}w.exe", $bytes)
}
