"""Run in Blender. The crests face the overhead camera (+Z)."""
from pathlib import Path
import sys
import bpy
from math import sin, cos, pi
sys.path.insert(0, str(Path(__file__).parent))
import aces as a

def facet(points, z, height, colors):
    n = len(points)
    mid = tuple(sum(p[i] for p in points)/n for i in range(2))
    for i,(x,y) in enumerate(points):
        a.add([(x,y,z), (*points[(i+1)%n],z), (*mid,z+height), (*mid,z-.026)],
              [(0,1,2),(1,0,3)],colors[i%len(colors)])

def build(k, crest):
    if not crest:
        a.lathe(0,0,[(0,.36),(.04,.425),(.10,.39)],'ink',12)
        a.lathe(0,0,[(.075,.412),(.10,.408),(.12,.35)],'bronze',12)
        a.lathe(0,0,[(.111,.365),(.14,.34)],'shadow',12)
        for i in range(8):
            t=i*pi/4
            pts=[(r*cos(t+d),r*sin(t+d)) for r,d in [(.30,0),(.35,-.24),(.43,0),(.35,.24)]]
            facet(pts,.132,.06,[['iron','wine'],['stone','pine'],['pearl','deep']][k])
            a.oval((.39*cos(t),.39*sin(t),.164),(.025,.025,.025),'edge',5)
        return
    if k==0:
        for d in (-1,1):
            z=.235+.045*d
            facet([(d*x,y) for x,y in [(-.21,-.10),(.105,.27),(.31,.34),(.245,.155),(-.105,-.21)]],
                  z,.064,['fire','sun','light','edge','red'])
            a.sp((-.13*d,-.13,z),(-.29*d,-.29,z),.043,'wine',.043)
            a.sp((-.27*d,-.06,z+.03),(-.06*d,-.27,z+.03),.041,'gold',.041)
            a.oval((-.29*d,-.29,z),(.06,.06,.06),'edge',6)
        a.oval((0,0,.36),(.076,.076,.06),'ruby',6)
    elif k==1:
        for d in (-1,1):
            facet([(d*x,y) for x,y in [(.04,-.25),(.30,-.14),(.33,.11),(.18,.035)]],.20,.07,['green','lime','gold'])
        facet([(0,.39),(.194,.09),(.145,-.15),(0,-.37),(-.145,-.15),(-.194,.09)],
              .29,.19,['ice','jade','green','teal','jade','light'])
    else:
        for d in (-1,1):
            for j in range(3):
                facet([(x*d,y-.115*j) for x,y in [(.092,.094),(.44-.043*j,.255),(.316-.032*j,.076),(.122,-.042)]],
                      .235-j*.02,.05,['light','ice','sky','gold'])
        a.lathe(0,0,[(.23,.19),(.28,.17)],'gold')
        a.oval((0,0,.30),(.156,.156,.156),'sky')
        a.oval((-.043,.05,.446),(.053,.047,.016),'ice')

a.start()
for index in range(6):
    a.verts.clear()
    a.faces.clear()
    a.colors.clear()
    a.groups['Body'].clear()
    build(index%3,index>=3)
    key=('Crest' if index>=3 else 'Base')+str(index%3)
    mesh=bpy.data.meshes.new(key)
    mesh.from_pydata(a.verts,[],a.faces)
    labels=list(dict.fromkeys(a.colors))
    for label in labels:
        mat=bpy.data.materials.get(label) or bpy.data.materials.new(label)
        mat.diffuse_color=(*(pow(int(a.palette[label][i:i+2],16)/255,2.2) for i in (0,2,4)),1)
        mat.use_nodes=True
        mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=mat.diffuse_color
        mesh.materials.append(mat)
    for poly,label in zip(mesh.polygons,a.colors):
        poly.material_index=labels.index(label)
    bm=a.bmesh.new()
    bm.from_mesh(mesh)
    a.bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    obj=bpy.data.objects.new(key,mesh)
    bpy.context.collection.objects.link(obj)
    obj.location.x=index%3-1
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(a.SOURCE.parent/'props/altars.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(a.GAME.parent/'props/altars.glb'),export_format='GLB',export_animations=False)
