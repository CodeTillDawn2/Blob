"""Write the two game-native libraries and the offline model index."""
import base64
import csv
import hashlib
import json
from pathlib import Path
import struct
import zlib

from vault import items, data, collections, np
from forms import palette
from surfaces import make_atlas, png
from inlays import enrich
from levels import lower_levels, prune, zone

_AETHER = [(k, np.array(v[:3], dtype='f4') / 255.0) for k, v in palette.items() if v[3] == 255]
_AETHER_NAMES = [k for k, _ in _AETHER]
_AETHER_DIR = np.array([c / max(1e-6, float(np.linalg.norm(c))) for _, c in _AETHER], dtype='f4')

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
UNITY = ROOT/'Assets/DrownedVault'
GODOT = ROOT/'godot/drowned_vault'
DOCS = ROOT/'Documentation/DrownedVault'
HEADER = '%YAML 1.1\n%TAG !u! tag:unity3d.com,2011:\n'
COMMON = """  m_ObjectHideFlags: 0
  m_CorrespondingSourceObject: {fileID: 0}
  m_PrefabInstance: {fileID: 0}
  m_PrefabAsset: {fileID: 0}
"""
COMPONENT = COMMON + '  m_GameObject: {fileID: 100000}\n'
LAYERS = """  m_IncludeLayers:
    serializedVersion: 2
    m_Bits: 0
  m_ExcludeLayers:
    serializedVersion: 2
    m_Bits: 0
"""


def write(path, content):
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(content,encoding='utf8',newline='\n')


def guid(path):
    return hashlib.sha256(('DrownedVault/'+path.relative_to(ROOT).as_posix()).encode()).hexdigest()[:32]


def meta(path):
    kind = {'':'Default','.mat':'NativeFormat','.asset':'NativeFormat',
            '.prefab':'Prefab','.shader':'Shader','.cs':'Mono','.png':'Texture'}[path.suffix]
    header = f'fileFormatVersion: 2\nguid: {guid(path)}\n'
    if path.is_dir():
        header += 'folderAsset: yes\n'
    extra = {'.asset':'  mainObjectFileID: 4300000\n','.mat':'  mainObjectFileID: 2100000\n',
             '.cs':'  serializedVersion: 2\n  defaultReferences: []\n  executionOrder: 0\n  icon: {instanceID: 0}\n',
             '.shader':'  defaultTextures: []\n  nonModifiableTextures: []\n'}.get(path.suffix,'')
    if kind=='Texture':
        extra = """  serializedVersion: 12
  mipmaps:
    mipMapMode: 0
    enableMipMap: 1
    sRGBTexture: 1
  maxTextureSize: 1024
  textureSettings:
    serializedVersion: 2
    filterMode: 2
    aniso: 4
    mipBias: 0
    wrapU: 1
    wrapV: 1
    wrapW: 1
  nPOTScale: 0
  textureType: 0
  textureShape: 1
  alphaUsage: 0
"""
    write(Path(str(path)+'.meta'),header+kind+'Importer:\n  externalObjects: {}\n'+extra+
          '  userData:\n  assetBundleName:\n  assetBundleVariant:\n')


def vector(v):
    return '{x: %.7g, y: %.7g, z: %.7g}' % tuple(v)


def gdvec(v):
    return 'Vector3(%.7g, %.7g, %.7g)' % tuple(v)


def indexed(p,n,c,uv):
    verts = np.empty(p.size//3,dtype=[('p','<3f'),('n','<3f'),('c','4u1'),('uv','<2f')])
    verts['p'] = p.reshape(-1,3)
    verts['n'] = n.repeat(3,axis=0)
    verts['c'] = c.reshape(-1,4)
    verts['uv'] = uv.reshape(-1,2)
    packed = np.frombuffer(verts.tobytes(),dtype='V36')
    unique,indices = np.unique(packed,return_inverse=True)
    assert len(unique)<65536
    return unique.view(verts.dtype),indices.astype('<u2').reshape(-1)


def mesh_asset(path,p,n,c,uv):
    # Unity native V10 mesh. Position and normal float3, color UNorm8, UV0 float2.
    uv = uv.copy()
    uv[:,:,1] = 1-uv[:,:,1]
    unique,indices = indexed(p,n,c,uv)
    hi,lo = p.max((0,1)),p.min((0,1))
    bounds = f'm_Center: {vector((hi+lo)/2)}\n    m_Extent: {vector((hi-lo)/2)}'
    channels = ''.join(f'    - stream: 0\n      offset: {o}\n      format: {f}\n      dimension: {d}\n'
                       for o,f,d in [(0,0,3),(12,0,3),(0,0,0),(24,2,4),(28,0,2)]+[(0,0,0)]*9)
    write(path,HEADER+f"""--- !u!43 &4300000
Mesh:
{COMMON}  m_Name: {path.stem}
  serializedVersion: 10
  m_SubMeshes:
  - serializedVersion: 2
    firstByte: 0
    indexCount: {indices.size}
    topology: 0
    baseVertex: 0
    firstVertex: 0
    vertexCount: {len(unique)}
    localAABB:
      {bounds.replace(chr(10),chr(10)+'  ')}
  m_Shapes:
    vertices: []
    shapes: []
    channels: []
    fullWeights: []
  m_BindPose: []
  m_BoneNameHashes:
  m_RootBoneNameHash: 0
  m_BonesAABB: []
  m_VariableBoneCountWeights:
    m_Data:
  m_MeshCompression: 0
  m_IsReadable: 0
  m_KeepVertices: 0
  m_KeepIndices: 0
  m_IndexFormat: 0
  m_IndexBuffer: {indices.astype('<u2').tobytes().hex()}
  m_VertexData:
    serializedVersion: 3
    m_VertexCount: {len(unique)}
    m_Channels:
{channels}    m_DataSize: {unique.nbytes}
    _typelessdata: {unique.tobytes().hex()}
  m_LocalAABB:
    {bounds}
  m_MeshUsageFlags: 0
  m_CookingOptions: 30
  m_BakedConvexCollisionMesh:
  m_BakedTriangleCollisionMesh:
  m_MeshMetrics[0]: 1
  m_MeshMetrics[1]: 1
  m_MeshOptimizationFlags: 1
  m_StreamData:
    offset: 0
    size: 0
    path:
""")


def material(name,texture):
    write(UNITY/(name+'.mat'),HEADER+f"""--- !u!21 &2100000
Material:
  serializedVersion: 8
{COMMON}  m_Name: {name}
  m_Shader: {{fileID: 4800000, guid: {guid(UNITY/'VaultPalette.shader')}, type: 3}}
  m_Parent: {{fileID: 0}}
  m_ModifiedSerializedProperties: 0
  m_ValidKeywords: []
  m_InvalidKeywords: []
  m_LightmapFlags: 0
  m_EnableInstancingVariants: 1
  m_DoubleSidedGI: 0
  m_CustomRenderQueue: -1
  stringTagMap: {{}}
  disabledShaderPasses: []
  m_LockedProperties:
  m_SavedProperties:
    serializedVersion: 3
    m_TexEnvs:
    - _MainTex:
        m_Texture: {{fileID: 2800000, guid: {guid(UNITY/texture)}, type: 3}}
        m_Scale: {{x: 1, y: 1}}
        m_Offset: {{x: 0, y: 0}}
    m_Ints: []
    m_Floats:
    - _Glow: 1.25
    m_Colors:
    - _Tint: {{r: 1, g: 1, b: 1, a: 1}}
  m_BuildTextureStacks: []
""")


def prefab(path,meshes,m,center,span,dirty):
    component_ids = [400000,3300000,2300000,20500000] + [6500000+i for i in range(len(m.boxes))]
    if m.mass:
        component_ids.append(5400000)
    if m.role=='food':
        component_ids.append(11400000)
    if span < .08 and m.boxes:
        component_ids.append(11400001)
    parts = ''.join('  - component: {fileID: %d}\n'%i for i in component_ids)
    layer = {'food':7,'solid':3}.get(m.role,0)
    body = HEADER+f"""--- !u!1 &100000
GameObject:
{COMMON}  serializedVersion: 6
  m_Component:
{parts}  m_Layer: {layer}
  m_Name: {path.stem}
  m_TagString: {'Edible' if m.role=='food' else 'Untagged'}
  m_Icon: {{fileID: 0}}
  m_NavMeshLayer: 0
  m_StaticEditorFlags: 0
  m_IsActive: 1
--- !u!4 &400000
Transform:
{COMPONENT}  serializedVersion: 2
  m_LocalRotation: {{x: 0, y: 0, z: 0, w: 1}}
  m_LocalPosition: {{x: 0, y: 0, z: 0}}
  m_LocalScale: {{x: 1, y: 1, z: 1}}
  m_ConstrainProportionsScale: 0
  m_Children:
  - {{fileID: 400001}}
  - {{fileID: 400002}}
  m_Father: {{fileID: 0}}
  m_LocalEulerAnglesHint: {{x: 0, y: 0, z: 0}}
--- !u!205 &20500000
LODGroup:
{COMPONENT}  serializedVersion: 2
  m_LocalReferencePoint: {vector(center)}
  m_Size: {span:.8g}
  m_FadeMode: 0
  m_AnimateCrossFading: 0
  m_LastLODIsBillboard: 0
  m_LODs:
"""
    cutoffs = [.09,.0225] if span < .08 else [.18,.045]
    for tier,threshold in enumerate(cutoffs+[.006 if m.role=='detail' else 0]):
        body += f"""  - screenRelativeHeight: {threshold}
    fadeTransitionWidth: 0
    renderers:
    - renderer: {{fileID: {2300000+tier}}}
"""
    body += '  m_Enabled: 1\n'
    for tier,mesh in enumerate(meshes):
        component = COMPONENT.replace('fileID: 100000',f'fileID: {100000+tier}')
        if tier:
            body += f"""--- !u!1 &{100000+tier}
GameObject:
{COMMON}  serializedVersion: 6
  m_Component:
  - component: {{fileID: {400000+tier}}}
  - component: {{fileID: {3300000+tier}}}
  - component: {{fileID: {2300000+tier}}}
  m_Layer: {layer}
  m_Name: LOD{tier}
  m_TagString: Untagged
  m_Icon: {{fileID: 0}}
  m_NavMeshLayer: 0
  m_StaticEditorFlags: 0
  m_IsActive: 1
--- !u!4 &{400000+tier}
Transform:
{component}  serializedVersion: 2
  m_LocalRotation: {{x: 0, y: 0, z: 0, w: 1}}
  m_LocalPosition: {{x: 0, y: 0, z: 0}}
  m_LocalScale: {{x: 1, y: 1, z: 1}}
  m_ConstrainProportionsScale: 0
  m_Children: []
  m_Father: {{fileID: 400000}}
  m_LocalEulerAnglesHint: {{x: 0, y: 0, z: 0}}
"""
        body += f"""--- !u!33 &{3300000+tier}
MeshFilter:
{component}  m_Mesh: {{fileID: 4300000, guid: {guid(mesh)}, type: 2}}
--- !u!23 &{2300000+tier}
MeshRenderer:
{component}  m_Enabled: 1
  m_CastShadows: {int(m.role!='cover' and (tier!=2 or m.role=='solid'))}
  m_ReceiveShadows: 1
  m_DynamicOccludee: 1
  m_StaticShadowCaster: 0
  m_MotionVectors: 1
  m_LightProbeUsage: 1
  m_ReflectionProbeUsage: 1
  m_RayTracingMode: 2
  m_RayTraceProcedural: 0
  m_RenderingLayerMask: 1
  m_RendererPriority: 0
  m_Materials:
  - {{fileID: 2100000, guid: {guid(UNITY/('Blackwater.mat' if dirty else 'VaultPalette.mat'))}, type: 2}}
  m_StaticBatchInfo:
    firstSubMesh: 0
    subMeshCount: 0
  m_StaticBatchRoot: {{fileID: 0}}
  m_ProbeAnchor: {{fileID: 0}}
  m_LightProbeVolumeOverride: {{fileID: 0}}
  m_ScaleInLightmap: 1
  m_ReceiveGI: 1
  m_PreserveUVs: 0
  m_IgnoreNormalsForChartDetection: 0
  m_ImportantGI: 0
  m_StitchLightmapSeams: 1
  m_SelectedEditorRenderState: 3
  m_MinimumChartSize: 4
  m_AutoUVMaxDistance: 0.5
  m_AutoUVMaxAngle: 89
  m_LightmapParameters: {{fileID: 0}}
  m_SortingLayerID: 0
  m_SortingLayer: 0
  m_SortingOrder: 0
  m_AdditionalVertexStreams: {{fileID: 0}}
"""
    for i,(center,size) in enumerate(m.boxes):
        body += f"""--- !u!65 &{6500000+i}
BoxCollider:
{COMPONENT}  m_Material: {{fileID: 0}}
{LAYERS}  m_LayerOverridePriority: 0
  m_IsTrigger: {int(m.role in ('cover','sensor'))}
  m_ProvidesContacts: 0
  m_Enabled: 1
  serializedVersion: 3
  m_Size: {vector(size)}
  m_Center: {vector(center)}
"""
    if m.mass:
        body += f"""--- !u!54 &5400000
Rigidbody:
{COMPONENT}  serializedVersion: 4
  m_Mass: {max(.0001,m.mass):.9f}
  m_Drag: 0
  m_AngularDrag: 0.05
  m_CenterOfMass: {{x: 0, y: 0, z: 0}}
  m_InertiaTensor: {{x: 1, y: 1, z: 1}}
  m_InertiaRotation: {{x: 0, y: 0, z: 0, w: 1}}
{LAYERS}  m_ImplicitCom: 1
  m_ImplicitTensor: 1
  m_UseGravity: 1
  m_IsKinematic: 0
  m_Interpolate: 1
  m_Constraints: 0
  m_CollisionDetection: 2
"""
    if m.role=='food':
        body += f"""--- !u!114 &11400000
MonoBehaviour:
{COMPONENT}  m_Enabled: 1
  m_EditorHideFlags: 0
  m_Script: {{fileID: 11500000, guid: {guid(UNITY/'VaultMorsel.cs')}, type: 3}}
  m_Name:
  m_EditorClassIdentifier:
  nutrition: {m.mass:.9f}
  durability: {6+round(64*m.mass)}
"""
    if 11400001 in component_ids:
        body += f"""--- !u!114 &11400001
MonoBehaviour:
{COMPONENT}  m_Enabled: 1
  m_EditorHideFlags: 0
  m_Script: {{fileID: 11500000, guid: {guid(UNITY/'VaultMicroContact.cs')}, type: 3}}
  m_Name:
  m_EditorClassIdentifier:
"""
    write(path,body)


def glb(path,p,n,c,uv,dirty):
    """GLB 2.0. Split by optical properties, not by primitive or paint hue."""
    primitives,views,accessors,materials = [],[],[],[]
    blob = bytearray()

    def add(a):
        data = a.tobytes()
        indices = a.ndim==1
        blob.extend(b'\0'*(-len(blob)%4))
        views.append(dict(buffer=0,byteOffset=len(blob),byteLength=len(data),target=34963 if indices else 34962))
        blob.extend(data)
        acc = dict(bufferView=len(views)-1,componentType={1:5121,2:5123,4:5126}[a.itemsize],
                   count=len(a),type='SCALAR' if indices else 'VEC'+str(a.shape[1]))
        if a.itemsize==4:
            acc.update(min=a.min(0).tolist(),max=a.max(0).tolist())
        elif not indices:
            acc['normalized'] = True
        accessors.append(acc)
        return len(accessors)-1

    def emit_primitive(pm, nm, cm, uvm, mat_name, metal, rough, emissive=False):
        color = cm.reshape(-1,4).copy()
        v = color[:,:3]/255
        lin = np.where(v<=.04045,v/12.92,((v+.055)/1.055)**2.4)
        color[:,:3] = np.rint(lin*255)
        color[:,3] = 255
        verts,idx = indexed(pm,nm,color,uvm)
        attrs = dict(POSITION=add(verts['p']),NORMAL=add(verts['n']),
                     COLOR_0=add(verts['c']),TEXCOORD_0=add(verts['uv']))
        primitives.append(dict(attributes=attrs,indices=add(idx),material=len(materials)))
        mat = dict(name=mat_name,pbrMetallicRoughness=dict(metallicFactor=metal,roughnessFactor=rough,
                                                          baseColorTexture=dict(index=0)))
        if emissive:
            mat['emissiveFactor'] = lin.mean(0).tolist()
        materials.append(mat)

    for code,material,metal,rough in [(0,'Stone and cloth',0,.76),(128,'Burnished',.50,.36),(255,'Aether',0,.51)]:
        mask = c[:,0,3]==code
        if not mask.any():
            continue
        if code!=255:
            emit_primitive(p[mask],n[mask],c[mask],uv[mask],material,metal,rough,False)
        else:
            # Split luminous surfaces by swatch chromaticity so distinct glow hues
            # keep their own emissiveFactor instead of averaging into muddy grey.
            pm,nm,cm,uvm = p[mask],n[mask],c[mask],uv[mask]
            tri_rgb = cm[:,:,:3].mean(1)/255.0
            tri_dir = tri_rgb/np.maximum(1e-6,np.linalg.norm(tri_rgb,axis=1,keepdims=True))
            bucket = np.linalg.norm(tri_dir[:,None,:]-_AETHER_DIR[None,:,:],axis=2).argmin(axis=1)
            uniq = np.unique(bucket)
            for b in uniq:
                sub = bucket==b
                name = material if len(uniq)==1 else f'{material} ({_AETHER_NAMES[b]})'
                emit_primitive(pm[sub],nm[sub],cm[sub],uvm[sub],name,metal,rough,True)
    blob.extend(b'\0'*(-len(blob)%4))
    doc = dict(asset=dict(version='2.0',generator='Drowned Vault'),scene=0,scenes=[dict(nodes=[0])],
               images=[dict(uri='blackwater.png' if dirty else 'vault_surfaces.png')],textures=[dict(source=0)],
               nodes=[dict(mesh=0,name='Sculpt')],meshes=[dict(primitives=primitives,name=path.stem)],
               materials=materials,buffers=[dict(byteLength=len(blob))],bufferViews=views,accessors=accessors)
    j = json.dumps(doc,separators=(',',':')).encode()
    j += b' '*(-len(j)%4)
    path.parent.mkdir(exist_ok=True,parents=True)
    path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(j)+len(blob),len(j),b'JSON')+j+
                     struct.pack('<I4s',len(blob),b'BIN\0')+blob)


def scene(path,models,m,number,center,span):
    kind = dict(food='RigidBody3D',relic='RigidBody3D',cover='Area3D',sensor='Area3D',
                detail='Node3D',solid='StaticBody3D')[m.role]
    script = dict(food='drowned_vault/morsel.gd',relic='drowned_vault/relic.gd',
                  sensor='drowned_vault/plate.gd').get(m.role)
    group = dict(food='edible',cover='stealth_cover',sensor='pressure_plate').get(m.role)
    group_attr = f' groups=["{group}"]' if group else ''
    load = 5+len(m.boxes)+int(bool(script))
    body = f'''[gd_scene load_steps={load} format=3]

[ext_resource type="Script" path="res://drowned_vault/visual_lod.gd" id="1_lod"]
'''
    for tier,model in enumerate(models):
        body += f'[ext_resource type="PackedScene" path="res://drowned_vault/models/{model.name}" id="3_model{tier}"]\n'
    if script:
        body += f'[ext_resource type="Script" path="res://{script}" id="2_logic"]\n'
    for j,(_,size) in enumerate(m.boxes):
        body += f'\n[sub_resource type="BoxShape3D" id="Box_{j}"]\nsize = {gdvec(size)}\n'
        if span < .08:
            body += 'margin = 0.00005\n'
    body += f'\n[node name="{m.title.replace(" ","")}" type="{kind}"{group_attr}]\n'
    if m.mass:
        body += f'collision_layer = 4\ncollision_mask = 5\nmass = {max(.0001,m.mass)}\n'
    elif kind=='Area3D':
        body += f'collision_layer = 0\ncollision_mask = {2 if m.role=="cover" else 14}\nmonitorable = false\n'
    if script:
        body += 'script = ExtResource("2_logic")\n'
    if m.role=='food':
        body += f'display_name = "{m.title}"\nnutrition_mass = {m.mass:.9f}\nmax_hp = {6+round(64*m.mass)}.0\n'
        body += f'minimum_cube_mass = {m.gate:.12f}\n'
    elif m.role=='relic':
        body += f'''remnant_name = "{m.title}"
prop_kind = {4 if number==41 else 0}
projectile_type = {2 if number in [41,42,46,47] else 3 if number==48 else 0}
min_hero_mass_to_carry = {max(.008,round(m.mass*.4,3))}
plate_weight_value = {m.mass}
'''
    body += f'''
[node name="Model" type="Node3D" parent="."]
script = ExtResource("1_lod")
local_center = {gdvec(center)}
span = {span:.8f}
allow_cull = {str(m.role=='detail').lower()}
keep_shadows = {str(m.role=='solid').lower()}
'''
    for tier in range(3):
        body += f'\n[node name="LOD{tier}" parent="Model" instance=ExtResource("3_model{tier}")]\n'
        if tier:
            body += 'visible = false\n'
    for j,(center,_) in enumerate(m.boxes):
        body += f'''
[node name="Collision{j+1}" type="CollisionShape3D" parent="."]
position = {gdvec(center)}
shape = SubResource("Box_{j}")
'''
    write(path,body)


def catalog_model(p,c,uv):
    # A compact copy of the actual triangles for the single-file catalog.
    lo,hi = p.min((0,1)),p.max((0,1))
    scale = float(max(hi-lo))
    raw = np.rint((p-(lo+hi)/2)*(64000/scale)).astype('<i2')
    colors = np.rint(c.mean(1)).astype('u1')
    coords = np.rint(uv*1023).astype('<u2')
    return base64.b64encode(zlib.compress(raw.tobytes()+coords.tobytes()+colors.tobytes(),2)).decode('ascii')


def preview_cube():
    import forms as f
    f.start('Scale reference','detail')
    f.box(0,.5,0,1,1,1,'turq',.137)
    f.box(0,.51,.476,.811,.791,.051,'jade',.06)
    for x,y,r in [(-.233,.36,.043),(.226,.57,.054),(-.19,.733,.059),(.11,.272,.021)]:
        f.ball(x,y,.499,r,'glow')
    f.ball(.022,.489,.504,.149,'sun',1,.27)
    f.box(-.19,.965,.227,.269,.049,.061,'ice')
    p,_,c,uv=data(items.pop())
    return catalog_model(p,c,uv)


def main():
    assert len(items)==150 and len({m.title for m in items})==150
    enrich()
    mid,far = lower_levels()
    material('VaultPalette','VaultSurfaces.png')
    material('Blackwater','Blackwater.png')
    atlas = make_atlas()
    grime = make_atlas(True)
    (GODOT/'models').mkdir(parents=True,exist_ok=True)
    for path in [UNITY/'VaultSurfaces.png', GODOT/'models/vault_surfaces.png']:
        path.write_bytes(png(atlas))
    for path in [UNITY/'Blackwater.png', GODOT/'models/blackwater.png']:
        path.write_bytes(png(grime))
    manifest,geometry,variants = [],[],[]
    for i,m in enumerate(items,1):
        category = collections[(i-1)//10]
        key = f'{i:03}_'+m.title.replace(' ','')
        slug = f'{i:03}_'+m.title.lower().replace(' ','_')
        folder = f'{(i-1)//10+1:02}_'+category.replace(' ','')
        suffixes = ['', '_LOD1', '_LOD2']
        meshes = [UNITY/'Meshes'/(key+s+'.asset') for s in suffixes]
        models = [GODOT/'models'/(slug+s.lower()+'.glb') for s in suffixes]
        group = 0 if i<=100 else 1 if i<=110 else 2 if i<=130 else 3
        dirty = group in (1,2,3)
        prefab_file = UNITY/['Prefabs','SewerMicro','Blackwater','Forage'][group]/folder/(key+'.prefab')
        scene_file = GODOT/['scenes','sewer_micro','blackwater','forage'][group]/folder.lower()/(slug+'.tscn')
        if m.role=='food' and not hasattr(m,'gate'):
            m.gate = m.mass*(.65 if i>80 else .4)
        p,n,c,uv = data(m)
        assert np.isfinite(p).all() and np.isfinite(n).all()
        assert all(min(size)>0 for _,size in m.boxes)
        lo,hi = p.min((0,1)),p.max((0,1))
        span,center = float(max(hi-lo)),(lo+hi)/2
        prune(far[i-1],span)
        levels = [(p,n,c,uv),data(mid[i-1],m),data(far[i-1],m)]
        counts = [len(level[0]) for level in levels]
        assert counts[0]>counts[1]>counts[2]>0,(m.title,counts)
        for tier,(positions,normals,colors,coords) in enumerate(levels):
            mesh_asset(meshes[tier],positions,normals,colors,coords)
            # Far glTF proxies use one paint surface to avoid splitting tiny
            # silhouettes into separate metal, emissive and stone draws; Unity's
            # single-pass VaultPalette.shader keeps metal/glow at zero extra draws.
            glb_colors = colors.copy() if tier==2 else colors
            if tier==2:
                glb_colors[:,:,3]=0
            glb(models[tier],positions,normals,glb_colors,coords,dirty)
        prefab(prefab_file,meshes,m,center,span,dirty)
        scene(scene_file,models,m,i,center,span)
        w,h,d = map(float,np.round((hi-lo).astype(float),5))
        manifest.append(dict(id=f'{i:03}',name=m.title,collection=category,role=m.role,
                             width=w,height=h,depth=d,bottom=round(float(lo[1]),6),
                             gate_cm=round(m.gate**(1/3)*100,4) if m.role=='food' else '',
                             kg=max(.0001,m.mass) if m.mass else '',nutrition=m.mass if m.role=='food' else '',
                             triangles=len(p),lod1=counts[1],lod2=counts[2],sewer=zone(i),boxes=len(m.boxes),note=m.info,
                             unity=prefab_file.relative_to(ROOT).as_posix(),
                             godot=scene_file.relative_to(ROOT).as_posix()))
        manifest[-1]['bounds'] = []
        for points,_,_,_ in levels:
            a,b = points.min((0,1)),points.max((0,1))
            manifest[-1]['bounds'].append([round(float(v),8) for v in [max(b-a),*((a+b)/2)]])
        geometry.append(catalog_model(p,c,uv))
        variants.append([catalog_model(a,r,t) for a,_,r,t in levels[1:]])
    meta(UNITY)
    for path in list(UNITY.rglob('*')):
        if path.is_dir() or path.suffix in ['.asset','.shader','.mat','.prefab','.cs','.png']:
            meta(path)
    DOCS.mkdir(exist_ok=True,parents=True)
    with (DOCS/'Inventory.csv').open('w',encoding='utf8',newline='') as f:
        writer = csv.DictWriter(f,fieldnames=[k for k in manifest[0] if k!='bounds'],extrasaction='ignore',lineterminator='\n')
        writer.writeheader()
        writer.writerows(manifest)
    template = HERE/'catalog.html'
    if template.exists():
        compact = lambda obj: json.dumps(obj,separators=(',',':'))
        write(DOCS/'Catalog.html',template.read_text(encoding='utf8').replace('__VIEWER__',(HERE/'viewer.js').read_text(encoding='utf8'))
              .replace('__ITEMS__',compact(manifest))
              .replace('__VARIANTS__',compact(variants))
              .replace('__ATLAS__',base64.b64encode(zlib.compress(atlas.tobytes(),4)).decode('ascii'))
              .replace('__GRIME__',base64.b64encode(zlib.compress(grime.tobytes(),4)).decode('ascii'))
              .replace('__HERO__',preview_cube())
              .replace('__MODELS__',compact(geometry)))
    print(len(items),'designs,',sum(x['triangles'] for x in manifest),'triangles,',
          sum(x['boxes'] for x in manifest),'colliders per engine')


if __name__=='__main__':
    main()
