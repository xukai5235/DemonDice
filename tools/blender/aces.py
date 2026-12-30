"""Build the six rigged tabletop aces in Blender 5.3. Run from the project root."""
import bpy, bmesh, math, sys
from pathlib import Path
from math import sin, cos, pi, radians
from mathutils import Vector as V, Euler, Matrix
ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT/'docs/art/blender/aces'
GAME = ROOT/'assets/models/aces'
for directory in (SOURCE,GAME):
    directory.mkdir(parents=True,exist_ok=True)
palette = dict(ink='221833',iron='393252',shadow='180f21',gold='f5a62d',edge='ffe596',
    bronze='965022',red='ce2031',wine='700e32',fire='ff5319',sun='fff14c',white='fff0d6',
    pearl='acbcd7',violet='6931ab',lilac='c07cff',dusk='371758',blue='1852af',deep='122856',
    sky='22baf0',ice='96ffff',teal='09707d',jade='26ed93',green='12704c',pine='103b36',
    lime='9dc449',wood='61382a',bark='341d29',stone='8f877f',sand='de954b',clay='ae572d',
    ruby='ff1545',sapphire='123d94',light='fffcd6')
sides=(-1,1)
def start():
    global verts,faces,colors,groups,bones,part,materials
    bpy.ops.wm.read_factory_settings(use_empty=True)
    verts,faces,colors,groups,bones,materials=[],[],[],{},{},{}
    joint('Body',(0,0,1.55),None)

def joint(name,p,parent='Body'):
    global part
    part=name
    if name not in bones:
        bones[name]=(V(p),parent)
        groups[name]=[]

def use(name):
    global part
    part=name

def add(points,polys,color):
    first=len(verts)
    verts.extend(points)
    groups[part].extend(range(first,len(verts)))
    for f in polys:
        faces.append(tuple(first+i for i in f))
        colors.append(color)

def rings(rows,color):
    n=len(rows[0])
    polys=[list(reversed(range(n)))]
    for j in range(len(rows)-1):
        for i in range(n):
            a,b=j*n+i,j*n+(i+1)%n
            polys.append((a,b,b+n,a+n))
    polys.append(list(range((len(rows)-1)*n,len(rows)*n)))
    add([p for row in rows for p in row],polys,color)

def lathe(x,y,profile,color,n=12,ratio=1,phase=0):
    rings([[(x+r*cos(i*2*pi/n+phase),y+r*ratio*sin(i*2*pi/n+phase),z)
        for i in range(n)] for z,r in profile],color)

def oval(p,r,c,n=12,tilt=0):
    x,y,z=p
    a,b,h=r
    rot=Matrix.Rotation(radians(tilt),3,'Y')
    rings([[V(p)+rot@V((a*cos(v)*cos(i*2*pi/n),b*cos(v)*sin(i*2*pi/n),h*sin(v)))
        for i in range(n)] for v in map(radians,[-88,-56,-29,0,29,56,88])],c)

def tube(points,rs,c,n=8,flat=1.0):
    pts=list(map(V,points))
    if isinstance(rs,(float,int)): rs=[rs]*len(pts)
    rows=[]
    last=None
    for j,p in enumerate(pts):
        tangent=(pts[min(j+1,len(pts)-1)]-pts[max(j-1,0)]).normalized()
        axis=last if last is not None else (V((0,1,0)) if abs(tangent.y)<.94 else V((1,0,0)))
        u=tangent.cross(axis).normalized()
        last=u.cross(tangent).normalized()
        rows.append([p+rs[j]*(u*cos(i*2*pi/n)+last*flat*sin(i*2*pi/n)) for i in range(n)])
    rings(rows,c)

def sp(a,b,w,c,end=.008,n=8):
    tube([a,b],[w,end],c,n)

def plate(points,c,h=.12):
    pts=list(map(V,points))
    mid=sum(pts,V())/len(pts)
    n=len(pts)
    add(pts+[mid+V((0,-h,0)),mid+V((0,h,0))],
        [(i,(i+1)%n,n) for i in range(n)]+[((i+1)%n,i,n+1) for i in range(n)],c)

def ring(center,r,w,c,n=20,aspect=1):
    x,y,z=center
    tube([(x+r*cos(i*2*pi/n),y,z+r*aspect*sin(i*2*pi/n)) for i in range(n+1)],w,c,6)

def gem(p,r,c):
    x,y,z=p
    oval(p,(r,r*.42,r*1.27),'gold',6)
    oval((x,y-.32*r,z),(r*.69,r*.44,r*.97),c,6)
    oval((x-r*.15,y-r*.73,z+.32*r),(r*.14,r*.08,r*.2),'light',6)

def armor(x,y,z,r,c):
    lathe(x,y,[(z-r*.4,r*.76),(z-r*.24,r),(z+r*.14,r*.94),(z+r*.55,r*.52)],c,10)
    lathe(x,y,[(z-r*.40,r*.8),(z-r*.28,r*1.04),(z-r*.18,r*1.02)],'gold',10)
    lathe(x,y,[(z+r*.24,r*.88),(z+r*.32,r*.8)],'edge',10)

def eye(s,x,y,z,c):
    oval((s*x,y,z),(.142,.07,.072),'shadow',8,-s*22)
    oval((s*x,y-.049,z),(.10,.044,.045),c,8,-s*22)
    oval((s*x,y-.087,z),(.014,.01,.04),'ink',6)

def talons(s,x,y,z):
    oval((x*s,y,z),(.23,.22,.16),'gold')
    for i in range(-1,2):
        a=x*s+i*.13
        tube([(a,y-.06,z),(a+i*.025,y-.24,z-.03),(a+i*.04,y-.32,z-.17)],[.084,.065,.009],'white',6)

def beasts(dragon):
    main,trim,crest=('red','wine','fire') if dragon else ('violet','dusk','white')
    oval((0,.13,1.3),(.59,.66,.76),main if dragon else 'sand')
    oval((0,-.1,1.82),(.64,.55,.76),trim)
    for i in range(4):
        armor(0,-.08,1.08+i*.25,.48+i*.048,main)
    for i in range(3):
        z=1.06+i*.212
        y=-.586-i*.05
        plate([(-.30,y,z+.134),(0,y-.072,z+.22),(.30,y,z+.134),(0,y-.096,z-.066)],'white' if dragon else 'gold',.041)
    gem((0,-.73,1.89),.235,'ruby' if dragon else 'lilac')
    tube([(0,0,2),(0,-.12,2.46),(0,-.36,2.85)],[.54,.35,.34],crest,12)
    for s in sides:
        for i in range(4):
            sp((.24*s,-.27,2.69-i*.12),((.5+i*.043)*s,-.24,2.53-i*.16),.17,crest)
        joint('Foot'+str(s),(.38*s,.15,1.3))
        oval((s*.49,.13,1.08),(.35,.48,.48),main if dragon else 'sand')
        tube([(s*.49,.14,1.04),(s*.67,.33,.66),(s*.64,-.04,.32)],[.28,.16,.12],main if dragon else 'sand')
        talons(s,.65,-.09,.29)
        joint('Claw'+str(s),(.46*s,-.04,2.05))
        tube([(s*.41,0,2.04),(s*.85,-.25,1.69),(s*.78,-.83,1.43)],[.31,.22,.14],main)
        armor(.66*s,-.14,1.98,.36,trim)
        sp((s*.75,-.12,2.1),(s*1.12,.08,2.37),.14,'gold')
        for i in range(3):
            oval((s*.81,-.45-i*.145,1.59-.055*i),(.19,.102,.19),'gold' if i!=1 else trim)
        talons(s,.78,-.87,1.4)
        joint('Wing'+str(s),(.43*s,.23,2.04))
        def w(x,z,y=.25):return (s*x,y,z)
        if dragon:
            wrist=w(1.81,3.36)
            tips=[w(.63,2.25),w(.98,1.65),w(1.55,1.31),w(2.08,1.25),w(2.35,1.75),w(2.23,2.74)]
            for i,(a,b) in enumerate(zip(tips,tips[1:])):
                mid=(V(a)+V(b))*.5
                mid.z+=.24
                plate([wrist,a,mid,b],'wine' if i%2 else 'red',.085)
                tube([wrist,mid.lerp(V(wrist),.44),mid],[.05,.022,.006],'fire',6)
            for a in tips:
                sp(wrist,a,.082,'gold',.016)
            tube([w(.38,2.03),w(1.09,2.42),w(1.84,3.35),w(1.94,3.85)],[.24,.15,.105,.004],'red')
            gem(w(1.82,3.35,.14),.15,'ruby')
            sp(w(1.82,3.39),w(1.6,3.69),.11,'edge')
        else:
            for row in range(3):
                for j in range(10):
                    a=radians(-32+10.5*j)
                    length=(1.57+.063*j)*(1-.21*row)
                    base=V(w(.55+.032*j,2.04+.023*j,.43-row*.16))
                    tip=base+V((s*cos(a)*length,.07,sin(a)*length))
                    mid=base.lerp(tip,.63)+V((s*.17,0,-.05))
                    col=['violet','white','lilac'][row]
                    tube([base,mid,tip],[.12,.205-.026*row,.006],col,6,.37)
                    sp(mid.lerp(tip,.59),tip,.082,'gold' if row!=1 else 'pearl',.005,5)
            tube([w(.35,2.04,0),w(1.1,2.43,0),w(1.31,3.28,0)],[.19,.16,.008],'gold')
            gem(w(1.13,2.59,-.11),.17,'violet')
        use('Body')
    joint('Head',(0,-.25,2.62))
    oval((0,-.43,2.85),(.5,.53,.47),main if dragon else 'white')
    for s in sides:
        eye(s,.26,-.875,2.92,'sun' if dragon else 'ice')
        sp((s*.08,-.94,2.98),(s*.67,-.44,3.28),.12,'gold' if dragon else 'pearl')
        for i in range(3):
            sp((s*.34,-.54,2.8+i*.11),(s*(.75+.09*i),.04,2.65+i*.26),.15,main if dragon else 'white')
        if dragon:
            pts=[(.32,-.27,3.1),(.78,-.18,3.31),(.96,-.14,3.6),(.84,-.22,3.9),(.55,-.28,4.01),(.36,-.34,3.87)]
            tube([(s*x,y,z) for x,y,z in pts],[.22,.20,.15,.107,.063,.006],'gold',10)
            for i in range(3):
                a,b=[V((s*x,y,z)) for x,y,z in pts[i:i+2]]
                sp(a.lerp(b,.46),a.lerp(b,.58),.22-i*.039,'bronze',.214-i*.039)
        else:
            sp((s*.23,-.21,3.03),(s*.67,.45,3.66),.18,'violet')
    if dragon:
        tube([(0,-.61,2.82),(0,-1.04,2.74),(0,-1.23,2.7)],[.37,.301,.217],'red',10)
        for s in sides:
            oval((s*.124,-1.224,2.77),(.062,.038,.055),'ink')
            sp((s*.301,-.713,2.64),(s*.46,-.62,2.22),.083,'edge')
            for i in range(3):sp((s*.184,-1.16+i*.15,2.62),(s*.18,-1.17+i*.15,2.45),.064,'white')
    else:
        for i in range(-2,3):
            sp((i*.119,-.3,3.08),(i*.23,.28,3.76-abs(i)*.1),.145,'white')
        tube([(0,-.73,2.83),(0,-1.12,2.81),(0,-1.31,2.55)],[.28,.18,.009],'gold',9)
    gem((0,-.83,3.15),.129,'ruby' if dragon else 'violet')
    joint('Jaw',(0,-.64,2.57),'Head')
    oval((0,-.925,2.57),(.239,.33,.133),'wine')
    oval((0,-.89,2.52),(.247,.377,.142),main if dragon else 'gold')
    joint('Tail',(0,.51,1.21))
    tube([(0,.5,1.2),(-.5,1,.85),(-1.12,.55,.53),(-1.11,-.19,.28),(-.48,-.65,.23)],[.26,.22,.147,.09,.035],main)
    for i in range(3):sp((-.61,-.6,.23),(.17-abs(i-1)*.25,-.81,.08+.18*i),.119,['fire','sun','fire'][i] if dragon else 'violet')

def whale():
    oval((-.52,-.12,2.46),(1.3,.92,.87),'blue',20,17)
    oval((-.67,-.27,2.26),(1.23,.81,.64),'white',20,17)
    # Pleated throat, brow filigree and saddle.
    for i in range(8):
        t=i/8
        tube([(-1.79+.42*t,-.47-.45*t,2.56+.26*t),(-1.51+t*.83,-.766-.32*t,2.08+.28*t),
              (-.84+t*.98,-.69-.29*t,1.72+.23*t)],[.027,.028,.009],'teal',6)
    for s in sides:
        tube([(-1.87,-.27+s*.16,2.64),(-1.32,-.21+s*.745,2.69),(-.36,-.145+s*.935,2.38),
              (.35,-.08+s*.75,2.1)],[.06,.09,.085,.12],'gold')
        oval((-.58,-.14+s*.905,2.55),(.185,.075,.173),'gold')
        oval((-.59,-.14+s*.955,2.55),(.123,.075,.12),'ink')
        oval((-.632,-.14+s*1.013,2.59),(.055,.032,.05),'ice')
        joint('Fin'+str(s),(.12,s*.61,2.19))
        tube([(.07,.65*s,2.22),(.37,1.08*s,1.87),(.87,1.43*s,1.36)],[.28,.345,.015],'blue',8,.46)
        tube([(-.1,.73*s,2.25),(.17,1.15*s,1.77),(.87,1.43*s,1.36)],[.062,.059,.009],'gold')
        use('Body')
    tube([(-.02,0,2.35),(.73,.18,2.06),(1.22,.35,1.43),(1.16,.35,.98)],[.76,.65,.46,.33],'blue',16)
    for i in range(3):
        x=.16+i*.29
        tube([(x,-.71+i*.14,2.14-i*.1),(x+.08,-.55+i*.1,2.94-i*.18),(x+.2,.05,3.13-i*.21),(x,.81,2.3-i*.15)],.081,'gold')
    for i in range(5):
        oval((-.79+.202*i,-.14,3.209+.039*cos(i)),(.065,.124,.058),'ice',8)
    sp((.49,0,2.69),(1.27,.19,3.42),.32,'sapphire')
    gem((.49,-.667,2.54),.26,'sky')
    joint('Tail',(1.16,.35,1.19))
    tube([(1.21,.35,1.4),(1.12,.26,.89),(.53,-.01,.55),(-.03,-.19,.57)],[.385,.3,.22,.14],'sky',12)
    for s in sides:
        tube([(.02,-.21,.6),(-.62,-.27+s*.37,.59+s*.2),(-1.46,-.17+s*.64,.89+s*.56)],[.13,.42,.01],'blue',8,.36)
        tube([(.02,-.23,.6),(-.54,-.45+s*.31,.52+s*.45),(-1.46,-.17+s*.64,.89+s*.56)],[.06,.06,.008],'gold')
    joint('Spray',(-.47,0,3.17))
    for s in sides:
        tube([(-.42,0,3.04),(-.45,0,3.75),(-.46+.43*s,.07,4.02),(-.5+.88*s,.1,3.92)],[.15,.115,.083,.018],'sky')
        for i in range(4):
            oval((-.5+(.49+.23*i)*s,.03,4.02-.048*i*i),(.125-i*.017,.085,.11),'ice',8)

def abbey():
    for i in range(8):
        angle=i*pi/4+.25
        x,y=cos(angle),sin(angle)
        joint('Root'+str(i),(.48*x,.48*y,1.44))
        pts=[(.43*x,.43*y,1.47),(1.13*x,1.13*y,1.22),(1.54*x,1.54*y,.71),(1.74*x,1.74*y,.08)]
        tube(pts,[.39,.275,.19,.01],'wood',8)
        tube([(a+.08,b-.096,z+.084) for a,b,z in pts],[.22,.168,.098,.015],'green',6)
        for j in (1,2):
            u,v,w=pts[j]
            sp((u,v,w),(u+.32*x,v+.35*y,w+.49),.135,'lime')
    use('Body')
    lathe(0,0,[(.77,.23),(1.15,.91),(1.34,1.11),(1.63,.93),(2.42,.89)],'pine',8)
    for i in range(3):lathe(0,0,[(1.15+.28*i,1.02),(1.23+.28*i,1.04)],'bronze',8)
    for s in sides:
        for j in range(4):
            a=s*(.6+j*.37)
            p=(sin(a),-cos(a),1.13)
            tube([p,(p[0]*.82,p[1]*.82,2.03),(p[0]*1.27,p[1]*1.27,2.65)],[.148,.12,.01],'green')
        joint('Tower'+str(s),(.85*s,0,1.42))
        x=s*1.025
        lathe(x,0,[(1.29,.38),(1.7,.33),(2.69,.329),(2.85,.43),(2.94,.34)],'stone',8)
        for y in (-.22,.22):
            for a in (-.22,.22):
                sp((x+a,y,1.6),(x+a,y,3.51),.086,'wood',.067)
        lathe(x,0,[(2.85,.32),(2.92,.36),(3,.26),(3.09,.25),(3.26,.16)],'gold',10)
        lathe(x,0,[(3.39,.47),(3.5,.37),(4.18,.02)],'green',8)
        for z,r in [(2.77,.43),(3.39,.466),(3.94,.154)]:lathe(x,0,[(z,r),(z+.06,r)],'gold',8)
        sp((x,0,4.02),(x,0,4.43),.068,'gold',.02)
        sp((x-.128,0,4.23),(x+.128,0,4.23),.036,'gold',.036)
        tube([(x-.38*s,-.06,1.4),(x+.25*s,-.39,1.95),(x+.42*s,-.17,2.41),(x-.38*s,-.29,2.75)],[.13,.126,.1,.03],'green')
        use('Body')
    lathe(0,-.18,[(1.27,.67),(2.56,.7),(3.04,.79),(3.92,.013)],'green',6)
    for s in sides:
        tube([(s*.57,-.82,1.27),(s*.58,-.82,2.69),(0,-.79,3.83)],[.115,.112,.02],'gold')
        sp((s*.49,-.49,2.34),(s*.53,-.57,3.56),.15,'stone')
    for w,col,y in [(.34,'bronze',-.98),(.242,'jade',-1.03)]:
        plate([(-w,y,1.2),(w,y,1.2),(w,y,1.82),(0,y,2.12),(-w,y,1.82)],col,.041)
    for i in range(-1,2):sp((i*.13,-1.1,1.23),(i*.13,-1.1,1.88),.022,'green',.022)
    joint('Eye',(0,-.89,2.69))
    ring((0,-.97,2.69),.524,.087,'gold',12)
    oval((0,-.96,2.69),(.49,.32,.43),'fire')
    oval((0,-1.115,2.69),(.36,.23,.362),'sun')
    oval((0,-1.34,2.69),(.068,.047,.296),'ink',8)

def regent():
    joint('Pyramid',(0,0,.89))
    for i in range(6):
        a,b=.035+i*.205,.224+i*.205
        lathe(0,0,[(a,a*.88),(b,b*.88)],'sand' if i%2 else 'gold',4,1,.22)
        lathe(0,0,[(b-.038,b*.894),(b,b*.9)],'bronze',4,1,.22)
    for i in range(8):
        a=pi*i/4
        x,y=1.31*cos(a),1.31*sin(a)
        oval((x,y,.78+.26*sin(a*3)),(.137,.14,.22),'gold',5,28)
    use('Body')
    oval((0,0,1.99),(.91,.56,.745),'clay')
    for s in sides:
        for i in range(3):oval((s*.261,-.436,1.51+i*.256),(.275,.164,.188),'sand',8)
        oval((s*.486,-.364,2.38),(.668,.317,.414),'sand')
        joint('Arm'+str(s),(.98*s,0,2.44))
        oval((s*1.18,-.235,2.149),(.48,.48,.65),'sand',12,-s*16)
        armor(1.075*s,-.03,2.66,.636,'sapphire')
        tube([(1.32*s,-.28,2.22),(1.24*s,-.671,1.977),(.76*s,-.975,2.1),(.23*s,-1,2.35+s*.15)],[.38,.378,.34,.246],'sand',10)
        for j in range(3):
            x=.74-j*.16
            sp((x*s,-.98,2.09+j*.075),((x-.147)*s,-1,2.17+j*.075),.357-j*.02,'sapphire' if j==1 else 'gold',.334-j*.02)
        oval((s*.179,-1,2.367+s*.172),(.33,.257,.228),'sand',9)
        use('Body')
    armor(0,0,2.86,.894,'sapphire')
    gem((0,-.866,2.83),.177,'ice')
    joint('Head',(0,-.17,2.92))
    for s in sides:
        for i in range(7):
            a=-.38+i*.16
            sp((s*.23,-.08,3.47),(s*(1.23-.78*a*a),.13,3.21+a),.216,'gold' if i%2==0 else 'sapphire',.13)
    lathe(0,-.335,[(2.79,.15),(3.15,.436),(3.55,.476),(3.78,.331)],'gold',8)
    for s in sides:eye(s,.19,-.735,3.28,'ice')
    sp((0,-.756,3.32),(0,-.852,3.1),.087,'edge',.05,4)
    sp((0,-.67,3.02),(0,-.69,2.69),.118,'bronze',.04,5)
    lathe(0,-.34,[(3.51,.52),(3.62,.52),(3.77,.37),(4.08,.113)],'sapphire',10)
    gem((0,-.82,3.627),.153,'ruby')
    sp((0,-.69,3.72),(0,-.28,4.33),.156,'gold',.025)

def abyss_lord():
    # The fallen regent shares the animated skeleton, with obsidian armor and a broken solar halo.
    regent()
    original=palette.copy()
    palette.update(sand='45233f',clay='251931',gold='d45328',sapphire='710f28',ice='fff580')
    use('Head')
    for side in sides:
        tube([(.55*side,0,3.43),(1.2*side,0,3.76),(1.39*side,0,4.35),(.99*side,0,4.78)],
             [.31,.24,.13,.012],'ink',9)
        gem((1.21*side,-.21,3.82),.2,'ruby')
    use('Body')
    ring((0,.68,2.27),1.96,.091,'fire',32)
    for j in range(13):
        t=j*pi/12
        sp((1.72*cos(t),.68,2.27+1.72*sin(t)),(2.36*cos(t),.68,2.27+2.36*sin(t)),.15,'ruby' if j%2 else 'edge')
    return original

def lancer():
    joint('Drums',(0,.36,2.18))
    ring((0,.51,2.18),1.62,.093,'bronze')
    for i in range(5):
        a=pi*i/4
        x,z=1.62*cos(a),2.18+1.62*sin(a)
        sp((x,.26,z),(x,.85,z),.443,'red',.443,16)
        for y in (.22,.88):
            ring((x,y,z),.412,.062,'gold',16)
            sp((x,y-.036,z),(x,y+.036,z),.374,'white',.374,16)
        for k in range(3):
            b=2*pi*k/3
            oval((x+.177*cos(b),.169,z+.177*sin(b)),(.12,.037,.134),'dusk',8)
            tube([(x+.2*cos(b),.168,z+.2*sin(b)),(x+.29*cos(b+.56),.168,z+.29*sin(b+.56)),(x+.29*cos(b+1),.168,z+.29*sin(b+1))],[.097,.052,.01],'dusk',6)
    use('Body')
    for i in range(4):armor(0,0,1.45+.237*i,.47+.049*i,'violet')
    gem((0,-.65,2.22),.177,'lilac')
    for s in sides:
        joint('Foot'+str(s),(.28*s,0,1.42))
        tube([(.292*s,0,1.45),(.62*s,-.27,.94),(.75*s,.039,.33)],[.273,.255,.136],'ink')
        armor(.63*s,-.23,.937,.278,'violet')
        armor(.725*s,.01,.54,.202,'gold')
        oval((s*.774,-.148,.245),(.221,.4,.176),'dusk')
        for i in range(3):
            armor(s*(.48+i*.098),0,1.52-i*.16,.38,'dusk')
        use('Body')
        for i in range(3):armor(s*(.648+i*.07),0,2.55-i*.149,.387,'violet')
        sp((.674*s,0,2.59),(1.32*s,0,2.87),.201,'gold')
        joint('Arm'+str(s),(.63*s,0,2.4))
        end=(s*.783,-.928,1.913+s*.566)
        tube([(.63*s,0,2.4),(s*.985,-.292,1.99+s*.294),end],[.231,.196,.133],'violet')
        oval(end,(.2,.21,.206),'gold')
    joint('Spear',(0,-.984,1.91))
    for s in sides:
        def shaft(d):return (s*d,-1.015,1.91+s*d*.721)
        sp(shaft(0),shaft(1.49),.067,'bronze',.066)
        for j in range(5):sp(shaft(.9+.097*j),shaft(.96+.097*j),.092,'gold',.092)
        tube([shaft(1.35),shaft(1.62),shaft(2.18)],[.08,.21,.004],'gold',5,.4)
        for i,col in enumerate(('violet','sun')):
            a,b,c=[V(shaft(k))+V((0,-.135-i*.04,0)) for k in (1.4,1.697,2.17)]
            tube([a,b,c],[.036,.159-i*.077,.005],col,5,.35)
    joint('Head',(0,0,2.55))
    oval((0,-.138,2.8),(.437,.394,.445),'ink')
    armor(0,-.113,3.028,.479,'violet')
    for s in sides:
        eye(s,.162,-.515,2.76,'sun')
        tube([(0,-.606,2.933),(s*.367,-.52,3.193),(s*.61,-.39,3.76)],[.111,.125,.005],'gold')
        for i in range(3):sp((.356*s,-.234,2.91-i*.116),(.682*s,-.024,2.547-i*.121),.16,'violet')
    gem((0,-.606,2.969),.081,'ruby')

def rig_model(name):
    scene=bpy.context.scene
    scene.render.fps=30
    scene.frame_start=0
    scene.frame_end=72
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    for label in dict.fromkeys(colors):
        mat=bpy.data.materials.new(label)
        rgb=[(int(palette[label][i:i+2],16)/255)**2.2 for i in (0,2,4)]
        mat.diffuse_color=(*rgb,1)
        mat.metallic=.51 if label in ('gold','edge','bronze') else .07
        mat.roughness=.36
        mat.use_nodes=True
        shader=mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value=(*rgb,1)
        shader.inputs["Metallic"].default_value=mat.metallic
        shader.inputs["Roughness"].default_value=.36
        materials[label]=len(mesh.materials)
        mesh.materials.append(mat)
    for poly,col in zip(mesh.polygons,colors):
        poly.material_index=materials[col]
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    model=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(model)
    arm=bpy.data.armatures.new(name+' rig')
    rig=bpy.data.objects.new('Rig',arm)
    scene.collection.objects.link(rig)
    arm.display_type='STICK'
    bpy.context.view_layer.objects.active=rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    for key,(pivot,parent) in bones.items():
        b=arm.edit_bones.new(key)
        b.head=pivot
        b.tail=pivot+V((0,0,.33))
        if parent:b.parent=arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    model.parent=rig
    for key,ids in groups.items():
        if ids:model.vertex_groups.new(name=key).add(ids,1,'REPLACE')
    model.modifiers.new('Articulation','ARMATURE').object=rig
    rig.animation_data_create()
    return rig

def pose(name,clip,t):
    cycle=sin(2*pi*t)
    phase=cos(2*pi*t)
    moving=clip=='Move'
    resting=clip=='Idle'
    attack=clip=='Attack'
    impact=clip=='Hit'
    a=cycle if resting or moving else 0
    def curve(points):
        for (k,u),(j,v) in zip(points,points[1:]):
            if k<=t<=j:
                return u+(v-u)*(.5-.5*cos(pi*(t-k)/(j-k)))
        return 0
    strike=curve([(0,0),(.222,-.46),(.389,1),(.56,.8),(.84,-.05),(1,0)]) if attack else 0
    hurt=curve([(0,0),(.27,1),(.64,-.22),(1,0)]) if impact else 0
    flying=name in ('ember_drake','storm_griffin')
    whale_type=name=='reef_whale'
    spin=name=='drum_lancer'
    stone=name in ('sand_regent','abyss_lord')
    def key(b,x=0,y=0,z=0,loc=(0,0,0)):
        if b not in bones:return
        # world XYZ directions mapped to the upright rest bones' local axes
        rotations[b]=((x,z,-y),(loc[0],loc[2],-loc[1]))
    rotations={}
    bob=(.13 if moving else .051)*a
    if spin and moving:bob=.085*(1-cos(4*pi*t))
    pitch=(13 if flying else 9)*strike-17*hurt+(9 if moving else 0)
    twist=(30 if spin else 19 if stone else 6)*strike
    if whale_type:pitch=-13*strike+5*a
    key('Body',pitch,(-18 if whale_type else 3)*strike+hurt*8,twist+a*(5 if moving else 2),
        (0,-.23*strike+.16*hurt,bob+.09*strike-.08*hurt))
    key('Head',4*a+14*strike-12*hurt,2*a,-twist*.63+5*a)
    key('Jaw',5+3*a+max(strike,0)*31)
    key('Tail',7*a+12*strike,(23 if whale_type else 6)*a+strike*26,17*a-10*strike)
    key('Spray',6*a,18*a-36*strike,0,(0,0,.09*a+.25*strike))
    key('Pyramid',-pitch,0,(-36 if moving else -11)*a-72*strike,(0,0,-bob*.62))
    key('Drums',-pitch*.6,(20 if moving else 5)*a+36*strike,0)
    key('Spear',-6*a,13*a-41*strike,9*a+18*strike,(0,-.14*strike,0))
    key('Eye',0,8*a,0,(0,-.21*strike,0))
    for s in sides:
        k=str(s)
        key('Wing'+k,-7*a,s*(9*a-18*strike+15*hurt),s*((33 if moving else 9)*a-34*strike+18*hurt))
        key('Fin'+k,19*a+28*strike,0,s*(19*a-26*strike))
        key('Claw'+k,12*s*a-43*strike,12*s*strike,-6*s*a)
        key('Foot'+k,(29 if moving else 4)*s*a-14*strike,0,0,(0,0,.14*max(0,s*a) if moving and spin else 0))
        key('Tower'+k,19*strike-8*hurt,s*(3*a+12*strike),0)
        if stone:
            key('Arm'+k,(-57 if s==1 else 26)*strike+4*s*a,-s*(12*strike+5*a),s*24*strike,
                (0,-.38*strike if s==1 else 0,0))
        if spin:
            # Follow the rotating glaive with both fists.
            pivot=V((0,-.984,1.91))
            hand=V((s*.783,-.928,1.913+s*.566))
            rot=Euler(tuple(map(radians,rotations['Spear'][0]))).to_matrix()
            rest=Matrix.Rotation(pi/2,3,'X')
            delta=rest@rot@rest.inverted()@(hand-pivot)-(hand-pivot)
            shoulder=bones['Arm'+k][0]
            old=hand-shoulder
            new=old+delta+V((0,-.14*strike,0))
            local=rest.inverted()@old
            rot=local.rotation_difference(rest.inverted()@new).to_matrix()
            # Keep the pauldron fixed and match the glove to the weapon.
            factor=new.length/old.length
            rotations['Arm'+k]=(rot.to_euler('XYZ'),(0,0,0),factor)
    for j in range(8):
        phase_shift=2*pi*t+j*pi*.75
        step=sin(phase_shift) if moving else 0
        key('Root'+str(j),19*step-23*strike,cos(j*pi/4)*(5*a+22*strike),10*step,
            (0,0,.19*max(0,cos(phase_shift)) if moving else 0))
    return rotations

def animate(rig,name):
    for clip,length in [('Idle',72),('Move',18),('Attack',18),('Hit',11)]:
        action=bpy.data.actions.new(clip)
        action.use_fake_user=True
        rig.animation_data.action=action
        for frame in range(length+1):
            motion=pose(name,clip,frame/length)
            for bone in rig.pose.bones:
                ang,offset,*stretch=motion[bone.name]
                bone.rotation_mode='XYZ'
                bone.rotation_euler=ang if stretch else tuple(map(radians,ang))
                bone.scale=(stretch[0],)*3 if stretch else (1,1,1)
                bone.location=offset
                for path in ('location','rotation_euler','scale'):
                    bone.keyframe_insert(path,frame=frame,group=bone.name)
    rig.animation_data.action=bpy.data.actions['Idle']
    bpy.context.scene.frame_set(0)

models={'ember_drake':lambda:beasts(True),'storm_griffin':lambda:beasts(False),
        'reef_whale':whale,'thorn_abbey':abbey,'sand_regent':regent,'abyss_lord':abyss_lord,'drum_lancer':lancer}
def build(name):
    start()
    old_colors=models[name]()
    rig=rig_model(name)
    animate(rig,name)
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.shading.color_type='MATERIAL'
            area.spaces.active.overlay.show_overlays=False
            region=area.spaces.active.region_3d
            region.view_distance=7.4
            region.view_location=(0,0,2)
            region.view_rotation=Euler((1.35,0,.18)).to_quaternion()
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.preferences.filepaths.file_preview_type="NONE"
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE/(name+'.blend')),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(GAME/(name+'.glb')),export_format='GLB',
        export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=True,
        export_anim_single_armature=True,export_frame_range=False,export_yup=True)
    if name=='abyss_lord':palette.update(old_colors)
    print('BUILT',name,len(verts),len(groups))
if __name__ == "__main__":
    requested=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    for name in requested or models:
        build(name)
