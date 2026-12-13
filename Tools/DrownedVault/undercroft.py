"""Standalone bestiary meshes. Run with the existing Drowned Vault authoring helpers."""
from forms import *
import forms as f
from write_pack import glb, ROOT
import csv, shutil, json, base64
from write_pack import catalog_model, HERE
records=[]

pack = ROOT/'AssetPacks/Undercroft'
dest = pack/'undercroft'
models = dest/'models'
models.mkdir(parents=True,exist_ok=True)
shutil.copyfile(ROOT/'godot/drowned_vault/models/blackwater.png', models/'blackwater.png')

_LOD2_EYE = {'amber':'honey','lime':'fern','sun':'gold','fire':'coral','glow':'mint','pink':'rose','lilac':'violet'}

def eyes(x,y,z,r,c='amber'):
    eye_c = _LOD2_EYE.get(c,c) if f.lod == 2 else c
    for s in sides:
        if f.lod == 2:
            ball(x*s,y,z,r*.88,eye_c,1.0,.78,n=6,l=3,l2=3)
            if c not in ('pitch','black','ink'):
                ball(x*s,y,z+.62*r,r*.44,'pitch',1.2,.5,n=5,l=2,l2=2)
        else:
            ball(x*s,y,z,r,c,1.1,.82)
            ball(x*s,y,z+.7*r,r*.48,'pitch',1.43,.55,n=7)
            if not f.lod:
                ball(x*s-.17*r,y+.29*r,z+.94*r,.16*r,'white',n=6,l=4)

def fang(a,b,r,c='bone'):
    rod(a,b,r,c,.002)

def wings(c,edge):
    for s in sides:
        for i in range(5-f.lod):
            with pose(.22*s,.08,-.06-i*.05,rz=-s*(30+i*12)):
                ball(0,.31,0,.117,c if i%2 else edge,3.7-i*.26,.55)
        path([(.15*s,.05,0),(.34*s,.42,0),(.56*s,.58,0)],.046,edge)

def legs(n,x,z,y,c):
    for s in sides:
        for i in range(n):
            d=z*(2*i/(n-1)-1)
            path([(s*x*.44,0,d),(s*x*.82,y*.64,d*1.38),(s*x,-y,d*1.85)],.035,c,5)

def beetle():
    ball(0,0,0,.32,'pitch',.7,1.34)
    for s in sides:
        ball(s*.155,.087,-.062,.173,'wine',1.02,2.11)
        ball(s*.231,.15,-.105,.079,'amber',.8,1.9)
        path([(.11*s,.04,.36),(.22*s,.23,.47),(.31*s,.26,.45)],.018,'rust')
        ball(.31*s,.26,.45,.046,'sun')
        if not f.lod:
            for j in range(4):
                ball(s*.15,.252-.012*abs(j-1),.08-j*.092,.027,'gold')
    ball(0,0,.315,.21,'slick',.79,.88)
    eyes(.111,.04,.45,.057)
    legs(3,.46,.18,.2,'oxide')

def snake():
    path([(-.48,-.21,-.15),(-.28,-.29,-.29),(.15,-.18,-.32),(.23,-.06,-.1),(0,.05,0),(0,.19,.22)],.099,'sea')
    wings('jade','deep')
    ball(0,.21,.26,.189,'turq',.81,1.13)
    eyes(.108,.25,.39,.063)
    for s in sides:
        fang((.09*s,.18,.39),(.09*s,.05,.427),.032)
        rod((0,.13,.39),(.04*s,.1,.59),.016,'rose',.005)
    for i in range(3):
        ball(.23,-.07,-.12-i*.042,.104,'gold' if i==1 else 'deep',1,.4)

def centipede():
    for j in range(11):
        x,z=.185*sin(.68*j),.55-.117*j
        y=.04*cos(j*.8)
        ball(x,y,z,.129,'oxide' if j%2 else 'kiln',.75,1.22)
        ball(x,y+.071,z,.065,'sun' if j%3==0 else 'rust',.46,1.4)
        for s in sides:
            path([(x,y,z),(x+.167*s,y+.014,z-.026),(x+.214*s,-.12,z-.099)],.021,'sand',4)
    ball(0,0,.633,.153,'wine')
    eyes(.083,.045,.74,.048)
    for s in sides:
        fang((.09*s,-.03,.722),(.047*s,-.13,.89),.049,'gold')
        path([(.08*s,.06,.65),(.21*s,.2,.79),(.3*s,.18,.85)],.018,'cherry')

def spider():
    ball(0,.084,-.157,.306,'dusk',.93,1.08)
    ball(0,.372,-.157,.091,'pink',.43,1.5)
    legs(4,.623,.196,.25,'night')
    ball(0,0,.192,.226,'plum')
    eyes(.09,.048,.363,.083,'lime')
    eyes(.167,.125,.289,.039,'lime')
    for s in sides:
        fang((s*.099,-.055,.352),(s*.067,-.2,.415),.055)
        for j in range(3):
            ball(.17*s,.305,-.28+.119*j,.035,'lilac')

def frog():
    ball(0,-.047,-.091,.367,'leaf',.85,1.1)
    ball(0,-.095,.152,.313,'spore',.79,.82)
    ball(0,.068,.139,.384,'sedge',.52,.78)
    for s in sides:
        ball(s*.211,.212,.18,.145,'duck')
        ball(s*.322,-.124,-.179,.197,'sedge',1.12,1.43)
        path([(.27*s,.01,.122),(.387*s,-.25,.187),(.337*s,-.307,.321)],.052,'leaf')
        for j in range(3):
            ball((.278+.052*j)*s,-.312,.357,.038,'amber',.58,1.76)
        if not f.lod:
            for j in range(4):
                ball(.113*s,.238,-j*.081,.046,'olive')
    eyes(.211,.251,.284,.102,'gold')
    path([(-.26,.017,.334),(0,-.019,.432),(.26,.017,.334)],.015,'bog')

def rat():
    ball(0,0,-.09,.273,'marl',1,1.54)
    ball(0,.052,.21,.239,'mud',1,1.25)
    ball(0,-.013,.411,.14,'bone',.82,1.2)
    ball(0,.021,.564,.059,'rose')
    eyes(.129,.126,.397,.057,'black')
    for s in sides:
        ball(s*.194,.247,.171,.131,'cherry',1.23,.57)
        ball(s*.2,.25,.211,.099,'coral',1.21,.45)
        for z in [-.29,.261]:
            ball(.158*s,-.211,z,.089,'coral',.65,1.68)
        if f.lod<2:
            for j in [-1,0,1]:
                rod((s*.079,0,.5),(s*.378,j*.065,.49),.008,'pearl',.002)
    path([(0,0,-.37),(.34,-.179,-.59),(.48,-.151,-.28),(.43,-.061,0)],.032,'coral')
    ring(0,.044,.115,.26,.033,'verdigris')

def bird_head(crest):
    ball(0,.37,.217,.218,'pearl',1.12,1.06)
    eyes(.117,.418,.368,.064)
    rod((0,.343,.372),(0,.297,.552),.107,'gold',.046)
    fang((0,.297,.552),(0,.208,.535),.051,'honey')
    for s in sides:
        if crest:
            ball(s*.049,.223,.399,.056,'red',1.64,.75)
        else:
            fang((s*.125,.489,.153),(s*.22,.677,.068),.081,'sand')
    if crest:
        for j in range(4):
            ball(0,.581,.335-.081*j,.071,'red',1.12+j*.16,1.04)

def cockatrice():
    ball(0,.012,0,.281,'deep',1.19,1.33)
    wings('deep','sea')
    bird_head(True)
    path([(0,0,-.24),(.222,.14,-.47),(.278,.39,-.59),(.104,.48,-.58)],.065,'moss')
    for s in sides:
        path([(.106*s,0,0),(.161*s,-.347,-.068),(.161*s,-.395,.14)],.05,'honey')
        fang((.16*s,-.39,.13),(.23*s,-.397,.236),.038)

def reptile_head(c):
    ball(0,0,0,.17,c,.93,1.14)
    ball(0,-.054,.135,.149,'mint',.57,1.18)
    eyes(.105,.052,.116,.064,'lime')
    for s in sides:
        fang((s*.094,.074,-.046),(s*.15,.25,-.102),.058,'sand')
        fang((s*.093,-.044,.232),(s*.088,-.156,.245),.026)
        if not f.lod:
            ball(s*.051,0,.254,.019,'deep')

def basilisk():
    ball(0,0,-.027,.301,'duck',.91,1.66)
    for s in sides:
        for i in range(4):
            z=-.309+.18*i
            path([(.17*s,.02,z),(.363*s,-.086,z-.068),(.417*s,-.237,z+.042)],.068,'moss')
            ball(.427*s,-.231,z+.075,.066,'sand',.65,1.65)
        for i in range(5):
            fang((s*.148,.162,-.354+i*.15),(s*.219,.38,-.429+i*.15),.079,'olive')
    fang((0,0,-.33),(-.127,.013,-.856),.17,'leaf')
    with pose(0,.099,.409,s=1.62):
        reptile_head('sedge')

def griffon():
    ball(0,.024,-.181,.276,'honey',1.04,1.76)
    ball(0,.123,.138,.244,'bone',1.31,1)
    wings('sand','oak')
    bird_head(False)
    for s in sides:
        for z in [-.426,.173]:
            rod((.146*s,0,z),(.177*s,-.36,z),.1,'oak' if z<0 else 'bone',.063)
            ball(s*.176,-.363,z+.049,.097,'honey',.76,1.39)
            if f.lod<2:
                for j in range(3):
                    fang((s*(.121+.05*j),-.36,z+.109),(s*(.121+.05*j),-.402,z+.228),.026)
    path([(0,0,-.57),(-.2,.14,-.691),(-.333,.342,-.69)],.028,'oak')
    ball(-.344,.377,-.69,.066,'cherry',1.52)

def hydra():
    ball(0,-.23,-.13,.481,'deep',.59,1.1)
    for i in range(-2,3):
        z=.26-.119*abs(i)
        y=.57-.108*abs(i)+(.11 if i==0 else 0)
        path([(.113*i,-.173,z-.16),(.226*i,.13,z-.12),(.339*i,y-.18,z-.165),(.32*i,y,z)],.097,'turq')
        with pose(.32*i,y,z,ry=i*12,s=.88):
            reptile_head('sea')
    for s in sides:
        for z in [-.387,.096]:
            ball(s*.365,-.389,z,.163,'turq',.75,1.22)
    fang((0,-.23,-.355),(.56,-.263,-.9),.206,'deep')

roster=[('Giant Fire Beetle',.32,beetle),('Flying Snake',.48,snake),('Giant Centipede',.64,centipede),
        ('Giant Spider',1.8,spider),('Giant Frog',1.05,frog),('Giant Rat',.82,rat),
        ('Cockatrice',1.25,cockatrice),('Basilisk',2.25,basilisk),('Griffon',3.8,griffon),('Hydra',5.4,hydra)]

import undercroft_families as family
family.bind(globals())
index=json.loads((HERE/'bestiary.json').read_text())
info={name:(page,cr) for page,name,cr in index}
info['Basilisk']=(262,'3')
info['Hydra']=(300,'8')
spans=[1.8,1,2,3,.84,5,2.2,1.45,1.72,1.88,1.98,1.9,1.35,1.53,1.69,2.08,2.45,1.25,1.69,1.6,1.71,1.88,1,1.9,.96,1.85,1.71,2.08,1.28,1.46,2.35,3,1.79,1.6,1.37,2.14,1.01,1.13,1.31,1.6,2.1,2.45,3.8,1.65,1.84,2.3,3.53,1.82,.44,.69,.94,.96,1.02,.96,.89,.99,1.01,1.72,3.05,1.2,1.8,2.68,3.21,4.5,1.75,1.65,1.91,.75,.67,1.5,1.88,1.63,1.73,1.9,1.6,1.71,2.42,2.8,1.92,.68,.31,1.7,.39,1.85,.78,1.87,1.45,.34,2.03,1.76,3.29,5.9,1.61,.81,.62,.33,1.87,1.03,1.27,2.35,2.7,.55,.98,.33,3.2,1.55,2.55,2.5,1.75,2.24,.48,.12,1.6,2.5,2.9,.64,3.96,1.74,4.3,4.16,.32,1.05,2.8,2.45,2.75,4.9,3.7,.82,2.6,1.8,2.3,1.6,4.54,1.1,1.49,1.12,1.27,.86,4.6,1.44,.98,2.21,.31,1,2.04,1.21,1.32,1.93,.21,5.5,2.7,1.75,4,.27,1.12,1.71,3.8,2.41,2.58,.26,.18,.107,1.45,.89,1.45,1.41,1.81,2.31,2.53,.65,2.32,2.53,.38,1.5,2.1,2.04]
assert len(spans)==len(index)
custom={n for n,_,_ in roster}
for i,(page,name,cr) in enumerate(index):
    if name in custom:continue
    roster.append((name,spans[i],lambda i=i:family.spawn(i)))
roster.sort(key=lambda item: (item[0] not in ('Goblin Minion','Goblin Warrior','Goblin Boss','Kobold Warrior','Bugbear Warrior','Hobgoblin Warrior'),item[0]))

def group_for(name,page):
    if name in ('Bugbear Warrior','Kobold Warrior','Goblin Minion','Goblin Warrior','Goblin Boss','Hobgoblin Warrior','Gnoll Warrior','Grimlock','Ogre','Tough','Bandit','Bandit Captain','Cultist','Cultist Fanatic','Orc'):return 'Dungeon denizens'
    if 'Skeleton' in name or 'Zombie' in name or name in ('Shadow','Specter','Ghast','Ghoul',"Will-o'-Wisp"):return 'Undead'
    if 'Wyrmling' in name or name in ('Hydra','Pseudodragon','Basilisk','Griffon','Cockatrice','Hippogriff','Sphinx of Wonder','Pegasus'):return 'Dragons and legends'
    if name.startswith('Swarm'):return 'Swarms'
    if page>=344:return 'Giant beasts' if name.startswith('Giant') else 'Wildlife'
    if name in ('Mimic','Ochre Jelly','Gelatinous Cube','Gray Ooze','Darkmantle','Rust Monster','Ankheg','Grick','Gibbering Mouther','Violet Fungus','Shrieker Fungus','Stirge','Ettercap'):return 'Cavern creatures'
    if 'Mephit' in name or name in ('Azer Sentinel','Magmin','Imp','Quasit','Dretch','Lemure'):return 'Elementals and fiends'
    return 'Other monsters and NPCs'

with (pack/'Inventory.csv').open('w',newline='') as stream:
    out=csv.writer(stream)
    out.writerow(['Species','SRD_page','CR','Span_m','LOD0_tri','LOD1_tri','LOD2_tri'])
    for name,span,draw in roster:
        key=name.replace(chr(39),'').lower().replace(' ','_')
        refs=['[gd_scene load_steps=6 format=3]','','[ext_resource type="Script" path="res://undercroft/creature.gd" id="logic"]']
        nodes=[]
        counts=[]
        records.append([name,span,*info[name],group_for(name,info[name][0])])
        for tier,suffix in enumerate(['','_lod1','_lod2']):
            f.lod=tier
            start(name,'food')
            draw()
            item=items.pop()
            item.meal_span=span
            p,n,c,uv=data(item,None if tier==0 else base)
            if tier==0:
                base=item
                w,h,d=np.ptp(p,axis=(0,1))
            p[:,:,1]-=p[:,:,1].min()
            assert np.isfinite(p).all() and np.isfinite(n).all()
            counts.append(len(p))
            records[-1].append(catalog_model(p,c,uv))
            path_glb=models/(key+suffix+'.glb')
            glb(path_glb,p,n,c,uv,True)
            refs.append(f'[ext_resource type="PackedScene" path="res://undercroft/models/{path_glb.name}" id="m{tier}"]')
            nodes.append(f'[node name="LOD{tier}" parent="." instance=ExtResource("m{tier}")]')
            if tier:
                nodes.append('visible = false')
        assert counts[0]>counts[1]>counts[2],name
        out.writerow([name,*info[name],span,*counts])
        
        body=f"""
[sub_resource type="BoxShape3D" id="body"]
size = Vector3({w*.61:.5f}, {h*.82:.5f}, {d*.69:.5f})

[node name="{name.replace(' ','')}" type="Area3D"]
script = ExtResource("logic")
span = {span}
metadata/species = "{name}"

[node name="Body" type="CollisionShape3D" parent="."]
position = Vector3(0, {h*.41:.5f}, 0)
shape = SubResource("body")
"""
        (dest/(key+'.tscn')).write_text('\n'.join(refs+[body]+nodes)+'\n')

view=(HERE/'viewer.js').read_text(encoding='utf8').split('async function sewerScene')[0]
template=(HERE/'undercroft.html').read_text(encoding='utf8')
texture=base64.b64encode((models/'blackwater.png').read_bytes()).decode()
(pack/'Catalog.html').write_text(template.replace('__VIEW__',view).replace('__RECORDS__',json.dumps(records)).replace('__TEXTURE__',texture),encoding='utf8')




