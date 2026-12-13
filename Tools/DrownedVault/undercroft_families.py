from forms import *
import forms as f
def bind(helpers):
    for key in ['eyes','fang','legs','reptile_head','wings','frog','rat','spider','griffon','beetle']:
        globals()[key]=helpers[key]
# Modular sculpts for the wider roster. All species IDs refer to bestiary.json.
def ears(skin):
    for s in sides:
        fang((s*.18,.69,0),(s*.42,.839,-.07),.099,skin)
        fang((s*.187,.705,.045),(s*.375,.818,-.036),.062,'coral')

def helm(c):
    ball(0,.796,0,.242,c,.59,.96)
    ring(0,.785,0,.237,.026,'brass',12)
    for s in sides:
        box(.198*s,.669,.084,.057,.19,.154,c)
    if not f.lod:
        for i in range(5):
            ball(.226*sin(i*.54-1.08),.788,.226*cos(i*.54-1.08),.024,'gold',n=6,l=3)

def lantern(x,y,z):
    wheel(x,y,z,.067,.012,'bronze')
    drum(x,y-.146,z,.086,.171,'sun',6)
    for h in [-.056,-.235]:
        drum(x,y+h,z,.105,.041,'bronze',6)
    for s in sides:
        rod((x+s*.07,y-.235,z+.047),(x+s*.07,y-.056,z+.047),.012,'oak')

def folk(i):
    skin,cloth,trim={
    0:('pitch','iron','gold'),7:('bronze','oxide','fire'),8:('sand','oak','red'),9:('mud','night','gold'),
    10:('bone','cherry','sand'),15:('pine','mud','oxide'),16:('sand','turq','bronze'),
    18:('sand','marl','leaf'),20:('dark','wine','lilac'),21:('pitch','dusk','gold'),
    24:('sedge','bog','rust'),25:('sand','leaf','spore'),26:('mint','moss','rose'),
    27:('plum','dusk','pink'),30:('stone','slate','mist'),32:('ash','leaf','violet'),
    33:('froth','slag','cherry'),35:('honey','mud','rust'),36:('fern','oak','sun'),
    37:('moss','iron','copper'),38:('sedge','wine','gold'),43:('ash','bark','bone'),
    44:('sand','steel','blue'),45:('sand','pine','bone'),47:('oxide','iron','red'),
    48:('sky','dusk','brass'),49:('coral','wine','amber'),50:('rust','deep','brass'),
    51:('marl','mud','rot'),52:('slag','brick','fire'),53:('sand','marl','honey'),
    54:('ice','sky','white'),55:('brick','wine','fire'),56:('mist','steel','ice'),
    57:('sea','deep','pearl'),58:('slick','bog','rust'),60:('sand','blue','gold'),
    62:('olive','mud','sand'),64:('mud','cherry','brass'),65:('bone','ash','blue'),
    66:('mud','pearl','gold'),68:('violet','plum','jade'),70:('sea','turq','coral'),
    71:('honey','leaf','bone'),72:('bone','duck','oak'),73:('froth','deep','moss'),
    74:('ink','pitch','lilac'),75:('bone','dark','jade'),77:('bone','iron','fire'),
    78:('ice','deep','glow'),80:('pink','leaf','mint'),81:('sand','ink','rose'),
    83:('mud','bark','red'),85:('sand','iron','fern'),86:('slate','cherry','brass'),
    89:('froth','bark','bone'),90:('duck','mulch','sedge')}[i]
    heavy=i in (10,15,24,43,47,58,62,77,83,90)
    r=.25 if heavy else .187
    if i in (57,58,70):
        path([(0,.27,0),(0,-.06,0),(.24,-.18,-.22),(.33,.01,-.37)],.127,skin)
        for s in sides:
            fang((.33,0,-.37),(.33+.165*s,.23,-.49),.098,trim)
    elif i in (51,74,78):
        for j in range(4):
            ball(.049*j,.17-.111*j,-.056*j,.234-.035*j,cloth)
    elif i!=16:
        for s in sides:
            rod((.105*s,.186,0),(.133*s,-.126,0),.055 if i==75 else .078,skin if i in (71,75,77,89,90) else cloth)
            box(.138*s,-.126,.036,.152,.138,.22,'bark' if i!=75 else 'bone')
            if not f.lod:
                drum(.131*s,-.043,0,.087,.039,trim,8)
    if i in (75,77):
        rod((0,.112,0),(0,.57,0),.045,'bone')
        for j in range(4):
            ring(0,.451-.071*j,0,r-.021*j,.025,'bone',10,.69)
    else:
        drum(0,.312,0,r*.87,.407,cloth,10,r*1.12,depth=.83)
        if i in (9,18,20,21,25,26,38,60,65,66,72,73,74,78,81):
            drum(0,.136,0,.242,.226,cloth,10,.152)
            box(0,.267,-.162,.432,.626,.081,trim)
        ring(0,.227,0,r*.957,.032,'bark',10,.84)
        box(0,.222,r*.84,.111,.089,.039,trim)
        if not f.lod:
            for j in range(3):
                ball(0,.443-.062*j,r*.88,.017,trim,n=6,l=4)
    for s in sides:
        arm=.122 if heavy else .086
        x=r+.126
        path([(s*r,.44,0),(s*x,.306,.021),(s*(x+.012),.273,.187)],arm*.72,skin if heavy or i in (75,77) else cloth,6)
        ball(s*(x+.012),.267,.204,arm,skin)
        if i in (0,7,9,15,37,38,44,47,50,62,77,83,85):
            ball(s*r,.469,0,arm*1.53,trim,.74,1)
            if not f.lod:
                ball(s*r,.468,arm*1.45,.026,'brass')
    if i==50:
        with pose(0,.669,.083,s=1.38): reptile_head(skin)
        fang((0,.164,-.063),(.272,.031,-.524),.126,skin)
        lantern(.337,.239,.208)
        return
    ball(0,.674,0,.225,skin,1.034,.965)
    if i in (15,24,26,36,37,38,47,48,49,53,54,55,56,68,73,80):
        ears(skin)
    if i not in (0,43):
        eyes(.093,.692,.182,.059,trim if i in (7,20,21,52,74,78) else 'pitch' if i in (75,77) else 'amber')
    if i in (35,77,86):
        ball(0,.596,.225,.134,skin,.83,1.36)
        ball(0,.615,.369,.073,'pitch',.73,.49)
        for s in sides:
            ball(.174*s,.843,0,.085,skin,1.45)
    elif i in (75,89,90,33,32):
        box(0,.57,.161,.205,.08,.068,'pitch')
        for j in range(4):box(j*.043-.064,.59,.204,.032,.053,.027,'bone')
    elif i!=0:
        fang((0,.666,.176),(0,.61,.32 if i in (36,37,38,73) else .256),.058,skin)
    if i in (36,37,38,47,15,62,90,24):
        for s in sides: fang((s*.088,.537,.151),(s*.106,.622,.241),.035,'bone')
    if i in (0,7,37,44,47,85):
        helm(cloth)
        if i==0:
            box(0,.68,.196,.338,.157,.096,'steel')
            box(0,.71,.25,.243,.032,.017,'glow')
        if i in (37,47,85):ball(0,.936,-.057,.066,trim,1.57,2.7)
    elif i in (38,60,66):
        drum(0,.857,0,.192,.104,trim,9,.208)
        for x,z in hoop(7):fang((.181*x,.891,.181*z),(.23*x,1.037,.23*z),.056,trim)
        jewel(0,.86,.201,.066,'red')
    elif i in (8,18,20,21,25,64,65,72,73,81):
        ball(0,.766,-.04,.249,cloth,.91)
        if i in (18,25,64,73):
            drum(0,.867,0,.319,.047,trim)
            drum(.03,.982,0,.212,.21,cloth,10,.045)
        if i in (8,64,81):box(0,.595,.164,.325,.145,.119,trim)
    elif i in (10,24,30,49,53,54,55,56,68,71,77):
        for s in sides:fang((s*.126,.816,0),(s*.287,1.096,-.097),.079,'bone')
    elif i not in (75,74,78):
        for j in range(5):fang((0,.858,.142-j*.073),(.054,.991+.085*sin(j),.032-j*.073),.071,trim)
    if i in (30,45,48,49,53,54,55,56,68,80):
        with pose(0,.39,-.17,s=.953):wings(cloth,trim)
    if i in (36,44,72):lantern(-r-.138,.253,.22)
    if i in (38,9,25,21,66,60):
        jewel(0,.447,.187,.07,'jade')
    if i in (7,10,15,25,62,66,71):
        for j in [-1,0,1]:fang((.096*j,.575,.139),(.061*j,.315+abs(j)*.061,.217),.075,trim)
    if i in (27,35,70):
        for s in sides:
            for j in range(3):
                fang((s*.125,.415-j*.092,-.092),(s*(.412+j*.062),.827-j*.193,-.242),.07,trim)

    if i==47:
        box(0,.581,.202,.31,.135,.09,'red')
        for j in range(4):box(j*.057-.086,.589,.254,.027,.089,.02,'bronze')
        for s in sides:
            fang((s*.163,.836,.041),(s*.299,1.093,.111),.077,'gold')
    if i==37:
        for s in sides:
            box(s*.117,.368,.172,.148,.101,.042,'steel')
        wheel(-.28,.736,0,.068,.011,'gold')
    if i==36:
        box(0,.367,-.212,.339,.397,.27,'oak')
        for s in sides:box(s*.106,.364,-.217,.042,.43,.293,'sand')
    if i==38:
        for j in range(5):
            ball(.143*sin(j*.47-.94),.441-.084*cos(j*.47-.94),.163,.034,'gold')
        for s in sides:
            fang((s*.216,.508,0),(s*.315,.714,-.049),.064,'bone')

def wild(i):
    hide,mark={
    12:'honey glow',23:'pitch red',76:'bone ash',88:'ink rust',91:'fern leaf',92:'soot ash',93:'mud coral',
    94:'soot pearl',96:'pitch bark',98:'mud sand',99:'oak bone',100:'sand pine',101:'slate white',104:'duck olive',
    105:'pine bone',106:'dark ice',107:'mud black',109:'oak honey',112:'slag ash',114:'bark rust',119:'mud bone',
    122:'ash black',123:'sand pitch',124:'sea deep',134:'pine sand',136:'pearl mud',139:'pine cherry',140:'sand ink',
    141:'honey oak',142:'fern sea',143:'mud bark',144:'mist slag',147:'pitch violet',150:'ash white',151:'honey bone',
    156:'basalt ash',157:'cherry bone',158:'honey bone',168:'pine pitch',171:'slate steel',172:'oak pearl',173:'mist dark'}[i].split()
    hoof=i in (76,100,105,107,109,119,122,136,144,151,157,171)
    long=i in (104,124,134,142,172)
    large=i in (96,98,99,114,150,156)
    h=.46 if hoof else .17 if long else .311
    r=.342 if large else .163 if long else .244
    if i==76:
        path([(0,0,-.471),(0,0,.421),(0,.457,.492)],.046,hide)
        for j in range(6):wheel(0,-.055,-.319+j*.123,.188,.026,hide)
    else:
        ball(0,0,0,r,hide,1.024,.47/r)
    for s in sides:
        for t in sides:
            if i==91 and t==1:continue
            thick=r*(.223 if hoof else .334)
            root=(s*r*.656,.036,.276*t)
            joint=(s*r*(1.51 if long else .78),-h*.56,t*.325-.06)
            tip=(s*r*(1.36 if long else .79),-h,t*.317)
            rod(root,joint,thick*1.37,hide,thick)
            rod(joint,tip,thick,hide,thick*.73)
            ball(*tip,thick,mark,.87,1.36)
    y=.442 if hoof else .028 if long else .172
    if i==91:y=.408
    rod((0,0,.228),(0,y,.439),r*.72,hide,.136)
    for s in (sides if i==23 else [0]):
        with pose(s*.184,y,.449,ry=s*18,s=1.2 if large else 1):
            ball(0,0,0,.181,hide,1.075,1.127)
            ball(0,-.058,.157,.123,mark if i!=104 else hide,.793,2 if long or hoof else 1.25)
            eyes(.092,.056,.142,.048,'amber' if i!=76 else 'pitch')
            if not long:ball(0,-.04,.281 if not hoof else .377,.049,'pitch',.71)
            for k in sides:
                if large or i in (92,93,141,143,134,172):
                    ball(k*.151,.125,0,.061,hide,1.14,.63)
                elif not long and i!=91:
                    fang((.112*k,.111,0),(.157*k,.355 if i in (144,140) else .248,-.029),.061,hide)
                if i in (105,109,119,122,136):
                    path([(.073*k,.116,-.069),(.196*k,.309,-.1),(.24*k,.455,-.29)],.038,mark)
                    if i in (105,109,119):
                        for j in range(1 if i==105 else 3):
                            fang((.2*k,.32+.039*j,-.109-.046*j),(.28*k,.479+.05*j,.033-.052*j),.03,mark)
                if i in (98,114,158,91,104):
                    fang((k*.089,-.09,.24),(k*.142,.065 if i in (98,114) else -.246,.292),.031,'bone')
            if i==156:fang((0,.023,.227),(0,.319,.354),.068,'bone')
            if i in (141,106,88,123,12):
                for a,b in hoop(10):ball(a*.192,b*.177,-.092,.097,mark)
    if i in (100,98,114,171):ball(0,r*.756,-.092,.21,mark,.86,1.35)
    if i in (123,139,168,158,94,112,91,104,124,142):
        for j in range(6):
            z=-.31+j*.111
            ball(0,r*.72,z,r*.83,mark,.429,.145)
    if i in (107,144,151,157,171):
        box(0,.226,-.109,.491,.118,.36,'oak')
        box(0,.294,-.21,.409,.097,.119,'cherry')
        for k in sides:box(k*.239,.008,-.103,.066,.264,.22,'mud')
    if long or i==91:fang((0,0,-.263),(.12,-.09,-1.044),r*.76,hide)
    elif not large:
        path([(0,.003,-.356),(.047,.062 if not hoof else -.175,-.56),(.153,.236 if not hoof else -.32,-.656)],.043,mark)

def bird(i):
    c,d={6:'sky night',82:'wine amber',95:'ink plum',97:'red cherry',108:'oak pearl',113:'dark wine',
         118:'bronze ash',126:'ice white',132:'soot sand',137:'pine ash',146:'mud bone',152:'rust sand',154:'ink night',170:'slag rose'}[i].split()
    bat=i in (82,95,113,152)
    ball(0,0,0,.204,c,1.34,1.431)
    if bat:
        for s in sides:
            hub=(s*.4,.391)
            for j in range(4):
                a=(s*(.118+.196*j),-.171+.049*j*j)
                b=(s*(.118+.196*(j+1)),-.171+.049*(j+1)**2)
                prism([hub,a,b],-.036,.042,d)
                rod((*hub,0),(*a,0),.021,c)
            rod((.12*s,.068,0),(*hub,0),.043,c)
    elif i!=6:wings(c,d)
    y=.435 if i in (6,132,170) else .184
    rod((0,.052,0),(0,y,.176),.118,d)
    ball(0,y,.176,.198,d)
    eyes(.091,y+.032,.331,.081 if i in (146,126) else .049)
    if bat and i!=152:
        for s in sides:fang((.101*s,y+.11,.119),(.175*s,y+.378,.061),.078,c)
        if i==82:fang((0,y,.286),(0,y-.115,.729),.038,'ash')
    else:fang((0,y-.035,.301),(0,y-.139,.76 if i in (6,152) else .522),.115,'honey')
    for s in sides:
        path([(.089*s,-.103,0),(.121*s,-.55 if i==6 else -.277,0),(.126*s,-.55 if i==6 else -.277,.11)],.031,'rust')
    for j in range(3):fang((0,0,-.153),(.143*(j-1),-.171,-.559),.078,c)

def fish(i):
    c='red' if i==148 else 'sky' if i==155 else 'deep'
    ball(0,0,0,.211,c,1.25,2.57)
    ball(0,-.104,.076,.184,'pearl',.733,2.15)
    eyes(.131,.046,.351,.058)
    for s in sides:
        fang((s*.149,0,0),(s*.493,-.117,-.215),.092,c)
        fang((0,0,-.41),(0,s*.326,-.747),.102,c)
        for j in range(3):ball((.198-j*.007)*s,.036,.069+j*.051,.015,'ink',6,1)
    fang((0,.169,0),(0,.47,-.16),.117,c)
    if i==149:
        path([(0,0,.396),(0,.48,.592),(0,.63,.821)],.118,'deep')
        ball(0,.659,.884,.165,'deep',.8,1.36)
        eyes(.111,.684,1.005,.051)

def coils(i):
    c='deep' if i in (102,116) else 'leaf'
    for j in range(3):
        ring(0,j*.144,0,.394-.063*j,.098,c,14)
    path([(0,.32,.217),(.12,.589,.041),(0,.776,.236)],.093,c)
    ball(0,.78,.301,.163,'moss',.84,1.51)
    eyes(.097,.797,.449,.053)
    if c=='leaf':
        for s in sides:
            ball(.114*s,.652,.101,.102,c,1.67,.65)
            fang((s*.082,.755,.451),(s*.065,.636,.503),.024)
    for j in range(8):
        ball(.39*sin(j*.785),.089,.39*cos(j*.785),.043,'spore')

def crawler(i):
    c='rust' if i in (3,69) else 'red' if i in (103,117) else 'amber' if i==133 else 'marl'
    legs(4,.539,.196,.211,c)
    ball(0,0,0,.315,c,.801,1.38)
    eyes(.143,.122,.348,.066)
    if i==133:
        wings('mist','ice')
        for j in range(3):wheel(0,0,-.11*j,.243,.034,'pitch')
        fang((0,0,-.351),(0,-.041,-.643),.064,'pitch')
    if i in (3,69):
        for j in range(4):ball(0,.121,-.306+.131*j,.258,'oxide',.623,.32)
    for s in sides:
        if i==69:
            path([(s*.11,.059,.211),(s*.343,.42,.393),(s*.217,.473,.67)],.026,'rust')
            ball(s*.217,.473,.67,.097,'amber',.51)
        elif i!=133:
            rod((s*.151,0,.204),(s*.43,.086,.356),.056,c)
            ball(s*.431,.112,.386,.144,c,.81,1.23)
            fang((s*.379,.113,.422),(s*.299,.166,.646),.076,'bone')
    if i==159:
        path([(0,0,-.339),(0,.338,-.516),(0,.596,-.283),(0,.606,.056)],.079,'root')
        fang((0,.606,.056),(0,.421,.213),.062,'amber')

def spawn(i):
    if i==1:
        # Winged enchanted crystal with a single watching eye.
        prism([(-.104,.24),(.104,.24),(.071,-.208),(0,-.429),(-.071,-.208)],0,.069,'ice')
        prism([(0,-.391),(.024,.174),(-.024,.174)],.038,.011,'sky')
        box(0,.238,0,.493,.083,.11,'brass')
        ball(0,.245,.053,.113,'deep')
        ball(0,.245,.143,.068,'glow')
        ball(0,.245,.201,.026,'ink',1.67,.53)
        rod((0,.288,0),(0,.522,0),.049,'violet')
        jewel(0,.529,0,.093,'gold')
        for s in sides:
            for j in range(3):
                fang((.152*s,.221,0),((.362+.045*j)*s,.498-.111*j,0),.061,'pearl')
    elif i in (12,23,76,88,91,92,93,94,96,98,99,100,101,104,105,106,107,109,112,114,119,122,123,124,134,136,139,140,141,142,143,144,147,150,151,156,157,158,168,171,172,173):wild(i)
    elif i in (6,82,95,97,108,113,118,126,132,137,146,152,154,170):bird(i)
    elif i in (102,116,131,169):coils(i)
    elif i in (3,69,103,117,133,159):crawler(i)
    elif i in (138,148,149,155):fish(i)
    elif i in (128,160):
        for j in range(12):
            t=j*.46
            ball(0,.066*t+.151*sin(t),.129*cos(t),.067+.003*j,'honey' if j%2 else 'sand')
        ball(0,.451,.087,.139,'pine')
        eyes(.077,.49,.187,.049)
        rod((0,.436,.15),(0,.404,.389),.064,'sand',.043)
        for j in range(5):fang((0,.205+j*.049,-.047),(0,.228+j*.048,-.229),.036,'amber')
    elif i in (11,13,14,19,40,67,174,175):
        c={11:'pitch',13:'brass',14:'bronze',19:'copper',40:'leaf',67:'coral',174:'pewter',175:'ice'}[i]
        ball(0,0,0,.268,c,1,1.4)
        ball(0,.022,.172,.182,'bone',1.31)
        wings(c,'ink' if i in (11,40) else 'sand')
        with pose(0,.29,.23,s=1.16):reptile_head(c)
        path([(0,0,-.24),(.293,-.127,-.483),(.57,.019,-.505)],.069,c)
        fang((.549,.021,-.503),(.653,.239,-.438),.079,c)
        for s in sides:
            ball(s*.21,-.203,0,.107,c,1.1,1.7)
            for j in range(i%4+1):fang((s*.139,.302,.157),(s*(.242+j*.042),.541-.08*j,.041),.041,c)
    elif i in (4,5,28,29):
        tall=i==5
        c='violet' if i==29 else 'coral' if i==28 else 'fern' if tall else 'leaf'
        h=.88 if tall else .431
        drum(0,h/2,0,.162,h,'oak' if i<6 else 'bone',9,.114)
        for j in range(7):
            x,z=sin(j*.9),cos(j*.9)
            fang((0,.106,0),(x*.312,0,z*.312),.081,'bark' if i<6 else 'sand')
            if i<6:
                rod((0,h*.4,0),(x*.3,h,z*.3),.056,'oak')
                ball(x*.246,h,z*.246,.227,c if j%2 else 'moss')
            elif i==29:path([(0,.169,0),(.34*x,.231,.34*z),(.454*x,.041,.454*z)],.033,c)
        if i<6:ball(0,h+.209,0,.323,c)
        else:
            drum(0,h,0,.376,.157,c,12,.138)
            for x,z in hoop(7):ball(x*.233,h+.024,z*.233,.053,'pearl')
        eyes(.073,h*.576,.131,.057,'sun')
    elif i in (22,125,145,41):
        c='ink' if i==22 else 'duck' if i==41 else 'rose'
        ball(0,.235,0,.244,c,1.57)
        eyes(.13,.164,.182,.077)
        for j in range(8):
            x,z=cos(.785*j),sin(.785*j)
            path([(0,.1,0),(.19*x,-.029,.19*z),(.387*x,-.207,.387*z),(.547*x,-.132,.547*z)],.056,c)
            if not f.lod:ball(.386*x,-.247,.386*z,.031,'pink')
        if i==22:drum(0,.357,0,.364,.478,c,10,.018)
        if i==41:
            for s in sides:fang((s*.124,.253,.152),(.049*s,.18,.48),.083,'bone')
    elif i in (31,34,39,51,61,87):
        c={31:'sea',34:'wine',39:'wet',51:'marl',61:'honey',87:'glow'}[i]
        if i==31:box(0,.3,0,.61,.6,.61,c,.081)
        else:ball(0,.145,0,.354,c,1 if i==87 else .65)
        if i==87:
            for j in range(5):fang((.1*sin(j),.325,.1*cos(j)),(.13*sin(j),.72-j*.04,-.15),.101,'sky')
        else:
            for j in range(9):
                x,z=.283*sin(j*.7),.283*cos(j*.7)
                ball(x,.124 if i!=31 else .274,z,.127 if i!=31 else .058,c if j%2 else 'mint' if i==31 else c)
                if i==34:ball(x*1.31,.166,z*1.31,.054,'pearl')
            eyes(.113,.248,.294,.071)
    elif i in (2,59):
        if i==2:
            with pose(rx=-21):
                box(0,0,0,.739,1.17,.091,'wine')
                box(0,0,.048,.608,1.026,.022,'honey')
                box(0,0,.063,.526,.939,.022,'red')
                for j in range(9):rod((j*.079-.312,-.541,0),(j*.079-.312,-.719,.061),.014,'sand')
                jewel(0,0,.078,.215,'gold')
        else:
            box(0,.163,0,.821,.335,.556,'oak')
            with pose(0,.513,-.067,rx=-26):box(0,0,0,.82,.13,.55,'pine')
            for s in sides:box(s*.279,.161,0,.082,.349,.577,'bronze')
            for j in range(9):fang((j*.081-.324,.322,.211),(j*.081-.324,.426,.233),.035,'bone')
            path([(0,.312,.081),(0,.36,.364),(.151,.148,.452)],.075,'rose')
        eyes(.156,.185,.275 if i==59 else .081,.058)
    elif i in (46,63,79):
        if i==46:griffon()
        else:
            wild(157 if i==63 else 141)
            with pose(0,.21,-.094):wings('pearl','ice' if i==63 else 'gold')
            if i==79:drum(0,.401,.421,.219,.105,'gold')
    elif i==16:
        wild(107)
        with pose(0,.342,.318,s=.776):folk(i)
    elif i==84:
        path([(0,0,0),(.115,.286,0),(0,.561,0)],.127,'moss')
        ball(0,.631,0,.173,'leaf')
        for j in range(4):fang(((j-1.5)*.071,.692,0),((j-1.5)*.131,.934,.107),.062,'fern')
    elif i in (162,163,164,165,166,167):
        saved_lod=f.lod
        count=7 if not saved_lod else 5 if saved_lod==1 else 3
        f.lod=min(2,saved_lod+1)
        try:
            for j in range(count):
                t=j*2.4
                with pose(.339*cos(t),.121*sin(j*3.7),.339*sin(t),ry=29*sin(t),s=.21):
                    if i in (162,166):bird(95 if i==162 else 154)
                    elif i==163:beetle()
                    elif i==164:fish(148)
                    elif i==165:rat()
                    else:coils(169)
        finally:
            f.lod=saved_lod
    elif i in (111,130):
        frog()
        if i==130:
            for j in range(8):ball(.169*sin(j*.785),.194,-.123+.144*cos(j*.785),.066,'olive')
    elif i in (135,161):
        spider()
        if i==135:
            for s in sides:
                for j in range(5):fang((s*.191,.227,.047-j*.081),(s*.329,.364,-j*.081),.051,'pine')
    elif i==153:rat()
    else:folk(i)


