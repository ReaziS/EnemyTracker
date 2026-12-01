# dump.ps1 in.(png|jpg) out.raw : int32 width, int32 height, then BGRA rows top-down.
param([string]$src, [string]$out)
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Bitmap]::FromFile($src)
$bmp = New-Object System.Drawing.Bitmap $img.Width, $img.Height, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp); $g.DrawImage($img, 0, 0, $img.Width, $img.Height); $g.Dispose()
$rect = New-Object System.Drawing.Rectangle 0, 0, $bmp.Width, $bmp.Height
$d = $bmp.LockBits($rect, 'ReadOnly', ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb))
$buf = New-Object byte[] ($d.Stride * $bmp.Height)
[System.Runtime.InteropServices.Marshal]::Copy($d.Scan0, $buf, 0, $buf.Length)
$bmp.UnlockBits($d)
$fs = [System.IO.File]::Create($out)
$fs.Write([BitConverter]::GetBytes([int]$bmp.Width), 0, 4); $fs.Write([BitConverter]::GetBytes([int]$bmp.Height), 0, 4)
$fs.Write($buf, 0, $buf.Length); $fs.Close()
"$out $($bmp.Width)x$($bmp.Height)"
