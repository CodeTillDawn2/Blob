"""Low-poly modelling primitives for the Drowned Vault. Dimensions are in metres."""
import math
import random
from contextlib import contextmanager
from dataclasses import dataclass, field
from math import sin, cos, pi, tau, sqrt

import numpy as np

# A trailing m indicates burnished metal, a trailing * a luminous surface.
swatches = """
ink 192135 iron 37455c-m steel 7e9aaa-m pewter bad0d0-m
brass d99540-m gold ffd779-m bronze 955027-m copper d46f48-m
slate 505b76 stone 75829b mist 9aa8bb ash c6c3bb dark 323952
oak 9a5235 cherry 713542 bark 532f30 pine cb8251 honey efad62
turq 288885 deep 185061 sea 4ac7ae mint 91e6b6 ice b9f8f4
jade 38da81 acid acf435-* lime e5ff86-* glow 45fff1-* sun ffb43f-* hot fff197-*
sky 55a0ec night 313976 blue 4755ab violet 9255d5 lilac c590ff-* dusk 623a85
wine 782645 red c33945 coral ff7055 fire ff5a29-* pearl fff1cc bone e6c797
sand d19d65 mud 745053 moss 67864d fern 9ec951 leaf 30574b
rose e45380 plum 943a78 pink ff9fc9-* black 100f22 white fffcf2
pitch 101718 soot 24292b slag 353f42 wet 445358 basalt 55605e zinc 75827c-m
brick 623e38 kiln 815442 marl 70594a shale 4a3f3e
scale 393432-m oxide 834936 rust ab623d verdigris 387169-m patina 518d7e-m
mulch 382b26 root 624633 reed 937044 rot 514131
duck 385344 bog 263b32 sedge 617735 olive 838743 spore b5b65a
tarn 193839-m slick 244647-m froth 698b74 sap b4a55a amber ff9c48-*
""".split()
palette = {}
for key, token in zip(swatches[::2], swatches[1::2]):
    palette[key] = (*bytes.fromhex(token[:6]), 255 if token.endswith('*') else 128 if token.endswith('m') else 0)
rocks = ['slate','stone','stone','mist']
woods = ['oak','oak','pine','cherry']
sides = (-1, 1)


@dataclass
class Piece:
    title: str
    role: str
    mass: float
    info: str
    polys: list = field(default_factory=list)
    boxes: list = field(default_factory=list)
    groups: list = field(default_factory=list)


items = []
lod = 0
rng = random.Random()
pick = rng.choice
rand = rng.uniform


def start(title, role='solid', mass=0, info=''):
    items.append(Piece(title, role, mass, info))
    rng.seed(title)


def hit(x,y,z,w,h,d):
    items[-1].boxes.append(((x,y,z),(w,h,d)))


def face(points,c):
    items[-1].polys.append((points,c))


@contextmanager
def pose(x=0,y=0,z=0,rx=0,ry=0,rz=0,s=1):
    """Transform a detail or assembly about its own local pivot, in degrees."""
    polys = items[-1].polys
    start_index = len(polys)
    yield
    a,b,c = map(math.radians,(rx,ry,rz))
    ca,sa,cb,sb,cc,sc = cos(a),sin(a),cos(b),sin(b),cos(c),sin(c)
    def transform(u,v,w):
        v,w = ca*v-sa*w,sa*v+ca*w
        u,v = cc*u-sc*v,sc*u+cc*v
        return x+s*(cb*u+sb*w), y+s*v, z+s*(cb*w-sb*u)
    for i in range(start_index,len(polys)):
        pts,col = polys[i]
        polys[i] = ([transform(*p) for p in pts],col)


def hoop(n=10,a=0):
    for i in range(n):
        t = tau*i/n+a
        yield cos(t),sin(t)


def join(rings,c,cap=True,closed=False):
    base = len(items[-1].polys)
    if cap:
        face(rings[0],c)
        face(rings[-1][::-1],c)
    if closed:
        rings = rings + [rings[0]]
    for lo,hi in zip(rings,rings[1:]):
        for j in range(len(lo)):
            face((lo[j-1],hi[j-1],hi[j],lo[j]),c)
    items[-1].groups.append((base,len(items[-1].polys)))


def box(x,y,z,w,h,d,c,b=.035):
    if lod==2 or min(w,h,d)<(.14 if lod else .021):
        # Preserve the coloured face of tiny inlays without subpixel chamfers.
        join([[(x+i*w/2,y+a*h/2,z+j*d/2) for i,j in
               [(-1,-1),(1,-1),(1,1),(-1,1)]] for a in sides],c)
        return
    b = min(b,min(w,h,d)*.29)
    def loop(v,r):
        u,t = w/2-r,d/2-r
        k = b-r*.7
        return [(x+i,v+y,z+j) for i,j in
                [(-u+k,-t),(u-k,-t),(u,-t+k),(u,t-k),(u-k,t),(-u+k,t),(-u,t-k),(-u,-t+k)]]
    if lod==1:
        join([loop(-h/2,0),loop(h/2,0)],c)
    else:
        join([loop(-h/2,b),loop(-h/2+b,0),loop(h/2-b,0),loop(h/2,b)],c)


def lathe(x,y,z,profile,c,n=12,depth=1,closed=False):
    if lod and n>8:
        n = max(8,round(n*.71)) if lod==1 else max(6,round(n*.48))
    if lod==2 and n==7:
        n = 5
    circle = list(hoop(n,pi/n))
    rings = [[(x+u*r,y+h,z+v*r*depth) for u,v in circle] for h,r in profile]
    join(rings,c,not closed,closed)


def drum(x,y,z,r,h,c,n=12,top=None,b=.015,depth=1):
    t = r if top is None else top
    if lod or (h<.033 and r<.1):
        lathe(x,y,z,[(-h/2,r),(h/2,t)],c,n,depth)
        return
    k = min(b,h*.20,min(r,t)*.25)
    # Maintain the taper on shorter bevels.
    a = k*(t-r)/h
    lathe(x,y,z,[(-h/2,r-k),(-h/2+k,r+a),(h/2-k,t-a),(h/2,t-k)],c,n,depth)


def ball(x,y,z,r,c,sy=1,sz=1,n=10,l=6,l2=None):
    if lod:
        if lod==1:
            n = min(n,6)
            l = min(l,4)
        else:
            floor = l2 if l2 is not None else (3 if r >= .135 and n >= 8 else 2)
            n = min(n,6 if floor >= 3 else 5)
            l = min(l,floor)
    lathe(x,y,z,[(sy*r*sin(pi*(j/l-.5)),r*cos(pi*(j/l-.5))) for j in range(l+1)],c,n,sz)


def ring(x,y,z,r,t,c,n=16,depth=1):
    lathe(x,y,z,[(v*t,r+u*t) for u,v in hoop((6,4,3)[lod])],c,n,depth,True)


def wheel(x,y,z,r,t,c,n=16):
    with pose(x,y,z,rx=90):
        ring(0,0,0,r,t,c,n)


def disc(x,y,z,r,d,c,n=12):
    with pose(x,y,z,rx=90):
        drum(0,0,0,r,d,c,n)


def rod(p,q,r,c,t=None,n=7):
    n = min(n,(n,4,3)[lod])
    if t is None:
        t = r
    dx,dy,dz = [b-a for a,b in zip(p,q)]
    length = math.hypot(dx,dy,dz)
    planar = math.hypot(dx,dz)
    i,j,k = (dz/planar,0,-dx/planar) if planar > 1e-8 else (1,0,0)
    u,v,w = (j*dz-k*dy)/length,(k*dx-i*dz)/length,(i*dy-j*dx)/length
    cross = [(i*a+u*b,j*a+v*b,k*a+w*b) for a,b in hoop(n)]
    join([[(x+f*a,y+f*b,z+f*d) for a,b,d in cross] for (x,y,z),f in [(p,r),(q,t)]],c)


def path(points,r,c,n=7):
    for a,b in zip(points,points[1:]):
        rod(a,b,r,c,n=n)
    for p in points[1:-1]:
        ball(*p,r*1.015,c,n=n,l=4)


def prism(outline,z,d,c):
    """Extrude a convex front silhouette. The outline can have either winding."""
    area = sum(a*v-b*u for (a,b),(u,v) in zip(outline,outline[1:]+outline[:1]))
    if area>0:
        outline = outline[::-1]
    join([[(x,y,z+a*d*.5) for x,y in outline] for a in sides],c)


def jewel(x,y,z,r,c):
    with pose(x,y,z,rx=90):
        lathe(0,0,0,[(-.28*r,.71*r),(0,r),(.59*r,r*.45)],c,6)


def seal(x,y,z,r,c='glow'):
    disc(x,y,z,r*1.08,r*.25,'bronze',8)
    disc(x,y,z+r*.15,r*.9,r*.14,'ink',8)
    wheel(x,y,z+.24*r,r*.83,r*.085,'gold',8)
    jewel(x,y,z+.28*r,.57*r,c)


def studs(x,y,z,w,h,r=.028,c='gold'):
    for i in sides:
        for j in sides:
            disc(x+i*w/2,y+j*h/2,z,r,r*.78,c,6)


def data(item,reference=None):
    """Produce flat-shaded triangles with baked colour variation and contact gradients."""
    from surfaces import texcoords
    tris,colors,parts = [],[],[]
    ids = np.arange(len(item.polys))
    for start,end in item.groups:
        ids[start:end] = start
    for part,(pts,c) in zip(ids,item.polys):
        for j in range(2,len(pts)):
            tris.append((pts[0],pts[j-1],pts[j]))
            colors.append(palette[c])
            parts.append(part)
    p = np.asarray(tris)
    a = np.asarray(colors)
    normal = np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
    length = np.linalg.norm(normal,axis=1)
    keep = length > 1e-10
    p,a,normal = p[keep],a[keep],normal[keep]/length[keep,None]
    uv_scale = 40.0 if max(np.ptp(p,axis=(0,1)))<.08 else 1.0
    uv = texcoords(p*uv_scale,normal,a,np.asarray(parts)[keep])
    lo,hi = p.min((0,1)),p.max((0,1))
    level = (p[:,:,1]-lo[1])/(hi[1]-lo[1])
    # A cool shadow tint, warm chamfers and subtle chisel marks.
    dapple = .025*np.sin(np.dot(normal,[36,12,47]) + p.mean(axis=1).sum(axis=1)*4)
    light = (.8 + .19*np.sqrt(level) + .105*normal[:,1,None] + dapple[:,None])
    rgb = a[:,None,:3]*light[:,:,None]*1.066 + (1-level[:,:,None])*[0,2,8]
    rgba = np.broadcast_to(a[:,None,:],(*p.shape[:2],4)).copy()
    rgba[:,:,:3] = np.minimum(255,rgb)
    if reference is None:
        item.pivot = (hi+lo)/2
        item.factor = item.meal_span / max(hi-lo) if hasattr(item,'meal_span') else 1
    center = item.pivot if reference is None else reference.pivot
    if item.role in ('food','relic'):
        p -= center
        p *= (reference or item).factor
        lo,hi = p.min((0,1)),p.max((0,1))
    if not item.boxes and item.role!='detail':
        # One box per mobile body. Let whiskers, wings, legs and tails overlap
        # harmlessly. BlobBody_Solid expects one BoxCollider on each edible root.
        fit = {
            'Basil Snail': (.78,.87,.78), 'Thimble Crab': (.61,.86,.68),
            'Catacomb Bat': (.34,.86,.82), 'Lantern Toad': (.81,.95,.82),
            'Burrow Mouse': (.61,.89,.77), 'Violet Millipede': (.69,.81,.87),
            'Mossback Tortoise': (.87,.91,.84), 'Puffcap Imp': (.79,.87,.75),
            'Pearl Skitter': (.59,.91,.75), 'Candle Drakeling': (.53,.82,.69)
        }.get(item.title,(.95,1,.95))
        size = (hi-lo)*fit
        origin = (lo+hi)/2
        origin[1] = lo[1]+size[1]/2
        item.boxes.append((origin,size))
    return p.astype('<f4'),normal.astype('<f4'),rgba.astype('u1'),uv
