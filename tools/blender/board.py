"""Rebuild with blender -b --factory-startup -P tools/blender/board.py"""
from pathlib import Path
from math import sin, cos, pi, tau
import bpy

root = Path(__file__).resolve().parents[2]
src = root / 'docs/art/blender/board'
dst = root / 'assets/models/board'
for folder in (src, dst):
    folder.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
verts, faces, colors = [], [], []
angle = 0

def emit(name):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    attr = mesh.color_attributes.new(name='Color', type='BYTE_COLOR', domain='CORNER')
    for f, col in zip(mesh.polygons, colors):
        rgb = [v/255 for v in bytes.fromhex(col)] + [1.]
        for i in f.loop_indices:
            attr.data[i].color_srgb = rgb
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    verts.clear()
    faces.clear()
    colors.clear()
    return obj

def plate(x, y, outline, layers, turn=0):
    # Each tier defines its top elevation, inset scale and facet colour.
    n = len(outline)
    for j, (z, scale, color) in enumerate(layers):
        start = len(verts)
        for a, b in outline:
            u = x + scale*(a*cos(turn)-b*sin(turn))
            v = y + scale*(b*cos(turn)+a*sin(turn))
            verts.append((u*cos(angle)-v*sin(angle), v*cos(angle)+u*sin(angle), z))
        if j:
            for i in range(n):
                a, b = start+i, start+(i+1)%n
                faces.append((a-n,b-n,b,a))
                colors.append(color)
        else:
            faces.append(tuple(reversed(range(start,start+n))))
            colors.append(color)
    faces.append(tuple(range(start,start+n)))
    colors.append(color)

def rect(w, h, c):
    a,b = w/2,h/2
    return [(a-c,b),(-a+c,b),(-a,b-c),(-a,c-b),(c-a,-b),(a-c,-b),(a,c-b),(a,b-c)]

def disc(n):
    return [(cos(i*tau/n),sin(i*tau/n)) for i in range(n)]

gold, brass, dark, iron = 'd8ac68','996333','261c20','42404a'
import sys
size = int(sys.argv[sys.argv.index('--')+1]) if '--' in sys.argv else 15
assert size in (9, 11, 13, 15)
name = 'bastion' if size==15 else f'bastion_{size}'
cols, rows = size, size
for i in range(cols):
    for j in range(rows):
        face = '62616a' if (i+j)%2 else '545461'
        plate(i-(cols-1)/2,j-(rows-1)/2,rect(.984,.984,.062),
              [(-.14,1,dark),(-.054,1,'302e38'),(-.012,.929,face),(0,.89,face)])
emit('Flagstones')
plate(0,0,rect(.982,.982,.075),[(0,1,dark),(.056,1,'666666'),(.07,.97,'aaaaaa'),
      (.082,.97,'777777'),(.095,1,'cccccc'),(.115,1,'888888'),(.147,.928,'ffffff')])
road = emit('RoadBlank')
road.location.z = -1.55
plate(0,0,rect(cols+1.26,rows+1.26,.38),[(-1.15,.979,dark),(-1.04,1,brass),(-.94,1,iron),
    (-.86,.987,gold),(-.41,.987,'312d38'),(-.35,1,brass),(-.24,1,iron),(-.136,.994,'191923')])

for side in range(4):
    angle = side*pi/2
    span, depth = (rows, cols) if side%2 else (cols, rows)
    half = depth/2
    for radius,w,z,color in [(half+.31,.62,.014,iron),(half+.053,.09,.082,gold),
            (half+.31,.38,.042,dark),(half+.53,.092,.106,brass),(half+.615,.06,.045,gold)]:
        plate(0,-radius,rect(span+.18,w,.016),[(-.21,1,dark),(z-.025,1,brass),(z,.996,color)])
    for i in range(span):
        x = i-(span-1)/2
        plate(x,-half-.31,rect(.96,.295,.066),[(.043,1,dark),(.073,.936,'685348'),(.08,.89,'37313a')])
        for sign in (-1,1):
            plate(x+sign*.32,-half-.31,disc(8),[(.08,.041,brass),(.114,.025,gold)])
        plate(x,-half-.56,rect(.89,.29,.045),[(-1.03,1,dark),(-.93,.93,brass),(-.39,.93,iron),(-.22,1,brass)])
        plate(x,-half-.705,rect(.55,.08,.02),[(-.86,.75,dark),(-.74,1,brass),(-.47,.88,iron)])
    for x in (-span/2-.31,-span/4,0,span/4):
        y = -half-.31
        scale = 1 if x < -span/2 else .77 if x==0 else .54
        gem = '25dfdf' if side==0 else 'ff5846' if side==2 else 'ffc16a'
        for sign in (-1,1):
            turn = sign*pi/2
            if x < -span/2 and sign>0:
                turn = 0
            for k in range(3):
                wing=[(-.055,.15),(.07,.18),(.075,.49),(-.03,1.17-k*.22),(-.008,.53)]
                plate(x+cos(turn)*(.145*k-.145)*scale,y+sin(turn)*(.145*k-.145)*scale,
                      wing,[(.085,scale,dark),(.148,scale*.96,brass),(.18,scale*.84,gold)],turn)
        plate(x,y,disc(8),[(.016,.43*scale,iron),(.145,.43*scale,brass),(.20,.36*scale,gold),
              (.212,.302*scale,dark),(.26,.254*scale,brass),(.28,.205*scale,gold)],pi/8)
        plate(x,y,disc(4),[(.28,.196*scale,dark),(.355,.158*scale,gem),(.418,.064*scale,gem)])
emit('Bastion')
angle = 0
for y in (-.122,.122):
    plate(0,y,rect(cols,.031,.009),[(.01,1,brass),(.049,.998,gold)])
plate(0,0,rect(cols,.233,.04),[(.005,1,dark),(.034,1,'352831')])
for i in range(cols):
    plate(i-(cols-1)/2,0,disc(4),[(.034,.113,brass),(.079,.066,gold)])
emit('Seal')
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.shading.color_type='VERTEX'
        area.spaces.active.overlay.show_overlays=False
        area.spaces.active.region_3d.view_distance=33
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(src/(name+'.blend')),compress=True)
bpy.ops.export_scene.gltf(filepath=str(dst/(name+'.glb')),export_format='GLB',
    export_vertex_color='ACTIVE',export_animations=False)
