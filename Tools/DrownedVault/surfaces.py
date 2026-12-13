"""Object-space mapping and a shared painted surface atlas."""
import struct
import zlib

import numpy as np

from forms import palette


def tile(index, size=512, dirty=False):
    rng = np.random.default_rng(374+index)
    y,x = np.mgrid[0:size,0:size].astype('f')/size

    def noise(nx,ny=None):
        ny = ny or nx
        grid = rng.uniform(-1,1,(ny+1,nx+1)).astype('f')
        xx,yy = x*nx,y*ny
        i,j = xx.astype(int),yy.astype(int)
        a,b = xx-i,yy-j
        a,b = a*a*(3-2*a),b*b*(3-2*b)
        return ((1-a)*grid[j,i]+a*grid[j,i+1])*(1-b)+((1-a)*grid[j+1,i]+a*grid[j+1,i+1])*b

    def flecks(a,count,width,length,amount):
        for _ in range(count):
            half = int(rng.uniform(1,length))
            h = int(rng.uniform(1,width))
            cx,cy = rng.integers(0,size,2)
            box = np.s_[max(0,cy-h):cy+h+1,max(0,cx-half):cx+half+1]
            xx = (x[box]*size-cx)/half
            yy = (y[box]*size-cy)/h
            shape = xx*xx + (yy-xx*rng.uniform(-.7,.7))**2 < 1
            a[box] += shape*rng.uniform(-amount,.56*amount)

    dust = noise(110)*4+noise(45)*4+noise(11)*7
    if index==0:  # split slate, chipped marks and thin calcite veins
        a = 234+dust+noise(6)*12+noise(19)*6
        cracks = noise(5)+noise(13)*.31+noise(34)*.14+noise(93)*.043
        a -= (np.abs(cracks)<.024)*(noise(4)>.08)*41
        a += (np.abs(cracks-.041)<.022)*(noise(5)>.18)*19
        a += (noise(27)>.53)*8
        flecks(a,1180,3.6,6.1,48)
        flecks(a,76,4,20,25)
    elif index==1:  # layered grain and knots
        f = y*35 + noise(3,8)*.65 + noise(8,24)*.105 + .12*np.sin(25*x)
        for cx,cy in [(.22,.62),(.65,.24),(.81,.77),(.09,.12)]:
            r = ((x-cx)*8)**2+((y-cy)*21)**2
            f += np.exp(-r)*2.38
        a = 231+noise(4,61)*13+noise(6,22)*13+noise(31,130)*6
        a -= 37*np.maximum(0,np.sin(f*np.pi*2))**9
        a += 14*np.maximum(0,np.sin((f+.22)*np.pi*2))**8
        flecks(a,550,2,23,29)
    elif index==2:  # brushed and hammered metal
        a = 238+dust*.62+noise(14,9)*7+noise(8,129)*6
        a -= (np.abs(noise(4)+noise(14)*.116)<.045)*8
        flecks(a,345,1.6,23,31)
        flecks(a,390,2,3,23)
        a += 9*np.cos((x+y)*22)
    else:  # soft mottled brushwork
        a = 238+dust*.68+noise(5)*9+noise(21)*6
        flecks(a,600,3,4,19)
    if dirty:
        # Uneven mineral stains, water tracks, pitted cast iron and lichen.
        tide = noise(7,5)*.67+noise(18,13)*.32+noise(55)*.19+noise(123)*.11
        pits = noise(87)*.5+noise(16)*.44
        a += 17*noise(18,9) + 14*noise(49)
        a -= 52*(tide<-.16)+26*(tide<-.42)+58*(pits<-.49)
        a += 31*(tide>.21)*(tide<.29)
        a -= np.maximum(0,noise(38,3)+noise(113,9)*.51)*44
        flecks(a,1200,4,5,63)
    return np.clip(a,48 if dirty else 125,255).astype('u1')


def make_atlas(dirty=False):
    tiles = [tile(i,dirty=dirty) for i in range(4)]
    return np.block([tiles[:2],tiles[2:]])


def png(a):
    h,w = a.shape
    def chunk(name,buf):
        return struct.pack('>I',len(buf))+name+buf+struct.pack('>I',zlib.crc32(name+buf))
    payload = b''.join(b'\0'+row.tobytes() for row in a)
    return (b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,0,0,0,0))+
            chunk(b'IDAT',zlib.compress(payload,4))+chunk(b'IEND',b''))


def texcoords(p,normal,rgba,parts):
    # Planar mapping per dominant axis. Stone and timber details stay aligned within
    # each piece of masonry or board, including its coplanar bevel triangles.
    count = int(parts.max())+1
    lo = np.full((count,3),np.inf)
    hi = -lo
    np.minimum.at(lo,parts,p.min(1))
    np.maximum.at(hi,parts,p.max(1))
    local = p-lo[parts,None,:]
    extent = (hi-lo)[parts]
    order = np.array([[2,1],[0,2],[0,1]])[np.argmax(np.abs(normal),axis=1)]
    dims = np.take_along_axis(extent,order,axis=1)
    uvs = np.take_along_axis(local,order[:,None,:],axis=2)
    orientation = dims[:,1]>dims[:,0]
    dims[orientation] = dims[orientation,::-1]
    uvs[orientation] = uvs[orientation,:,::-1]
    zone = np.full(len(p),3)
    zone[rgba[:,3]==128] = 2
    for name in ['dark','slate','mist','stone','ash','soot','slag','basalt','wet','brick','kiln','marl','shale','oxide','rust']:
        zone[(rgba==palette[name]).all(1)] = 0
    for name in ['bark','cherry','oak','pine','root','mulch','rot']:
        zone[(rgba==palette[name]).all(1)] = 1
    minimum = np.array([1.21,.99,.58,.39])[zone]
    width = np.maximum(dims[:,0],minimum)
    height = np.maximum(dims[:,1],width*np.where(zone==1,.39,.86))
    norm = np.column_stack((width,height))
    offset = np.mod(parts[:,None]*[.382,.631],1)*(1-dims/norm)
    uv = uvs/norm[:,None,:]+offset[:,None,:]
    result = (np.column_stack((zone%2,zone//2))[:,None,:]+.026+uv*.948)*.5
    return result.astype('<f4')
