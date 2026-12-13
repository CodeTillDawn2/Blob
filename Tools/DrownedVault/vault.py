"""The ten collections. Each start() defines a complete, independent model."""
from forms import *


def wall(x,y,z,w,h,d,rows):
    for j in range(rows):
        lengths = [1]*(max(1,round(w/.84)))
        if j%2:
            lengths = [.5]+lengths[1:]+[.5]
        u = w/sum(lengths)
        a = x-w/2
        for k in lengths:
            box(a+u*k/2,y+(j+.5)*h/rows,z,u*k-.009,h/rows-.007,d,pick(rocks),.027)
            a += k*u


def pier(h):
    box(0,.10,0,.82,.20,.82,'slate')
    drum(0,.26,0,.41,.14,'mist',8,.34)
    drum(0,h/2+.08,0,.301,h-.44,'stone',10,.275)
    for u,v in hoop(10):
        rod((u*.279,.41,v*.279),(u*.26,h-.28,v*.26),.031,'slate',n=5)
    for y in [.37,h-.25]:
        drum(0,y,0,.333,.102,'brass',10)
        ring(0,y+.048,0,.318,.023,'gold',10)
    drum(0,h-.125,0,.34,.17,'mist',8,.42)
    box(0,h-.05,0,.83,.10,.83,'slate')


start('Pilgrim Flagstones',info='2 m tile. Walk surface at zero.')
for i in sides:
    for j in sides:
        box(i*.5,-.12,j*.5,.998,.24,.998,pick(['stone','mist']),.028)
        for a in range(3):
            with pose(i*rand(.18,.88),.001,j*rand(.18,.88),ry=rand(10,80)):
                drum(0,0,0,rand(.03,.095),.003,'slate',5,depth=.32)
hit(0,-.12,0,2,.24,2)

start('Inlaid Compass',info='2 m tile. Walk surface at zero.')
box(0,-.128,0,2,.24,2,'dark')
for i in range(4):
    with pose(ry=i*90):
        box(0,-.018,.904,1.66,.03,.12,'brass')
        box(.9,-.018,.9,.16,.03,.16,'gold')
        box(0,-.012,.61,.105,.018,.39,'turq')
        with pose(rx=90):
            prism([(-.12,-.33),(0,-.84),(.12,-.33),(0,-.23)],0,.009,'gold')
ring(0,-.011,0,.55,.019,'brass',20)
drum(0,-.012,0,.35,.028,'turq',8)
ring(0,0,0,.305,.016,'glow',8)
drum(0,.002,0,.19,.025,'gold',4)
hit(0,-.125,0,2,.25,2)

start('Cistern Wall',info='2 m span, 3 m rise.')
wall(0,0,0,2,3,.44,7)
for y in [.15,2.83]:
    box(0,y,0,2,.29,.55,'slate')
    box(0,y+.11,0,2,.055,.57,'mist')
hit(0,1.5,0,2,3,.5)

start('Return Corner',info='Outside faces at X and Z = -1 m.')
wall(0,0,-.75,2,3,.5,7)
with pose(-.75,0,.25,ry=90):
    wall(0,0,0,1.5,3,.5,7)
for y in [.17,2.84]:
    box(0,y,-.75,2,.31,.59,'slate')
    box(-.75,y,.285,.59,.31,1.43,'slate')
    box(-.72,y,-.72,.61,.13,.61,'brass')
hit(0,1.5,-.75,2,3,.5)
hit(-.75,1.5,.25,.5,3,1.5)

start('Keystone Arch',info='1.88 m clear between the plinths. Spring line at 2 m.')
for s in sides:
    wall(s*1.25,0,0,.50,2,.58,5)
    for y in [.15,1.9]:
        box(s*1.25,y,0,.62,.25,.72,'slate')
        box(s*1.25,y+.09,0,.64,.05,.74,'brass')
    hit(s*1.25,1,0,.50,2,.62)
    for y in [.15,1.9]:
        hit(s*1.25,y,0,.62,.25,.72)
for k in range(13):
    a,b = (k+.018)*pi/13,(k+.982)*pi/13
    r = 1.64 if k==6 else 1.5
    prism([(cos(t)*rad,2+sin(t)*rad) for t,rad in [(a,1),(a,r),(b,r),(b,1)]],0,
          .77 if k==6 else .61,'brass' if k==6 else pick(['mist','stone']))
seal(0,3.28,.39,.18)
for j in range(12):
    x = -1.375+j*.25
    y0 = sqrt(max(0,1-x*x))
    y1 = sqrt(2.25-x*x)
    hit(x,2+(y0+y1)/2,0,.25,y1-y0,.59)

start('Fluted Support')
pier(3)
hit(0,1.5,0,.56,3,.56)
for y in [.15,2.88]:
    hit(0,y,0,.8,.24,.8)

start('Shattered Plinth')
pier(1.03)
for i in range(6):
    x,z = rand(-.3,.3),rand(-.29,.29)
    drum(x,1.06,z,.12,.13,pick(rocks),5,.055)
for s in sides:
    for j in range(4):
        drum(s*rand(.47,.7),.07,rand(-.43,.46),.13,.14,pick(rocks),5,.07)
hit(0,.525,0,.72,1.05,.72)
if lod:
    for x,z,h in [(-.21,.06,1.33),(.15,-.18,1.25)]:
        rod((x,1.018,z),(x+.055,h,z),.089,'slate',.022,5)

start('Processional Stairs',info='Eight 0.2 m risers. Ascend toward -Z.')
for i in range(8):
    h,z = (i+1)*.20,1.4-i*.4
    box(0,h/2,z,2,h,.40,pick(['stone','mist']))
    box(0,h-.043,z+.19,2,.071,.06,'slate')
    for s in sides:
        box(.87*s,h+.002,z,.09,.009,.39,'brass')
    hit(0,h/2,z,2,h,.4)

start('Offering Dais')
for j,(r,h,c) in enumerate([(1.44,.22,'slate'),(1.21,.18,'stone'),(.98,.24,'mist')]):
    y = [0,.22,.40][j]
    drum(0,y+h/2,0,r,h,c,12,b=.039)
    ring(0,y+h-.05,0,r,.02,'brass',12)
    for k in range(5):
        z = (k-2)*2*r/5
        hit(0,y+h/2,z,2*sqrt(r*r-z*z)*.94,h,2*r/5)
ring(0,.64,0,.76,.018,'turq',12)
for u,v in hoop(6):
    drum(u*.76,.64,v*.76,.088,.018,'gold',4)

start('Canal Viaduct',info='4 m span along Z. Deck 1.3 m above the footings.')
for i in range(8):
    z = i*.5-1.75
    box(0,1.16,z,2,.28,.5,pick(rocks))
    for s in sides:
        box(s*.94,1.38,z,.23,.24,.5,'slate')
for s in sides:
    wall(0,0,s*1.75,1.99,1.035,.5,3)
    hit(0,.51,s*1.75,2,1.02,.50)
    hit(s*.94,1.385,0,.22,.23,4)
    for j in range(3):
        box(0,.935-j*.21,s*(1.12+j*.145),1.93,.21,.76-j*.29,'stone')
        hit(0,.935-j*.21,s*(1.12+j*.145),1.93,.21,.76-j*.29)
hit(0,1.16,0,2,.28,4)


# Passages
def post(x,h=2.25):
    box(x,h/2,0,.34,h,.57,'dark')
    for j in range(5):
        box(x,h*(j+.5)/5,0,.32,h/5-.01,.61,'stone')
    for j in [.12,h-.12]:
        box(x,j,0,.42,.23,.69,'iron')
        studs(x,j,.35,.22,.11)
    hit(x,h/2,0,.36,h,.62)


start('Low Sluice',info='Flatten below a 0.24 m lip. Clear width 1.98 m.')
for s in sides:
    post(s*1.2)
    hit(s*1.2,.12,0,.42,.24,.69)
for j in range(8):
    box((j-3.5)*.25,1.2,0,.248,1.9,.17,pick(woods))
for y in [.34,1.82]:
    box(0,y,0,2.09,.20,.23,'iron')
    for j in range(7):
        disc((j-3)*.30,y,.12,.052,.034,'brass',6)
box(0,2.24,0,2.83,.28,.62,'slate')
seal(0,1.22,.10,.29,'acid')
hit(0,1.31,0,2.06,2.14,.24)

start('Ribbon Fissure',info='Slip sideways through a 0.26 m fissure.')
for s in sides:
    for j in range(6):
        w = 1.37-[.02,.0,.075,.01,.12,.05][j]
        box(s*(1.5-w/2),.21+j*.42,0,w,.42,.72,pick(rocks),.04)
        box(s*(1.54-w),.21+j*.42,0,.055,.29,.732,'turq')
        hit(s*(1.5-w/2),.21+j*.42,0,w,.42,.72)
box(0,2.68,0,3,.32,.79,'slate')
hit(0,2.68,0,3,.32,.79)
seal(0,2.66,.4,.145)

start('Strainer Bars',info='Six 0.28 m slots, narrowing to 0.21 m at the collars.')
for i in range(7):
    x = (i-3)*.38
    drum(x,1.15,0,.053,2.30,'steel',8)
    hit(x,1.15,0,.10,2.30,.105)
    for y in [.12,2.04]:
        drum(x,y,0,.086,.16,'brass',8)
        hit(x,y,0,.17,.16,.17)
box(0,2.23,0,2.63,.24,.31,'iron')
hit(0,2.23,0,2.63,.24,.31)

start('Copper Crawl Tube',info='2 m long. Approximate inner diameter 0.82 m.')
with pose(0,.61,0,rx=90):
    lathe(0,0,0,[(-1,.495),(1,.495),(1,.424),(-1,.424)],'copper',16,closed=True)
    for y in [-.93,0,.93]:
        lathe(0,y,0,[(-.07,.608),(.07,.608),(.07,.42),(-.07,.42)],'bronze',16,closed=True)
        ring(0,y,0,.598,.018,'gold')
        for u,v in hoop(12):
            drum(u*.532,y,v*.532,.042,.175,'steel',6)
for i in range(10):
    x = (i-4.5)*.12
    a,b = sqrt(max(0,.42**2-x*x)),sqrt(.61**2-x*x)
    for s in sides:
        hit(x,.61+s*(a+b)/2,0,.12,b-a,2)

start('Climber Shelf',info='Broad front face with a 1.15 m ledge.')
wall(0,0,0,2,1,1.5,3)
box(0,1.058,0,2.14,.184,1.66,'mist')
for j in range(3):
    for s in sides:
        rod((0,.31+j*.215,.758),(.17*s,.19+j*.215,.758),.027,'glow')
hit(0,.575,0,2,1.15,1.5)

start('Runoff Channel',info='2 m length along Z. Open 1.4 m channel.')
box(0,.07,0,2,.14,2,'slate')
box(0,.144,0,1.49,.018,2,'deep')
for j in range(12):
    box(rand(-.64,.64),.154,rand(-.79,.79),rand(.016,.039),.006,rand(.08,.37),pick(['turq','sea']))
hit(0,.073,0,2,.146,2)
for s in sides:
    for j in range(4):
        box(s*.85,.33,j*.5-.75,.3,.46,.5,pick(rocks))
    hit(s*.85,.33,0,.3,.46,2)

start('Rope Footbridge',info='3 m crossing along Z. Deck at 0.28 m.')
for j in range(10):
    z = j*.3-1.35
    box(0,.21,z,rand(1.27,1.43),.14,.29,pick(woods))
    for s in sides:
        drum(s*.48,.282,z,.035,.02,'iron',6)
hit(0,.21,0,1.34,.14,3)
for s in sides:
    x = s*.65
    for j in sides:
        drum(x,.6,j*1.4,.082,1.2,'oak',7)
        for y in [.92,1.,1.08]:
            ring(x,y,j*1.4,.082,.025,'sand',9)
        hit(x,.6,j*1.4,.16,1.2,.16)
    path([(x,.76+.24*(k/4)**2,k*.35) for k in range(-4,5)],.032,'honey')
    rod((x,.13,-1.5),(x,.13,1.5),.079,'bark')

start('Storm Drain',info='2 m floor tile with solid grating. Surface at zero.')
for i in range(4):
    with pose(ry=i*90):
        box(0,-.125,.89,1.99,.25,.22,'stone')
        box(0,-.084,.762,1.63,.15,.095,'brass')
        for s in sides:
            drum(.74*s,-.008,.86,.047,.026,'iron',6)
box(0,-.223,0,1.72,.05,1.72,'ink')
for j in range(-4,5):
    box(j*.164,-.074,0,.081,.132,1.51,'steel')
box(0,-.06,0,1.56,.12,.106,'iron')
hit(0,-.125,0,2,.25,2)

start('Shoring Barricade',info='Solid timber obstacle.')
for s in sides:
    box(.83*s,.82,0,.19,1.64,.22,'bark')
    box(.83*s,.11,0,.34,.22,.81,'iron')
for i in range(4):
    with pose(0,.36+i*.31,.136,rz=pick([-3,4,-2])):
        box(0,0,0,2.2,.27,.126,pick(woods))
        for s in sides:
            disc(s*.83,0,.07,.034,.024,'pewter')
with pose(0,.82,.213,rz=35):
    box(0,0,0,1.91,.20,.101,'honey')
hit(0,.81,.04,2.06,1.62,.43)

start('Shadow Shallows','cover',info='Stealth cover for a flattened cube. Place on existing ground.')
for x,z,r in [(-.52,.12,.77),(.43,-.03,.93),(.07,.34,.71)]:
    drum(x,.011,z,r,.017,'deep',12,depth=.85)
for j in range(10):
    x,z = rand(-1,1),rand(-.52,.55)
    ring(x,.019,z,rand(.035,.17),.008,pick(['turq','sea']),10,.61)
for s in sides:
    for i in range(4):
        drum(s*rand(.88,1.15),.035,rand(.43,.66),rand(.06,.14),.07,'slate',6,.04)
hit(0,.39,0,2.36,.80,1.38)


# Underworks
def valve(x,y,z,r,c='red'):
    wheel(x,y,z,r,.107*r,c)
    for u,v in hoop(5):
        rod((x,y,z),(x+u*r,y+v*r,z),r*.055,'brass')
    disc(x,y,z,r*.253,r*.39,'bronze',8)
    disc(x,y,z+.22*r,r*.15,.10*r,'gold',6)


def flange(x,y,z,r):
    drum(x,y,z,r,.11,'bronze')
    ring(x,y+.043,z,r*.945,.017,'brass')
    for u,v in hoop(8):
        drum(x+u*r*.80,y+.054,z+v*r*.80,.03,.048,'steel',6)


def dial(x,y,z,r):
    disc(x,y,z,r,r*.44,'iron')
    disc(x,y,z+r*.25,r*.88,r*.1,'pearl')
    wheel(x,y,z+r*.30,r*.92,.079*r,'brass')
    for j in range(9):
        t = j*pi/8
        rod((x+.68*r*cos(t),y+.68*r*sin(t),z+.32*r),
            (x+.81*r*cos(t),y+.81*r*sin(t),z+.32*r),.032*r,'ink' if j>1 else 'coral')
    rod((x,y,z+r*.36),(x+r*.30,y+r*.64,z+r*.36),r*.066,'red',.006)
    disc(x,y,z+r*.36,.13*r,.12*r,'bronze')


start('Sluice Wheel')
flange(0,.056,0,.37)
drum(0,.61,0,.168,1.14,'turq')
for y in [.27,.9,1.16]:
    drum(0,y,0,.216,.088,'brass')
disc(0,.91,.16,.12,.39,'bronze')
valve(0,.91,.397,.459)
hit(0,.56,0,.39,1.12,.39)
hit(0,.91,.40,.84,.87,.12)

start('Boiler Beetle')
for s in sides:
    for j in sides:
        drum(s*.395,.16,j*.3,.099,.32,'iron',7,.076)
lathe(0,0,0,[(.18,.39),(.31,.56),(.53,.63),(1.12,.63),(1.33,.5),(1.45,.32)],'copper',16)
for y in [.4,1.11]:
    ring(0,y,0,.624,.052,'bronze')
    for u,v in hoop(14):
        ball(.666*u,y,.666*v,.036,'gold',n=6,l=4)
drum(0,1.61,0,.22,.34,'iron')
flange(0,1.81,0,.32)
drum(0,1.874,0,.186,.015,'ink')
dial(0,.94,.63,.231)
box(0,.571,.623,.47,.25,.105,'iron')
for i in range(-2,3):
    box(i*.078,.57,.682,.032,.152,.012,'fire')
for s in sides:
    path([(s*.39,1.19,0),(s*.69,1.43,0),(s*.81,1.36,0),(s*.81,.73,0),(s*.54,.54,0)],.074,'turq')
    drum(s*.81,.984,0,.1,.111,'gold')
hit(0,.76,0,1.19,1.52,1.15)
hit(0,1.66,0,.49,.43,.49)

start('Twin Manometer')
box(0,.1,0,1.13,.2,.62,'dark')
for s in sides:
    x,h = .246*s,1.39+.25*s
    drum(x,h/2,0,.079,h,'copper')
    flange(x,.199,0,.187)
    dial(x,h,.059,.248)
    for y in [.51,.82]:
        ring(x,y,0,.084,.025,'brass')
box(0,.672,0,.86,.169,.171,'iron')
studs(0,.67,.095,.71,.087,.021)
hit(0,.5,0,.9,1,.36)
for s in sides:
    hit(s*.24,1.31+s*.12,0,.45,.63+s*.24,.27)

start('Counterweight Plate','sensor',info='Overlap sensor above a pressure plate. Supply the level response.')
box(0,.052,0,1.5,.104,1.5,'iron')
box(0,.106,0,1.28,.093,1.28,'bronze')
drum(0,.162,0,.546,.062,'brass',8)
drum(0,.196,0,.444,.033,'dark',8)
ring(0,.212,0,.368,.024,'sun',8)
drum(0,.217,0,.195,.035,'gold',4)
for u in sides:
    for v in sides:
        drum(u*.62,.12,v*.62,.073,.069,'pewter',6)
hit(0,.232,0,1.32,.46,1.32)

start('Overflow Elbow')
flange(0,.058,0,.423)
lathe(0,0,0,[(.08,.306),(.84,.306),(.84,.247),(.08,.247)],'turq',14,closed=True)
ring(0,.522,0,.31,.028,'brass')
ball(0,.832,0,.306,'turq')
with pose(0,.832,0,rx=90):
    lathe(0,0,0,[(0,.3),(.68,.30),(.68,.248),(0,.248)],'turq',14,closed=True)
    ring(0,.657,0,.328,.072,'bronze')
    ring(0,.703,0,.341,.022,'brass')
disc(0,.832,.32,.248,.02,'ink')
for i in range(3):
    ball(.109*i-.099,.568,.69,.036,'sea',1.36+i*.8)
hit(0,.555,0,.60,1.11,.60)
hit(0,.832,.474,.62,.66,.467)

start('Chain Windlass')
for s in sides:
    x = s*.667
    box(x,.58,0,.177,1.16,.30,'oak')
    box(x,.09,0,.27,.18,.91,'bark')
    box(x,1.069,0,.21,.221,.35,'iron')
    with pose(x*.8,.831,0,rz=90):
        drum(0,0,0,.37,.088,'bronze')
    hit(x,.58,0,.22,1.16,.34)
with pose(0,.831,0,rz=90):
    drum(0,0,0,.193,1.8,'pine')
    for j in range(12):
        ring(0,(j-5.5)*.078,0,.217,.046,'steel',10)
    with pose(0,-.929,0,rx=-90):
        valve(0,0,0,.433,'brass')
for i in range(7):
    with pose(.087,.77-i*.106,.264,ry=i%2*80):
        wheel(0,0,0,.067,.019,'pewter',8)
hit(0,.835,0,1.18,.484,.49)

start('Well Pump')
flange(0,.057,0,.306)
drum(0,.72,0,.147,1.32,'turq',10,.093)
for y in [.36,.93,1.25]:
    drum(0,y,0,.17,.079,'brass')
path([(0,1.34,0),(.24,1.49,0),(.81,1.07,0)],.048,'iron')
rod((.65,1.19,0),(.93,.98,0),.069,'pine')
path([(0,.97,0),(0,.97,.30),(0,.85,.416),(0,.72,.416)],.082,'copper')
ring(0,.74,.416,.083,.022,'gold')
disc(0,1.34,.12,.084,.069,'brass',6)
hit(0,.701,0,.298,1.402,.292)
hit(.485,1.221,0,.91,.22,.132)

start('Rain Collector')
for s in sides:
    for i in sides:
        box(s*.56,.28,i*.42,.16,.56,.16,'oak')
lathe(0,0,0,[(.34,.69),(.47,.86),(1.16,.92),(1.16,.787),(.62,.72)],'stone',14)
drum(0,.91,0,.808,.054,'turq',14)
for y,r in [(.56,.87),(1.133,.924)]:
    ring(0,y,0,r,.046,'bronze',14)
for x,z,r in [(.24,.13,.32),(-.44,-.13,.145)]:
    ring(x,.94,z,r,.009,'sea')
disc(0,.65,.92,.163,.255,'brass')
valve(0,.65,1.11,.209)
hit(0,.59,0,1.62,1.18,1.61)

start('Ore Trolley')
for s in sides:
    for j in sides:
        with pose(s*.6,.237,j*.49,ry=90):
            disc(0,0,0,.239,.14,'iron',10)
            disc(0,0,s*.079,.132,.057,'brass',8)
        rod((s*.61,.36,j*.548),(s*.728,1.111,j*.656),.065,'steel')
    prism([(-.59,.33),(.59,.33),(.741,1.115),(-.741,1.115)],s*.59,.113,'turq')
    box(0,1.114,s*.626,1.62,.094,.144,'iron')
    studs(0,.76,s*.656,1.074,.49,.045)
    box(s*.678,.746,0,.126,.769,1.151,'deep')
box(0,.387,0,1.27,.14,1.25,'dark')
for i in range(21):
    x,z = rand(-.53,.53),rand(-.41,.41)
    ball(x,1.24-.39*abs(x)-.29*abs(z),z,rand(.154,.27),pick(['slate','dark','brass','iron']),n=6,l=4)
hit(0,.641,0,1.426,1.282,1.24)

start('Watch Bell')
for s in sides:
    box(.642*s,.855,0,.14,1.71,.218,'cherry')
    box(.642*s,.114,0,.247,.228,.59,'bronze')
    for y in [.38,1.46]:
        box(.642*s,y,0,.164,.088,.233,'gold')
    hit(.642*s,.86,0,.186,1.72,.265)
box(0,1.69,0,1.63,.179,.25,'oak')
wheel(0,1.506,0,.144,.041,'bronze')
lathe(0,0,0,[(.515,.51),(.622,.436),(.694,.372),(1.155,.284),(1.283,.187),(1.33,.09)],'brass',16)
for y,r in [(.54,.49),(.67,.392),(1.15,.288)]:
    ring(0,y,0,r,.027,'gold')
ball(0,.439,0,.127,'bronze')
seal(0,.912,.339,.116,'hot')
hit(0,1.123,0,.768,1.311,.738)


# Hideout
def boards(y,w,d,count,th=.104):
    for j in range(count):
        box(0,y,((j+.5)/count-.5)*d,w,th,d/count-.006,pick(woods),.014)


def table(w,h,d):
    for i in sides:
        for j in sides:
            x,z = i*(w/2-.121),j*(d/2-.107)
            box(x,h*.48,z,.123,h*.96,.122,'oak')
            box(x,.084,z,.151,.168,.146,'bronze')
            hit(x,h/2,z,.125,h,.125)
        box(0,h-.173,i*(d/2-.117),w-.13,.123,.087,'bark')
    boards(h-.06,w,d,5,.12)
    hit(0,h-.065,0,w,.13,d)


def mug(x,y,z):
    drum(x,y+.113,z,.089,.226,'pine',8,.105)
    for h in [.032,.198]:
        ring(x,y+h,z,.101,.012,'iron',8)
    drum(x,y+.23,z,.082,.007,'bark',8)
    wheel(x+.11,y+.113,z,.056,.016,'brass',9)


def candle(x,y,z,h=.3):
    drum(x,y+.017,z,.088,.034,'bronze')
    drum(x,y+h/2,z,.057,h,'bone',9)
    for j in range(3):
        ball(x+.048*cos(j),y+h-.04,z+.048*sin(j),.012,'pearl',rand(2,6),n=6,l=4)
    rod((x,y+h,z),(x,y+h+.04,z),.009,'ink')
    lathe(x,y+h+.033,z,[(0,.025),(.039,.048),(.077,.027),(.151,0)],'sun',7)
    ball(x,y+h+.07,z+.032,.02,'hot',1.64,n=6,l=4)


def book(x,y,z,w,h,d,c):
    box(x,y,z,w*.95,h*.86,d*.92,'bone')
    for s in sides:
        box(x,y+s*h*.458,z,w,h*.116,d,c)
        box(x+s*w*.327,y,z+d/2,.03,h,.035,'brass')
    box(x,y,z+d/2-.02,w,h,.05,c)
    box(x,y,z+d/2+.008,w*.35,h*.4,.02,'gold')


start('Hideout Banquet')
table(2.24,.879,1.03)
for x in [-.867,.496]:
    mug(x,.879,.247)
for x in [-.51,.82]:
    candle(x,.88,-.25)
for j in range(3):
    drum((j-1)*.69,.898,.006,.193,.038,'pewter')
    ball((j-1)*.69,.959,.003,.138,'honey',.535,.77)

start('Scribe Chair')
table(.62,.56,.59)
for s in sides:
    box(.245*s,.911,-.221,.081,.855,.104,'bark')
    ball(.245*s,1.37,-.221,.071,'brass')
box(0,1.103,-.215,.497,.273,.088,'cherry')
seal(0,1.1,-.168,.094,'sun')
box(0,.603,.031,.548,.102,.449,'red')
hit(0,.93,-.224,.577,.888,.089)

start('Bunk of Rushes')
table(1.18,.433,2.13)
box(0,.535,0,1.107,.227,2,'bone',.075)
box(0,.631,.3,1.162,.148,1.457,'blue',.051)
for j in range(2):
    box(0,.71,-.27+j*.091,1.114,.015,.044,'honey')
box(0,.722,-.728,.777,.205,.469,'pearl',.097)
box(0,.575,-1.045,1.159,.744,.121,'oak')
hit(0,.564,0,1.17,.28,2.09)

start('Archivist Shelf')
for s in sides:
    box(.814*s,1.03,0,.113,2.06,.49,'bark')
box(0,1.034,-.21,1.644,2.011,.069,'cherry')
for j in range(5):
    y = .153+j*.46
    box(0,y,0,1.77,.078,.49,'oak')
    if j==4:
        break
    for i in range(10):
        h = rand(.231,.362)
        x = (i-4.5)*.147
        c = pick(['deep','red','turq','blue','cherry','dusk'])
        box(x,y+.039+h/2,.022,.137,h,.328,c,.009)
        for k in [.21,.84]:
            box(x,y+.039+h*k,.187,.12,.018,.012,'brass')
box(0,2.053,0,1.905,.127,.553,'pine')
hit(0,1.058,0,1.74,2.116,.47)

start('Bound Shipping Crate')
box(0,.494,0,.974,.961,.963,'bark')
for k in range(4):
    with pose(ry=k*90):
        for j in range(5):
            box(.174*(j-2),.5,.49,.173,.844,.054,pick(woods))
        with pose(0,.5,.525,rz=45):
            box(0,0,0,1.067,.122,.067,'pine')
        for s in sides:
            box(.462*s,.5,.496,.111,.989,.106,'oak')
            box(0,.5+.434*s,.498,.977,.133,.113,'iron')
        studs(0,.5,.558,.91,.862,.038)
boards(.962,.895,.885,5,.079)

start('Spiced Ale Barrel')
lathe(0,0,0,[(0,.376),(.122,.405),(.53,.454),(.969,.411),(1.09,.376)],'oak',14)
for u,v in hoop(14,pi/14):
    path([(u*.376,.02,v*.376),(u*.452,.534,v*.452),(u*.376,1.069,v*.376)],.009,'bark',4)
for y,r in [(.071,.413),(.254,.44),(.81,.444),(1.02,.409)]:
    drum(0,y,0,r,.069,'iron',14)
drum(0,1.088,0,.342,.024,'pine',14)
drum(.156,1.118,.076,.058,.05,'bark',7)
seal(0,.537,.446,.116,'sun')

start('Tollhouse Coffer')
box(0,.277,0,1.162,.547,.714,'cherry')
with pose(0,.554,0,rz=90):
    drum(0,0,0,.356,1.157,'oak',14)
    for s in sides:
        drum(0,s*.418,0,.381,.112,'bronze',14)
for s in sides:
    box(.419*s,.272,0,.117,.54,.756,'bronze')
    studs(.419*s,.273,.384,.044,.34,.021)
for y in [.077,.53]:
    box(0,y,0,1.209,.09,.784,'brass')
box(0,.474,.401,.225,.252,.052,'gold')
disc(0,.482,.43,.053,.014,'ink')
box(0,.427,.43,.054,.079,.019,'ink')

start('Travel Satchel')
box(0,.343,0,.753,.682,.412,'oak',.109)
box(0,.303,.236,.509,.325,.155,'pine',.05)
box(0,.555,.182,.766,.232,.209,'cherry')
for s in sides:
    box(.258*s,.37,.274,.084,.532,.049,'bark')
    box(.258*s,.401,.308,.112,.103,.036,'brass')
with pose(0,.774,0,rz=90):
    drum(0,0,0,.152,.89,'turq')
    for s in sides:
        drum(0,s*.259,0,.168,.082,'bark')
        ring(0,s*.449,0,.091,.018,'sea')

start('Wayfarer Hearth')
for u,v in hoop(10):
    ball(.526*u,.125,.526*v,.19,pick(rocks),.77,n=7,l=4)
for a in [27,145,263]:
    with pose(ry=a):
        rod((-.33,.096,0),(.29,.271,0),.097,'oak')
        lathe(.136,.157,.09,[(0,.134),(.202,.172),(.357,.088),(rand(.44,.73),.008)],'fire',7)
lathe(0,.21,0,[(0,.249),(.217,.191),(.733,0)],'sun',8)
hit(0,.13,0,1.234,.26,1.234)

start('Survey Desk')
table(1.76,.854,.844)
book(-.49,.921,0,.453,.127,.375,'turq')
book(-.51,1.049,0,.435,.124,.351,'wine')
box(.25,.862,.034,.708,.014,.519,'pearl')
for j in range(5):
    box(.217,.872,-.068+j*.051,rand(.167,.469),.005,.016,'mud')
drum(.68,.952,-.19,.078,.185,'ink',8,.047)
rod((.68,1,-.19),(.809,1.47,-.19),.013,'bone')
prism([(.704,1.209),(.781,1.312),(.826,1.501),(.755,1.429)],-.19,.028,'sea')
candle(-.126,.856,-.297,.368)


# Loose treasure
def key():
    wheel(-.157,0,0,.106,.025,'gold',8)
    wheel(-.157,0,0,.064,.012,'brass',8)
    rod((-.052,0,0),(.248,0,0),.024,'brass')
    for x in [-.055,-.02,.135]:
        rod((x,0,0),(x+.017,0,0),.036,'gold')
    for x,h in [(.164,.07),(.221,.104)]:
        box(x,-h/2,0,.036,h,.041,'gold')


start('Abbot Key','relic',.065)
with pose(rx=90):
    key()

start('Star Signet','relic',.045)
ring(0,0,0,.119,.025,'gold',12)
seal(0,0,.122,.066,'lilac')

start('Moth Crown','relic',.29)
lathe(0,0,0,[(0,.248),(.133,.279),(.133,.25),(0,.225)],'brass',12,closed=True)
for y,r in [(.013,.244),(.12,.274)]:
    ring(0,y,0,r,.016,'gold',12)
for j in range(8):
    with pose(ry=j*45):
        t = .24+.064*(j%2==0)
        prism([(-.108,.122),(.108,.122),(0,t)],.252,.038,'gold')
        jewel(0,.105,.272,.046,'red' if j%2 else 'glow')
        ball(0,t,.251,.022,'pearl',n=7,l=4)

start('Gilded Chalice','relic',.16)
for s in sides:
    path([(s*.148,.357,0),(s*.219,.373,0),(s*.201,.276,0),(s*.049,.189,0)],.013,'gold',6)
lathe(0,0,0,[(0,.133),(.038,.131),(.076,.035),(.213,.033),(.244,.103),
             (.313,.145),(.445,.166),(.45,.144),(.309,.118),(.272,.035)],'brass')
for y,r in [(.029,.13),(.173,.046),(.311,.145),(.437,.164)]:
    ring(0,y,0,r,.012,'gold')
for i in range(6):
    with pose(ry=i*60):
        jewel(0,.374,.15,.036,'red')

start('Moonweight','relic',.45,info='Heavy enough for a 0.40 kg plate.')
drum(0,.146,0,.205,.292,'bronze',8,.14)
for y,r in [(.045,.203),(.276,.167)]:
    drum(0,y,0,r,.057,'brass',8)
wheel(0,.361,0,.094,.029,'gold')
seal(0,.157,.165,.081,'hot')

start('Pilgrim Bell','relic',.085)
ball(0,.109,0,.119,'brass',.87)
ring(0,.088,0,.113,.013,'gold')
wheel(0,.241,0,.042,.013,'bronze')
for t in [0,90,180,270]:
    with pose(ry=t):
        disc(0,.126,.114,.019,.012,'ink')
        box(0,.073,.113,.012,.1,.016,'ink')

start('Hexmint Stack','relic',.12)
for i in range(7):
    x,z = rand(-.018,.018),rand(-.018,.018)
    drum(x,.013+i*.026,z,.092,.026,'gold' if i%2==0 else 'brass',10,b=.005)
ring(x,.184,z,.068,.006,'bronze',10)
drum(x,.184,z,.044,.009,'brass',4)

start('Tide Compass','relic',.15)
drum(0,.034,0,.208,.068,'bronze',16)
drum(0,.07,0,.182,.017,'night',16)
ring(0,.073,0,.193,.019,'gold')
for u,v in hoop(12):
    rod((.15*u,.08,.15*v),(.18*u,.08,.18*v),.007,'bone')
with pose(0,.097,0,rx=90,ry=29):
    for s in sides:
        prism([(-.038,0),(.038,0),(0,.16*s)],0,.015,'red' if s==1 else 'pearl')
ball(0,.115,0,.021,'gold')
ring(0,.04,-.239,.052,.013,'brass',10)

start('Reliquary Egg','relic',.21)
lathe(0,0,0,[(.011,.074),(.061,.135),(.15,.156),(.24,.143),(.344,.094),(.39,.041),(.401,0)],'blue',12)
for y,r in [(.04,.113),(.133,.155),(.25,.142),(.36,.078)]:
    ring(0,y,0,r,.011,'gold',12)
for i in range(6):
    with pose(ry=i*60):
        jewel(0,.197,.148,.048,'glow')
        rod((0,.253,.134),(0,.359,.069),.009,'brass')

start('Sealed Dispatch','relic',.052)
with pose(rz=90):
    drum(0,0,0,.071,.51,'pearl')
    for s in sides:
        ring(0,.25*s,0,.048,.007,'sand')
    drum(0,0,0,.078,.107,'wine')
disc(0,0,.078,.061,.033,'red',9)
jewel(0,0,.102,.026,'gold')


# Arcanum
def flask(x,y,z,c,size=1):
    with pose(x,y,z,s=size):
        lathe(0,0,0,[(0,.097),(.077,.152),(.18,.161),(.263,.102),(.299,.062),(.409,.062)],c)
        drum(0,.438,0,.051,.098,'pine',9,.059)
        for h,r in [(.392,.068),(.305,.063),(.042,.129)]:
            ring(0,h,0,r,.016,'brass')
        ball(-.084,.204,.127,.021,'ice',1.91,n=6,l=4)
        seal(0,.126,.151,.054,'hot')


def shard(x,y,z,h,r,c,tilt=0):
    with pose(x,y,z,rz=tilt):
        lathe(0,0,0,[(0,.67*r),(.22*h,r),(.76*h,.87*r),(h,0)],c,5)
        rod((0,.24*h,.797*r),(0,.739*h,.679*r),.027*r,'ice',.094*r,4)


start('Apothecary Carousel')
drum(0,.081,0,.48,.162,'oak')
ring(0,.108,0,.48,.018,'brass')
drum(0,.43,0,.087,.564,'brass')
wheel(0,.786,0,.121,.031,'gold')
for j,c in enumerate(['red','sea','dusk','sky','jade','rose']):
    with pose(ry=60*j):
        flask(0,.166,.308,c,.884)

start('Glimmer Still')
box(0,.075,0,1.32,.15,.694,'bark')
flask(-.283,.153,0,'turq',1.83)
flask(.417,.153,0,'violet',.85)
path([(-.283,.907,0),(-.283,1.164,0),(-.128,1.26,0),(.25,1.26,0),(.413,1.14,0),(.417,.50,0)],.032,'copper')
for j in range(5):
    ring(.417,.658+j*.089,0,.112,.028,'brass',10)
    rod((.417,.658+j*.089,0),(.417,.658+j*.089,.116),.021,'bronze')
dial(-.283,.762,.145,.139)
hit(0,.407,0,1.25,.814,.66)

start('Orrery of Tides')
drum(0,.092,0,.442,.184,'dark',8,.38)
drum(0,.227,0,.344,.09,'gold',8,.294)
drum(0,.378,0,.187,.243,'turq',8,.079)
ball(0,.892,0,.193,'sun',n=12)
for i,(r,t,c) in enumerate([(.33,35,'sky'),(.464,-26,'sea'),(.582,72,'lilac')]):
    with pose(0,.892,0,rx=t,rz=i*52):
        ring(0,0,0,r,.021,'brass',22)
        ball(r,0,0,.071,c)
        ball(-r,0,0,.036,'pearl')
wheel(0,.894,0,.612,.032,'gold',24)
hit(0,.752,0,1.004,1.504,.704)

start('Codex Lectern')
drum(0,.088,0,.436,.176,'bark',8,.359)
box(0,.554,0,.365,.917,.307,'cherry')
for y in [.247,.88]:
    box(0,y,0,.428,.117,.356,'brass')
with pose(0,1.031,0,rx=20):
    box(0,0,0,1.068,.132,.685,'oak')
    for s in sides:
        with pose(.218*s,.138,0,rz=8*s):
            box(0,0,0,.427,.112,.549,'wine')
            box(0,.049,0,.402,.093,.521,'pearl')
            for j in range(6):
                box(0,.097,-.164+j*.061,rand(.173,.304),.008,.012,'mud')
    box(0,.148,.327,1.05,.069,.042,'brass')
seal(0,.574,.153,.128,'lilac')
hit(0,.5,0,.416,1,.334)
hit(0,1.09,0,1,.24,.639)

start('Scrying Basin')
lathe(0,0,0,[(0,.49),(.16,.463),(.299,.184),(.748,.173),(.966,.61),(1.15,.641),
             (1.15,.56),(1.031,.51)],'slate',14)
for y,r in [(.127,.471),(.337,.19),(.742,.192),(1.122,.646)]:
    ring(0,y,0,r,.031,'brass',14)
drum(0,1.114,0,.556,.019,'blue',14)
for r in [.16,.31,.437]:
    ring(0,1.126,0,r,.008,'lilac',14)
ball(0,1.326,0,.153,'lilac')
for u,v in hoop(6):
    shard(.59*u,1.13,.59*v,.187,.064,'sky')
hit(0,.401,0,.596,.802,.596)
hit(0,.973,0,1.125,.349,1.125)

start('Familiar Lantern')
drum(0,.028,0,.267,.056,'bronze',6)
for y in [.085,.812]:
    drum(0,y,0,.335,.129,'iron',6)
    ring(0,y+.054,0,.322,.024,'gold',6)
for u,v in hoop(6,pi/6):
    rod((u*.289,.089,v*.289),(u*.289,.816,v*.289),.023,'brass')
ball(0,.437,0,.174,'glow',1.47)
for s in sides:
    ball(.063*s,.494,.152,.032,'deep',1.51)
drum(0,.961,0,.343,.232,'turq',6,.075)
wheel(0,1.152,0,.113,.025,'brass')

start('Ritual Candles')
for i in range(7):
    x,z = .408*cos(i*tau/7),.408*sin(i*tau/7)
    drum(x,.019,z,.15,.038,'bone',7,depth=.73)
    candle(x,.032,z,rand(.19,.51))
candle(0,0,0,.646)
hit(0,.191,0,.84,.382,.84)

start('Stargazer Portal',info='1.72 m clear ring diameter. Supply teleport logic.')
box(0,.141,0,2.51,.282,.728,'slate')
wheel(0,1.249,0,1.02,.159,'night',24)
wheel(0,1.249,.123,1.02,.045,'brass',24)
wheel(0,1.249,.058,.901,.026,'lilac',24)
for u,v in hoop(12):
    seal(1.02*u,1.249+1.02*v,.165,.095,'lilac')
for s in sides:
    for j in range(3):
        shard(s*(.962+j*.176),.062,.237,.855-.218*j,.153,'violet',-s*14)
hit(0,.15,0,2.5,.30,.73)
for j in range(11):
    y = (j-5)*.208
    a,b = sqrt(max(0,.861**2-y*y)),sqrt(1.18**2-y*y)
    for s in sides:
        hit(s*(a+b)/2,1.249+y,0,b-a,.208,.287)

start('Soul Hourglass')
for y in [.069,1.076]:
    drum(0,y,0,.387,.138,'bronze',8)
    ring(0,y,0,.386,.019,'gold',8)
for u,v in hoop(4,pi/4):
    rod((u*.33,.113,v*.33),(u*.33,1.035,v*.33),.032,'brass')
lathe(0,0,0,[(.139,.202),(.187,.251),(.302,.253),(.529,.047),(.622,.047),(.825,.245),
             (.946,.241),(1.029,.188)],'sea')
ring(0,.573,0,.059,.019,'gold')
drum(0,.23,0,.269,.169,'sun',12,.245)

start('Prism Beacon')
for y,w,h,c in [(.102,.836,.204,'slate'),(.22,.691,.06,'gold'),(.505,.554,.539,'dark'),(.79,.712,.116,'brass')]:
    box(0,y,0,w,h,w,c)
seal(0,.52,.281,.168)
with pose(0,1.346,0,ry=22):
    lathe(0,0,0,[(-.439,0),(-.146,.227),(.177,.191),(.525,0)],'glow',5)
    ring(0,-.045,0,.281,.022,'gold',6)
for u,v in hoop(4,pi/4):
    shard(.402*u,.796,.402*v,.384,.099,'turq')
hit(0,.432,0,.669,.864,.669)


# Grotto
def blade(x,y,z,dx,h,dz,r,c):
    tip = (x+dx,y+h,z+dz)
    length = math.hypot(dx,dz) or 1
    mid = (x+.36*dx,y+.67*h,z+.36*dz)
    a = (mid[0]+r*dz/length,mid[1]-.048*h,mid[2]-r*dx/length)
    b = (mid[0]-r*dz/length,mid[1]-.048*h,mid[2]+r*dx/length)
    base = (x,y,z)
    for p in [(base,mid,a),(a,mid,tip),(base,b,mid),(b,tip,mid)]:
        face(p,c)
        face(p[::-1],c)
    rod(base,mid,.031*h,c,.014*h,5)


def shroom(x,y,z,h,c='red',tilt=0):
    with pose(x,y,z,rz=tilt,s=h):
        lathe(0,0,0,[(0,.163),(.177,.172),(.51,.088),(.76,.121)],'bone',9)
        drum(0,.561,0,.189,.095,'pearl',9,.076)
        lathe(0,0,0,[(.659,.314),(.708,.409),(.755,.406)],'pearl')
        lathe(0,0,0,[(.736,.431),(.824,.379),(.952,.204),(1,.073)],c)
        for u,v in hoop(6):
            ball(.243*u,.931,.243*v,.053,'pearl',.51,n=7,l=4)
        ball(-.018,.998,0,.074,'pearl',.32,n=7,l=4)


start('Rubycap Colony')
for x,z,h,a in [(0,-.141,1.153,4),(.348,.098,.726,-16),(-.344,.185,.481,21),(.063,.38,.297,-9)]:
    shroom(x,0,z,h,'red',a)
for u,v in hoop(12):
    blade(.37*u,0,.317*v,.242*u,rand(.14,.39),.234*v,.061,'moss')
hit(0,.443,0,.667,.886,.597)

start('Wisp Trumpets')
for i in range(7):
    a = tau*i/7
    with pose(.275*cos(a),0,.275*sin(a),ry=-i*360/7,rz=-18,s=rand(.58,1.08)):
        lathe(0,0,0,[(0,.093),(.543,.046),(.693,.138),(.791,.189),(.833,.186),(.733,.113),(.611,.03)],'blue',8)
        ring(0,.814,0,.181,.017,'glow',8)
        ball(0,.755,0,.071,'sky')
hit(0,.26,0,.608,.52,.608)

start('Geode Garden')
for i in range(10):
    x,z = rand(-.493,.493),rand(-.36,.36)
    ball(x,.121,z,.224,pick(rocks),.63,n=6,l=4)
    shard(x,.179,z,rand(.37,1.06),rand(.097,.192),pick(['blue','violet','lilac']),-28*x)
shard(0,.099,0,1.396,.235,'violet',-11)
hit(0,.518,0,.892,1.036,.637)

start('Limestone Needles')
for x,z,h,r in [(0,-.23,1.94,.288),(.313,0,1.17,.195),(-.376,-.14,.795,.241),(-.045,.273,.674,.163),(.529,.244,.41,.143)]:
    lathe(x,0,z,[(0,r*1.2),(.13*h,r),(.64*h,.41*r),(.89*h,.28*r),(h,.062*r)],'mist',7)
    drum(x,.143*h,z,1.011*r,.111*h,'stone',7,.931*r)
hit(0,.42,0,1.02,.84,.735)
hit(0,1.31,-.23,.297,1.124,.297)

start('Giant Maidenhair','detail')
for u,v in hoop(13):
    h = rand(.372,.911)
    for j in range(1,6):
        f = j/6
        for s in sides:
            blade(u*f*.537,h*(1.7*f-.82*f*f),v*f*.537,s*v*.178+u*.119,
                  .099,-s*u*.178+v*.119,.073,'fern' if j>3 else 'moss')
    path([(u*.537*f,h*(1.7*f-.82*f*f),v*.537*f) for f in [0,.33,.66,1]],.014,'leaf',5)

start('Lantern Reeds','detail')
for i in range(15):
    x,z = rand(-.44,.44),rand(-.28,.28)
    h = rand(.47,1.28)
    rod((x,0,z),(x*1.19,h,z),.013,'moss')
    blade(x,0,z,x*.58+.072,h*.88,z*.93,.042,'fern')
    if i%2:
        ball(x*1.19,h,z,.047,'sun',2.62,n=7)
        ring(x*1.19,h-.084,z,.037,.013,'bronze',7)

start('Buried Taproot')
for u,v in hoop(8):
    path([(0,.414,0),(.337*u,.169,.337*v),(.66*u,.067,.66*v)],.083,'bark')
    rod((.66*u,.067,.66*v),(.903*u,.022,.86*v),.084,'oak',.014)
    if v>0:
        shroom(.62*u,.097,.617*v,.28,'turq')
lathe(0,0,0,[(0,.413),(.33,.325),(.823,.287),(.959,.316)],'oak',9)
drum(0,.962,0,.264,.019,'pine',9)
for r in [.091,.155,.204]:
    ring(0,.978,0,r,.009,'bark',9)
hit(0,.477,0,.578,.954,.578)

start('Blooming Snare')
for u,v in hoop(9):
    blade(0,.027,0,u*.691,rand(.19,.402),v*.691,.158,'leaf')
lathe(0,0,0,[(0,.179),(.316,.341),(.663,.242),(.85,.316),(.817,.248),(.514,.077)],'moss')
ring(0,.824,0,.30,.061,'rose')
for u,v in hoop(12):
    rod((.279*u,.849,.279*v),(.223*u,1.033,.223*v),.046,'pearl',0,5)
    blade(.239*u,.791,.239*v,.334*u,.153,.334*v,.12,'red')
ball(0,.687,0,.116,'acid')
hit(0,.437,0,.554,.874,.554)

start('Cavern Nest')
for i in range(16):
    with pose(ry=22.5*i):
        rod((-.309,rand(.048,.185),.31),(.272,.121,.419),.043,pick(woods),.018)
for x,z,h in [(-.169,-.122,.383),(.142,-.034,.44),(-.062,.173,.31)]:
    ball(x,h/2,z,.149,'ice',h/.298,n=9)
    for i in range(5):
        a = rand(-1.4,1.4)
        ball(x+.128*sin(a),h*.716,z+.128*cos(a),.018,'turq',1.33,n=5,l=4)
hit(0,.14,0,.774,.28,.774)

start('Flowering Lily Raft','detail')
for x,z,r in [(-.342,.015,.362),(.134,-.178,.383),(.464,.276,.208)]:
    drum(x,.014,z,r,.028,'moss',10)
    for u,v in hoop(6):
        rod((x,.03,z),(x+r*.88*u,.03,z+r*.88*v),.009,'fern',.002)
for i in range(2):
    for u,v in hoop(8,.4*i):
        blade(.134,.043,-.178,u*(.288-.149*i),.129+i*.14,v*(.288-.149*i),.097,'rose' if not i else 'pink')
ball(.134,.149,-.178,.068,'hot')


# Pantry
start('Waxwheel Wedge','food',.09)
for j in range(7):
    a,b = j*.191,(j+1)*.191
    with pose(rx=-90):
        prism([(0,0),(.327*cos(a),.327*sin(a)),(.327*cos(b),.327*sin(b))],.084,.168,'honey')
        p,q = (.326*cos(a),.326*sin(a),.085),(.326*cos(b),.326*sin(b),.085)
        face([(*p[:2],.008),(*q[:2],.008),(*q[:2],.165),(*p[:2],.165)],'red')
for x,y,r in [(.044,.118,.02),(.12,.052,.031),(.215,.123,.025),(.256,.057,.023)]:
    disc(x,y,.001,r,.004,'oak',9)
for x,z in [(.079,-.086),(.188,-.184),(.239,-.081)]:
    drum(x,.169,z,.029,.004,'sand',8)

start('Scored Loaf','food',.104)
ball(0,0,0,.304,'pine',.431,.568,n=14,l=8)
for x in [-.144,0,.144]:
    with pose(x,.116-abs(x)*.128,0,ry=31):
        ball(0,0,0,.026,'bone',.516,3.45,n=8,l=4)

start('Cellar Apple','food',.026)
for s in sides:
    ball(s*.034,.108,0,.092,'red',1.212,1.125)
rod((0,.163,0),(.025,.279,0),.012,'bark')
blade(.012,.222,0,-.143,.057,.031,.049,'fern')
ball(-.066,.163,.077,.017,'coral',1.426)

start('Honey Ham','food',.23)
with pose(rz=-58):
    lathe(0,0,0,[(0,.126),(.115,.195),(.265,.154),(.393,.052)],'cherry')
    drum(0,.002,0,.114,.021,'rose')
    drum(.019,-.014,0,.039,.015,'pearl')
    rod((0,.366,0),(0,.541,0),.042,'bone')
    for s in sides:
        ball(s*.034,.539,0,.049,'pearl')
    for y,r in [(.089,.187),(.177,.186),(.252,.162)]:
        ring(0,y,0,r,.008,'honey')

start('Cave Truffle','food',.047)
ball(0,.112,0,.127,'mud',.887,1.15,n=8)
for i in range(24):
    t,a = rand(0,tau),rand(-.96,1.1)
    ball(cos(a)*cos(t)*.113,.112+.094*sin(a),cos(a)*sin(t)*.13,.038,pick(['bark','mud','oak']),n=6,l=4)
shroom(-.036,.206,0,.124,'rose',18)

start('Ember Pepper','food',.016)
with pose(rz=77):
    lathe(0,0,0,[(0,0),(.075,.036),(.199,.062),(.259,.058),(.28,.021)],'coral',9)
    drum(0,.269,0,.059,.034,'moss',7,.027)
    path([(0,.276,0),(0,.326,0),(-.033,.368,0)],.014,'leaf')

start('Silver Smelt','food',.076)
ball(0,0,0,.221,'steel',.437,.329,n=12)
ball(-.009,.021,0,.194,'sea',.396,.368)
prism([(-.162,0),(-.291,.087),(-.27,-.078)],0,.026,'turq')
prism([(-.117,.054),(.036,.062),(-.039,.128)],0,.023,'deep')
for s in sides:
    ball(.13,.026,.052*s,.024,'pearl')
    ball(.134,.026,.072*s,.012,'ink')
    prism([(-.062,-.052),(.055,.021),(.049,-.028)],.061*s,.02,'turq')

start('Cavern Grapes','food',.057)
for j in range(4):
    for u,v in hoop(7-j*2,.82*j):
        r = [.112,.076,.042,0][j]
        ball(u*r,-.079*j,v*r,.057,pick(['plum','violet','dusk']),n=8)
rod((0,-.032,0),(.059,.148,0),.012,'bark')
for s in sides:
    blade(.041,.118,0,s*.157,-.035,.048,.093,'moss')

start('Frost Turnip','food',.068)
lathe(0,0,0,[(0,0),(.076,.064),(.135,.115),(.188,.131),(.222,.128)],'pearl',10)
drum(0,.245,0,.128,.063,'violet',10,.053)
for u,v in hoop(7):
    blade(0,.257,0,u*.165,rand(.108,.25),v*.165,.047,'fern')

start('Golden Honeycomb','food',.11)
for i,j in [(0,0),(-1,0),(1,0),(-.5,.863),(.5,.863),(-.5,-.863),(.5,-.863)]:
    with pose(i*.108,j*.108,0,rx=90):
        drum(0,0,0,.062,.069,'brass',6)
        drum(0,.036,0,.05,.017,'sun',6)
for x in [-.06,.042]:
    ball(x,-.158,.028,.019,'honey',2.327)


# Denizens
def eyes(x,y,z,r,c='gold'):
    for s in sides:
        ball(s*x,y,z,r,c,1.13,.83)
        ball(s*x,y,z+r*.684,r*.59,'ink',1.27,.641,n=8)
        ball(s*x-r*.163,y+.31*r,z+r,r*.219,'white',n=6,l=4)


start('Basil Snail','food',.123)
ball(0,.089,0,.137,'fern',.624,2.44)
ball(0,.175,.242,.119,'fern',1.239)
ball(0,.234,-.059,.18,'bronze',1.04,1.028)
for s in sides:
    with pose(.134*s,.238,-.05,ry=90*s):
        path([(cos(i*.498)*(.143-.006*i),sin(i*.498)*(.143-.006*i),.047) for i in range(22)],.019,'honey',5)
    rod((s*.057,.244,.257),(s*.092,.396,.334),.018,'moss')
eyes(.092,.401,.329,.043,'pearl')

start('Thimble Crab','food',.157)
ball(0,.14,0,.233,'coral',.5,.812)
ring(0,.129,0,.222,.013,'wine',12,.81)
for s in sides:
    for j in range(3):
        z = j*.107-.14
        path([(s*.156,.097,z),(s*(.374-.031*j),.134,z*1.381),(s*.4,.015,z*1.94)],.022,'red')
    rod((s*.145,.109,.107),(s*.291,.226,.223),.04,'wine')
    ball(s*.284,.254,.257,.093,'red',.922,1.211)
    for j in sides:
        rod((s*.276,.26+.046*j,.284),(s*.219,.281+.034*j,.423),.055,'coral',.005)
eyes(.083,.239,.113,.044,'bone')

start('Catacomb Bat','food',.076)
ball(0,.21,0,.147,'dark',1.31)
ball(0,.326,.062,.135,'slate',.94)
for s in sides:
    prism([(.041*s,.393),(.161*s,.537),(.127*s,.336)],.066,.062,'dark')
    prism([(.069*s,.39),(.139*s,.488),(.11*s,.368)],.099,.014,'rose')
    p = (.247*s,.431)
    for a,b in [((.098,.131),(.235,.21)),((.235,.21),(.334,.115)),((.334,.115),(.449,.226)),((.449,.226),(.562,.175)),((.562,.175),(.577,.326))]:
        prism([p,(a[0]*s,a[1]),(b[0]*s,b[1])],0,.026,'dusk')
        rod((*p,.021),(b[0]*s,b[1],.021),.011,'night',.006)
    path([(.117*s,.286,0),(*p,0),(.577*s,.326,0)],.022,'dark')
    rod((s*.041,.279,.176),(s*.035,.214,.185),.016,'pearl',0)
eyes(.057,.341,.175,.033,'sun')
ball(0,.297,.195,.028,'rose',.671)

start('Lantern Toad','food',.292)
ball(0,.171,0,.253,'moss',.692,1.105)
ball(0,.132,.119,.17,'bone',.591)
ball(0,.252,.168,.227,'fern',.571,.731)
for s in sides:
    ball(s*.208,.131,-.091,.122,'leaf',.846,1.41)
    rod((s*.16,.145,.084),(s*.22,.041,.226),.045,'moss')
    for i in range(3):
        rod((s*.218,.039,.216),(s*(.153+.064*i),.021,.329),.014,'fern')
    ball(s*.129,.339,.18,.085,'moss')
eyes(.127,.362,.24,.066,'sun')
path([(-.149,.215,.279),(0,.196,.326),(.149,.215,.279)],.009,'leaf')
for i in range(8):
    ball(rand(-.114,.114),.331,rand(-.165,.031),.025,'acid',.51,n=7,l=4)

start('Burrow Mouse','food',.092)
ball(0,.149,-.058,.152,'mud',.934,1.39)
ball(0,.173,.126,.128,'sand',.885,1.145)
ball(0,.151,.237,.067,'bone',.79,1.11)
ball(0,.17,.311,.023,'rose')
for s in sides:
    disc(s*.11,.268,.077,.083,.039,'mud')
    disc(s*.11,.268,.102,.064,.018,'rose')
    for j in sides:
        ball(.096*s,.031,.132*j,.038,'sand',.691,1.86)
        rod((s*.036,.15+.013*j,.282),(s*.155,.151+.042*j,.301),.004,'bone',.001,4)
eyes(.072,.204,.233,.026,'ink')
path([(0,.064,-.182),(.126,.031,-.344),(.298,.024,-.251),(.28,.021,-.084)],.013,'rose')

start('Violet Millipede','food',.078)
for i in range(9):
    x,z = .102*sin(i*.733),.363-.09*i
    ball(x,.078,z,.097,'dusk' if i%2 else 'violet',.838,.924)
    ball(x,.156,z,.022,'lilac',.493,n=6,l=4)
    for s in sides:
        path([(x+s*.064,.089,z),(x+s*.124,.069,z-.01),(x+s*.152,.011,z+.033)],.011,'rose',5)
for s in sides:
    rod((s*.046,.106,.418),(s*.148,.212,.512),.009,'plum')
    ball(s*.148,.212,.512,.022,'pink')
eyes(.043,.103,.435,.03,'bone')

start('Mossback Tortoise','food',.371)
ball(0,.164,0,.288,'leaf',.721,1.23)
ring(0,.145,0,.289,.021,'sand',14,1.22)
for i in range(7):
    with pose(0,.265,0,ry=i*360/7):
        with pose(0,.024,.207,rx=28):
            drum(0,0,0,.102,.047,'moss',6,.089)
drum(0,.362,0,.133,.043,'fern',7,.104)
ball(0,.163,.324,.119,'fern',.8,1.183)
for s in sides:
    for j in sides:
        ball(s*.214,.071,j*.182,.082,'moss',.859,1.226)
eyes(.072,.189,.401,.031,'gold')
ball(0,.134,.458,.036,'honey',.71)

start('Puffcap Imp','food',.189)
ball(0,.234,0,.164,'bone',1.271,.82)
for s in sides:
    ball(s*.093,.053,.044,.082,'bark',.631,1.231)
    rod((s*.117,.256,0),(s*.244,.151,.08),.042,'bone')
    ball(s*.252,.157,.085,.055,'pine')
lathe(0,0,0,[(.342,.286),(.401,.347),(.514,.247),(.613,.089),(.652,.022)],'rose')
ring(0,.382,0,.316,.028,'pearl')
for u,v in hoop(7):
    ball(.21*u,.532,.21*v,.041,'pink',.611,n=7,l=4)
eyes(.059,.256,.124,.036,'ink')
ball(0,.183,.131,.019,'wine',.871)
blade(0,.63,0,-.169,.116,.045,.076,'fern')

start('Pearl Skitter','food',.133)
ball(0,.199,-.145,.179,'night',.965,1.23)
ball(0,.153,.088,.148,'blue',.806,.949)
for s in sides:
    for j in range(4):
        z = .133-j*.084
        mid = (s*(.252+.033*sin(j)),.243,1.93*z)
        rod((s*.089,.131,z),mid,.028,'dusk')
        rod(mid,(s*.361,0,z*2.47),.023,'violet',.005)
        ball(*mid,.036,'lilac',n=6,l=4)
    rod((s*.043,.121,.207),(s*.034,.049,.256),.022,'bone',0)
eyes(.05,.193,.207,.044,'glow')
eyes(.115,.216,.145,.021,'pink')
for j in range(4):
    ball(0,.377-j*.007,-.118-.052*j,.032,'pearl',.681,n=7,l=4)

start('Candle Drakeling','food',.49)
ball(0,.251,-.076,.227,'turq',1.086,1.599)
ball(0,.246,.189,.171,'bone',1.07)
ball(0,.46,.231,.193,'sea',.916,1.031)
ball(0,.402,.39,.15,'mint',.614,.912)
for s in sides:
    for j in sides:
        ball(s*.178,.094,.212*j-.031,.084,'turq',1.12,1.483)
    rod((s*.114,.542,.171),(s*.183,.768,.058),.059,'gold',.004)
    ball(s*.069,.457,.47,.015,'deep')
    prism([(.126*s,.387),(.387*s,.63),(.473*s,.337),(.261*s,.269)],-.083,.057,'coral')
    path([(.15*s,.338,-.046),(.387*s,.643,-.083),(.473*s,.337,-.083)],.022,'deep')
    rod((.387*s,.617,-.042),(.308*s,.31,-.042),.013,'honey')
eyes(.124,.498,.368,.05,'sun')
path([(0,.206,-.33),(.174,.103,-.55),(.427,.132,-.427),(.465,.276,-.34)],.049,'turq')
shard(.465,.268,-.34,.227,.064,'sun',-13)


# The order of the cube
def drop(x,y,z,r,c='jade'):
    lathe(x,y,z,[(0,r*.51),(.32*r,r*.911),(.84*r,r),(1.33*r,r*.82),(1.86*r,r*.39),(2.51*r,0)],c,10)
    ball(x-.355*r,y+1.14*r,z+r*.806,r*.126,'ice',1.622)


def cube(x,y,z,w):
    with pose(x,y,z,s=w):
        box(0,.5,0,1,1,1,'turq',.14)
        box(0,.515,.473,.814,.785,.097,'sea',.066)
        if w < .3:
            disc(0,.47,.526,.186,.046,'deep',8)
            jewel(0,.47,.568,.122,'sun')
            for a,h,r in [(-.211,.61,.064),(.184,.68,.052),(.093,.754,.035)]:
                ball(a,h,.537,r,'glow',n=6,l=4)
            box(-.211,.942,.316,.281,.086,.091,'ice')
            return
        seal(0,.47,.538,.169,'sun')
        for a,h,r in [(-.211,.61,.064),(.184,.68,.052),(.093,.754,.035)]:
            ball(a,h,.537,r,'glow')
        for j in range(11):
            a,b = rand(-.324,.324),rand(.216,.844)
            if abs(a)>.21 or b<.292:
                wheel(a,b,.53,rand(.012,.043),.008,'mint',8)
        for s in sides:
            for j in range(3):
                ball(.493*s,.241+.251*j,rand(-.251,.251),.037,'mint',1.339)
        box(-.211,.942,.316,.281,.086,.091,'ice')


start('Saint of Slime')
drum(0,.131,0,.741,.262,'slate',8,.664)
drum(0,.298,0,.611,.107,'brass',8)
cube(0,.351,0,.818)
wheel(0,1.063,-.249,.597,.029,'gold',20)
for u,v in hoop(12):
    rod((u*.604,1.063+.604*v,-.249),(u*.727,1.063+.727*v,-.249),.025,'brass',.005)
hit(0,.58,0,1.008,1.16,1.011)

start('Gelatinous Wake','detail')
for i in range(9):
    x,z,r = .203*sin(i*.754),i*.277-1.085,.112+.036*i
    ball(x,.02,z,r,'turq',.092,1.133,n=9,l=4)
    ball(x-.096,.022,z,r*.531,'jade',.123,n=7,l=4)
    for j in sides:
        ball(x+j*r*1.286,.022,z+.098,.058,'sea',.443,n=7,l=4)

start('Fission Buds','detail')
for i in range(6):
    a = i*tau/6
    with pose(.322*cos(a),0,.339*sin(a),ry=rand(-22,22)):
        cube(0,0,0,rand(.094,.238))
drop(0,0,0,.241)

start('Acid Font')
lathe(0,0,0,[(0,.568),(.144,.65),(.305,.542),(.612,.619),(.621,.53),(.44,.451)],'dark',10)
ring(0,.587,0,.619,.036,'brass',10)
drum(0,.598,0,.54,.041,'jade',10)
for j in range(10):
    x,z = rand(-.326,.326),rand(-.329,.329)
    ball(x,rand(.604,.731),z,rand(.035,.097),'acid',.899)
for j in range(3):
    ball(.097*(j-1),.512,.616,.057,'jade',rand(1.96,3.12))
hit(0,.34,0,1.117,.68,1.117)

start('Dissolution Vat')
for y in [.149,1.573]:
    drum(0,y,0,.611,.298,'iron',10)
    for j in sides:
        ring(0,y+.102*j,0,.609,.025,'brass',10)
drum(0,.861,0,.537,1.179,'turq',14)
for u,v in hoop(6,pi/6):
    rod((u*.573,.226,v*.573),(u*.573,1.487,v*.573),.038,'copper')
for j in range(13):
    t = rand(-1.36,1.36)
    ball(.513*sin(t),rand(.418,1.334),.513*cos(t),rand(.024,.064),'jade')
with pose(0,.874,.551,rz=-32,s=1.353):
    key()
dial(0,1.567,.611,.173)
flange(0,1.748,0,.323)

start('Mass Gauge')
box(0,.074,0,.798,.148,.597,'slate')
box(0,.831,0,.371,1.497,.241,'deep')
box(-.062,.879,.131,.127,1.305,.032,'ink')
box(-.062,.573,.146,.088,.659,.041,'acid')
for j in range(13):
    box(.081,.26+.101*j,.139,.132 if j%3==0 else .068,.018,.046,'gold')
seal(0,1.631,.061,.243)
for s in sides:
    drum(.219*s,.849,0,.042,1.457,'copper')

start('Ooze Reliquary')
drum(0,.139,0,.456,.278,'bronze',8,.341)
for u,v in hoop(4,pi/4):
    rod((u*.361,.193,v*.361),(u*.361,1.002,v*.361),.027,'gold')
    shard(u*.361,.991,v*.361,.149,.046,'sun')
for y in [.299,.948]:
    ring(0,y,0,.349,.037,'gold',8)
drop(0,.327,0,.243,'jade')
ring(0,.584,0,.277,.015,'glow')
ball(0,1.154,0,.078,'acid')

start('Melted Portcullis',info='0.99 m between lower bars. Headroom is 1.5 m.')
for s in sides:
    post(1.12*s,2)
    for i in range(2):
        x = s*(.854-.268*i)
        path([(x,1.988,0),(x,.969+.163*i,0),(x+s*.084,.716+i*.267,0)],.059,'iron')
        ball(x+s*.085,.693+i*.261,0,.087,'jade',1.582)
        hit(x,1.316+.131*i,0,.16,1.33-.263*i,.145)
        ball(x,.026,0,.224,'turq',.116,1.121)
        rod((x,0,0),(x-.057*s,.294-.094*i,.051),.059,'steel')
        hit(x,.121,0,.132,.256,.131)
    hit(s*.316,1.737,0,.161,.475,.161)
    rod((s*.316,1.625,0),(s*.316,2,0),.061,'steel')
    ball(s*.316,1.58,0,.086,'jade',1.54)
box(0,2.02,0,2.714,.193,.613,'slate')
hit(0,2.02,0,2.714,.193,.613)

start('Cult Standard')
drum(0,.069,0,.384,.138,'slate',8,.297)
drum(0,1.291,0,.041,2.417,'brass',8)
rod((-.622,2.261,0),(.622,2.261,0),.037,'gold')
prism([(-.479,2.24),(.479,2.24),(.479,1.153),(0,.861),(-.479,1.153)],.046,.048,'deep')
for s in sides:
    box(s*.42,1.704,.079,.041,1.096,.021,'gold')
    rod((s*.423,1.16,.078),(0,.925,.078),.021,'gold')
    ball(s*.624,2.261,0,.069,'brass')
    for j in range(2):
        wheel((.397-.221*j)*s,2.243,.055,.073,.018,'brass',8)
with pose(0,1.632,.091,rz=45):
    box(0,0,0,.493,.493,.062,'sea')
seal(0,1.63,.131,.184,'hot')
drop(0,2.443,0,.108)
hit(0,1.21,0,.126,2.42,.126)
hit(0,.087,0,.557,.174,.557)

start('Throne of the Unbound')
for i in range(2):
    box(0,.125+i*.224,0,2.23-i*.32,.25,1.98-i*.26,'slate' if not i else 'mist')
box(0,.72,0,1.54,.529,1.352,'dark')
box(0,.989,.123,1.253,.189,1.126,'wine')
prism([(-.776,.681),(.776,.681),(.776,2.267),(0,2.937),(-.776,2.267)],-.553,.311,'deep')
for s in sides:
    x = s*.743
    box(x,1.248,.103,.291,.881,1.22,'slate')
    box(x,1.664,.071,.312,.104,1.311,'brass')
    box(x,1.613,-.58,.198,1.953,.314,'stone')
    rod((x,2.266,-.392),(0,2.941,-.392),.052,'gold')
    drop(x,1.72,.464,.163,'jade')
    shard(x,2.536,-.584,.445,.116,'glow')
    seal(x,1.252,.724,.127,'acid')
    hit(x,1.31,.024,.29,.82,1.18)
wheel(0,2.043,-.361,.491,.042,'gold')
cube(0,1.694,-.261,.556)
for j in range(3):
    ball(.114*(j-1),.781,.656,.088,'jade',1.673)
hit(0,.233,0,2.01,.466,1.829)
hit(0,.744,0,1.53,.622,1.32)
hit(0,1.829,-.574,1.58,1.708,.334)

from micro import sewer_floor
from blackwater import sewer
from forage import forage
sewer_floor()
sewer()
forage()
collections = ['Stonework','Passages','Underworks','Hideout','Treasure',
               'Arcanum','Grotto','Pantry','Denizens','Order of Slime','Sewer Micro',
               'Blackwater Masonry','Blackwater Depths','Drain Forage','Deep Forage']
