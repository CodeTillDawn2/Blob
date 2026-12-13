"""Two new foods at each doubling from 1 cm to 5.12 m."""
from forms import *
import forms


def meal(name,side,share):
    start(name,'food',side**3*share,info='Sewer forage for a cube at least %g cm across.' % (side*100))
    items[-1].gate = side**3
    items[-1].meal_span = side*(.58 if share<.25 else .806)


def eye_pair(x,y,z,r):
    for s in sides:
        ball(x*s,y,z,r,'sap')
        ball(x*s,y,z+r*.721,r*.6,'pitch',1.28,.61,n=8)
        if forms.lod==0:
            ball(x*s-.021,y+.023,z+r*1.021,.011,'ice',n=6,l=4)


def cap(x,y,z,r,c):
    rod((x,y,z),(x+.13*r,y+r,z),r*.149,'marl',.091*r)
    drum(x+.13*r,y+r,z,.488*r,.144*r,'sand',9,.453*r)
    drum(x+.13*r,y+r*1.189,z,.539*r,.333*r,c,9,r*.197)
    if forms.lod==0:
        for u,v in hoop(5):
            ball(x+(.13+.219*u)*r,y+1.324*r,z+.219*r*v,.061*r,'bone',.61,n=6,l=4)


def jointed_legs(n,c):
    for s in sides:
        for j in range(n):
            z=.336*(j/(n-1)-.5)
            path([(s*.183,.163,z),(s*.311,.224,z*1.484),(s*.384,.016,z*1.87)],.022,c,5)


def forage():
    meal('Yeast Raft',.01,.16)
    for i in range(7):
        x,z=.271*sin(i*2.39),.225*cos(i*2.39)
        ball(x,.117,z,.151,'marl',.683)
        cap(x,.156,z,.209+.08*sin(i),'olive')
    meal('Sour Millet',.01,.28)
    for i in range(5):
        with pose(.154*cos(i*1.26),.111,.154*sin(i*1.26),ry=i*71,rz=i*11):
            ball(0,0,0,.106,'honey' if i%2 else 'sand',.962,1.645)
            rod((0,.021,-.137),(.05,.16,-.263),.016,'reed',.002)
    meal('Drain Gnat',.02,.18)
    ball(0,.219,0,.143,'soot',1.09,1.817)
    ball(0,.261,.223,.121,'slag')
    eye_pair(.072,.29,.296,.067)
    jointed_legs(3,'scale')
    for s in sides:
        with pose(.198*s,.328,-.168,ry=-34*s,rz=s*19):
            ball(0,0,0,.136,'froth',.164,2.19)
            rod((0,.021,-.244),(0,.024,.234),.009,'duck')
    meal('Sump Roe',.02,.32)
    for i in range(9):
        ball(.262*cos(i*2.39),.139+.018*i,.224*sin(i*2.39),.122,'oxide' if i%3 else 'rust')
    for i in range(4):
        ball(.117*cos(i*1.57),.36,.112*sin(i*1.57),.121,'honey')
        ball(.117*cos(i*1.57),.478,.112*sin(i*1.57),.026,'bone',.48,n=6,l=4)

    meal('Armored Sowbug',.04,.22)
    jointed_legs(6,'root')
    for j in range(7):
        ball(0,.136,j*.09-.266,.235-.012*abs(j-3),'basalt' if j%2 else 'slag',.818,.442)
    eye_pair(.077,.157,.337,.041)
    meal('Violet Inkcap',.04,.32)
    for x,z,h in [(.106,-.041,.551),(-.186,.081,.312),(.023,.233,.21)]:
        cap(x,0,z,h,'dusk')
    meal('Furnace Roach',.08,.22)
    jointed_legs(3,'mulch')
    ball(0,.179,0,.234,'root',.537,1.631)
    ball(0,.174,.309,.143,'oxide',.792)
    for s in sides:
        ball(s*.098,.245,-.049,.119,'kiln',.52,2.412)
        path([(s*.076,.237,.396),(s*.239,.338,.514),(s*.389,.272,.647)],.009,'reed',5)
    eye_pair(.081,.21,.413,.041)
    meal('Algae Dumpling',.08,.31)
    ball(0,.286,0,.354,'sedge',.829)
    for u,v in hoop(9):
        rod((u*.279,.414,v*.279),(0,.637,0),.055,'olive',.021)
    ring(0,.493,0,.227,.021,'reed')
    for j in range(4):
        rod((0,.611,0),(.183*sin(j*2),.822,.147*cos(j*2)),.056,'duck',.006)

    meal('Cistern Newt',.16,.24)
    ball(0,.124,0,.171,'verdigris',.71,1.753)
    ball(0,.167,.292,.181,'duck',.684)
    for s in sides:
        for j in sides:
            path([(s*.113,.106,j*.139),(s*.24,.084,j*.203),(s*.276,.019,j*.142)],.038,'sedge')
        for j in range(4):
            ball(s*.088,.226,j*.075-.123,.021,'sap',n=6,l=4)
    path([(0,.113,-.211),(-.097,.052,-.459),(-.276,.042,-.519)],.055,'duck')
    eye_pair(.106,.227,.365,.054)
    meal('Rotroot Bulb',.16,.35)
    ball(0,.279,0,.284,'plum',.961)
    for u,v in hoop(8):
        rod((0,.203,0),(u*.246,0,v*.246),.042,'sand',.006)
        rod((0,.487,0),(u*.192,.834,v*.192),.064,'sedge',.009)
    meal('Blind Lamprey',.32,.22)
    pts=[(.178*sin(j*.638),.104,j*.094-.536) for j in range(12)]
    for j,(a,b) in enumerate(zip(pts,pts[1:])):
        rod(a,b,.042+j*.006,'duck',.048+j*.006)
    for j,pt in enumerate(pts):
        r=.048+.0064*j
        ball(*pt,r,'wet' if j%2 else 'verdigris',.941,1.413)
        if j>4:
            ball(pt[0],pt[1]+r,pt[2],.026,'froth',n=6,l=4)
    x,y,z=pts[-1]
    disc(x,y,z+.125,.109,.042,'pitch')
    wheel(x,y,z+.163,.094,.022,'wine')
    for u,v in hoop(9):
        rod((x+.09*u,y+.09*v,z+.168),(x+.053*u,y+.053*v,z+.187),.008,'bone',.002)
    meal('Cellar Crab',.32,.31)
    jointed_legs(4,'oxide')
    ball(0,.219,0,.261,'rust',.66,1.17)
    for s in sides:
        rod((s*.149,.162,.125),(s*.37,.32,.321),.064,'oxide')
        ball(s*.366,.341,.39,.127,'kiln',1.11)
        for k in sides:
            rod((s*.347,.346+k*.052,.412),(s*.303,.356+k*.039,.603),.067,'rust',.004)
    eye_pair(.108,.336,.246,.061)

    meal('Whiskered Mudfish',.64,.21)
    ball(0,.247,0,.244,'wet',.933,1.649)
    ball(0,.213,.292,.269,'basalt',.784)
    prism([(0,.261),(.216,.531),(.191,.026)],-.399,.079,'duck')
    for s in sides:
        path([(s*.141,.193,.497),(s*.358,.216,.523),(s*.497,.126,.448)],.014,'reed')
        rod((s*.166,.176,.102),(s*.407,.171,-.216),.079,'verdigris',.004)
    eye_pair(.17,.324,.439,.054)
    meal('Moldheart Squash',.64,.36)
    for u,v in hoop(9):
        ball(u*.217,.311,v*.217,.17,'olive' if u>.2 else 'sedge',1.831)
    rod((0,.469,0),(.116,.798,0),.087,'root',.051)
    cap(-.095,.544,.168,.184,'oxide')
    meal('Mire Hog',1.28,.24)
    ball(0,.356,0,.335,'mulch',.92,1.51)
    ball(0,.367,.43,.266,'root',.955)
    ball(0,.311,.661,.141,'mud',.68)
    for s in sides:
        for j in sides:
            rod((.189*s,.035,.276*j),(.162*s,.336,.286*j),.064,'soot',.096)
        rod((.141*s,.249,.603),(.19*s,.419,.69),.046,'bone',.006)
        rod((.133*s,.527,.373),(.265*s,.718,.314),.09,'root',.007)
        ball(.063*s,.323,.781,.021,'mulch')
    eye_pair(.134,.473,.607,.041)
    meal('Cistern Bloom',1.28,.31)
    for u,v in hoop(12):
        rod((0,.049,0),(.461*u,.175,.461*v),.119,'duck',.003)
        ball(.216*u,.324,.216*v,.102,'plum',1.729)
    ball(0,.382,0,.224,'rust',1.097)
    for u,v in hoop(7):
        ball(.115*u,.602,.115*v,.045,'sap')

    meal('Grotto Tortoise',2.56,.23)
    ball(0,.273,0,.387,'bog',.796,1.174)
    ring(0,.244,0,.379,.039,'marl',12,1.166)
    ball(0,.228,.442,.157,'sedge')
    for s in sides:
        for j in sides:
            ball(s*.251,.109,j*.294,.116,'duck',.912,1.324)
    for u,v in hoop(7):
        cap(.18*u,.49,.18*v,.135+.065*u,'oxide')
    eye_pair(.094,.271,.543,.038)
    meal('Spore Queen',2.56,.32)
    lathe(0,0,0,[(0,.351),(.315,.193),(.688,.119),(.755,.235)],'marl')
    for u,v in hoop(6):
        cap(.264*u,.117,.264*v,.411+.085*v,'olive')
    cap(0,.111,0,.677,'rust')
    for j in range(5):
        ball(.2*sin(2*j),.847,.19*cos(2*j),.055,'sap')

    meal('Canal Wyrm',5.12,.26)
    for j in range(14):
        t=j*.398
        ball(.367*sin(t),.149+j*.026,.371*cos(t),.154,'duck' if j%2 else 'verdigris')
        rod((.367*sin(t),.249+j*.026,.371*cos(t)),(.49*sin(t),.399+j*.026,.49*cos(t)),.046,'sap',.002)
    ball(-.265,.636,.287,.193,'sedge')
    for s in sides:
        rod((-.265+s*.086,.731,.237),(-.265+s*.152,1,.101),.066,'bone',.003)
    eye_pair_offset=-.265
    with pose(eye_pair_offset,0,0):
        eye_pair(.108,.697,.413,.054)
    meal('Sunken Orchard',5.12,.39)
    ball(0,.161,0,.477,'mulch',.469)
    for u,v in hoop(11):
        h=.394+.149*sin(v*9)
        rod((0,.138,0),(.309*u,h,.309*v),.059,'root',.022)
        ball(.309*u,h,.309*v,.126,'plum' if u>0 else 'oxide',1.265)
        rod((.309*u,h+.129,.309*v),(.401*u,h+.263,.401*v),.049,'sedge',.002)
