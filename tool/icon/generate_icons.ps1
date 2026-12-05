# يولّد أيقونات التطبيق كلها من أيقونة Material واحدة.
# القاعدة: الكانفس 108dp والرسم 72dp (GENERAL_PROJECT_RULES §15).
param(
    [string]$FlutterSdk = 'C:\src\flutter'
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$res = Join-Path $root 'android\app\src\main\res'
$storeDir = Join-Path $root 'store'

$bgColor = [System.Drawing.Color]::FromArgb(255, 255, 102, 51)
$fgColor = [System.Drawing.Color]::FromArgb(255, 8, 13, 18)
$canvasDp = 108
$artDp = 72

# أيقونة المفتاح من خط Material الموجود مع Flutter.
$pfc = New-Object System.Drawing.Text.PrivateFontCollection
$pfc.AddFontFile((Join-Path $FlutterSdk 'bin\cache\artifacts\material_fonts\materialicons-regular.otf'))
$font = New-Object System.Drawing.Font -ArgumentList $pfc.Families[0], 800, ([System.Drawing.FontStyle]::Regular), ([System.Drawing.GraphicsUnit]::Pixel)

$source = New-Object System.Drawing.Bitmap -ArgumentList 1024, 1024
$graphics = [System.Drawing.Graphics]::FromImage($source)
$graphics.Clear([System.Drawing.Color]::Transparent)
$graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAlias
$format = New-Object System.Drawing.StringFormat
$format.Alignment = [System.Drawing.StringAlignment]::Center
$format.LineAlignment = [System.Drawing.StringAlignment]::Center
$brush = New-Object System.Drawing.SolidBrush -ArgumentList $fgColor
$graphics.DrawString(
    [string][char]0xe116,
    $font,
    $brush,
    [System.Drawing.RectangleF]::new(0, 0, 1024, 1024),
    $format
)
$graphics.Dispose()
$brush.Dispose()

# قصّ الهوامش الشفافة قبل التصغير عشان الرسم يملا مكانه بالظبط.
$rect = [System.Drawing.Rectangle]::new(0, 0, $source.Width, $source.Height)
$data = $source.LockBits(
    $rect,
    [System.Drawing.Imaging.ImageLockMode]::ReadOnly,
    [System.Drawing.Imaging.PixelFormat]::Format32bppArgb
)
$stride = [Math]::Abs($data.Stride)
$bytes = New-Object byte[] ($stride * $source.Height)
[System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $bytes, 0, $bytes.Length)
$source.UnlockBits($data)

$minX = $source.Width
$minY = $source.Height
$maxX = -1
$maxY = -1
for ($y = 0; $y -lt $source.Height; $y++) {
    $row = $y * $stride
    for ($x = 0; $x -lt $source.Width; $x++) {
        if ($bytes[$row + ($x * 4) + 3] -gt 8) {
            if ($x -lt $minX) { $minX = $x }
            if ($x -gt $maxX) { $maxX = $x }
            if ($y -lt $minY) { $minY = $y }
            if ($y -gt $maxY) { $maxY = $y }
        }
    }
}
if ($maxX -lt 0) { throw 'أيقونة المفتاح طلعت فاضية' }

$cropRect = [System.Drawing.Rectangle]::new($minX, $minY, ($maxX - $minX + 1), ($maxY - $minY + 1))
$art = $source.Clone($cropRect, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)

function Set-HighQuality([System.Drawing.Graphics]$graphics) {
    $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $graphics.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
}

function New-RoundedPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$radius) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $radius * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc(($x + $w - $d), $y, $d, $d, 270, 90)
    $path.AddArc(($x + $w - $d), ($y + $h - $d), $d, $d, 0, 90)
    $path.AddArc($x, ($y + $h - $d), $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

function Draw-Art([System.Drawing.Graphics]$graphics, [System.Drawing.Image]$image, [float]$box, [float]$canvas) {
    $scale = [Math]::Min($box / $image.Width, $box / $image.Height)
    $w = [Math]::Round($image.Width * $scale)
    $h = [Math]::Round($image.Height * $scale)
    $x = [Math]::Round(($canvas - $w) / 2)
    $y = [Math]::Round(($canvas - $h) / 2)
    $graphics.DrawImage($image, [float]$x, [float]$y, [float]$w, [float]$h)
}

# النسخة القديمة (أندرويد 7 وأقدم): مربع مدوّر بلون البراند.
$legacy = [ordered]@{ 'mdpi' = 48; 'hdpi' = 72; 'xhdpi' = 96; 'xxhdpi' = 144; 'xxxhdpi' = 192 }
foreach ($density in $legacy.Keys) {
    $size = [float]$legacy[$density]
    $bitmap = New-Object System.Drawing.Bitmap -ArgumentList ([int]$size), ([int]$size)
    $g = [System.Drawing.Graphics]::FromImage($bitmap)
    $g.Clear([System.Drawing.Color]::Transparent)
    Set-HighQuality $g
    $path = New-RoundedPath 0 0 $size $size ($size * 0.22)
    $fill = New-Object System.Drawing.SolidBrush -ArgumentList $bgColor
    $g.FillPath($fill, $path)
    Draw-Art $g $art ($size * 0.62) $size
    $bitmap.Save(
        (Join-Path $res "mipmap-$density\ic_launcher.png"),
        [System.Drawing.Imaging.ImageFormat]::Png
    )
    $fill.Dispose()
    $path.Dispose()
    $g.Dispose()
    $bitmap.Dispose()
}

# الطبقة الأمامية للأيقونة التكيّفية: رسم 72dp على كانفس 108dp.
$densities = [ordered]@{ 'mdpi' = 1; 'hdpi' = 1.5; 'xhdpi' = 2; 'xxhdpi' = 3; 'xxxhdpi' = 4 }
foreach ($density in $densities.Keys) {
    $factor = [float]$densities[$density]
    $canvas = [int]($canvasDp * $factor)
    $bitmap = New-Object System.Drawing.Bitmap -ArgumentList $canvas, $canvas
    $g = [System.Drawing.Graphics]::FromImage($bitmap)
    $g.Clear([System.Drawing.Color]::Transparent)
    Set-HighQuality $g
    Draw-Art $g $art ($artDp * $factor) $canvas
    $bitmap.Save(
        (Join-Path $res "mipmap-$density\ic_launcher_foreground.png"),
        [System.Drawing.Imaging.ImageFormat]::Png
    )
    $g.Dispose()
    $bitmap.Dispose()
}

# ملفات الأيقونة التكيّفية ولون الخلفية.
$utf8 = New-Object System.Text.UTF8Encoding($false)
$anydpi = Join-Path $res 'mipmap-anydpi-v26'
New-Item -ItemType Directory -Force -Path $anydpi | Out-Null

$adaptiveXml = @'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
'@ -replace "`r`n", "`n"
[System.IO.File]::WriteAllText((Join-Path $anydpi 'ic_launcher.xml'), $adaptiveXml, $utf8)

$colorXml = @'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#FF6633</color>
</resources>
'@ -replace "`r`n", "`n"
[System.IO.File]::WriteAllText((Join-Path $res 'values\ic_launcher_background.xml'), $colorXml, $utf8)

# أيقونة متجر جوجل بلاي 512 بدون شفافية.
New-Item -ItemType Directory -Force -Path $storeDir | Out-Null
$play = New-Object System.Drawing.Bitmap -ArgumentList 512, 512
$g = [System.Drawing.Graphics]::FromImage($play)
$g.Clear($bgColor)
Set-HighQuality $g
Draw-Art $g $art (512 * 0.62) 512
$play.Save((Join-Path $storeDir 'icon-512.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$play.Dispose()

# معاينة بالقناع الدائري (فحص بصري إجباري قبل التسليم).
foreach ($previewDp in @(72, 66)) {
    $canvas = 432
    $icon = New-Object System.Drawing.Bitmap -ArgumentList $canvas, $canvas
    $g = [System.Drawing.Graphics]::FromImage($icon)
    $g.Clear($bgColor)
    Set-HighQuality $g
    Draw-Art $g $art ($previewDp * 4) $canvas
    $g.Dispose()

    $preview = New-Object System.Drawing.Bitmap -ArgumentList $canvas, $canvas
    $pg = [System.Drawing.Graphics]::FromImage($preview)
    $pg.Clear([System.Drawing.Color]::White)
    $clip = New-Object System.Drawing.Drawing2D.GraphicsPath
    $clip.AddEllipse(0, 0, $canvas, $canvas)
    $pg.SetClip($clip)
    $pg.DrawImage($icon, 0, 0, $canvas, $canvas)
    $preview.Save(
        (Join-Path $PSScriptRoot "preview-$previewDp.png"),
        [System.Drawing.Imaging.ImageFormat]::Png
    )
    $clip.Dispose()
    $pg.Dispose()
    $preview.Dispose()
    $icon.Dispose()
}

$art.Dispose()
$source.Dispose()
$font.Dispose()
$pfc.Dispose()
"تم توليد الأيقونات: canvas=$canvasDp art=$artDp"
