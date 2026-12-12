param([Parameter(Mandatory)][string]$Pack)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead((Resolve-Path $Pack).Path)
$atlas = [Drawing.Bitmap]::new(1600, 512)
$g = [Drawing.Graphics]::FromImage($atlas)
$g.InterpolationMode = 'HighQualityBicubic'
$g.PixelOffsetMode = 'Half'
function Draw-Part($name, $x, $y, $w, $h) {
    $entry = $zip.Entries | Where-Object { [IO.Path]::GetFileName($_.FullName) -eq "$name.png" }
    $stream = $entry.Open()
    $image = [Drawing.Image]::FromStream($stream)
    try { $g.DrawImage($image, [Drawing.Rectangle]::new($x*2,$y*2,$w*2,$h*2)) }
    finally { $image.Dispose(); $stream.Dispose() }
}
try {
    # Five 160x200 cells at 2x. Keep the cost and action badges independent.
    for ($i=0; $i -lt 4; $i++) {
        $x = $i*160
        $base = @('common_wood','rare_steel','epic_slate_gold','legendary_gold')[$i]
        $frame = @('wood','arch_steel','ornate_gold','ornate_gold')[$i]
        $ribbon = @('red','blue','purple','yellow')[$i]
        $box = @('parchment','parchment','slate_gold','wood')[$i]
        $gem = @('common_slate','rare_blue','epic_purple','legendary_gold')[$i]
        $color = @('#395b68','#294956','#35273f','#593d30')[$i]
        Draw-Part "card_base_$base" ($x+11) 6 138 188
        $brush = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($color))
        $g.FillRectangle($brush,(($x+33)*2),54,188,134)
        $brush.Dispose()
        Draw-Part "portrait_frame_$frame" ($x+25) 18 110 83
        Draw-Part "textbox_$box" ($x+17) 105 126 72
        Draw-Part "ribbon_$ribbon" ($x+3) 88 154 33
        Draw-Part "gem_$gem" ($x+68) 173 24 25
    }
    Draw-Part card_back_royal 651 6 138 188
    $badges = 'badge_cost_mana','badge_cost_gold','icon_attack','icon_defense','icon_magic','icon_buff'
    for ($i=0; $i -lt $badges.Count; $i++) {
        Draw-Part $badges[$i] ($i*52+2) 204 48 48
    }
    $dir = New-Item -ItemType Directory -Force -Path "$PSScriptRoot/../assets/art/card_ui"
    $atlas.Save((Join-Path $dir.FullName 'atlas.png'), [Drawing.Imaging.ImageFormat]::Png)
} finally { $g.Dispose(); $atlas.Dispose(); $zip.Dispose() }
