"""Build the three tabletop prop libraries with Blender 5.3."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
import aces as a
from roster import flame, leaf
from aces import (bpy, V, pi, cos, sin, oval, ring, sp, tube, lathe, plate,
                  gem, armor, sides)

def path(points,w,c,y=0):
    tube([(x,y,z) for x,z in points],w,c)

def panel(points,c,y=0,h=.15):
    plate([(x,y,z) for x,z in points],c,h)

def disk(x,z,r,c,y=0):
    oval((x,y,z),(r,.22*r,r),c)

def crystal(x,y,z,r,c):
    lathe(x,y,[(z,.05*r),(z+r,.56*r),(z+1.89*r,.41*r),(z+2.56*r,.02*r)],c,6)

def bolt(c,x=0,y=0):
    panel([(x+.29,1),(x-.68,-.14),(x-.12,-.14),(x-.44,-1),(x+.72,.22),(x+.12,.22)],c,y)

def blade(s,c):
    sp((-s*.84,0,-.91),(-s*.29,0,-.32),.111,'wood',.11)
    path([(-s*.72,-.12),(-s*.35,-.39),(-s*.09,-.73)],.103,'gold')
    panel([(-s*.48,-.26),(s*.48,.89),(s,1),(.8*s,.45),(-s*.24,-.51)],c,.1*s)
    gem((-s*.38,-.11,-.4),.123,'ruby')

def shield(c):
    for size,col,y in [(1,'gold',0),(.84,c,-.15)]:
        panel([(x*size,z*size) for x,z in [(-.85,.74),(0,1),(.85,.74),(.72,-.43),(0,-1),(-.72,-.43)]],col,y,.28)
    gem((0,-.43,.07),.35,'jade')

def wings(n,c):
    for s in sides:
        for j in range(n):
            leaf((0,0,-.36-j*.13),(s*(1.32-j*.18),0,1.07-j*.55),.254,c if j%2==0 else 'sky')

def item(k):
    if k=='lens':
        sp((-.96,0,-1),(-.23,0,-.11),.16,'bronze',.11)
        disk(.26,.25,.77,'sky')
        ring((.26,0,.25),.78,.114,'gold')
        path([(-.22,.32),(-.11,.55),(.12,.66)],.057,'ice',-.18)
    elif k=='bow':
        for s in sides:
            tube([(0,0,0),(.32,0,s*.5),(-.29,0,s*1.1),(-.66,0,s*1.31)],[.19,.155,.11,.02],'gold')
        path([(-.66,-1.31),(-.66,1.31)],.031,'white')
        path([(-1,0),(.81,0)],.066,'jade',-.18)
        sp((.53,-.18,0),(1.18,-.18,0),.24,'ice')
    elif k=='ring':
        ring((0,0,0),.91,.142,'gold')
        for s in sides:
            sp((s*1.18,0,0),(s*.29,0,0),.12,'ruby')
            sp((0,0,s*1.18),(0,0,s*.29),.12,'ruby')
        gem((0,0,0),.19,'ruby')
    elif k=='stone':
        lathe(0,0,[(-.61,.81),(-.42,1),(.41,1),(.58,.8)],'stone',6,.56)
        for i in range(3):path([(-.51+i*.38,.32),(-.2+i*.38,-.35)],.05,'edge',-.49)
    elif k in ('wine','dew','potion','honey','dust'):
        c,w={'wine':('red',.47),'dew':('jade',.64),'potion':('ruby',.87),
             'honey':('gold',.89),'dust':('violet',.68)}[k]
        lathe(0,0,[(-1,.74*w),(-.69,w),(.06,w),(.47,.32),(.86,.32)],c,8)
        lathe(0,0,[(.68,.41),(.87,.41)],'gold')
        lathe(0,0,[(.87,.29),(1.14,.32)],'wood')
        if k=='honey':
            for z in [-.83,-.07]:lathe(0,0,[(z,.93),(z+.11,.93)],'bronze')
        elif k=='potion':
            path([(-.4,-.32),(.4,-.32)],.115,'white',-.88)
            path([(0,-.72),(0,.08)],.115,'white',-.88)
        elif k=='dew':leaf((0,0,.78),(1,0,1.19),.26,'lime')
        elif k=='dust':
            for s in sides:gem((s*.76,0,.55*s),.202,'sun')
        else:gem((0,-w,-.27),.33,'fire')
    elif k=='flag':
        sp((-.79,0,-1.3),(-.79,0,1.21),.076,'gold',.08)
        sp((-.79,0,1.21),(-.79,0,1.6),.17,'edge')
        panel([(-.71,1.08),(.37,1.19),(1.23,.94),(.74,.41),(1.13,-.19),(.24,-.02),(-.71,-.25)],'red')
        gem((.03,-.18,.52),.32,'gold')
    elif k=='mail':
        armor(0,0,0,.82,'blue')
        for s in sides:armor(s*.79,0,.21,.51,'iron')
        for j in range(3):
            path([(-.58,.19-j*.25),(0,-.11-j*.25),(.58,.19-j*.25)],.063,'edge',-.78)
    elif k=='shield':shield('wood')
    elif k=='shell':
        oval((0,0,0),(.98,.74,.8),'blue')
        for j in range(6):
            t=pi*j/3
            gem((.62*cos(t),-.58,.56*sin(t)),.314,'teal')
        gem((0,-.86,0),.42,'ice')
    elif k in ('herb','feather'):
        for s in sides:
            for j in range(4):
                leaf((0,0,-.91+j*.42),(s*(.81-.116*j),0,-.19+.41*j),.206,
                     'white' if k=='feather' else 'jade' if j%2 else 'green')
        tube([(0,-.08,-1.24),(0,-.08,1.21)],.067,'gold')
        if k=='herb':gem((0,-.15,1.09),.274,'ice')
    elif k=='blades':
        for s in sides:blade(s,'pearl')
    elif k=='claw':
        armor(0,0,-.58,.77,'violet')
        for i in (-1,0,1):
            tube([(i*.43,0,-.4),(i*.55,0,.37),(i*.68+.22,-.27,1.21)],[.18,.15,.01],'ice')
    elif k=='boots':
        for s in sides:
            x=s*.49
            lathe(x,0,[(-.69,.31),(.55,.42),(.79,.49)],'wood')
            lathe(x,0,[(.54,.47),(.76,.52)],'gold')
            oval((x,-.34,-.58),(.43,.71,.42),'red')
            leaf((x,0,.12),(x+s*.56,0,.98),.2,'white')
    elif k=='drum':
        lathe(0,0,[(-.68,.87),(.57,.87)],'red')
        for z in (-.74,.46):lathe(0,0,[(z,.94),(z+.21,.94)],'gold')
        for s in sides:
            sp((s*.78,-.95,-.6),(-s*.71,-.95,.87),.065,'wood',.092)
            oval((-s*.71,-.96,.89),(.21,.21,.21),'white')
    elif k in ('order','charm'):
        panel([(-.67,1),(.67,1),(.67,-.76),(0,-1.22),(-.67,-.76)],'white' if k=='order' else 'teal')
        path([(-.87,1),(.87,1)],.118,'gold')
        if k=='order':
            for z in (.54,.23,-.08):path([(-.45,z),(.45,z)],.046,'wood',-.18)
            gem((0,-.19,-.58),.29,'ruby')
        else:bolt('edge',0,-.26)
    elif k=='kit':
        lathe(0,0,[(-.67,1.26),(.41,1.26),(.61,1.08)],'wood',4,.71,pi/4)
        path([(-.43,.56),(-.43,.97),(.43,.97),(.43,.56)],.106,'iron')
        for s in sides:path([(s*.59,-.66),(s*.59,.54)],.101,'gold',-.64)
        gem((0,-.67,0),.27,'edge')
    elif k=='heart':
        panel([(-1,.21),(-.81,.86),(-.39,.97),(0,.61),(.42,.97),(.81,.86),(1,.21),(0,-1)],'ruby',0,.56)
        gem((0,-.51,0),.28,'white')
    elif k=='wing':
        wings(4,'white')
        gem((0,-.18,-.19),.34,'sky')
    else:raise KeyError(k)

def buff(k):
    ring((0,.27,0),1.36,.094,'violet')
    for s in sides:gem((s*1.36,.16,0),.165,'lilac')
    if k=='power':flame(0,0,-.72,.97)
    elif k=='armor':shield('sky')
    elif k=='combo':
        for s in sides:blade(s,'fire')
    elif k=='haste':
        for x in (-.55,.21):path([(x-.22,.88),(x+.46,0),(x-.22,-.88)],.173,'jade')
    elif k=='range':
        for s in sides:path([(-1.17,0),(0,.64*s),(1.17,0)],.11,'edge')
        gem((0,0,0),.455,'sky')
    elif k=='regen':
        lathe(0,0,[(-.87,.16),(-.59,.65),(-.19,.72),(1.06,.01)],'ruby')
        for s in sides:sp((s*.77,0,.66),(s*.46,-.56,-.36),.19,'white')
    elif k=='last':
        wings(3,'fire')
        gem((0,-.32,0),.51,'sun')
    elif k=='pierce':
        for s in sides:panel([(s*.17,.88),(s*.91,.61),(s*.71,-.46),(s*.26,-.92),(s*.42,-.13)],'pearl')
        bolt('fire',0,-.22)
    elif k in ('reset','again'):
        c='jade' if k=='again' else 'sky'
        for s in sides:
            path([(s*.88*cos(j*.29),s*.88*sin(j*.29)) for j in range(9)],.12,c)
            sp((-s*.49,0,s*.77),(-s*1.02,0,s*.22),.292,c)
        if k=='again':path([(-.22,.4),(.34,0),(-.22,-.4)],.13,'white')
        else:gem((0,0,0),.37,'lilac')
    elif k=='clean':
        path([(-.87,0),(.87,0)],.234,'ice')
        path([(0,-1),(0,1)],.218,'ice')
        gem((0,-.22,0),.32,'jade')
    elif k=='mirror':
        for s in sides:panel([(s*.14,1),(s*.91,.41),(s*.91,-.41),(s*.14,-1)],'ice' if s>0 else 'sky')
        path([(-.59,.02),(-.18,.47)],.063,'white',-.18)
    elif k=='stealth':
        disk(0,0,.99,'dusk')
        for s in sides:
            path([(0,-.84),(s*.84,.31),(0,.93)],.09,'lilac',-.14)
            sp((s*.14,-.27,-.06),(s*.51,-.27,.16),.109,'jade')
    elif k=='through':
        for x in (-.49,.49):path([(x,-.79),(x,.79)],.102,'pearl')
        path([(-1,0),(.67,0)],.123,'fire',-.21)
        sp((.42,-.21,0),(1.28,-.21,0),.361,'sun')
    elif k=='hunt':
        disk(0,-.4,.57,'gold')
        for i in range(4):disk((i-1.5)*.51,.87-.28*abs(i-1.5),.222,'edge')
    elif k=='overload':
        bolt('sun')
        for s in sides:sp((s*.88,0,-.43),(s*.99,0,.55),.152,'lilac')
    else:raise KeyError(k)

def terrain(k):
    if k in ('volcano','burn','lava'):
        lathe(0,0,[(0,1.38),(.18,1.29)],'red',9)
        if k=='volcano':
            lathe(0,0,[(.11,1.28),(1.37,.59),(1.62,.62)],'iron',9)
            lathe(0,0,[(1.54,.65),(1.68,.64)],'fire',9)
            for i in range(6):
                t=i*pi/3
                tube([(r*cos(t),r*sin(t),z) for r,z in [(.66,1.66),(.83,1.03),(1.29,.15)]],
                     [.113,.089,.031],'fire')
            flame(0,0,1.65,.56)
        if k=='burn':
            for i in (-1,0,1):flame(i*.68,-.3*abs(i),.21,1.17-.46*abs(i))
        if k=='lava':
            for i in range(6):
                t=i*pi/3
                lathe(.86*cos(t),.86*sin(t),[(.18,.43),(.51,.36)],'iron',5)
            for j in range(3):oval((.44*j-.39,-.22,.22+.38*(j%2)),(.287,.26,.32),'fire')
    elif k in ('forest','garden','grass'):
        lathe(0,0,[(0,1.17),(.14,1.26)],'green')
        if k!='grass':
            for j in (-1,0,1):
                x=j*.77
                z=1.32-.49*abs(j)
                sp((x,0,.14),(x,0,z),.14,'wood',.13)
                for i in range(3):
                    sp((x,0,z*(.53+i*.44)),(x,0,z*(1.62+i*.45)),z*(.61-.11*i),'pine' if not i else 'green' if i==1 else 'jade')
        if k!='forest':
            for j in range(7):
                t=j*2*pi/7
                leaf((0,-.32,.19),(1.11*cos(t),.81*sin(t),.83+.39*sin(t)),.32,'lime')
            for j in range(6):
                t=j*pi/3
                oval((.48*cos(t),-.76,1+.43*sin(t)),(.23,.14,.25),'white' if k=='grass' else 'ruby')
            gem((0,-.91,1),.31,'sun')
    elif k in ('crag','ice','storm'):
        c={'crag':'sand','ice':'ice','storm':'violet'}[k]
        for i in (-1,0,1):
            r=1.09-.49*abs(i)
            if k=='crag':lathe(i*.74,0,[(0,.72),(.89*r,.69),(1.84*r,.47),(2*r,.21)],'stone' if i else c,6)
            else:crystal(i*.69,0,0,r,c if not i else 'sky' if k=='ice' else 'lilac')
        if k=='storm':
            panel([(.36,2.51),(-.81,1),(-.17,1),(-.48,.11),(.69,1.45),(.1,1.45)],'sun',-.65)
    elif k in ('spring','charge','font'):
        lathe(0,0,[(0,1.05),(.24,1.34),(.37,1.33)],'gold' if k=='font' else 'blue')
        lathe(0,0,[(.37,1.27),(.42,1.24)],'sky')
        for i in range(5):
            t=i*2*pi/5
            tube([(r*cos(t),r*sin(t),z) for r,z in [(0,.37),(.29,1.33),(.79,1.51),(1.13,.81)]],
                [.28,.18,.117,.026],'ice' if k!='charge' else 'lilac')
        if k=='font':
            path([(-.56,1.86),(.56,1.86)],.16,'jade',-.36)
            path([(0,1.28),(0,2.45)],.16,'jade',-.36)
        elif k=='charge':
            panel([(.36,2.51),(-.81,1),(-.17,1),(-.48,.41),(.69,1.45),(.1,1.45)],'sun',-.84)
    elif k=='bog':
        lathe(0,0,[(0,1.23),(.2,1.26)],'pine')
        for i in (-1,0,1):
            z=1.13-.38*abs(i)
            sp((i*.67,0,.11),(i*.67,0,z),.157,'lime',.112)
            lathe(i*.67,0,[(z,.61),(z+.37,.41),(z+.53,.14)],'violet')
            gem((i*.67,-.47,z+.19),.117,'jade')
    elif k=='thorn':
        for i in range(3):
            x=(i-1)*.8
            tube([(x,0,0),(x-.41,0,.77),(x+.18,0,1.43),(x-.09,0,2.12)],[.33,.24,.16,.01],'wine')
            for s in sides:sp((x-.21,0,.97),(x+s*.66,-.21,1.53),.16,'ruby')
    elif k=='fog':
        for i in range(3):
            y=i*.26
            tube([(1.17*cos(t*.36+i),1.17*sin(t*.36+i),.17+y+t*.045) for t in range(19)],
                 [.034]+[.196]*17+[.01],'pearl' if i!=1 else 'white')
    else:
        for j,c in enumerate(('iron','bronze','stone')):
            lathe(0,0,[(j*.19,1.38-j*.19),(j*.19+.19,1.37-j*.19)],c,8)
        if k=='gate':
            ring((0,0,1.51),1.14,.219,'iron')
            ring((0,-.17,1.51),1.07,.095,'sky')
            for i in range(8):gem((1.14*cos(i*pi/4),-.26,1.51+1.14*sin(i*pi/4)),.156,'lilac')
            disk(0,1.51,.94,'blue')
            ring((0,-.21,1.51),.61,.073,'ice')
        elif k=='mana':
            crystal(0,0,.6,.91,'lilac')
            for s in sides:crystal(s*.83,0,.48,.51,'violet')
        elif k=='dragon':
            for s in sides:
                tube([(s*.51,0,.57),(s*1.06,0,1.43),(s*.97,0,2.61)],[.41,.31,.011],'bronze')
                sp((s*.81,-.29,1.25),(s*1.37,-.33,1.83),.18,'gold')
            flame(0,0,.73,.83)
            gem((0,-.69,.84),.39,'ruby')
        elif k in ('fort','ruin','high'):
            for s in sides:
                h=1.7 if k=='fort' else 1.59+s*.61 if k=='ruin' else .68
                lathe(s*.74,0,[(.29,.49),(h,.38),(h+.29,.51)],'pearl' if k=='ruin' else 'iron',8)
                if k=='fort':
                    for i in range(5):lathe(s*.74+.37*cos(i*1.257),.37*sin(i*1.257),[(2,.15),(2.31,.15)],'stone',4)
            if k=='fort':panel([(-.81,.56),(.81,.56),(.81,1.52),(-.81,1.52)],'stone',0,.42)
            if k=='high':
                path([(0,.42),(0,2.69)],.083,'gold')
                panel([(0,2.69),(1.25,2.29),(0,1.97)],'ruby')
            if k=='ruin':gem((0,0,1.51),.41,'jade')
        else:raise KeyError(k)

def library(group,fn):
    import re
    data=(a.ROOT/'content'/group/'catalog.gd').read_text(encoding='utf8')
    keys=re.findall(r'^\s*"([a-z_]+)":\s*\{"title"',data,re.M)
    a.start()
    for index,key in enumerate(keys):
        a.verts.clear()
        a.faces.clear()
        a.colors.clear()
        a.groups['Body'].clear()
        fn(key)
        mesh=bpy.data.meshes.new(key)
        mesh.from_pydata(a.verts,[],a.faces)
        labels=list(dict.fromkeys(a.colors))
        for label in labels:
            mat=bpy.data.materials.get(label) or bpy.data.materials.new(label)
            mat.diffuse_color=(*(pow(int(a.palette[label][i:i+2],16)/255,2.2) for i in (0,2,4)),1)
            mat.use_nodes=True
            mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=mat.diffuse_color
            mesh.materials.append(mat)
        for poly,label in zip(mesh.polygons,a.colors):poly.material_index=labels.index(label)
        bm=a.bmesh.new()
        bm.from_mesh(mesh)
        a.bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        a.bmesh.ops.triangulate(bm,faces=list(bm.faces))
        bm.to_mesh(mesh)
        bm.free()
        obj=bpy.data.objects.new('Token_'+key,mesh)
        bpy.context.collection.objects.link(obj)
        obj.location=((index%6-2.5)*3.8,0,(1.5-index//6)*4.1)
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active
            space.shading.color_type='MATERIAL'
            space.overlay.show_overlays=False
            space.region_3d.view_rotation=a.Euler((1.29,0,.13)).to_quaternion()
            space.region_3d.view_distance=30
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.preferences.filepaths.file_preview_type='NONE'
    for d in (a.SOURCE.parent,a.GAME.parent):(d/'props').mkdir(exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(a.SOURCE.parent/'props'/(group+'.blend')),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(a.GAME.parent/'props'/(group+'.glb')),export_format='GLB',export_animations=False)
    print('BUILT',group,len(keys))

for group,fn in [('items',item),('buffs',buff),('terrain',terrain)]:
    library(group,fn)
