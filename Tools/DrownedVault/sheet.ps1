# Print the offline catalog as a numbered contact sheet. Windows, Node 20+.
param([switch]$Highlights,[switch]$Sewer)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$docs = Join-Path $PSScriptRoot '../../Documentation/DrownedVault'
$rows = Import-Csv -LiteralPath (Join-Path $docs 'Inventory.csv')
$buffer = [IO.Path]::GetTempFileName()
try {
    $draw = @'
const fs = require("fs"), zlib = require("zlib");
const catalog = fs.readFileSync(process.argv[1], "utf8");
const models = JSON.parse(catalog.match(/const models=(\[.*\]);/)[1]);
const atlasPixels = zlib.inflateSync(Buffer.from(catalog.match(/const texture="(.*)";/)[1],"base64"));
const grimePixels = zlib.inflateSync(Buffer.from(catalog.match(/const grime="(.*)";/)[1],"base64"));
const out = fs.openSync(process.argv[2],"w");
for (let i=0; i<models.length; i++) {
  const sewer=process.argv[4]==="True";
  if(sewer!==(i>=100)) continue;
  if(process.argv[3]==="True"&&!(sewer?[112,113,115,119,127,128]:[5,22,37,53,90,100]).includes(i+1)) continue;
  const raw = zlib.inflateSync(Buffer.from(models[i],"base64"));
  const buffer=Uint8Array.from(raw).buffer;
  buffer.grime=sewer;
  const pixels = drawModel(buffer, process.argv[3]==="True"?840:320, ...defaultView(i));
  for(let j=0; j<pixels.length; j+=4) {
    const red = pixels[j]; pixels[j] = pixels[j+2]; pixels[j+2] = red;
  }
  fs.writeSync(out,pixels);
}
fs.closeSync(out);
'@
    $js = (Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'viewer.js')) + $draw
    node -e $js (Join-Path $docs 'Catalog.html') $buffer $Highlights.ToString() $Sewer.ToString()
    if ($LASTEXITCODE) { throw 'Catalog could not be projected.' }
    $stream = [IO.File]::OpenRead($buffer)
    if ($Highlights) {
        $image = [Drawing.Bitmap]::new(1440,1056)
        if ($Sewer) { $rows=$rows[111,112,114,118,126,127] }
        else { $rows = $rows[4,21,36,52,89,99] }
        $res = 840
    } else {
        if ($Sewer) { $rows=$rows[100..149] } else { $rows=$rows[0..99] }
        $image = [Drawing.Bitmap]::new(2240,(186+231*$rows.Count/10))
        $res = 320
    }
    $ctx = [Drawing.Graphics]::FromImage($image)
    $ctx.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $ctx.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $ctx.Clear([Drawing.ColorTranslator]::FromHtml('#0d1b20'))
    function New-VaultBrush($hex) { [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($hex)) }
    function New-VaultFont($family,$pixels) { [Drawing.Font]::new($family,[float]$pixels,[Drawing.GraphicsUnit]::Pixel) }
    $gold=New-VaultBrush '#edbf80'
    $jade=New-VaultBrush '#86e2c0'
    $ivory=New-VaultBrush '#fff5df'
    $panel=New-VaultBrush '#192e33'
    $title=New-VaultFont 'Georgia' 65
    $subtitle=New-VaultFont 'Segoe UI Semibold' 21
    $label=New-VaultFont 'Segoe UI Semibold' 16
    $small=New-VaultFont 'Consolas' 15
    $format=[Drawing.StringFormat]::new()
    $format.Alignment=[Drawing.StringAlignment]::Center
    $ctx.DrawString('M O T E     /     D U N G E O N    C O L L E C T I O N',$subtitle,$jade,44,25)
    $heading=if ($Sewer) { 'Blackwater Sewers' } else { 'The Drowned Vault' }
    $number=if ($Sewer) { '50' } else { '100' }
    $ctx.DrawString($heading,$title,$ivory,38,54)
    $ctx.DrawString("$number   /   ORIGINAL 3D PREFABS",$subtitle,$gold,$image.Width-410,68)
    $ctx.DrawString('UNITY     +     GODOT',$subtitle,$ivory,$image.Width-284,98)
    $bytes=[byte[]]::new($res*$res*4)
    $tile=[Drawing.Bitmap]::new($res,$res)
    for ($i=0;$i -lt $rows.Count;$i++) {
        $row=$rows[$i]
        $x=[int](44+216*($i%10))
        $y=[int](153+231*[Math]::Floor($i/10))
        if (!$Highlights -and $i%10 -eq 0) {
            $ctx.DrawString($row.collection.ToUpperInvariant(),$subtitle,$gold,$x,$y)
        }
        $y+=35
        $stream.ReadExactly($bytes,0,$bytes.Length)
        $bits=$tile.LockBits([Drawing.Rectangle]::new(0,0,$res,$res),[Drawing.Imaging.ImageLockMode]::WriteOnly,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
        [Runtime.InteropServices.Marshal]::Copy($bytes,0,$bits.Scan0,$bytes.Length)
        $tile.UnlockBits($bits)
        if ($Highlights) {
            $x=[int](42+456*($i%3))
            $y=[int](157+435*[Math]::Floor($i/3))
            $ctx.FillRectangle($panel,$x,$y,442,421)
            $ctx.DrawImage($tile,$x+30,$y,382,382)
            $ctx.DrawString($row.id,$subtitle,$jade,$x+12,$y+9)
            $ctx.DrawString($row.name,$subtitle,$ivory,[Drawing.RectangleF]::new($x,$y+372,442,38),$format)
            continue
        }
        $ctx.FillRectangle($panel,$x,$y,207,186)
        $ctx.DrawImage($tile,$x+23,$y,160,160)
        $ctx.DrawString($row.id,$small,$jade,$x+6,$y+5)
        $ctx.DrawString($row.name,$label,$ivory,[Drawing.RectangleF]::new($x,$y+156,207,27),$format)
    }
    $file = if ($Highlights) { 'Highlights.png' } else { 'Contact-Sheet.png' }
    if ($Sewer) { $file = 'Sewer-' + $file }
    $image.Save((Join-Path $docs $file),[Drawing.Imaging.ImageFormat]::Png)
} finally {
    if ($stream) { $stream.Dispose() }
    if ($ctx) { $ctx.Dispose() }
    if ($tile) { $tile.Dispose() }
    if ($image) { $image.Dispose() }
    Remove-Item -LiteralPath $buffer
}
