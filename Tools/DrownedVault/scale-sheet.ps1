$ErrorActionPreference='Stop'
$docs=Resolve-Path (Join-Path $PSScriptRoot '../../Documentation/DrownedVault')
$env:VAULT_CATALOG=Join-Path $docs 'Catalog.html'
$env:VAULT_RAW = Join-Path ([IO.Path]::GetTempPath()) ('vault-view-'+[guid]::NewGuid().ToString('N'))
@'
const fs=require('fs'),vm=require('vm'),z=require("zlib");
const page=fs.readFileSync(process.env.VAULT_CATALOG,"utf8").split("<script>")[1].split("</script>")[0];
new vm.Script(page);
const scene=page.substring(0,page.indexOf("const labels="));
const unpack=page.slice(page.indexOf("function unpack("),page.indexOf("function paint("));
const env={require,atob,Blob,Response,DecompressionStream,console,process,Uint8Array};
vm.runInNewContext(scene+"\n"+unpack+`
(async()=>{
 const fd=require('fs').openSync(process.env.VAULT_RAW,'w');
 for(const cm of [1,4,32,128]){
 const sample=await sewerScene(cm/100,records,geometry,hero);
 console.log(cm,sample.trace,sample.positions.length/9);
 const pixels=drawModel(sample,716,.31,.7);
 for(let j=0;j<pixels.length;j+=4){let tmp=pixels[j];pixels[j]=pixels[j+2];pixels[j+2]=tmp;}
 require('fs').writeSync(fd,pixels);
 }
 require('fs').closeSync(fd);
})();
`,env);
'@ | node
if($LASTEXITCODE -ne 0){throw 'Preview data error'}
Add-Type -AssemblyName System.Drawing
$stream=[IO.File]::OpenRead($env:VAULT_RAW)
$img=[Drawing.Bitmap]::new(1512,890)
$ctx=[Drawing.Graphics]::FromImage($img)
$ctx.TextRenderingHint=[Drawing.Text.TextRenderingHint]::AntiAliasGridFit
$ctx.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$ctx.Clear([Drawing.ColorTranslator]::FromHtml('#102025'))
$font=[Drawing.Font]::new('Georgia',40,[Drawing.GraphicsUnit]::Pixel)
$small=[Drawing.Font]::new('Segoe UI Semibold',20,[Drawing.GraphicsUnit]::Pixel)
$jade=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#8fe8c3'))
$ctx.DrawString('Blackwater   /   A growing appetite',$font,[Drawing.Brushes]::Cornsilk,26,12)
$ctx.DrawString('M O T E     /     S C A L E   S T U D Y',$small,$jade,1132,27)
$bytes=[byte[]]::new(716*716*4)
$tile=[Drawing.Bitmap]::new(716,716)
for($i=0;$i -lt 4;$i++) {
 $stream.ReadExactly($bytes,0,$bytes.Length)
 $bits=$tile.LockBits([Drawing.Rectangle]::new(0,0,716,716),[Drawing.Imaging.ImageLockMode]::WriteOnly,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
 [Runtime.InteropServices.Marshal]::Copy($bytes,0,$bits.Scan0,$bytes.Length)
 $tile.UnlockBits($bits)
 $x=[int](30+737*($i%2))
 $y=[int](81+401*[math]::Floor($i/2))
 $ctx.DrawImage($tile,[Drawing.Rectangle]::new($x,$y,718,359),[Drawing.Rectangle]::new(0,180,716,358),[Drawing.GraphicsUnit]::Pixel)
 $ctx.DrawString(@('01    /    1 cm    ·    Mortar seam','02    /    4 cm    ·    First forage','03    /    32 cm    ·    Silted towpath','04    /    1.28 m    ·    Drainage chamber')[$i],$small,$jade,$x,$y+361)
}
$img.Save((Join-Path $docs 'Sewer-Scale.png'),[Drawing.Imaging.ImageFormat]::Png)
$ctx.Dispose();$tile.Dispose();$img.Dispose();$stream.Dispose();Remove-Item -LiteralPath $env:VAULT_RAW
