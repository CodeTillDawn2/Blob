"""Close-up details, ornaments and wear for a small player's eye level."""
from forms import *


def enrich():
    first = items[:]

    def at(number):
        items[:] = first[:number]
        rng.seed('Patina'+str(number))

    def diamond(x,y,z,r,c):
        prism([(x-r,y),(x,y+r*1.45),(x+r,y),(x,y-r*1.45)],z,.014,c)

    def screw(x,y,z,r=.035):
        disc(x,y,z,r,.022,'brass',8)
        rod((x-r*.58,y-r*.27,z+.012),(x+r*.58,y+r*.27,z+.012),.004,'bronze',n=4)

    def ivy(x,y,z,length):
        pts = [(x+.047*sin(11*f),y-f*length,z+.021*cos(7*f)) for f in np.linspace(0,1,9)]
        rod((x,y,z-.14),pts[0],.017,'leaf')
        path(pts,.013,'leaf',5)
        for j,(a,b,d) in enumerate(pts):
            s = (-1)**j
            r = rand(.048,.103)*(1-j*.054)
            with pose(a,b,d,rz=32*s):
                prism([(0,.012),(-r,-r*.44),(0,-r*1.76),(r,-r*.44)],.014,.019,pick(['moss','leaf','fern']))
                rod((0,0,.024),(0,-r*1.44,.024),.007,'fern',.002,4)

    def cleft(x,y,z,length):
        with pose(x,y,z,s=length):
            pts = [(0,0),(.13,-.33),(.047,-.36),(.214,-.721),(.193,-.734),(.352,-1)]
            for j,((a,b),(u,v)) in enumerate(zip(pts,pts[1:])):
                prism([(a,b),(a+.037-j*.005,b),(u,v)],0,.003,'dark')
                rod((a,b,.002),(u,v,.002),.006,'slate',.003,4)
            prism([(.193,-.716),(.206,-.716),(.094,-.821)],0,.002,'slate')

    def runes(width,y,z,n,color):
        for i in range(n):
            x = width*((i+.5)/n-.5)
            with pose(x,y,z,s=width/n*.346):
                for p,q in pick([
                    [((0,-1),(0,1)),((-.63,.22),(0,.82)),((0,.82),(.63,.22))],
                    [((-.42,-.71),(.42,.73)),((.42,-.71),(-.42,.73))],
                    [((-.57,.53),(.46,.53)),((.46,.53),(-.42,-.62)),((-.42,-.62),(.48,-.62))],
                    [((-.45,-.68),(-.45,.77)),((-.45,.26),(.47,.89)),((-.45,-.12),(.5,.32))],
                ]):
                    rod((*p,0),(*q,0),.083,color,n=5)

    at(1)
    with pose(rx=-90):
        for a,b in [(-.762,.964),(.326,-.045),(-.714,-.05),(.142,.934)]:
            cleft(a,b,.003,rand(.28,.491))
    at(2)
    for a in range(8):
        with pose(ry=45*a):
            for s in sides:
                box(s*.094,.001,.641,.032,.012,.081,'honey',.004)
            drum(0,0,.537,.043,.029,'sea',6)
    at(3)
    ivy(-.63,2.961,.312,.985)
    ivy(-.411,2.941,.31,.463)
    for x,y in [(.227,1.67),(.776,2.121),(-.818,.813)]:
        cleft(x,y,.222,.262)
    runes(1.34,2.827,.282,10,'brass')
    at(4)
    ivy(-.154,2.957,-.342,.854)
    ivy(.073,2.981,-.343,.484)
    for j in range(3):
        with pose(-.54,0,-.54,ry=45):
            box(0,.407+j*1.06,.115,.232,.15,.254,'iron')
            screw(0,.404+j*1.06,.246)
    at(5)
    for s in sides:
        for i in range(3):
            diamond(1.25*s,.548+.419*i,.293,.079,'slate')
            diamond(1.25*s,.548+.419*i,.304,.037,'brass')
        for j in range(1,6):
            angle=j*pi/13
            x,y=s*cos(angle)*1.229,2+sin(angle)*1.229
            with pose(x,y,.311,rz=-s*angle*180/pi):
                box(0,0,0,.046,.339,.042,'slate')
                box(0,0,.02,.021,.249,.014,'turq')
        screw(s*1.25,.137,.36,.049)
    ivy(-1.33,2.371,.389,.601)
    at(6)
    for a in range(4):
        with pose(ry=a*90):
            diamond(0,2.412,.293,.087,'brass')
            jewel(0,2.434,.313,.048,'sea')
            runes(.226,.139,.412,3,'brass')
    at(7)
    for i in range(5):
        x,z=rand(-.291,.29),rand(-.269,.269)
        rod((x,1.018,z),(x+.055,rand(1.18,1.36),z),.089,pick(rocks),.022,5)
    ivy(.312,1.13,.44,.531)
    at(8)
    for i in range(8):
        for s in sides:
            disc(.871*s,.2*i+.105,1.6-i*.4,.037,.026,'brass',6)
        if i in [1,3,6]:
            cleft(rand(-.69,.55),.2*i+.139,1.602-i*.4,.108)
    at(9)
    for a in range(12):
        with pose(ry=30*a):
            with pose(0,.658,.43,rx=-90):
                diamond(0,0,0,.094,'brass')
                diamond(0,0,.009,.058,'turq')
            screw(0,.512,.947,.041)
    at(10)
    for s in sides:
        with pose(ry=s*90):
            for j in range(8):
                diamond(.5*j-1.75,1.382,1.06,.053,'brass')
            ivy(.84,1.469,1.084,.68)
            ivy(1.061,1.454,1.082,.38)
            cleft(-1.829,.647,.998,.259)
    at(11)
    for s in sides:
        for j in range(4):
            box(.758*s,.681+j*.176,.097,.121,.066,.062,'bronze')
            screw(.758*s,.681+j*.176,.132,.024)
        rod((s*.596,.449,.102),(s*.126,1.102,.102),.031,'bark')
        rod((s*.596,1.702,.102),(s*.126,1.334,.102),.031,'bark')
    runes(1.452,2.242,.319,10,'gold')
    at(12)
    for s in sides:
        for j in range(5):
            cleft(s*rand(.398,1.218),.391+j*.418,.361,rand(.113,.303))
        ivy(s*1.036,2.814,.433,.911 if s==1 else .418)
    at(13)
    for i in range(7):
        x = .38*(i-3)
        for y in [1.012,1.218]:
            ring(x,y,0,.054,.009,'brass',8)
        diamond(x,2.239,.173,.063,'bronze')
        screw(x,2.239,.181,.025)
    at(14)
    for j in range(6):
        with pose(0,.61,0,rz=j*60):
            for s in sides:
                box(0,.493,s*.477,.043,.041,.776,'bronze')
                for k in range(3):
                    ball(0,.499,s*(.142+k*.272),.032,'gold',n=6,l=4)
    at(15)
    for s in sides:
        box(.818*s,.547,.755,.086,.952,.061,'slate')
        for y in [.239,.851]:
            screw(.818*s,y,.788)
    ivy(-.562,1.123,.871,.656)
    at(16)
    for s in sides:
        for j in range(3):
            z = (j-1)*.678
            box(s*.849,.551,z,.348,.039,.095,'bronze')
            drum(s*.849,.581,z,.041,.035,'brass',6)
        for j in range(12):
            ring(rand(.35,.597)*s,.16,rand(-.88,.88),rand(.018,.076),.006,'sea',7)
    at(17)
    for s in sides:
        for i in [-3,-1,1,3]:
            x,z = .65*s,.35*i
            y = .76+.24*(i/4)**2
            rod((x,.241,z),(x,y,z),.018,'sand',n=5)
            for j in range(3):
                ring(x,y-.031*j,z,.034,.013,'bone',7)
    at(18)
    for s in sides:
        for j in range(4):
            z = j*.329-.516
            box(s*.717,-.079,z,.084,.142,.097,'bronze')
            drum(s*.717,-.003,z,.027,.025,'gold',6)
    at(19)
    for s in sides:
        for i in range(4):
            rod((s*.889,1.206+i*.059,-.147),(s*.769,1.069+i*.064,.252),.019,'sand')
        disc(s*.83,.148,.401,.069,.037,'brass',6)
    at(20)
    for i in range(11):
        x,z = rand(-1.12,1.16),rand(-.52,.484)
        ball(x,.024,z,rand(.013,.041),'sea',.447,n=6,l=4)
    for j in range(3):
        drum(-.743+j*.094,.027,-.29+j*.154,.107-j*.014,.019,'leaf',9)
    for number, specs in {
        21:[(.426,.176,'bronze')], 22:[(.561,.635,'brass'),(1.263,.561,'iron')],
        25:[(.274,.31,'bronze')],27:[(.589,.143,'brass')],
        28:[(.835,.892,'slate')],36:[(.418,.456,'bronze'),(.64,.456,'bronze')],
        94:[(.366,.553,'bronze')],95:[(.259,.599,'gold')],97:[(.203,.387,'gold')]
    }.items():
        at(number)
        for y,r,c in specs:
            ring(0,y,0,r,.014,c,16)
            for a in range(8):
                with pose(ry=a*45):
                    screw(0,y,r+.006,.023)
    at(23)
    runes(.893,.093,.315,7,'gold')
    at(24)
    for j in range(4):
        with pose(ry=j*90):
            box(0,.158,.538,.52,.028,.073,'iron')
            for k in range(5):
                box((k-2)*.089,.177,.542,.038,.019,.046,'sun')
    at(26)
    for s in sides:
        for y in [.144,.541]:
            box(s*.668,y,0,.224,.093,.33,'bronze')
            screw(s*.668,y,.171)
    at(29)
    for s in sides:
        with pose(ry=90*(1+s)):
            box(0,.694,.658,.448,.389,.045,'bronze')
            studs(0,.688,.691,.377,.301,.019)
            diamond(0,.697,.694,.093,'gold')
    at(30)
    runes(1.06,1.69,.128,9,'gold')
    for s in sides:
        diamond(s*.643,1.161,.113,.072,'brass')
    at(31)
    for s in sides:
        for j in sides:
            screw(s*.986,.711,j*.448,.029)
    for i in range(8):
        ball(rand(-.45,.362),.899,rand(.269,.39),.018,'honey',.6,n=5,l=4)
    at(32)
    for s in sides:
        screw(s*.226,1.106,-.161,.03)
        box(s*.251,.781,-.214,.101,.053,.116,'brass')
        for j in range(5):
            box(s*.203,.656,j*.071-.126,.016,.008,.042,'honey')
    at(33)
    for s in sides:
        for j in range(9):
            box(s*.479,.709,.037+j*.103,.017,.011,.06,'bone')
        for j in range(5):
            box((j-2)*.184,.636,.978,.02,.097,.024,'honey')
    with pose(0,.713,.36,rx=-90):
        diamond(0,0,0,.168,'brass')
        diamond(0,0,.012,.11,'night')
        diamond(0,0,.021,.058,'bone')
    at(34)
    runes(1.159,2.058,.278,11,'honey')
    for s in sides:
        box(s*.808,1.051,.237,.077,1.926,.028,'pine')
        for i in range(5):
            screw(s*.81,.153+i*.46,.252,.022)
    at(35)
    box(-.211,.717,.543,.309,.168,.025,'bone')
    runes(.254,.713,.559,4,'bark')
    at(37)
    for s in sides:
        for j in range(6):
            t = j*.476+.118
            ball(s*.418,.547+.38*sin(t),.38*cos(t),.023,'gold',n=6,l=4)
        with pose(s*.6,.372,0,ry=90*s):
            disc(0,0,0,.08,.046,'brass')
            wheel(0,-.093,.037,.092,.018,'bronze')
    at(38)
    for s in sides:
        for j in range(6):
            box(.205*s,.191+j*.036,.313,.009,.018,.008,'bone')
        rod((.227*s,.13,-.221),(.261*s,.596,-.223),.043,'bark')
    diamond(0,.314,.319,.078,'cherry')
    screw(0,.324,.328,.029)
    at(39)
    for i in range(12):
        x,z = rand(-.349,.349),rand(-.305,.305)
        rod((x,.078,z),(x+.043,.189,z),.075,'ink',.034,6)
        ring(x,.159,z,.043,.009,'fire',6)
    at(40)
    runes(.596,.685,.324,6,'honey')
    for i in range(3):
        box(-.018,.88,.069+i*.041,.042,.016,.012,'red')

    at(41)
    with pose(rx=90):
        jewel(-.157,0,.011,.031,'glow')
        for s in sides:
            rod((-.157,s*.097,0),(-.157,s*.021,0),.007,'bronze',n=5)
        for i in range(4):
            rod((.014+i*.029,0,0),(.02+i*.029,0,0),.026,'bronze')
    at(42)
    for s in sides:
        for j in range(4):
            a = .532+j*.38
            ball(s*.119*sin(a),.024,.119*cos(a),.012,'ice',n=6,l=4)
    at(43)
    for j in range(8):
        with pose(ry=j*45):
            diamond(0,.206 if j%2==0 else .165,.274,.024,'bronze')
            ball(.092,.052,.242,.017,'pearl',n=7,l=4)
    at(44)
    for s in sides:
        jewel(s*.208,.328,.013,.019,'glow')
    at(45)
    for j in range(7):
        with pose(ry=45*(j+1)):
            diamond(0,.165,.16,.052,'brass')
            diamond(0,.167,.17,.033,'iron')
    at(46)
    for j in range(4):
        with pose(ry=45+90*j):
            jewel(0,.14,.111,.021,'jade')
    at(47)
    for a in range(10):
        with pose(ry=36*a):
            for j in range(3):
                box(0,.028+j*.047,.085,.008,.016,.014,'bronze',.001)
    at(48)
    for a in range(4):
        with pose(ry=a*90,rx=-90):
            diamond(0,.112,.086,.023,'brass')
    at(49)
    for i in range(6):
        with pose(ry=60*i+30):
            jewel(0,.091,.137,.024,'gold')
            diamond(0,.194,.146,.022,'brass')
    at(50)
    for s in sides:
        for i in range(3):
            with pose(s*.249,0,0,ry=90*s):
                wheel(0,0,i*.003,.017+.017*i,.004,'sand',10)
        with pose(.176*s,0,0,rz=90):
            ring(0,0,0,.069,.007,'brass')
    at(51)
    for a in range(6):
        with pose(ry=60*a):
            runes(.188,.074,.464,3,'honey')
    at(52)
    for i in range(4):
        ball(-.317+.087*i,.477+.066*sin(i*4),.264,.025,'glow',n=6,l=4)
    at(53)
    for j in range(16):
        t = j*pi/8
        rod((.58*cos(t),.894+.58*sin(t),0),(.667*cos(t),.894+.667*sin(t),0),.014,'gold')
        if j%4==0:
            jewel(.61*cos(t),.894+.61*sin(t),.034,.049,'glow')
    at(54)
    with pose(0,1.031,0,rx=20):
        box(.093,.265,.217,.059,.012,.224,'red')
        box(.091,.171,.358,.051,.221,.019,'red')
        diamond(.091,.079,.365,.021,'gold')
    at(55)
    for i in range(8):
        with pose(ry=i*45):
            diamond(0,1.038,.619,.045,'turq')
            rod((0,.391,.183),(0,.717,.174),.013,'brass')
    at(56)
    for i in range(6):
        with pose(ry=i*60):
            diamond(0,.823,.286,.038,'gold')
            diamond(0,.083,.292,.033,'turq')
    at(57)
    for j in range(14):
        t = j*pi/7
        drum(.297*cos(t),.019,.297*sin(t),.036,.038,'pearl',7)
    at(58)
    for j in range(12):
        with pose(0,1.249,0,rz=30*j+15):
            runes(.243,1.035,.175,3,'lilac')
    at(59)
    for u,v in hoop(4,pi/4):
        for y in [.201,.94]:
            drum(.33*u,y,.33*v,.047,.063,'gold',8)
    for j in range(8):
        with pose(ry=45*j):
            diamond(0,1.068,.372,.031,'gold')
    at(60)
    for s in sides:
        for j in sides:
            box(.262*s,.52,.264*j,.049,.483,.046,'turq')
    at(61)
    for i in range(6):
        x,z = .249*cos(i*1.047),.249*sin(i*1.047)-.141
        ball(x-.044,.817,z,.082,'sand',.24,.79,n=7,l=4)
    at(62)
    for j in range(14):
        with pose(ry=j*360/14):
            rod((0,0,.21),(.048,rand(.216,.413),.382),.026,'turq',.004)
            ball(0,.073,.328,.044,'sea',1.291,n=7,l=4)
    at(63)
    for s in sides:
        for j in range(5):
            t=j*.71
            rod((.527*s,.09,.168*cos(t)),(.71*s,.215+j*.049,.344*sin(t)),.055,'sky',.004,5)
    at(64)
    for i in range(14):
        x,z = rand(-.567,.427),rand(-.313,.387)
        ball(x,.061,z,.147,pick(rocks),.654,n=6,l=4)
    for i in range(7):
        x,z=rand(-.293,.277),rand(-.265,.251)
        rod((x,0,z),(x+.052,rand(.423,.817),z),.077,'ash',.011,5)
    at(66)
    for i in range(9):
        ball(rand(-.379,.433),.042,rand(-.199,.242),.116,'leaf',.439,n=7,l=4)
    at(67)
    for j in range(9):
        with pose(ry=40*j):
            rod((0,.415,.318),(.032,.827,.281),.021,'bark',.008,5)
    at(68)
    for i in range(3):
        ring(0,.422+i*.065,0,.321-i*.016,.011,'leaf',12)
    at(69)
    for j in range(11):
        with pose(ry=j*360/11):
            rod((-.151,.161,.303),(.182,.207,.353),.017,'honey',.005,5)
    at(70)
    for j in range(9):
        with pose(.134,.178,-.178,ry=40*j):
            rod((0,0,.022),(0,.069,.066),.006,'gold')
            ball(0,.069,.066,.017,'hot',n=5,l=4)
    at(71)
    for j in range(7):
        a,b = j*.191,(j+1)*.191
        rod((.326*cos(a),.163,-.326*sin(a)),(.326*cos(b),.163,-.326*sin(b)),.009,'red',n=6)
    at(72)
    for a in [-.144,0,.144]:
        with pose(a,.123-abs(a)*.153,0,ry=31):
            ball(0,0,0,.025,'oak',.566,4.201,n=10)
            ball(.014,.008,0,.017,'bone',.344,5.599,n=10)
    for j in range(24):
        x,z = rand(-.219,.219),rand(-.127,.127)
        height=.13*sqrt(max(0,1-(x/.305)**2-(z/.172)**2))
        if height>.05:
            ball(x,height-.001,z,.006,'pearl',.841,1.66,n=6,l=4)
    at(73)
    for j in range(14):
        t = rand(-1.34,1.34)
        dy = rand(-.069,.059)
        rr=sqrt(1-(dy/.111)**2)
        ball(.034*(1 if t>0 else -1)+.091*rr*sin(t),.11+dy,.101*rr*cos(t),.003,'honey',n=5,l=4)
    at(74)
    with pose(rz=-58):
        for j in range(6):
            with pose(ry=j*60):
                ball(0,.14,.183,.013,'coral',2.122,n=6,l=4)
    at(76)
    with pose(rz=77):
        for j in range(6):
            with pose(ry=j*60):
                prism([(-.021,.274),(0,.211),(.019,.273)],.055,.012,'moss')
        rod((.018,.12,.046),(.026,.213,.052),.008,'bone',.003)
        ball(.028,.228,.049,.005,'pearl',n=6,l=4)
    at(77)
    for s in sides:
        for i in range(4):
            x=-.086+i*.042
            for j in range(3):
                ball(x,.041*j-.029,s*(.065-.074*abs(x)),.021,'ice' if j<1 else 'turq',.873,.38,n=6,l=4)
    at(78)
    for i in range(8):
        t=i*2.13
        ball(.141*cos(t),.03,.138*sin(t),.009,'pink',n=6,l=4)
    at(79)
    for j in range(5):
        rod((0,.047+j*.011,0),(.029+j*.011,.015+j*.016,.037),.004,'bone',.001,5)
    at(80)
    for j in range(3):
        ball(.03,.091-j*.098,.047,.011,'hot',1.393,n=6,l=4)
    at(81)
    for i in range(7):
        ball(-.092+i*.031,.123,.318,.008,'moss',n=6,l=4)
    for s in sides:
        rod((s*.084,.158,.314),(s*.196,.176,.393),.012,'moss',.004)
        ball(s*.064,.21,.344,.02,'rose',.561,.452)
    at(82)
    for j in range(5):
        x=.062*(j-2)
        ball(x,.26-x*x*.91,-.031,.019,'honey',.46,n=6,l=4)
    at(83)
    for s in sides:
        ball(.052*s,.049,.046,.039,'plum',.761,1.49)
        rod((s*.106,.308,.131),(s*.183,.307,.164),.009,'slate',.001)
    at(84)
    for s in sides:
        for j in range(3):
            ball(s*(.153+.064*j),.022,.329,.024,'honey',.597,n=7,l=4)
        ball(s*.036,.259,.328,.011,'leaf')
    at(85)
    for j in range(3):
        ball(-.029+j*.024,.285,.139,.011,'mud',.533,2.091,n=6,l=4)
    at(86)
    for i in range(8):
        x,z = .102*sin(i*.733),.363-.09*i
        for s in sides:
            ball(x+s*.071,.124,z,.014,'rose',n=6,l=4)
    at(87)
    for i in range(7):
        with pose(0,.265,0,ry=i*360/7):
            with pose(0,.024,.207,rx=28):
                ring(0,.024,0,.056,.006,'fern',6)
    at(88)
    for s in sides:
        ball(s*.114,.216,.089,.021,'rose',.55,.48)
        rod((s*.035,.071,.123),(s*.108,.134,.099),.012,'sand')
    ring(0,.169,0,.161,.012,'bark',12,.82)
    diamond(0,.165,.136,.025,'gold')
    at(89)
    for s in sides:
        for i in range(3):
            ball(s*(.089+i*.021),.346-i*.015,-.141,.016,'pink',n=7,l=4)
    at(90)
    for i in range(4):
        rod((0,.476,-.043-i*.089),(0,.598-.037*i,-.091-i*.095),.049,'gold',.001,5)
    for s in sides:
        for j in range(3):
            rod((s*(.135+.039*j),.069,.307),(s*(.135+.039*j),.031,.372),.022,'bone',.001,5)
    at(91)
    for a in range(8):
        with pose(ry=a*45):
            diamond(0,.134,.647,.066,'brass')
            jewel(0,.14,.674,.028,'glow')
    at(92)
    for i in range(8):
        z=i*.277-1.085
        ring(.203*sin(i*.754),.045,z,.044+i*.016,.009,'sea',10,.649)
        ball(.203*sin(i*.754)+.031,.053,z,.022,'mint',.66,n=6,l=4)
    at(93)
    for j in range(8):
        t=tau*j/8
        ball(.201*cos(t),.323,.19*sin(t),.025,'mint',n=6,l=4)
    at(94)
    for j in range(10):
        with pose(ry=j*36):
            diamond(0,.243,.545,.067,'turq')
    at(95)
    for i in range(9):
        t = -1.01+i*.265
        with pose(ry=t*180/pi):
            wheel(0,rand(.469,1.324),.536,.039,.007,'sea',9)
    at(96)
    for j in range(4):
        screw(-.154,.381+j*.318,.114,.019)
    at(97)
    for i in range(4):
        with pose(ry=i*90):
            diamond(0,.123,.367,.052,'sea')
    at(98)
    for s in sides:
        ivy(1.13*s,2.084,.356,.477)
    at(99)
    for s in sides:
        for j in range(6):
            box(s*.37,1.299+j*.148,.081,.015,.048,.013,'bone')
    runes(.513,2.09,.078,6,'brass')
    at(100)
    for s in sides:
        for i in range(6):
            diamond(.753*s,1.007+i*.222,-.405,.048,'gold')
        for i in range(3):
            diamond(s*(.276+i*.201),.681,.678,.063,'brass')
    runes(1.209,.373,.865,11,'gold')
    items[:] = first
