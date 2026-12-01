# Builds the "ledger" textures in Media/ from the source pictures in art/:
#   Media/Leather.tga    256x256  window frame (tiled)      <- art/leather.jpg
#   Media/Parchment.tga  512x256  page and card background   <- art/parchment.jpg
#   Media/Seal.tga       128x128  wax seal, white cut away    <- art/seal.jpg
#   Media/Ornament.tga   256x64   gold divider, black cut away <- art/frames.jpg (bottom right ornament)
# 32-bit TGA, top-left origin, as the game wants. Run from the repository root:
#   powershell -ExecutionPolicy Bypass -File tools/make_textures.ps1
Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = "Stop"
$root = Get-Location

function Load($rel) { [System.Drawing.Bitmap]::FromFile((Join-Path $root $rel)) }

# Crops (x, y, w, h) of src and scales it to w x h.
function Resize($src, $w, $h, $crop) {
    $dst = New-Object System.Drawing.Bitmap $w, $h, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($dst)
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.PixelOffsetMode = 'HighQuality'
    if (-not $crop) { $crop = @(0, 0, $src.Width, $src.Height) }
    $g.DrawImage($src, (New-Object System.Drawing.Rectangle 0, 0, $w, $h),
        (New-Object System.Drawing.Rectangle $crop[0], $crop[1], $crop[2], $crop[3]), 'Pixel')
    $g.Dispose()
    return $dst
}

# BGRA bytes of a bitmap, top row first.
function Bytes($bmp) {
    $rect = New-Object System.Drawing.Rectangle 0, 0, $bmp.Width, $bmp.Height
    $data = $bmp.LockBits($rect, 'ReadOnly', ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb))
    $n = $data.Stride * $bmp.Height
    $buf = New-Object byte[] $n
    [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $buf, 0, $n)
    $bmp.UnlockBits($data)
    return $buf
}

function WriteTga($buf, $w, $h, $rel) {
    $hdr = New-Object byte[] 18
    $hdr[2] = 2                                 # uncompressed true-colour
    $hdr[12] = $w -band 255; $hdr[13] = $w -shr 8
    $hdr[14] = $h -band 255; $hdr[15] = $h -shr 8
    $hdr[16] = 32
    $hdr[17] = 0x28                             # 8 alpha bits, top-left origin
    $path = Join-Path $root $rel
    $fs = [System.IO.File]::Create($path)
    $fs.Write($hdr, 0, 18); $fs.Write($buf, 0, $buf.Length); $fs.Close()
    Write-Output "wrote $rel ($w x $h)"
}

# Alpha from how far a pixel is from the background (white or black), with the
# colour un-blended from that background so edges keep no halo.
function Cut($buf, $bg, $lo, $hi) {
    for ($i = 0; $i -lt $buf.Length; $i += 4) {
        $b = $buf[$i]; $g = $buf[$i + 1]; $r = $buf[$i + 2]
        if ($bg -eq 'white') { $d = 255 - [Math]::Min($r, [Math]::Min($g, $b)) }
        else { $d = [Math]::Max($r, [Math]::Max($g, $b)) }
        $a = [Math]::Max(0.0, [Math]::Min(1.0, ($d - $lo) / ($hi - $lo)))
        if ($a -le 0) { $buf[$i] = 0; $buf[$i + 1] = 0; $buf[$i + 2] = 0; $buf[$i + 3] = 0; continue }
        foreach ($k in 0, 1, 2) {
            $c = [double]$buf[$i + $k]
            if ($bg -eq 'white') { $c = ($c - (1 - $a) * 255) / $a } else { $c = $c / $a }
            $buf[$i + $k] = [byte][Math]::Max(0, [Math]::Min(255, [Math]::Round($c)))
        }
        $buf[$i + 3] = [byte][Math]::Round($a * 255)
    }
}

$src = Load "art/leather.jpg"
$bmp = Resize $src 256 256 $null
WriteTga (Bytes $bmp) 256 256 "Media/Leather.tga"
$src.Dispose(); $bmp.Dispose()

$src = Load "art/parchment.jpg"
$bmp = Resize $src 512 256 $null
WriteTga (Bytes $bmp) 512 256 "Media/Parchment.tga"
$src.Dispose(); $bmp.Dispose()

$src = Load "art/seal.jpg"
$bmp = Resize $src 128 128 @(150, 85, 690, 735)
$buf = Bytes $bmp
Cut $buf 'white' 6 60
WriteTga $buf 128 128 "Media/Seal.tga"
$src.Dispose(); $bmp.Dispose()

$src = Load "art/frames.jpg"
$bmp = Resize $src 256 64 @(322, 375, 184, 44)
$buf = Bytes $bmp
Cut $buf 'black' 30 140
WriteTga $buf 256 64 "Media/Ornament.tga"
$src.Dispose(); $bmp.Dispose()
