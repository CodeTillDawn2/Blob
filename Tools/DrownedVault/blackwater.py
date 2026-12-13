"""Blackwater. Wet brickwork, flooded infrastructure and obstructed pipework."""
from forms import *
import forms

def quality():
    return forms.lod


def leaf(tri,c,offset=.005):
    face(tri,c)
    p0,p1,p2=tri
    ux,uy,uz=p1[0]-p0[0],p1[1]-p0[1],p1[2]-p0[2]
    vx,vy,vz=p2[0]-p0[0],p2[1]-p0[1],p2[2]-p0[2]
    nx,ny,nz=uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx
    d=sqrt(nx*nx+ny*ny+nz*nz)
    if d>1e-10:
        s=-offset/d
        face([(x+nx*s,y+ny*s,z+nz*s) for x,y,z in tri[::-1]],c)
    else:
        face(tri[::-1],c)


def vine(x,y,z,h,sway=.13):
    # Winding tapered tendrils, opposing leaves and secondary root hairs.
    pts=[(x+sway*h*sin(k*1.7),y-k*h/6,z+.045*h*sin(k*1.3)) for k in range(7)]
    q=quality()
    step = 2 if q==2 else 1
    for k in range(0,6,step):
        pt=pts[k]
        rod(pt,pts[k+step],h*(.037-.004*k),'root' if k<3 else 'bog',h*(.033-.004*k),5)
        for s in sides:
            if q==2 and s==1:
                continue
            with pose(*pt,rz=53*s+sin(k*8)*19,ry=22*s,s=h*(.236-k*.019)):
                a,b,t=(0,0,0),(.02,-1,.23),(0,-.51,.27)
                c=pick(['sedge','fern','olive','moss'])
                for sign in sides:
                    l=(sign*.46,-.42,.12)
                    tris=[[a,l,t],[t,l,b]] if q==0 else [[a,l,b]]
                    for tri in tris:
                        leaf(tri,c)
                if q==0:
                    rod(a,t,.026,'olive',.013,4)
        if not q and k%2==0:
            rod(pt,(pt[0]-.12*h,pt[1]-.32*h,pt[2]+.035*h),.008*h,'reed',.002*h,4)


def thicket(x,y,z,r):
    # Broad folded leaves and wilted tips jut out of the wet mass.
    q=quality()
    for i in range((13,7,4)[q]):
        with pose(x,y,z,ry=24*sin(i*3.13+2),rz=i*137,rx=29+sin(i*71)*31,s=r*(.68+.31*sin(i*21))):
            c=['olive','sedge','moss','duck','fern','sedge'][i%6]
            a,b,t=(0,0,0),(0,.56,.25),(.09,1,.123)
            for s in sides:
                m=(s*.157,.424,.133)
                l=(s*.126,.702,.121)
                tris=[(a,b,m),(b,l,m),(b,t,l)] if q==0 else [(a,b,m),(b,t,m)] if q==1 else [(a,t,m)]
                for pts in tris:
                    leaf(pts,c)
            if not q:
                rod(a,b,.021,'olive',.009,4)


def mat(x,y,z,r,count=9):
    for i in range(count):
        a = rand(-.8,.8)
        b = rand(-.44,.44)
        f = rand(.15,.39)*r
        c = pick(['bog','duck','sedge','bog','olive'])
        if i%(1,2,3)[quality()]==0:
            ball(x+a*r,y,z+b*r,f,c,.54,.91,n=7,l=4)
            if quality()==0:
                for j in range(2):
                    rod((x+a*r,y,z+b*r),(x+(a+.15*j)*r,y+f*1.08,z+b*r+.1*r),f*.077,'sedge',f*.009,4)


def tangle(x,y,z,r):
    for j in range((8,5,3)[quality()]):
        with pose(x,y,z,rz=j*38,s=r):
            y0=(-.43+j*.13)
            pts=[(-.97,y0,0),(-.53,y0+.18,.11),(-.16,y0-.14,.17),(.25,y0+.17,.13),(.98,y0-.23,0)]
            for k in range(4):
                rod(pts[k],pts[k+1],.089-.013*k,'root' if j%2 else 'rot',.083-.015*k,6)
    mat(x,y-r*.26,z+.13*r,r*.82)
    thicket(x-r*.436,y+r*.082,z+.266*r,r*.91)
    thicket(x+r*.313,y-r*.25,z+.292*r,r*.69)
    for i in [-.53,-.05,.48]:
        vine(x+r*i,y+r*.54,z+.18*r,r*(1.04-.62*i))


def seep(x,y,z,w,h):
    if quality()==2:
        return
    for j in range(7 if not quality() else 3):
        u=x+w*(j/7-.5)
        length=h*rand(.26,1)
        a=w*rand(.006,.028)
        c=pick(['bog','tarn','soot','duck'])
        prism([(u-a,y),(u+a,y),(u+a*.62,y-length*.4),(u,y-length)],z,.009,c)
        if quality()==0:
            ball(u,y-length,z,.011,'froth',1.46,n=5,l=4)


def bricks(x,y,z,w,h,rows,cols,d=.42):
    box(x,y+h*.5,z,w-.025,h-.013,d*.86,'soot')
    for j in range(rows):
        sizes = [1]*cols if j%2==0 else [.5]+[1]*(cols-1)+[.5]
        left=x-w/2
        for part in sizes:
            dx=part*w/cols
            col=pick(['brick','kiln','marl','shale','shale']) if j>0 else pick(['bog','wet','soot'])
            box(left+dx/2,y+(j+.5)*h/rows,z,dx-.009,h/rows-.013,d,col,.024)
            left+=dx


def collar(x,y,z,r):
    with pose(x,y,z,rx=90,s=r):
        lathe(0,0,0,[(-.14,1),(.14,1),(.14,.726),(-.14,.726)],'scale',16,closed=True)
        ring(0,.12,0,.93,.056,'oxide')
        ring(0,.138,0,.742,.029,'verdigris')
        if quality()<2:
            for i,(u,v) in enumerate(hoop(12)):
                drum(.857*u,.163,.857*v,.064,.091,'rust' if i%3 else 'zinc',6)


def pipe(x,y,z,r,depth):
    with pose(x,y,z,rx=90):
        lathe(0,0,0,[(-depth*.5,.842*r),(depth*.5,.842*r),(depth*.5,r*.736),(-depth*.5,r*.736)],
              'verdigris',16,closed=True)
    for s in sides:
        collar(x,y,z+s*(depth/2-r*.15),r)


def bars(y,h,w,z):
    for j in range(9):
        x=w*(j-4)*.119
        drum(x,y+h/2,z,.037,h,'scale' if j%2 else 'oxide',7)
    for v in [y+.136,y+h*.8]:
        box(0,v,z,w,.087,.12,'slag')
        if quality()<2:
            for j in range(5):
                disc((j-2)*w*.21,v,z+.064,.032,.024,'rust',6)


def sewer():
    start('Blackwater Course',info='2 m wet brick wall with algae at the waterline.')
    bricks(0,0,0,2,2,7,4)
    for y in [.134,1.914]:
        box(0,y,0,2,.185,.512,'wet')
    seep(-.23,1.841,.22,1.4,1.08)
    vine(-.633,1.99,.31,1.21)
    vine(-.423,1.98,.31,.75)
    mat(-.52,1.992,.173,.38)
    thicket(-.52,1.953,.265,.412)
    mat(.45,.211,.244,.426)
    hit(0,1,0,2,2,.47)

    start('Sump Arch',info='Walkable 1.6 m arch. Roots cling to the shoulders.')
    for s in sides:
        x=s*1.05
        bricks(x,0,0,.499,1.65,6,1,.644)
        hit(x,.825,0,.50,1.65,.642)
    for j in range(13):
        a,b=(j+.01)*pi/13,(j+.991)*pi/13
        prism([(r*cos(t),1.65+r*sin(t)) for r,t in [(.8,a),(1.291,a),(1.291,b),(.8,b)]],
              0,.69,pick(['wet','shale','basalt','slag']))
        x=(j-6)*.196
        lo,hi = sqrt(max(0,.64-x*x)),sqrt(1.69-x*x)
        hit(x,1.65+(hi+lo)/2,0,.196,hi-lo,.64)
    for x,h in [(-1.13,1.16),(-.996,.74),(-.83,.411),(.958,.49)]:
        vine(x,1.65+sqrt(1.53-x*x),.416,h,.073)
    mat(-.771,2.556,.24,.443)
    thicket(-.947,2.439,.364,.426)
    mat(1.053,.075,.3,.36)

    start('Fouled Outfall',info='Blocked pipe end for a dead end. The root plug is solid.')
    pipe(0,.759,0,.76,1.47)
    disc(0,.759,.533,.557,.057,'pitch',16)
    tangle(0,.752,.723,.583)
    seep(.045,.519,.836,.751,.416)
    hit(0,.744,0,1.35,1.488,1.456)

    start('Open Culvert',info='A 0.84 m nominal bore. Moss and roots stay outside the throat.')
    pipe(0,.596,0,.59,2)
    for i in range(10):
        x=(i-4.5)*.116
        a,b=sqrt(max(0,.42**2-x*x)),sqrt(.59**2-x*x)
        for s in sides:
            hit(x,.596+s*(a+b)/2,0,.116,b-a,2)
    mat(-.131,1.144,.803,.317)
    thicket(-.236,1.132,.873,.228)
    for s in sides:
        vine(.554*s,.809,1.001,.513,.068)
    ring(0,.031,.987,.306,.014,'froth',12,.36)
    ball(0,.02,1.059,.538,'tarn',.046,1.01)

    start('Choked Sluice',info='A blocked gate with a knot of reeds and trapped driftwood.')
    for s in sides:
        bricks(s*.988,0,0,.39,2.23,7,1,.606)
    bars(0,2.107,1.61,0)
    box(0,2.143,0,2.439,.246,.65,'slag')
    tangle(-.131,.62,.14,.78)
    mat(.48,.149,.181,.599)
    thicket(.631,2.146,.362,.591)
    vine(.533,2.224,.37,.779)
    vine(.76,2.241,.37,.419)
    hit(0,1.12,0,2.306,2.24,.325)

    start('Weeping Sill',info='Flatten through a 0.24 m opening under a rusted blade.')
    for s in sides:
        bricks(s*1.106,0,0,.387,1.92,6,1,.57)
        hit(s*1.106,.96,0,.387,1.92,.57)
    box(0,1.089,0,1.826,1.698,.229,'slag')
    for i in range(7):
        box(.261*(i-3),1.086,.119,.072,1.63,.053,'scale')
    for y in [.338,1.811]:
        box(0,y,.108,1.84,.163,.176,'oxide')
        if not quality():
            for i in range(6):
                disc((i-2.5)*.315,y,.206,.042,.03,'rust',6)
    seep(-.159,1.726,.149,1.25,.983)
    vine(-.763,1.947,.264,1.35)
    vine(-.488,1.948,.247,.977)
    mat(-.622,1.948,.118,.372)
    thicket(-.486,1.891,.221,.329)
    hit(0,1.092,0,1.826,1.704,.277)

    start('Blackwater Grating',info='2 m floor tile. Solid underfoot with roots jammed through the grate.')
    box(0,-.183,0,2,.124,2,'pitch')
    for s in sides:
        box(s*.927,-.087,0,.146,.174,2,'wet')
        box(0,-.087,s*.928,1.719,.174,.143,'basalt')
    for i in range(11):
        box(.158*(i-5),-.071,0,.097,.124,1.773,'scale' if i%3 else 'oxide')
    for s in sides:
        box(0,-.06,.544*s,1.812,.12,.087,'rust')
    with pose(-.48,.021,-.35,rx=-90,s=.55):
        tangle(0,0,0,.712)
    mat(.589,.014,.706,.245)
    hit(0,-.118,0,2,.236,2)

    start('Silted Towpath',info='2 m floor tile with a stained central drainage seam.')
    for i in range(4):
        for s in sides:
            box(s*.536,-.137,(i-1.5)*.5,.927,.274,.493,pick(['basalt','slag','wet','shale']))
    box(0,-.044,0,.15,.03,2,'tarn')
    for j in range(6):
        box(0,-.021,j*.361-.907,.172,.026,.041,'oxide')
    for i in range((27,12,4)[quality()]):
        x,z=rand(-.93,.93),rand(-.907,.907)
        ball(x,.001,z,rand(.037,.156),'bog',.042,.653,n=7,l=4)
    mat(-.732,.013,-.66,.214)
    hit(0,-.137,0,2,.274,2)

    start('Devils Ladder',info='Wet iron rungs set into a wall. Climbing surface supplied by the wall.')
    bricks(0,0,0,1.462,2.84,9,3)
    for s in sides:
        rod((s*.362,.115,.412),(s*.362,2.901,.412),.056,'scale')
        for j in range(3):
            rod((s*.362,.329+1.09*j,.2),(s*.362,.329+1.09*j,.415),.061,'oxide')
    for i in range(9):
        rod((-.362,.257+i*.305,.414),(.362,.257+i*.305,.414),.036,'rust' if i%3==0 else 'zinc')
    seep(-.31,2.794,.219,.687,2)
    vine(-.429,2.876,.496,1.421)
    vine(-.249,2.752,.51,.751)
    thicket(-.38,2.622,.505,.572)
    hit(0,1.42,.047,1.46,2.84,.521)

    start('Sewer Straits',info='A 0.20 m gap between wet brick piers. The thick roots stay to the sides.')
    for s in sides:
        bricks(s*.694,0,0,1.186,2.355,8,2,.845)
        hit(s*.694,1.178,0,1.186,2.355,.845)
        seep(s*.739,2.206,.43,.89,1.458)
        vine(s*.437,2.379,.488,.811+.352*s)
        mat(s*.557,2.366,.336,.401)

    start('Scum Pool','cover',info='Stealth puddle with floating scum and reeds. Place on a solid floor.')
    ball(0,.011,0,1.273,'tarn',.014,.755,n=18)
    for i in range((21,11,5)[quality()]):
        a,r=rand(0,tau),rand(.447,1.06)
        ball(r*cos(a),.029,r*.714*sin(a),rand(.061,.176),pick(['bog','duck','slick']),.03,.634,n=7,l=4)
    mat(-.839,.04,-.35,.429)
    thicket(-.846,.068,-.312,.424)
    mat(.749,.027,.419,.306)
    for j in range((6,3,1)[quality()]):
        ring(rand(-.578,.549),.033,rand(-.303,.385),rand(.059,.166),.006,'froth',11,.798)
    hit(0,.378,0,2.096,.765,1.37)

    start('Iron Throat',info='Silt-clogged street inlet. Flat tile with a closed drain.')
    box(0,-.123,0,1.487,.236,1.488,'shale')
    drum(0,.009,0,.599,.047,'pitch',18)
    for j in range(-4,5):
        box(j*.121,.046,0,.061,.051,2*sqrt(.538**2-(j*.121)**2),'oxide' if j%2 else 'scale')
    ring(0,.058,0,.577,.061,'rust',18)
    mat(.357,.072,-.343,.304)
    with pose(.142,.07,-.236,rx=-90):
        tangle(0,0,0,.34)
    hit(0,-.101,0,1.488,.282,1.488)

    start('Reed Jam','detail',info='A bank of dead reeds, warped roots and snagged cloth.')
    for i in range((23,13,7)[quality()]):
        x,z=rand(-.534,.534),rand(-.293,.293)
        d=rand(-.47,.47)
        rod((x,.018,z),(x+d,rand(.239,.987),z+.227),.033,pick(['reed','root','sedge']),.009,5)
    mat(.06,.069,0,.61)
    tangle(-.104,.364,.117,.451)

    start('Rotten Sewer Steps',info='Five rises of 0.18 m. Moss grows along one edge.')
    for i in range(5):
        z=.72-i*.36
        h=(i+1)*.18
        box(0,h/2,z,1.688,h,.36,pick(['wet','basalt','shale']))
        box(0,h-.064,z+.172,1.671,.068,.039,'slag')
        hit(0,h/2,z,1.688,h,.36)
        mat(-.687,h,z,.174,5)
        seep(.445,h-.022,z+.182,.613,.143)

    start('Scavenger Raft',info='A low platform made of swollen planks and discarded hoops.')
    for j in range(6):
        box(0,.211,.232*(j-2.5),rand(1.71,1.977),.139,.224,pick(['root','rot','mulch']))
    for s in sides:
        box(.537*s,.074,0,.133,.148,1.451,'mulch')
        box(.537*s,.28,0,.098,.032,1.351,'oxide')
    mat(.582,.307,-.369,.39)
    with pose(-.341,.314,.275,rx=-90):
        wheel(0,0,0,.277,.027,'rust')
        vine(.121,.159,.067,.572)
    hit(0,.14,0,1.817,.28,1.354)

    start('Drowned Spindle',info='Corroded wheel overgrown with bindweed. Static set dressing.')
    collar(0,.799,0,.372)
    drum(0,.431,-.053,.148,.862,'verdigris')
    drum(0,.093,-.053,.318,.186,'scale')
    wheel(0,.862,.261,.462,.06,'oxide')
    for u,v in hoop(6):
        rod((0,.862,.255),(.458*u,.862+.458*v,.255),.029,'rust')
    disc(0,.862,.159,.093,.336,'zinc',6)
    vine(.319,1.212,.354,.882)
    vine(.211,1.282,.368,.429)
    mat(-.061,.132,.088,.311)
    thicket(.28,1.171,.359,.269)
    hit(0,.457,-.061,.296,.914,.313)
    hit(0,.856,.206,.936,.927,.209)

    start('Fungal Seep',info='Split brickwork with pale shelf fungus and a damp root curtain.')
    bricks(0,0,0,1.794,1.61,6,4)
    seep(-.121,1.531,.228,1.441,1.198)
    for i in range(8):
        x,y=sin(i*4)*.36,.237+i*.129
        r=.137+.059*cos(i*3)
        ball(x,y,.237,r,'root',.331,1.17,n=9)
        ball(x,y-.031,.264,r*.893,'sap',.171,1.122,n=9)
    mat(-.479,.047,.313,.49)
    thicket(-.476,.109,.31,.46)
    vine(.534,1.603,.296,1.235)
    hit(0,.805,0,1.794,1.61,.42)

    start('Leaking Collector',info='A rusting catch tank with a blocked service nozzle.')
    drum(0,.849,0,.617,1.688,'verdigris',14,.568)
    for y,r in [(.149,.628),(.817,.611),(1.552,.59)]:
        ring(0,y,0,r,.059,'scale',14)
        if quality()<2:
            for u,v in hoop(12):
                ball((r+.048)*u,y,(r+.048)*v,.035,'rust',n=6,l=4)
    disc(0,.927,.582,.268,.332,'pitch')
    collar(0,.927,.762,.353)
    tangle(0,.911,.814,.248)
    seep(.05,.84,.634,.393,.683)
    mat(-.207,1.688,.231,.372)
    thicket(-.247,1.699,.236,.494)
    vine(-.421,1.706,.51,1.141)
    hit(0,.839,0,1.112,1.678,1.112)

    start('Root Ceiling','detail',info='Anchor at the ceiling. Roots hang down into the channel.')
    box(0,-.045,0,1.431,.09,.596,'mulch')
    for i in range(7):
        vine(-.59+i*.199,-.047,cos(i*3)*.192,1.036+.563*sin(i*2))
    mat(0,-.11,0,.582)
    thicket(.233,-.111,.211,.522)

    start('Mire Spillway',info='A 2 m open channel. Reeds catch on the banks.')
    box(0,.102,0,1.814,.204,2,'slag')
    box(0,.199,0,1.534,.047,2,'slick')
    hit(0,.112,0,1.814,.224,2)
    for s in sides:
        for i in range(4):
            box(s*.782,.266,i*.5-.75,.257,.524,.493,pick(['basalt','wet','shale']))
        hit(s*.782,.265,0,.257,.53,2)
        mat(s*.593,.242,s*.36,.258)
        thicket(s*.609,.26,s*.31,.28)
        vine(s*.746,.483,.901,.382)
    for i in range((16,8,3)[quality()]):
        x,z=rand(-.553,.553),rand(-.8,.8)
        box(x,.224,z,.018,.006,rand(.043,.339),pick(['froth','tarn','duck']))
