# Membuat windows/runner/resources/app_icon.ico dan docs/logo.png.
# Jalankan dari akar proyek: powershell -ExecutionPolicy Bypass -File tool/make_icon.ps1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

function New-Color($hex, $alpha = 255) {
  $c = [Drawing.ColorTranslator]::FromHtml($hex)
  [Drawing.Color]::FromArgb($alpha, $c.R, $c.G, $c.B)
}

function New-RoundRect([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
  $path = New-Object Drawing.Drawing2D.GraphicsPath
  $d = 2 * $r
  $path.AddArc($x, $y, $d, $d, 180, 90)
  $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
  $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
  $path.CloseFigure()
  $path
}

# Digambar pada kanvas 256, lalu diskalakan ke ukuran tujuan.
function New-Icon([int]$size) {
  $bitmap = New-Object Drawing.Bitmap $size, $size
  $g = [Drawing.Graphics]::FromImage($bitmap)
  $g.SmoothingMode = 'AntiAlias'
  $g.ScaleTransform($size / 256, $size / 256)
  $small = $size -le 32

  $background = New-RoundRect 8 8 240 240 52
  $gradient = New-Object Drawing.Drawing2D.LinearGradientBrush(
    (New-Object Drawing.Point 0, 0), (New-Object Drawing.Point 256, 256),
    (New-Color '#1FB6D9'), (New-Color '#2B2F77'))
  $g.FillPath($gradient, $background)

  # Tombol putar
  $white = New-Object Drawing.SolidBrush (New-Color '#FFFFFF')
  $play = [Drawing.PointF[]]@(
    (New-Object Drawing.PointF 70, 92),
    (New-Object Drawing.PointF 70, 204),
    (New-Object Drawing.PointF 164, 148))
  $g.FillPolygon($white, $play)

  # Kotak seleksi watermark di kanan atas
  $amber = New-Color '#FFC940'
  $box = New-RoundRect 132 42 82 56 12
  $fill = New-Object Drawing.SolidBrush (New-Color '#FFC940' $(if ($small) { 255 } else { 70 }))
  $g.FillPath($fill, $box)
  if (-not $small) {
    $pen = New-Object Drawing.Pen $amber, 10
    $pen.DashPattern = [single[]]@(2.2, 1.2)
    $g.DrawPath($pen, $box)

    # Kilau: watermark hilang
    $spark = [Drawing.PointF[]]@(
      (New-Object Drawing.PointF 173, 50), (New-Object Drawing.PointF 179, 64),
      (New-Object Drawing.PointF 193, 70), (New-Object Drawing.PointF 179, 76),
      (New-Object Drawing.PointF 173, 90), (New-Object Drawing.PointF 167, 76),
      (New-Object Drawing.PointF 153, 70), (New-Object Drawing.PointF 167, 64))
    $g.FillPolygon($white, $spark)
  }
  $g.Dispose()
  $bitmap
}

$sizes = 16, 24, 32, 48, 64, 128, 256
$images = foreach ($size in $sizes) {
  $bitmap = New-Icon $size
  $stream = New-Object IO.MemoryStream
  $bitmap.Save($stream, [Drawing.Imaging.ImageFormat]::Png)
  if ($size -eq 256) { $bitmap.Save("$PWD\docs\logo.png") }
  $bitmap.Dispose()
  , $stream.ToArray()
}

# Format ICO: header, daftar entri, lalu data PNG.
$out = New-Object IO.MemoryStream
$writer = New-Object IO.BinaryWriter $out
$writer.Write([uint16]0); $writer.Write([uint16]1); $writer.Write([uint16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
  $dim = [byte]($sizes[$i] % 256)
  $writer.Write($dim); $writer.Write($dim); $writer.Write([byte]0); $writer.Write([byte]0)
  $writer.Write([uint16]1); $writer.Write([uint16]32)
  $writer.Write([uint32]$images[$i].Length); $writer.Write([uint32]$offset)
  $offset += $images[$i].Length
}
foreach ($image in $images) { $writer.Write($image) }
[IO.File]::WriteAllBytes("$PWD\windows\runner\resources\app_icon.ico", $out.ToArray())
