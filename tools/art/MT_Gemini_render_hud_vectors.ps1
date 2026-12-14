# Generates 8 crisp, flat geometric transparent 256x256 HUD & Nav icons (zero AI look)
Add-Type -AssemblyName System.Drawing

$outDir = "C:\Users\Parker\motor-tycoon\MT_Gemini_UI_Icons"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function New-Canvas {
    $bmp = New-Object System.Drawing.Bitmap 256, 256
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::Transparent)
    return @($bmp, $g)
}

function Save-Canvas($bmp, $g, $name) {
    $path = Join-Path $outDir $name
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Output "Saved $path"
}

function Fill-RoundedRect($g, $brush, [float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    $g.FillPath($brush, $path)
    $path.Dispose()
}

$amber  = [System.Drawing.Color]::FromArgb(255, 255, 196, 54)
$orange = [System.Drawing.Color]::FromArgb(255, 232, 132, 34)
$green  = [System.Drawing.Color]::FromArgb(255, 44, 178, 98)
$greenD = [System.Drawing.Color]::FromArgb(255, 30, 128, 70)
$silver = [System.Drawing.Color]::FromArgb(255, 214, 222, 234)
$slate  = [System.Drawing.Color]::FromArgb(255, 138, 150, 170)
$dark   = [System.Drawing.Color]::FromArgb(255, 24, 28, 36)

# 1. Coin
$b, $g = New-Canvas
$g.FillEllipse((New-Object System.Drawing.SolidBrush $orange), 24, 24, 208, 208)
$g.FillEllipse((New-Object System.Drawing.SolidBrush $amber), 36, 36, 184, 184)
$g.DrawEllipse((New-Object System.Drawing.Pen $orange, 10), 50, 50, 156, 156)
$sf = New-Object System.Drawing.StringFormat
$sf.Alignment = [System.Drawing.StringAlignment]::Center
$sf.LineAlignment = [System.Drawing.StringAlignment]::Center
$font = New-Object System.Drawing.Font("Segoe UI", 104, [System.Drawing.FontStyle]::Bold)
$g.DrawString("$", $font, (New-Object System.Drawing.SolidBrush $dark), (New-Object System.Drawing.RectangleF 0, 4, 256, 256), $sf)
Save-Canvas $b $g "Icon_Coin.png"

# 2. Backpack
$b, $g = New-Canvas
$penH = New-Object System.Drawing.Pen $greenD, 18
$g.DrawArc($penH, 92, 26, 72, 64, 180, 180)
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $green) 52 60 152 164 28
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $greenD) 68 82 120 48 14
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $greenD) 72 146 112 58 14
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $amber) 96 122 16 24 4
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $amber) 144 122 16 24 4
Save-Canvas $b $g "Icon_Backpack.png"

# 3. Truck
$b, $g = New-Canvas
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $silver) 22 114 134 62 10
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $silver) 138 78 72 98 14
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $silver) 196 116 38 60 10
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $dark) 152 92 44 34 6
$g.FillEllipse((New-Object System.Drawing.SolidBrush $dark), 46, 152, 54, 54)
$g.FillEllipse((New-Object System.Drawing.SolidBrush $silver), 60, 166, 26, 26)
$g.FillEllipse((New-Object System.Drawing.SolidBrush $dark), 162, 152, 54, 54)
$g.FillEllipse((New-Object System.Drawing.SolidBrush $silver), 176, 166, 26, 26)
Save-Canvas $b $g "Icon_Truck.png"

# 4. Menu (4-square grid)
$b, $g = New-Canvas
$brA = New-Object System.Drawing.SolidBrush $amber
Fill-RoundedRect $g $brA 36 36 82 82 16
Fill-RoundedRect $g $brA 138 36 82 82 16
Fill-RoundedRect $g $brA 36 138 82 82 16
Fill-RoundedRect $g $brA 138 138 82 82 16
Save-Canvas $b $g "Icon_Menu.png"

# 5. Garage (house/bay roof + open bay)
$b, $g = New-Canvas
$pts = [System.Drawing.Point[]]@(
    (New-Object System.Drawing.Point 128, 34),
    (New-Object System.Drawing.Point 228, 104),
    (New-Object System.Drawing.Point 208, 104),
    (New-Object System.Drawing.Point 208, 214),
    (New-Object System.Drawing.Point 48, 214),
    (New-Object System.Drawing.Point 48, 104),
    (New-Object System.Drawing.Point 28, 104)
)
$g.FillPolygon((New-Object System.Drawing.SolidBrush $silver), $pts)
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $dark) 78 124 100 90 8
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $amber) 88 138 80 14 4
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $amber) 88 162 80 14 4
Save-Canvas $b $g "Icon_Garage.png"

# 6. Quests (clipboard + green check)
$b, $g = New-Canvas
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $silver) 46 46 164 184 18
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $amber) 90 26 76 34 10
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $dark) 66 74 124 136 10
$penChk = New-Object System.Drawing.Pen $green, 20
$penChk.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$penChk.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$penChk.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
$g.DrawLines($penChk, [System.Drawing.Point[]]@(
    (New-Object System.Drawing.Point 90, 140),
    (New-Object System.Drawing.Point 118, 168),
    (New-Object System.Drawing.Point 168, 110)
))
Save-Canvas $b $g "Icon_Quests.png"

# 7. Settings (8-tooth gear)
$b, $g = New-Canvas
$brS = New-Object System.Drawing.SolidBrush $silver
for ($i = 0; $i -lt 8; $i++) {
    $g.TranslateTransform(128, 128)
    $g.RotateTransform($i * 45)
    Fill-RoundedRect $g $brS -18 -104 36 42 8
    $g.ResetTransform()
}
$g.FillEllipse($brS, 54, 54, 148, 148)
$g.FillEllipse((New-Object System.Drawing.SolidBrush $dark), 88, 88, 80, 80)
$g.DrawEllipse((New-Object System.Drawing.Pen $amber, 10), 82, 82, 92, 92)
Save-Canvas $b $g "Icon_Settings.png"

# 8. Pin (diagonal pushpin)
$b, $g = New-Canvas
$g.TranslateTransform(128, 128)
$g.RotateTransform(45)
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $amber) -36 -86 72 26 10
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $orange) -22 -64 44 58 6
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $amber) -48 -14 96 28 12
$needle = [System.Drawing.Point[]]@(
    (New-Object System.Drawing.Point -10, 14),
    (New-Object System.Drawing.Point 10, 14),
    (New-Object System.Drawing.Point 0, 92)
)
$g.FillPolygon((New-Object System.Drawing.SolidBrush $silver), $needle)
$g.ResetTransform()
Save-Canvas $b $g "Icon_Pin.png"

Write-Output "DONE: Generated 8 flat vector HUD icons"
