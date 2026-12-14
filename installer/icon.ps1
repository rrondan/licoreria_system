# Draws the app's icon, windows/runner/resources/app_icon.ico, with the colors of
# the visual identity (ADR-0037). Run it only to change the icon: the result is
# versioned.
#
#   powershell -ExecutionPolicy Bypass -File installer/icon.ps1

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

# AppColors.primary, n50 and corn.
$background = '#A8471F'
$glass = '#F6F2EA'
$accent = '#F6C453'

function New-Brush([string] $color) {
    New-Object Drawing.SolidBrush ([Drawing.ColorTranslator]::FromHtml($color))
}

function New-RoundedSquare([single] $x, [single] $y, [single] $w, [single] $h, [single] $radius) {
    $path = New-Object Drawing.Drawing2D.GraphicsPath
    $d = 2 * $radius
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return , $path
}

function New-Bottle([single] $half, [single] $neck) {
    $path = New-Object Drawing.Drawing2D.GraphicsPath
    $left = 128 - $half; $right = 128 + $half
    $neckLeft = 128 - $neck; $neckRight = 128 + $neck
    $path.AddLine($neckLeft, 62, $neckLeft, 92)
    $path.AddBezier($neckLeft, 92, $neckLeft, 112, $left, 112, $left, 140)
    $path.AddLine($left, 140, $left, 208)
    $path.AddArc($left, 200, 20, 20, 180, -90)
    $path.AddLine($left + 10, 220, $right - 10, 220)
    $path.AddArc($right - 20, 200, 20, 20, 90, -90)
    $path.AddLine($right, 208, $right, 140)
    $path.AddBezier($right, 140, $right, 112, $neckRight, 112, $neckRight, 92)
    $path.AddLine($neckRight, 92, $neckRight, 62)
    $path.CloseFigure()
    return , $path
}

# Drawn four times larger on a 256 grid and reduced, so that the edges are smooth.
function New-Image([int] $size) {
    $argb = [Drawing.Imaging.PixelFormat]::Format32bppArgb
    $large = New-Object Drawing.Bitmap ($size * 4), ($size * 4), $argb
    $canvas = [Drawing.Graphics]::FromImage($large)
    $canvas.SmoothingMode = 'AntiAlias'
    $canvas.ScaleTransform($size / 64, $size / 64)
    # Wider when small, or the neck disappears.
    $half = 46; $neck = 18
    if ($size -le 24) { $half = 52; $neck = 22 }
    $canvas.FillPath((New-Brush $background), (New-RoundedSquare 8 8 240 240 52))
    $canvas.FillPath((New-Brush $glass), (New-Bottle $half $neck))
    $canvas.FillPath((New-Brush $accent), (New-RoundedSquare (124 - $neck) 34 (2 * $neck + 8) 24 5))
    $canvas.FillRectangle((New-Brush $accent), (128 - $half), 150, (2 * $half), 40)
    $canvas.Dispose()

    $image = New-Object Drawing.Bitmap $size, $size, $argb
    $canvas = [Drawing.Graphics]::FromImage($image)
    $canvas.InterpolationMode = 'HighQualityBicubic'
    $canvas.PixelOffsetMode = 'HighQuality'
    $canvas.CompositingMode = 'SourceCopy'
    $edges = New-Object Drawing.Imaging.ImageAttributes
    $edges.SetWrapMode('TileFlipXY')
    $canvas.DrawImage($large, (New-Object Drawing.Rectangle 0, 0, $size, $size), 0, 0, $large.Width, $large.Height, 'Pixel', $edges)
    $canvas.Dispose(); $large.Dispose()
    return $image
}

# 256 goes as PNG and the others as bitmaps, which every part of Windows reads.
function ConvertTo-Entry([Drawing.Bitmap] $image) {
    $stream = New-Object IO.MemoryStream
    if ($image.Width -eq 256) {
        $image.Save($stream, [Drawing.Imaging.ImageFormat]::Png)
        return , $stream.ToArray()
    }
    $size = $image.Width
    $writer = New-Object IO.BinaryWriter $stream
    $writer.Write([int] 40); $writer.Write([int] $size); $writer.Write([int] ($size * 2))
    $writer.Write([int16] 1); $writer.Write([int16] 32)
    foreach ($zero in 1..6) { $writer.Write([int] 0) }
    for ($y = $size - 1; $y -ge 0; $y--) {
        for ($x = 0; $x -lt $size; $x++) { $writer.Write($image.GetPixel($x, $y).ToArgb()) }
    }
    # The old one-bit mask, empty: the transparency is in the colors.
    $writer.Write((New-Object byte[] ([int][Math]::Ceiling($size / 32) * 4 * $size)))
    $writer.Flush()
    return , $stream.ToArray()
}

$sizes = 16, 20, 24, 32, 40, 48, 64, 256
$file = New-Object IO.MemoryStream
$writer = New-Object IO.BinaryWriter $file
$writer.Write([int16] 0); $writer.Write([int16] 1); $writer.Write([int16] $sizes.Count)
$entries = @{}
$offset = 6 + 16 * $sizes.Count
foreach ($size in $sizes) {
    $entries[$size] = ConvertTo-Entry (New-Image $size)
    $side = [byte] ($size % 256)
    $writer.Write($side); $writer.Write($side); $writer.Write([int16] 0)
    $writer.Write([int16] 1); $writer.Write([int16] 32)
    $writer.Write([int] $entries[$size].Length); $writer.Write([int] $offset)
    $offset += $entries[$size].Length
}
foreach ($size in $sizes) { $writer.Write([byte[]] $entries[$size]) }
$writer.Flush()
$target = Join-Path $PSScriptRoot '..\windows\runner\resources\app_icon.ico'
[IO.File]::WriteAllBytes([IO.Path]::GetFullPath($target), $file.ToArray())
