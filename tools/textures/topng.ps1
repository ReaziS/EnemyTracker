# topng.ps1 in.raw out.png : the reverse of dump.ps1 (keeps alpha).
param([string]$src, [string]$out)
Add-Type -AssemblyName System.Drawing
$all = [System.IO.File]::ReadAllBytes($src)
$w = [BitConverter]::ToInt32($all, 0); $h = [BitConverter]::ToInt32($all, 4)
$bmp = New-Object System.Drawing.Bitmap $w, $h, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$rect = New-Object System.Drawing.Rectangle 0, 0, $w, $h
$d = $bmp.LockBits($rect, 'WriteOnly', ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb))
[System.Runtime.InteropServices.Marshal]::Copy($all, 8, $d.Scan0, $w * $h * 4)
$bmp.UnlockBits($d); $bmp.Save($out); $bmp.Dispose()
