"""Author skinned GLBs from the immutable Undercroft flat-shaded meshes.
Pure binary editing, no renderer or Godot dependency. Requires numpy.
"""
import csv, json, math, struct, shutil, sys
from pathlib import Path
import numpy as np

root = Path(__file__).resolve().parents[2]/'AssetPacks'
source = root/'Undercroft'
pack = root/'UndercroftLiving'
target = pack/'living'
models = target/'models'
models.mkdir(parents=True,exist_ok=True)
shutil.copyfile(source/'undercroft/models/blackwater.png',models/'blackwater.png')
shutil.copyfile(source/'Credits.txt',pack/'Credits.txt')

def family(k):
    if k.startswith('swarm_'): return 'swarm'
    if 'wyrmling' in k or k=='pseudodragon': return 'dragon'
    if 'mephit' in k or k in 'imp quasit homunculus harpy sprite gargoyle'.split(): return 'wingfolk'
    if k in 'sahuagin_warrior merfolk_skirmisher merrow'.split(): return 'mer'
    if k in 'specter shadow lemure'.split(): return 'ghost'
    if k in 'giant_frog frog giant_toad'.split(): return 'frog'
    if k in 'animated_flying_sword animated_rug_of_smothering will-o-wisp'.split(): return 'relic'
    if k in 'giant_rat rat'.split(): return 'rat'
    if k in 'giant_octopus octopus darkmantle grick'.split(): return 'tentacle'
    if k in 'mimic troll_limb giant_centipede hydra'.split(): return k
    if k in 'giant_fire_beetle giant_spider giant_wolf_spider spider giant_crab crab scorpion rust_monster ankheg'.split():return 'crawler'
    if k in 'giant_bat bat eagle giant_eagle hawk blood_hawk owl giant_owl giant_vulture vulture axe_beak raven pteranodon stirge flying_snake giant_wasp cockatrice'.split():return 'bird'
    if k in 'griffon hippogriff pegasus sphinx_of_wonder'.split():return 'wingbeast'
    if 'snake' in k:return 'coil'
    if k in 'reef_shark hunter_shark piranha plesiosaurus giant_seahorse seahorse'.split():return 'fish'
    if k in 'gray_ooze ochre_jelly gelatinous_cube gibbering_mouther'.split():return 'ooze'
    if k in 'awakened_shrub awakened_tree violet_fungus shrieker_fungus'.split():return 'plant'
    if k in 'basilisk ape baboon allosaurus centaur_trooper warhorse_skeleton death_dog worg blink_dog badger black_bear boar brown_bear camel cat crocodile deer dire_wolf draft_horse elk goat hyena jackal lion lizard mastiff mule panther polar_bear pony rhinoceros riding_horse saber-toothed_tiger tiger warhorse weasel wolf'.split() or k.startswith('giant_'):return 'beast'
    return 'folk'

def read(path):
    raw=path.read_bytes()
    size=struct.unpack_from('<I',raw,12)[0]
    doc=json.loads(raw[20:20+size])
    blob=raw[28+size:]
    def arr(i):
        acc=doc['accessors'][i]
        view=doc['bufferViews'][acc['bufferView']]
        return np.frombuffer(blob,'<f4' if acc['type']=='VEC3' else '<u2',offset=view['byteOffset'],count=acc['count']*(3 if acc['type']=='VEC3' else 1))
    parts=doc['meshes'][0]['primitives']
    points=[arr(p['attributes']['POSITION']).reshape(-1,3) for p in parts]
    triangles=[arr(p['indices']).reshape(-1,3) for p in parts]
    return doc,bytearray(blob),points,triangles

def components(pos,tris):
    # UV and normal seams duplicate vertices. Recover each original sculpt primitive
    # so eyes, trims, toes, lanterns and other hard pieces follow a single joint.
    _,rev=np.unique(np.round(pos,5).view('V12').ravel(),return_inverse=True)
    rev=rev.ravel()
    inds=rev[tris]
    parent=np.arange(rev.max()+1)
    for _ in range(24):
        old=parent.copy()
        np.minimum.at(parent,inds,parent[inds].min(1)[:,None])
        parent=parent[parent]
        if np.array_equal(parent,old):break
    ids=parent[rev]
    a=np.full((len(parent),3),np.inf)
    b=-a
    np.minimum.at(a,ids,pos)
    np.maximum.at(b,ids,pos)
    return ((a[ids]+b[ids])/2).T

def rig(k,f,low,dims):
    # Coordinates relative to full-resolution bounds. All LODs share bind poses.
    bones=[]
    def joint(name,par,x,y,z):
        bones.append((name,par,low+dims*np.array([x+.5,y,z+.5])))
    joint('Root',None,0,0,0)
    joint('Body','Root',0,.41,0)
    upright=f in ('folk','wingfolk','ghost','mer')
    if upright:
        joint('Chest','Body',0,.39,0)
        joint('Head','Chest',0,.58,0)
        for sign,s in [(-1,'L'),(1,'R')]:
            w=.14 if f=='wingfolk' else .239
            joint('Arm'+s,'Chest',sign*w,.536,0)
            joint('Hand'+s,'Arm'+s,sign*w*1.47,.393,.113 if f=='wingfolk' else .046)
            if f in ('folk','wingfolk'):
                joint('Leg'+s,'Body',sign*w*.6,.297,0)
                joint('Foot'+s,'Leg'+s,sign*w*.65,.114,0)
    if f in ('dragon','beast','rat','wingbeast','frog','crawler','hydra'):
        n=4 if f=='crawler' or k=='basilisk' else 2
        for sign,s in [(-1,'L'),(1,'R')]:
            for j in range(n):
                zz=(j/(n-1)-.5)*.39
                joint('Stride'+s+str(j),'Body',sign*.19,.33,zz)
                joint('Paw'+s+str(j),'Stride'+s+str(j),sign*.31,.178,zz*1.3)
    if f in ('bird','wingfolk','wingbeast','dragon','relic'):
        for sign,s in [(-1,'L'),(1,'R')]:
            joint('Wing'+s,'Chest' if upright else 'Body',sign*.109,.491,-.045)
            joint('Tip'+s,'Wing'+s,sign*.309,.63,-.055)
    if f in ('beast','bird','rat','dragon','wingbeast','frog','crawler','coil','plant','troll_limb'):
        joint('Head','Body',0,.49,.18 if f not in ('plant','troll_limb') else 0)
    if f in ('beast','rat','fish','dragon','mer','wingbeast','crawler','coil','giant_centipede','bird') or k=='kobold_warrior':
        for j in range(3):
            pivot=(0,.37,-.095-j*.131)
            if f=='rat':pivot=[(-.072,.393,-.292),(.308,.132,-.471),(.462,.185,-.231)][j]
            if f=='wingbeast':pivot=(0,.39,-.34)
            if k=='kobold_warrior':pivot=(0,.33,-.08)
            joint('Tail'+str(j),'Body' if j==0 else 'Tail'+str(j-1),*pivot)
    if f=='mimic':
        joint('Lid','Body',0,.48,-.32)
        joint('Tongue','Body',0,.43,.11)
    if f in ('tentacle','hydra','swarm'):
        for j in range({'tentacle':8,'hydra':5,'swarm':7}[f]):
            x,z=(.14*(j-2),.08) if f=='hydra' else (.138*math.cos(j*math.pi/4),.138*math.sin(j*math.pi/4))
            joint('Reach'+str(j),'Body',x,.29,z)
            if f=='hydra':joint('Crown'+str(j),'Reach'+str(j),x*1.36,.604,z)
    if f in ('ooze','ghost','plant','relic','troll_limb'):
        joint('Core','Body',0,.34,0)
        joint('Crest','Core',0,.71,0)
    return bones

def bind(pos,tris,k,f,bones,lo,dim):
    scaled=(pos-lo)/dim-[.5,0,.5]
    x,y,z=components(scaled.astype('f4'),tris)
    X,Y,Z=scaled.T
    names={a:i for i,(a,b,c) in enumerate(bones)}
    ids=np.full(len(x),names['Body'],dtype='u1')
    def put(cond,part):
        if part in names:ids[cond]=names[part]
    ax=abs(x)
    if f in ('folk','wingfolk','ghost','mer'):
        w=.136 if f=='wingfolk' else .25
        put(y>.334,'Chest')
        put(y>.583,'Head')
        for s,side in [('L',x<0),('R',x>0)]:
            limb=side & (ax>w) & (y<.565)
            put(limb,'Arm'+s)
            put(limb & ((z>(.21 if f=='wingfolk' else .145))|(y<.31)),'Hand'+s)
            put(side & (ax<=w) & (y<.273),'Leg'+s)
            put(side & (ax<=w) & (y<.134),'Foot'+s)
            put(side & (y>.565),'Head')
    elif f in ('plant','troll_limb'):put(y>.53,'Head')
    elif f=='coil':put(y>.525,'Head')
    elif f=='bird':put((y>.455)&(z>.015)&(ax<.216),'Head')
    elif f!='frog':put((z>.196)&(y>.27),'Head')
    else:put(y>.58,'Head')
    if f in ('beast','rat','wingbeast','dragon','frog','crawler','hydra'):
        n=4 if f=='crawler' or k=='basilisk' else 2
        for s,side in [('L',x<0),('R',x>0)]:
            mask=side & (ax>.095) & (y<(.48 if f=='crawler' else .335))
            for j in range(n):
                zone=mask & (np.clip(((z+.32)*n/.64).astype(int),0,n-1)==j)
                put(zone,'Stride'+s+str(j))
                put(zone & (y<.154),'Paw'+s+str(j))
    if f in ('wingfolk','bird','wingbeast','dragon','relic'):
        for s,side in [('L',x<0),('R',x>0)]:
            wing=side & (ax>.146) & (y>.348)
            if f=='wingfolk':wing &= (z<-.07)
            if f in ('bird','wingbeast','dragon'):wing &= (z<.19)
            put(wing,'Wing'+s)
            put(wing & (ax>.32),'Tip'+s)
    if f=='crawler':
        for side,sign in [('L',x<0),('R',x>0)]:
            for j in range(4):
                mask=sign & (ax>.25) & (np.clip(np.floor((z+.32)*6.25),0,3)==j)
                put(mask,'Stride'+side+str(j))
                put(mask & ((y<.18)|((ax>.40)&(y<.48))),'Paw'+side+str(j))
        put((ax<.236)&(z>.235),'Head')
    if f=='wingbeast':
        put((y>.61)&(ax<.14)&(z>.11),'Head')
        for side,sign in [('L',x<0),('R',x>0)]:
            for j in range(2):
                mask=sign & (y<.31) & ((z>0)==bool(j))
                put(mask,'Stride'+side+str(j))
                put(mask & (y<.13),'Paw'+side+str(j))
    if 'Tail0' in names:
        for j in range(3):
            mask=(z<(-.15-.12*j)) & (ax<.26) & (y>.18)
            if f in ('mer','coil'):mask=y<(.39-.115*j)
            if f=='fish':mask=Z<(-.072-.134*j)
            if f=='giant_centipede':mask=z<(.14-.208*j)
            if k=='kobold_warrior':mask=(z<-.21)&(y<.38)&(j==0)
            if f=='crawler':mask=(k=='scorpion')&(z<-.29)&(y>.4)
            if f=='wingbeast':mask=(z<-.38)&(ax<.26)&(j==0)
            put(mask,'Tail'+str(j))
    if f=='mimic':
        put(y>.59,'Lid')
        put((z>.256)&(ax<.15),'Tongue')
    if f=='rat':
        put((z>.11)&(y>.24),'Head')
        put((z<-.32)|(x>.276),'Tail0')
        put(x>.285,'Tail1')
        put((x>.401)&(z>-.28),'Tail2')
    if f=='hydra':
        for i in range(5):
            zone=(np.clip(np.rint(5*x+2),0,4)==i)&(y>.333)
            put(zone,'Reach'+str(i))
            put(zone & (y>.616),'Crown'+str(i))
    if f=='tentacle':
        for j in range(8):
            put((y<.412)&(np.rint(np.arctan2(z,x)*4/math.pi)%8==j),'Reach'+str(j))
    if f=='swarm':
        for j in range(7):
            put(np.rint(np.arctan2(z,x)*7/(2*math.pi))%7==j,'Reach'+str(j))
    joints=np.zeros((len(x),4),'u1')
    weights=np.zeros((len(x),4),'<f4')
    joints[:,0]=ids
    weights[:,0]=1.
    if 'Core' in names:
        body=ids==names['Body']
        soft=(Y if f in ('ghost','ooze','relic') else y)[body]
        a=np.clip((soft-.13)*2.2,0,1)
        b=np.clip((soft-.56)*2.3,0,1) if 'Crest' in names else np.zeros_like(a)
        weights[body,0]=1-a
        weights[body,1]=a-b
        joints[body,1]=names['Core']
        if 'Crest' in names:
            weights[body,2]=b
            joints[body,2]=names['Crest']
    joints[weights==0]=0
    return joints,weights

def prune_bones(bones,used):
    names={a:i for i,(a,b,c) in enumerate(bones)}
    keep={0}
    for idx in used:
        cur=idx
        while cur is not None and cur not in keep:
            keep.add(cur)
            par=bones[cur][1]
            cur=names[par] if par is not None else None
    order=sorted(keep)
    remap={old:new for new,old in enumerate(order)}
    return [bones[i] for i in order],remap

def _quat_mat(q):
    x,y,z,w=float(q[0]),float(q[1]),float(q[2]),float(q[3])
    n=math.hypot(x,y,z,w)
    if n:x,y,z,w=x/n,y/n,z/n,w/n
    return np.array([
        [1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
        [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
        [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)],
    ],dtype=np.float64)

def _death_drop(bones,trans,rots,scales,lod0_skin):
    allpos,allj,allw=lod0_skin
    names={a:i for i,(a,b,c) in enumerate(bones)}
    M=[None]*len(bones)
    for idx,(name,par,bindpos) in enumerate(bones):
        t_local=trans[idx][-1] if idx in trans else (bindpos.copy() if par is None else bindpos-bones[names[par]][2])
        R_local=_quat_mat(rots[idx][-1]) if idx in rots else np.eye(3,dtype=np.float64)
        s_local=scales[idx][-1] if idx in scales else np.ones(3,dtype=np.float64)
        ml=np.eye(4,dtype=np.float64)
        ml[:3,:3]=R_local*s_local[None,:]
        ml[:3,3]=t_local
        M[idx]=ml if par is None else M[names[par]]@ml
    py=np.zeros(len(allpos),dtype=np.float64)
    for i,(_,_,bindpos) in enumerate(bones):
        m=M[i]
        for slot in range(4):
            mask=(allj[:,slot]==i)&(allw[:,slot]>0)
            if mask.any():
                py[mask]+=allw[mask,slot]*((allpos[mask]-bindpos)@m[1,:3]+m[1,3])
    return float(-py.min())

clips={'Idle':2.4,'Walk':1.04,'Run':.64,'Alert':.52,'Attack':.8,'Hit':.38,'Eat':1.18,'Death':1.12}

def animate(doc,bones,f,key,add,span,lod0_skin=None,death_drop=None):
    # Authored in-place cycles. Translation and squash return to rest except on death.
    flying=f in ('wingfolk','bird','dragon','wingbeast','ghost','relic','swarm')
    soft=f in ('ooze','ghost','coil','tentacle','fish','swarm','relic')
    for clip,dur in clips.items():
        anim=dict(name=clip,samplers=[],channels=[])
        doc['animations'].append(anim)
        u=np.linspace(0,1,17)
        t=u*math.tau
        time=add((u*dur).astype('<f4'),'SCALAR')
        def track(idx,path,values):
            samp=len(anim['samplers'])
            anim['channels'].append(dict(sampler=samp,target=dict(node=idx+1,path=path)))
            anim['samplers'].append(dict(input=time,output=add(values.astype('<f4'),'VEC4' if path=='rotation' else 'VEC3')))
        def pulse(points):
            return np.interp(u,*zip(*points))
        walk=1 if clip=='Walk' else 1.42 if clip=='Run' else 0
        alert=np.sin(u*np.pi)**2 if clip=='Alert' else 0
        strike=pulse([(0,0),(.25,-.42),(.44,.27),(.5,1),(.62,.78),(.875,.05),(1,0)]) if clip=='Attack' else 0
        hurt=pulse([(0,0),(.1875,1),(.625,-.135),(1,0)]) if clip=='Hit' else 0
        dying=u*u*(3-2*u) if clip=='Death' else 0
        eat=(np.sin(np.pi*u)**2)*(1-.24*np.cos(3*t)) if clip=='Eat' else 0
        breathe=np.sin(t)*(.014 if clip=='Idle' else .006) if clip!='Death' else 0*u
        step=np.sin(t)*walk
        d_trans,d_rots,d_scales={},{},{}
        for idx,(name,par,bindpos) in enumerate(bones):
            x,y,z=np.zeros((3,len(u)))
            if name=='Root':
                bob=(.024 if flying else .008)*np.sin(t)* (1 if clip in ('Walk','Run','Idle') else 0)
                bob+=walk*np.sin(t)**2*(.08 if f=='frog' else .016)+.024*alert+.018*hurt
                forward=.125*strike-.054*hurt
                tr=bindpos+span*np.column_stack((u*0,bob,np.zeros_like(u)+forward))
                if clip=='Death':d_trans[idx]=tr
                else:track(idx,'translation',tr)
                continue
            elif name=='Body':
                x+=3*walk+8*strike-10*hurt+9*eat-4*alert
                x*=np.sin(u*np.pi)**2 if walk else 1
                z+=step*3+8*hurt+4*dying
                if f=='fish':y+=np.sin(t)*(6+walk*8)
                if clip=='Death':
                    x+=dying*(12 if soft else 79 if f in ('folk','wingfolk','mer') else 19)
                    d_trans[idx]=bindpos-bones[0][2]+np.zeros((len(u),3))
                squash=breathe+.045*alert-.088*hurt-.048*eat-.04*strike-dying*(.75 if soft else .21)
                if f in ('ooze','frog','coil'):squash+=.115*step
                sc=np.column_stack((1-.41*squash,1+squash,1-.41*squash))
                if clip=='Death':d_scales[idx]=sc
                else:track(idx,'scale',sc)
            elif name=='Chest':
                x+=breathe*100+9*strike-11*hurt+9*eat
                y+=-step*9-16*strike+5*alert
            elif name=='Head' or name.startswith('Crown'):
                phase=int(name[-1])*1.37 if name.startswith('Crown') else 0
                y+=np.sin(t+phase)*(7 if clip=='Idle' else 2)-11*alert
                x+=3*np.sin(t+phase)+11*strike+22*eat-10*hurt+16*dying-10*alert
            elif name.startswith(('Arm','Hand')):
                side=1 if name.endswith('R') else -1
                x+=side*step*24-(48 if side>0 else 24)*strike-31*eat-19*alert+hurt*19
                z+=side*(3+6*alert+12*hurt+19*dying+2*np.cos(t))
                if name.startswith('Hand'):x*=.24;z*=.12
            elif name.startswith(('Leg','Foot','Stride','Paw')):
                alt=-1 if 'L' in name else 1
                phase=int(name[-1]) if name[-1].isdigit() else 0
                wave=alt*(-1)**phase*np.sin(t+phase*.14)
                if f=='frog':wave=np.sin(t)
                amt=16 if f in ('crawler','hydra') else 25
                x+=walk*amt*wave-10*dying
                if name.startswith(('Foot','Paw')):x+=-x+walk*amt*.54*np.maximum(0,alt*(-1)**phase*np.cos(t))
                if f=='crawler':z+=alt*walk*9*np.cos(t+phase*math.pi)
            elif name.startswith(('Wing','Tip')):
                side=1 if name.endswith('R') else -1
                z+=side*((17 if walk else 6)*np.sin(t*(2 if clip=='Run' else 1)-(.55 if name.startswith('Tip') else 0))+15*alert-18*dying-14*strike)
            elif name.startswith('Tail'):
                j=int(name[-1])
                y+=np.sin(t-j*.77)*(7+8*walk)+7*hurt
                x+=4*np.sin(t+j*.61)+6*strike
            elif name.startswith('Reach'):
                j=int(name[-1])
                x+=(7+5*walk)*np.sin(t+j*1.79)+(19 if f=='hydra' else -17)*strike+13*eat
                z+=8*np.cos(t+j)+(-1)**j*18*dying
                if f=='swarm':
                    delta=np.stack([np.sin(t+j),np.sin(t*2+j),np.cos(t+j)],axis=1)
                    tr=bindpos-bones[1][2]+delta*span*.046
                    if clip=='Death':d_trans[idx]=tr
                    else:track(idx,'translation',tr)
            elif name=='Lid':x+=-4*(1-np.cos(t))-38*eat-44*alert-47*strike+28*dying
            elif name=='Tongue':x+=14*np.sin(t)+38*strike-24*eat
            elif name in ('Core','Crest'):
                z+=np.sin(t+idx)*(.9+walk*5)+9*hurt
                x+=11*strike+7*eat+6*dying
            a,b,c=np.radians([x,y,z])*.5
            sx,sy,sz=np.sin([a,b,c])
            cx,cy,cz=np.cos([a,b,c])
            rot=np.stack((sx*cy*cz-cx*sy*sz,cx*sy*cz+sx*cy*sz,cx*cy*sz-sx*sy*cz,cx*cy*cz+sx*sy*sz),axis=1)
            if clip=='Death':d_rots[idx]=rot
            else:track(idx,'rotation',rot)
        if clip=='Death':
            if death_drop is None and lod0_skin is not None:
                death_drop=_death_drop(bones,d_trans,d_rots,d_scales,lod0_skin)
            drop=0.0 if death_drop is None else death_drop
            d_trans[1]=d_trans[1]+np.column_stack((u*0,dying*drop,u*0))
            for idx in range(len(bones)):
                if idx in d_trans:track(idx,'translation',d_trans[idx])
                if idx in d_scales:track(idx,'scale',d_scales[idx])
                if idx in d_rots:track(idx,'rotation',d_rots[idx])
    return death_drop

def author(key,span):
    f=family(key)
    death_drop=None
    for tier,suffix in enumerate(['','_lod1','_lod2']):
        filename=key+suffix+'.glb'
        doc,buf,points,triangles=read(source/'undercroft/models'/filename)
        if tier==0:
            allpos=np.concatenate(points)
            low=allpos.min(0)
            dim=np.ptp(allpos,axis=0)
            full_bones=rig(key,f,low,dim)
            bound=[bind(ps,ts,key,f,full_bones,low,dim) for ps,ts in zip(points,triangles)]
            used=set()
            for j,w in bound:
                used.update(np.unique(j[w>0]).tolist())
            bones,remap=prune_bones(full_bones,used)
            lut=np.zeros(len(full_bones),dtype='u1')
            for old,new in remap.items():lut[old]=new
            bound=[(np.where(w>0,lut[j],0).astype('u1'),w) for j,w in bound]
            active=len(used)
            lod0_skin=(allpos,np.concatenate([j for j,_ in bound]),np.concatenate([w for _,w in bound]))
        else:
            bound=[bind(ps,ts,key,f,bones,low,dim) for ps,ts in zip(points,triangles)]
            lod0_skin=None
        def add(arr,kind,target=None):
            buf.extend(bytes(-len(buf)%4))
            view=dict(buffer=0,byteOffset=len(buf),byteLength=arr.nbytes)
            if target:view['target']=target
            acc=dict(bufferView=len(doc['bufferViews']),componentType=5121 if arr.dtype.itemsize==1 else 5126,count=len(arr),type=kind)
            if kind=='SCALAR':acc.update(min=[float(arr.min())],max=[float(arr.max())])
            doc['bufferViews'].append(view)
            doc['accessors'].append(acc)
            buf.extend(arr.tobytes())
            return len(doc['accessors'])-1
        nodes=doc['nodes']
        nodes[0]['skin']=0
        doc['scenes'][0]['nodes']=[0,1]
        index={a:i+1 for i,(a,b,c) in enumerate(bones)}
        inv=np.tile(np.eye(4,dtype='<f4'),(len(bones),1,1))
        for i,(name,parent,pos) in enumerate(bones):
            offset=pos.copy()
            if parent:
                nodes[index[parent]].setdefault('children',[]).append(i+1)
                offset-=bones[index[parent]-1][2]
            nodes.append(dict(name=name,translation=offset.tolist()))
            inv[i,3,:3]=-pos
        doc['skins']=[dict(name='Rig',skeleton=1,joints=list(index.values()),inverseBindMatrices=add(inv,'MAT4'))]
        for prim,(joints,weights) in zip(doc['meshes'][0]['primitives'],bound):
            assert weights.min()>=0 and np.allclose(weights.sum(1),1)
            prim['attributes'].update(JOINTS_0=add(joints,'VEC4',34962),WEIGHTS_0=add(weights,'VEC4',34962))
        doc['animations']=[]
        death_drop=animate(doc,bones,f,key,add,span,lod0_skin=lod0_skin,death_drop=death_drop)
        doc['buffers'][0]['byteLength']=len(buf)
        raw=json.dumps(doc,separators=(',',':')).encode()
        raw+=b' '*(-len(raw)%4)
        (models/filename).write_bytes(struct.pack('<4sIII4s',b'glTF',2,len(raw)+len(buf)+28,len(raw),b'JSON')+raw+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
    return f,len(bones),active,dim

def prefab(key,name,span,cr,f,dim):
    w,h,d=dim
    mode='Predator'
    if key in 'mimic shrieker_fungus violet_fungus awakened_shrub awakened_tree'.split():mode='Ambush'
    elif cr=='0' or key in 'giant_rat deer pony elk draft_horse giant_goat giant_frog giant_badger rabbit'.split():mode='Timid'
    elif key in 'guard goblin_warrior hobgoblin_warrior goblin_boss warrior_infantry animated_armor skeleton'.split():mode='Guard'
    elif key in 'druid noble priest dryad centaur_trooper scout'.split():mode='Neutral'
    fly=f in ('wingfolk','wingbeast','bird','dragon','fish','ghost','relic') or key in ('darkmantle','swarm_of_bats','swarm_of_ravens','swarm_of_insects','swarm_of_piranhas')
    speed=0 if mode=='Ambush' else (1.15 if fly else .58 if f in ('plant','ooze','coil','tentacle') else .93)
    rank=float(cr) if '/' not in cr else 1/float(cr[-1])
    text='[gd_scene load_steps=6 format=3]\n\n[ext_resource type="Script" path="res://living/agent.gd" id="logic"]\n'
    for i,suf in enumerate(['','_lod1','_lod2']):
        text+=f'[ext_resource type="PackedScene" path="res://living/models/{key+suf}.glb" id="m{i}"]\n'
    text+=f"""
[sub_resource type="BoxShape3D" id="hull"]
size = Vector3({w*.58:.6f},{h*.84:.6f},{d*.64:.6f})

[node name="{name.replace(' ','')}" type="CharacterBody3D"]
script = ExtResource("logic")
span = {span}
species = "{name}"
archetype = "{f}"
temperament = {['Predator','Timid','Guard','Ambush','Neutral'].index(mode)}
hover = {str(fly).lower()}
stride = {speed}
max_health = {int(8+rank*14+span*4)}
power = {int(2+rank*3)}
floor_snap_length = {span*.11:.5f}
safe_margin = {min(span*.003,.003):.6f}

[node name="Body" type="CollisionShape3D" parent="."]
position = Vector3(0,{h*.42:.6f},0)
shape = SubResource("hull")
"""
    for i in range(3):
        text+=f'\n[node name="LOD{i}" parent="." instance=ExtResource("m{i}")]\n'
        if i:text+='visible = false\n'
    (target/(key+'.tscn')).write_text(text)
    return mode

if __name__=='__main__':
    with (pack/'Roster.csv').open('w',newline='') as out:
        report=csv.writer(out)
        report.writerow(['Species','CR','Span','Rig','Bones','Weighted','Behavior','Key'])
        for row in csv.DictReader((source/'Inventory.csv').open()):
            name=row['Species']
            key=name.replace("'","").lower().replace(' ','_')
            if sys.argv[1:] and key not in sys.argv[1:]: continue
            span=float(row['Span_m'])
            f,count,active,dim=author(key,span)
            mode=prefab(key,name,span,row['CR'],f,dim)
            report.writerow([name,row['CR'],span,f,count,active,mode,key])
