# Generates 5 remaining flat geometric transparent 256x256 tool icons so 100% of Shops.luau has icons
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
$orange = [System.Drawing.Color]::FromArgb(255, 232, 114, 32)
$red    = [System.Drawing.Color]::FromArgb(255, 204, 58, 52)
$silver = [System.Drawing.Color]::FromArgb(255, 206, 214, 226)
$dark   = [System.Drawing.Color]::FromArgb(255, 34, 40, 52)
$tan    = [System.Drawing.Color]::FromArgb(255, 196, 158, 96)

# 1. DemolitionRig (heavy jackhammer/breaker)
$b, $g = New-Canvas
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $dark) 44 36 168 32 10
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $orange) 86 64 84 96 14
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $amber) 98 84 60 18 6
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $silver) 114 158 28 54 6
$tip = [System.Drawing.Point[]]@(
    (New-Object System.Drawing.Point 114, 206),
    (New-Object System.Drawing.Point 142, 206),
    (New-Object System.Drawing.Point 128, 236)
)
$g.FillPolygon((New-Object System.Drawing.SolidBrush $silver), $tip)
Save-Canvas $b $g "Icon_DemolitionRig.png"

# 2. IndustrialShredder (twin jagged gear rotors)
$b, $g = New-Canvas
$brS = New-Object System.Drawing.SolidBrush $silver
$brO = New-Object System.Drawing.SolidBrush $orange
foreach ($cx in @(86, 170)) {
    for ($i = 0; $i -lt 8; $i++) {
        $g.TranslateTransform($cx, 128)
        $g.RotateTransform($i * 45)
        Fill-RoundedRect $g $brS -12 -64 24 30 5
        $g.ResetTransform()
    }
    $g.FillEllipse($brO, $cx - 42, 86, 84, 84)
    $g.FillEllipse((New-Object System.Drawing.SolidBrush $dark), $cx - 18, 110, 36, 36)
}
Save-Canvas $b $g "Icon_IndustrialShredder.png"

# 3. WreckingCrane (boom arm + hanging wrecking ball)
$b, $g = New-Canvas
$penArm = New-Object System.Drawing.Pen $amber, 22
$penArm.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$penArm.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$g.DrawLine($penArm, 38, 210, 174, 52)
$penCable = New-Object System.Drawing.Pen $silver, 8
$g.DrawLine($penCable, 174, 52, 174, 152)
$g.FillEllipse((New-Object System.Drawing.SolidBrush $dark), 130, 146, 88, 88)
$g.DrawEllipse((New-Object System.Drawing.Pen $orange, 8), 130, 146, 88, 88)
Save-Canvas $b $g "Icon_WreckingCrane.png"

# 4. WinchRope (coiled tan tow rope + red hook)
$b, $g = New-Canvas
$penRope = New-Object System.Drawing.Pen $tan, 24
$g.DrawEllipse($penRope, 48, 48, 132, 132)
$penRope2 = New-Object System.Drawing.Pen $amber, 10
$g.DrawEllipse($penRope2, 66, 66, 96, 96)
$penHook = New-Object System.Drawing.Pen $red, 18
$penHook.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$penHook.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$g.DrawArc($penHook, 148, 150, 62, 66, 260, 240)
Save-Canvas $b $g "Icon_WinchRope.png"

# 5. SteelCable (coiled silver cable + amber clamp)
$b, $g = New-Canvas
$penCab = New-Object System.Drawing.Pen $silver, 22
$g.DrawEllipse($penCab, 48, 48, 136, 136)
$penCab2 = New-Object System.Drawing.Pen $dark, 10
$g.DrawEllipse($penCab2, 68, 68, 96, 96)
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $amber) 146 154 68 38 10
Fill-RoundedRect $g (New-Object System.Drawing.SolidBrush $red) 174 186 44 36 10
Save-Canvas $b $g "Icon_SteelCable.png"

Write-Output "DONE: Generated 5 remaining tool icons"
