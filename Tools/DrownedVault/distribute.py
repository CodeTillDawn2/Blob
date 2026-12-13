"""Archive just this pack, or embed the shared atlas for independent GLB distribution."""
import argparse
import json
from pathlib import Path
import struct
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[2]
MODELS = ROOT/'godot/drowned_vault/models'


def embedded(model, image):
    glb = model.read_bytes()
    json_size, = struct.unpack_from('<I',glb,12)
    j = json.loads(glb[20:20+json_size])
    payload = bytearray(glb[28+json_size:])
    payload.extend(b'\0'*(-len(payload)%4))
    j['images'] = [dict(bufferView=len(j['bufferViews']),mimeType='image/png')]
    j['bufferViews'].append(dict(buffer=0,byteOffset=len(payload),byteLength=len(image)))
    payload.extend(image)
    j['buffers'][0]['byteLength'] = len(payload)
    payload.extend(b'\0'*(-len(payload)%4))
    text = json.dumps(j,separators=(',',':')).encode()
    text += b' '*(-len(text)%4)
    return (struct.pack('<4sIII4s',b'glTF',2,28+len(text)+len(payload),len(text),b'JSON')+text+
            struct.pack('<I4s',len(payload),b'BIN\0')+payload)


def package(out):
    out.mkdir(parents=True,exist_ok=True)
    with ZipFile(out/'Blackwater-and-Vault-LOD.zip','w',ZIP_DEFLATED,compresslevel=1) as z:
        z.write(ROOT/'Assets/DrownedVault.meta','Assets/DrownedVault.meta')
        for directory in ['Assets/DrownedVault','godot/drowned_vault','Documentation/DrownedVault','Tools/DrownedVault']:
            for f in sorted((ROOT/directory).rglob('*')):
                if f.is_file() and f.suffix not in ['.pyc','.import','.uid'] and '__pycache__' not in f.parts:
                    z.write(f,f.relative_to(ROOT).as_posix())
    from surfaces import make_atlas,png
    textures={}
    for dark in [False,True]:
        img = make_atlas(dark)
        for tier in range(3):
            textures[dark,tier] = png(img)
            img = img.reshape(img.shape[0]//2,2,img.shape[1]//2,2).mean(axis=(1,3)).astype('u1')
    with ZipFile(out/'Blackwater-and-Vault-GLB.zip','w',ZIP_DEFLATED,compresslevel=1) as z:
        for f in sorted(MODELS.glob('*.glb')):
            dark = int(f.name[:3])>100
            tier = 2 if f.stem.endswith('_lod2') else 1 if f.stem.endswith('_lod1') else 0
            group='Blackwater' if dark else 'Vault'
            z.writestr(f'{group}/LOD{tier}/'+f.name,embedded(f,textures[dark,tier]))
        for name in ['Highlights.png','Catalog.html','Contact-Sheet.png','Inventory.csv','README.md',
                     'Sewer-Contact-Sheet.png','Sewer-Highlights.png','Sewer-Scale.png']:
            z.write(ROOT/'Documentation/DrownedVault'/name,name)


if __name__=='__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('out',type=Path)
    package(parser.parse_args().out)
