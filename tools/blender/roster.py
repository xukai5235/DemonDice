"""Blender 5.3: blender -b --factory-startup -P tools/blender/roster.py"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
import aces as a
from aces import (V, sin, cos, pi, joint, use, eye, gem, lathe, oval, tube, sp,
                  plate, armor, ring, sides)

def flame(x,y,z,r,color='fire'):
    for i in (-1,0,1):
        tube([(x,y,z),(x+r*i*.56,y,z+.57*r),(x+r*(.33+i*.9),y,z+r*(1.92-.54*abs(i)))],
             [r*.49,r*.39,.01],color)
    sp((x,y-r*.39,z),(x-.14*r,y-r*.4,z+r*1.18),r*.38,'sun')

def leaf(p,q,w,c):
    m=V(p).lerp(V(q),.47)
    tube([p,m,q],[.025,w,.009],c,6,.43)
    sp(V(p)+V((0,-.05,0)),m+V((0,-w*.41,0)),w*.11,'edge')

def animal(name):
    stag,rhino,fox,hare,turtle,cat=[name==k for k in
        ('grove_stag','stone_rhino','cinder_fox','briar_hare','gem_tortoise','bolt_cat')]
    fur,accent={'grove_stag':('white','jade'),'stone_rhino':('stone','sand'),
        'cinder_fox':('fire','ruby'),'briar_hare':('white','green'),
        'gem_tortoise':('teal','ice'),'bolt_cat':('gold','violet')}[name]
    h=1.59 if stag else .88 if turtle else 1.23
    w=.91 if rhino or turtle else .65
    oval((0,.12,h),(w,1.04,.66),fur)
    for s in sides:
        for front in (True,False):
            y=-.51 if front else .72
            x=w*.69*s
            joint(('Foot' if front else 'Hind')+str(s),(x,y,h))
            knee=(x,y+(.16 if front else -.17),h*.59)
            paw=(x,y-.11,.22)
            tube([(x,y,h),knee,paw],[w*.42,w*.32,w*.23],fur)
            oval(paw,(w*.39,.34,.22),'wood' if stag else fur)
            armor(x,y-.07,.45,w*.32,accent)
            if not stag:
                for i in range(-1,2):
                    sp((x+i*.115,y-.26,.22),(x+i*.14,y-.55,.1),.08,'white')
    use('Body')
    z=h+(.97 if stag else .18 if rhino or turtle else .58)
    tube([(0,-.44,h),(0,-.79,z)],[w*.76,w*.54],fur)
    armor(0,-.66,z-.38,w*.79,accent)
    if turtle or rhino:
        oval((0,.21,h+.38),(1.16,1.14,.77),'bronze' if turtle else 'iron')
        for i in range(8):
            x,y=.79*cos(i*pi/4),.21+.79*sin(i*pi/4)
            armor(x,y,h+.64,.41,'blue' if turtle else 'stone')
        for i in (-1,0,1):
            x=i*.46
            lathe(x,.17,[(h+.9,.25),(h+1.37,.35),(h+2.06-abs(x),.01)],'sky' if turtle else 'sand',5)
    joint('Head',(0,-.77,z))
    oval((0,-1,z),(.74,.62,.66),fur)
    oval((0,-1.51,z-.19),(.46,.37,.27),'white' if not rhino else 'stone')
    oval((0,-1.83,z-.12),(.145,.08,.09),'ink')
    for s in sides:
        eye(s,.33,-1.55,z+.1,'ice' if rhino else 'jade' if stag else 'sun')
        if turtle:continue
        tip=(s*(.87 if not hare else .68),-.79,z+(1.85 if hare else .92))
        tube([(s*.38,-1,z+.27),(s*.61,-.94,z+.72),tip],[.28,.27,.01],fur,8,.48)
        leaf((s*.47,-1.15,z+.44),(tip[0]*.94,-1.06,tip[2]-.12),.14,accent)
        if stag:
            tube([(s*.32,-.91,z+.48),(s*.54,-.84,z+1.13),(s*1.13,-.7,z+1.37),
                  (s*1.21,-.66,z+1.9)],[.14,.105,.08,.008],'gold')
            sp((s*.75,-.79,z+1.21),(s*.67,-.86,z+1.85),.085,'edge')
            leaf((s*1.06,-.76,z+1.4),(s*1.63,-.68,z+1.66),.18,'jade')
        if hare:
            for j in range(3):
                leaf((s*.35,-.72,z-.36),(s*(1.4-j*.21),-.6,z+.25-j*.59),.26,'green' if j!=1 else 'lime')
                sp((s*.82,-.85,z-.2*j),(s*1.24,-1,z+.34-j*.37),.103,'ruby')
        if fox or cat:
            for j in range(2):
                sp((s*.45,-1.19,z-.15*j),(s*(1.11-j*.1),-1.07,z+.28-j*.48),.24,'white' if fox else 'gold')
    if rhino:
        armor(0,-1,z+.33,.73,'iron')
        tube([(0,-1.7,z),(0,-1.95,z+.49),(0,-2,z+1.35)],[.31,.2,.008],'edge')
    gem((0,-1.51,z+.4),.18,accent)
    joint('Tail',(0,.86,h))
    if fox:
        for j in range(-2,3):
            p=(j*.69,1.12,h+1.28-.14*abs(j))
            tube([(0,.72,h),(j*.66,1.48,h+.44),p],[.26,.44,.32],'red' if j%2 else 'fire')
            tube([p,(j*.81,1,h+1.72-.18*abs(j)),(j*.72,.85,h+2.22-.24*abs(j))],[.33,.24,.01],'sun')
    elif cat:
        tube([(0,.74,h),(.91,1.24,h+.43),(.59,1.12,h+.93),(1.42,.95,h+1.55),(1.14,.86,h+1.71),(1.73,.72,h+2.3)],
            [.13,.18,.16,.28,.24,.015],'gold',6,.45)
        ring((0,.88,h+.53),1.14,.046,'violet')
    else:
        oval((0,1.13,h+.23),(.35,.35,.32),fur)

def vessel():
    lathe(0,0,[(.07,.34),(.78,1.37),(1.29,1.69)],'wood',10,.53)
    for z,r in [(.47,1.08),(1.01,1.56),(1.27,1.72)]:
        lathe(0,0,[(z,r),(z+.09,r)],'gold',10,.54)
    for i in range(-2,3):
        gem((i*.5,-.73+.048*i*i,.82),.14,'ice')
    for s in sides:
        joint('Fin'+str(s),(s*1.24,0,1))
        tube([(s*1.23,0,.93),(s*1.84,0,1.49),(s*1.73,.1,2.27)],[.34,.24,.01],'teal')
        sp((s*1.21,-.34,1.3),(s*1.91,-.96,1.74),.2,'iron')
    joint('Mast',(0,0,1.23))
    sp((0,0,1.19),(0,0,3.92),.12,'bronze',.06)
    for z,w in [(1.54,1.36),(2.73,.94)]:
        sp((-w,0,z+.88),(w,0,z+.88),.067,'gold',.067)
        for i in range(5):
            x=(i-2)*w*.37
            tube([(x,0,z+.9),(x,-.27,z+.43),(x*1.09,-.12,z+.11*(i%2))],
                 [w*.21,w*.22,w*.21],'deep' if i%2 else 'teal',6,.24)
    gem((0,-.38,2.08),.39,'jade')
    flame(0,0,3.78,.24,'sky')

def spirit(name):
    book=name=='violet_tome'
    clock=name=='tide_clock'
    if book:
        for s in sides:
            joint('Wing'+str(s),(0,0,1.53))
            for j,c in enumerate(['violet','gold','white']):
                w=1.68-j*.095
                y=.42-.11*j
                plate([(0,-.35-j*.08,.39),(s*w,y,.25),(s*w,y,2.58),(0,-.35-j*.08,2.72)],c,.1)
            for i in range(5):
                sp((s*.31,-.434,1.07+i*.24),(s*1.24,.01,1.01+i*.24),.036,'wine',.036)
            for i in range(3):
                sp((s*(.65+i*.32),-.2+i*.14,.44),(s*(.73+i*.32),-.31+i*.14,.04),.14,'white')
            tube([(s*1.32,.1,2.51),(s*1.77,.21,3),(s*1.44,.24,3.61)],[.26,.14,.012],'violet')
        joint('Eye',(0,-.55,1.62))
        oval((0,-.51,1.62),(.84,.31,.65),'dusk')
        gem((0,-.81,1.62),.49,'ruby')
        sp((0,-1.19,1.28),(0,-1.19,1.96),.084,'ink')
    elif clock:
        for z in (.27,3.27):
            armor(0,0,z,1.08,'blue')
        for s in sides:
            sp((s*.86,0,.31),(s*.86,0,3.22),.092,'gold',.092)
            gem((s*.86,-.09,1.77),.25,'jade')
        joint('Glass',(0,0,1.77))
        lathe(0,0,[(.59,.69),(1.1,.65),(1.77,.105),(2.47,.65),(2.94,.69)],'sky')
        lathe(0,0,[(.61,.7),(.95,.69),(1.29,.44)],'ice')
        ring((0,0,1.77),1.42,.07,'gold')
        for i in range(12):
            t=i*pi/6
            sp((1.29*cos(t),0,1.77+1.29*sin(t)),(1.54*cos(t),0,1.77+1.54*sin(t)),.073,'edge')
    else:
        tube([(0,0,1.43),(.87,.19,.73),(.24,.3,.24),(-1,0,.31),(-1.32,0,.98)],
             [.57,.46,.28,.19,.01],'sky')
        joint('Head',(0,0,1.64))
        oval((0,0,2),(1,.76,.95),'teal')
        oval((0,-.45,2),(.88,.5,.81),'sky')
        for s in sides:
            oval((s*.35,-.93,2),(.14,.09,.23),'deep')
            oval((s*.32,-1,2.08),(.056,.025,.068),'white')
            joint('Fin'+str(s),(s*.67,0,2))
            for i in range(3):
                leaf((s*.63,0,1.92),(s*(1.71-.14*i),.1,2.83-i*.67),.28,'ice' if i%2==0 else 'blue')
        joint('Spray',(0,0,2.57))
        flame(0,0,2.76,.58,'ice')
        gem((0,-.84,2.55),.24,'jade')

def humanoid(name):
    rook,imp,sun,puppet=[name==k for k in ('rook_guard','fuse_imp','sun_oracle','thorn_puppet')]
    c='iron' if rook else 'red' if imp else 'wine' if sun else 'green'
    trim='sand' if rook else 'fire' if imp else 'gold' if sun else 'jade'
    if sun:
        lathe(0,0,[(.18,1.15),(.41,.91),(1.7,.43)],c,10,.65)
        joint('Halo',(0,.37,2.52))
        ring((0,.37,2.52),1.22,.102,'gold')
        for j in range(16):
            t=j*pi/8
            r=1.67 if j%2 else 2
            sp((1.19*cos(t),.37,2.52+1.19*sin(t)),(r*cos(t),.37,2.52+r*sin(t)),.161,'fire' if j%2 else 'edge')
    use('Body')
    if imp:
        oval((0,0,1.43),(.91,.85,.91),'ink')
        lathe(0,0,[(1.23,.919),(1.55,.917)],'red')
    else:
        armor(0,0,1.61,.87 if rook else .61,c)
        lathe(0,0,[(.99,.77),(1.13,.7),(1.37,.49)],trim,8,.8)
    gem((0,-.87 if imp or rook else -.62,1.55),.27,trim)
    joint('Head',(0,0,2))
    if rook:
        lathe(0,0,[(2,.63),(2.68,.77),(2.77,.98),(3.06,.98)],'stone',8)
        for i in range(8):
            t=i*pi/4
            lathe(.8*cos(t),.8*sin(t),[(3,.22),(3.47,.21)],'stone',4)
        oval((0,-.66,2.44),(.63,.12,.22),'ink')
    else:
        oval((0,0,2.55),(.83,.69,.74),'white' if puppet else 'ink')
    for s in sides:
        eye(s,.31,-.796 if rook else -.676,2.55,'ruby' if puppet else 'sun')
        if imp or puppet:
            tube([(s*.48,0,2.9),(s*1.03,.13,3.33),(s*.89,.19,3.76)],[.24,.155,.01],trim)
        if puppet:
            sp((s*.33,-.63,2.38),(s*.41,-.54,2.05),.077,'wine')
    if imp:
        joint('Spray',(0,0,3.17),'Head')
        tube([(0,0,3.12),(.18,0,3.61),(.47,0,3.72)],.094,'sand')
        flame(.47,0,3.74,.37)
    if sun:
        gem((0,-.61,2.89),.32,'sun')
    if puppet:
        joint('Strings',(0,0,3.94))
        sp((-1.69,0,3.94),(1.69,0,3.94),.117,'wood',.117)
        sp((0,-.86,3.94),(0,.86,3.94),.11,'gold',.11)
    for s in sides:
        if not sun:
            joint('Foot'+str(s),(s*.39,0,1.14))
            sp((s*.39,0,1.14),(s*.46,0,.34),.22,'wood' if puppet else c,.18)
            armor(s*.46,-.12,.29,.44 if rook else .34,trim)
        joint('Arm'+str(s),(s*.69,0,1.83))
        hand=(s*1.23,-.56,2.02 if sun or puppet else 1.21)
        tube([(s*.63,0,1.85),(s*1.04,0,1.49),hand],[.22,.18,.14],'wood' if puppet else c)
        armor(s*.89,0,1.84,.52 if rook else .33,trim)
        oval(hand,(.31,.31,.31),c)
        if puppet:
            sp(hand,(s*1.23,0,3.93),.027,'edge',.024)
            for i in range(3):
                sp((s*1.23+i*.15,-.74,2.04),(s*1.23+i*.23,-1.03,1.36),.114,'jade')
        if sun:flame(s*1.23,-.58,2.22,.38)
        if rook:
            if s>0:
                sp((1.23,-.56,.17),(1.23,-.56,2.47),.105,'wood',.1)
                armor(1.23,-.56,2.57,.58,'iron')
            else:
                plate([(-1.78,-.87,2.18),(-.58,-.87,2.18),(-.64,-.87,.81),(-1.18,-.87,.31),(-1.72,-.87,.81)],'blue',.25)
                gem((-1.18,-1.11,1.43),.34,'sand')
        if imp:
            flame(s*1.23,-.66,1.36,.32)

def motions(name,clip,t):
    keys=base_pose(name,clip,t)
    wave=sin(t*2*pi) if clip in ('Idle','Move') else 0
    hit=keys['Body'][1][2]/.23 if clip=='Attack' else 0
    for s in sides:
        keys['Hind'+str(s)]=keys.get('Foot'+str(-s),((0,0,0),(0,0,0)))
        if name=='thorn_puppet':
            keys['Arm'+str(s)]=((5*s*wave,0,-s*6*wave),(0,0,0))
        else:
            keys['Arm'+str(s)]=((-67*hit+s*wave*(22 if clip=='Move' else 7),-18*s*hit,0),(0,0,0))
    keys['Halo']=((0,0,22*wave+90*hit),(0,0,0))
    keys['Glass']=((0,0,12*wave+(180-180*cos(pi*t) if clip=='Attack' else 0)),(0,0,0))
    keys['Mast']=((7*wave+19*hit,9*wave,0),(0,0,0))
    keys['Strings']=((0,0,4*wave),(0,0,0))
    if name=='violet_tome':
        for s in sides:
            keys['Wing'+str(s)]=((0,s*(17*wave-66*hit),0),(0,0,0))
    return keys

def sculpt(name,fn):
    fn(name)
    # Fit each silhouette in one tile without distorting its proportions.
    lo,hi=[V([op(p[i] for p in a.verts) for i in range(3)]) for op in (min,max)]
    center=(lo+hi)*.5
    scale=3.91/max(hi-lo)
    def fit(p):return (V(p)-center)*scale+V((0,0,2))
    if name in ('stone_rhino','grove_stag','briar_hare','cinder_fox','gem_tortoise','bolt_cat','rook_guard','fuse_imp','thorn_puppet'):
        center.z=lo.z+1.955/scale
    a.verts[:]=[fit(p) for p in a.verts]
    for k,(p,parent) in a.bones.items():
        a.bones[k]=fit(p),parent

if __name__=='__main__':
    a.SOURCE=a.SOURCE.parent/'monsters'
    a.GAME=a.GAME.parent/'monsters'
    for d in (a.SOURCE,a.GAME):d.mkdir(exist_ok=True)
    base_pose=a.pose
    a.pose=motions
    for fn,names in [(animal,'grove_stag stone_rhino cinder_fox briar_hare gem_tortoise bolt_cat'),
                     (spirit,'tide_sprite violet_tome tide_clock'),(lambda _:vessel(),'abyss_ship'),
                     (humanoid,'rook_guard fuse_imp sun_oracle thorn_puppet')]:
        for name in names.split():
            a.models[name]=lambda:sculpt(name,fn)
            a.build(name)
