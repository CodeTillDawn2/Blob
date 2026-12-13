"""Drip Basin props. Work in centimetres inside pose(s=.01). Physics stays in metres."""
from forms import *
import forms


def bead(x,y,z,r):
    ball(x,y+r*.46,z,r,'sea',.69,.96)
    if forms.lod<2:
        ball(x-.32*r,y+.96*r,z+.45*r,.17*r,'ice',.54,1.49,n=7,l=4)
        ball(x+.24*r,y+.75*r,z+.77*r,.064*r,'white',n=6,l=4)
    if not forms.lod:
        ring(x,y+.04*r,z,.84*r,.043*r,'mint',13)


def specks(x,z,r,count):
    for i in range(count):
        a,b,h = rand(-r,r),rand(-r*.66,r*.66),rand(.028,.083)
        color = pick(['slate','stone','mist','mud'])
        if i % (1,2,6)[forms.lod]==0:
            drum(x+a,h*.37,z+b,h,h,color,5,h*.62)


def sewer_floor():
    start('Condensation Pearls','detail',info='A trail of floor droplets. The largest bead is about 3 mm tall.')
    with pose(s=.01):
        for x,z,r in [(-.52,.08,.29),(.19,-.13,.16),(.61,.12,.092),(.84,-.05,.05),(.39,.31,.063)]:
            bead(x,0,z,r)

    start('Brick Spall','detail',info='A flake of fired brick in wet grit.')
    with pose(s=.01):
        for x,z,r in [(-.24,-.062,.64),(.52,.237,.27),(.64,-.228,.16)]:
            drum(x,r*.238,z,r,.481*r,'oak',5,r*.681,depth=.716)
            if not forms.lod:
                drum(x,r*.483,z,r*.568,.018,'pine',5,depth=.69)
        specks(0,0,1,31)

    start('Drain Moss','detail',info='A cluster of low moss with coppery spore stalks.')
    with pose(s=.01):
        for i in range(14):
            x,z,h = rand(-.61,.61),rand(-.339,.339),rand(.19,.49)
            if forms.lod==2 and i%2:
                continue
            ball(x,.058,z,.156,'leaf',.64,n=8,l=4)
            rod((x,.047,z),(x+.081,h,z),.028,'fern',.011)
            ball(x+.081,h,z,.055,'honey' if i%3==0 else 'moss',1.56,n=7,l=4)
        if not forms.lod:
            bead(.23,.12,.31,.086)

    start('Lost Rivet',info='A loose-looking fixed brass rivet. A low climbing step.')
    with pose(s=.01):
        drum(0,.157,0,.291,.314,'scale',8)
        drum(0,.391,0,.477,.177,'oxide',8,.367)
        if forms.lod<2:
            drum(0,.487,0,.261,.021,'rust',8)
            box(0,.504,0,.418,.014,.064,'bark')
        if not forms.lod:
            for u,v in hoop(8):
                ball(.351*u,.469,.351*v,.019,'gold',n=6,l=4)
    hit(0,.0025,0,.0075,.005,.0075)

    start('Frayed Twine','detail',info='Hemp strands caught on a damp ledge.')
    with pose(s=.01):
        for i in range(3):
            pts = []
            for j in range(0,19,(1,2,3)[forms.lod]):
                a=j*.57+tau*i/3
                pts.append((j*.163-1.45,.126+.06*cos(a),.126*sin(j*.28)+sin(a)*(.067+.039*max(0,j-14))))
            path(pts,.052,['sand','honey','pine'][i],5)
        if not forms.lod:
            for j in range(5):
                rod((1.22,.096,0),(1.69,.032,j*.11-.34),.012,'bone',.004)

    start('Sludge Mite','food',.00000008,info='Starter morsel. Approximately 5 mm across.')
    with pose(s=.01):
        ball(0,.123,0,.154,'coral',.77,1.21)
        ball(0,.122,.127,.122,'wine',.82)
        for s in sides:
            for j in range(3):
                z=.097*(j-1)
                path([(s*.114,.094,z),(s*.189,.101,z*1.296),(s*.239,.009,z*1.62)],.012,'bark',5)
            ball(s*.054,.143,.229,.041,'ink',n=8)
            if not forms.lod:
                ball(s*.054,.161,.264,.011,'ice',n=6,l=4)
                for j in range(3):
                    ball(.064*s,.222-.01*j,-j*.046,.019,'honey',.51,n=6,l=4)

    start('Gutter Grub','food',.00000014,info='Soft larva in the seam of a course of bricks.')
    with pose(s=.01):
        for j in range(7):
            z=j*.098-.3
            x=.066*sin(j*.794)
            ball(x,.119,z,.114,'sand' if j==6 else 'bone',.965,1.11)
            for s in sides:
                if forms.lod<2:
                    ball(x+s*.083,.044,z,.033,'pine',n=6,l=4)
        for s in sides:
            ball(x+.051*s,.143,.382,.021,'ink',n=7)
            rod((x+.056*s,.201,.32),(x+.089*s,.269,.36),.012,'oak',.007)
        if not forms.lod:
            for j in range(4):
                ball(.066*sin(j*.794),.223,j*.098-.3,.026,'honey',.59,n=6,l=4)

    start('Sewer Springtail','food',.00000028,info='A pale, long-antennaed scavenger.')
    with pose(s=.01):
        for j in range(5):
            ball(0,.16,j*.131-.31,.168-.012*abs(2-j),'turq' if j%2 else 'mint',.84)
        ball(0,.183,.32,.153,'sea')
        for s in sides:
            for j in range(3):
                z=j*.147-.151
                path([(s*.114,.15,z),(s*.211,.199,z),(s*.278,.017,z*.98)],.018,'deep',6)
            ball(.098*s,.236,.424,.043,'ink')
            path([(.061*s,.269,.364),(.183*s,.417,.483),(.239*s,.391,.698)],.012,'turq')
            ball(.239*s,.391,.698,.027,'gold',n=7,l=4)
            if not forms.lod:
                for j in range(4):
                    rod((.101*s,.25,j*.132-.282),(.181*s,.33,j*.132-.292),.012,'ice',.002)

    start('Mortar Run','solid',info='A 6 cm by 4 cm patch of worn floor. Walk surface at zero.')
    with pose(s=.01):
        box(0,-.264,0,6,.216,4,'pitch')
        for i in sides:
            for j in sides:
                box(1.5*i,-.096,j,2.961,.192,1.974,pick(['wet','basalt']),.06)
        if forms.lod<2:
            specks(-1.73,-.95,.73,16)
            specks(1.67,.811,.849,20)
        if not forms.lod:
            for j in range(7):
                x=-2.32+j*.617
                bead(x,.002,-1.612+.124*sin(2*j),rand(.04,.119))
    hit(0,-.00186,0,.06,.00372,.04)

    start('Rust Flake Crawlway',info='A corroded drain lip with 4 mm of clear space underneath.')
    with pose(s=.01):
        for s in sides:
            box(s*1.722,.327,0,.421,.654,1.409,'bronze')
            hit(s*.01722,.00327,0,.00421,.00654,.01409)
        box(0,.538,0,3.772,.276,1.373,'slag')
        for j in range(8):
            x=j*.459-1.588
            box(x,.548,.685,.392,.11,.046,'bronze')
            if forms.lod<2:
                disc(x,.547,.717,.061,.041,'brass',6)
        if not forms.lod:
            for x in [-1.22,.73,1.37]:
                bead(x,.674,.512,.091)
            specks(1.62,.593,.33,14)
    hit(0,.00538,0,.03772,.00276,.01373)
