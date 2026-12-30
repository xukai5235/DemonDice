"""Run with Blender --background --factory-startup --python tools/blender/citadels.py."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from aces import bpy, ROOT, start, joint, rig_model, palette, lathe, oval, plate, tube, sp, sides, cos, sin, pi

palette.update(obsidian='282439',slate='524865',azure='00d9e6',aqua='88fff2',
               scarlet='ff243c',ember='ff9542',turquoise='006c88',garnet='83152c')
source=ROOT/'docs/art/blender/cores'
game=ROOT/'assets/models/cores'
for path in (source,game):
    path.mkdir(parents=True,exist_ok=True)

def build(red):
    name='infernal_keep' if red else 'tide_keep'
    hue,light,dark=('scarlet','ember','garnet') if red else ('azure','aqua','turquoise')
    start()
    # Octagonal foundations and stepped masonry.
    def tier(z,r,h,c,top=None):
        lathe(0,0,[(z,r),(z+h,r if top is None else top)],c,8,1,pi/8)
    tier(0,2.06,.15,'obsidian',2.16)
    tier(.15,2.16,.069,'gold')
    tier(.219,2.15,.14,hue,2.1)
    tier(.359,2.1,.066,'edge')
    tier(.425,2.09,.13,'slate',1.94)
    tier(.55,1.94,.29,dark,1.81)
    tier(.84,1.88,.075,'gold')
    tier(.915,1.84,.052,'obsidian')
    for i in range(8):
        a=i*pi/4
        x,y=cos(a),sin(a)
        if i==6:continue
        for k in (-1,0,1):
            u,v=x*1.57-k*y*.396,y*1.57+k*x*.396
            lathe(u,v,[(.94,.24),(1.17,.255),(1.22,.21)],'slate',4,1,a+pi/4)
            lathe(u,v,[(1.18,.26),(1.23,.22)],'bronze',4,1,a+pi/4)
        sp((x*1.81,y*1.81,.62),(x*1.73,y*1.73,.82),.089,light,.076,5)
    # The two rear towers flank the floating heart. Short gate towers leave it visible.
    for s in sides:
        for rear in (False,True):
            x,y=(1.19*s,.97) if rear else (1.22*s,-.96)
            z=2.21 if rear else 1.36
            def band(bottom,top,r,t,c):
                lathe(x,y,[(bottom,r),(top,t)],c,8,1,pi/8)
            band(.48,z,.46,.351,'obsidian')
            for i in range(8):
                a=i*pi/4
                dx,dy=cos(a),sin(a)
                sp((x+.39*dx,y+.39*dy,.73),(x+.347*dx,y+.347*dy,z-.12),.057,'bronze',.032)
                sp((x+.38*dx,y+.38*dy,z-.52),(x+.366*dx,y+.366*dy,z-.21),.067,hue,.034,5)
            band(z-.16,z-.05,.38,.505,'gold')
            band(z-.05,z+.10,.498,.498,dark)
            band(z+.1,z+.15,.51,.464,'edge')
            h=1.12 if rear else .52
            if red:
                band(z+.15,z+.33,.387,.22,'scarlet')
                for sign in sides:
                    tube([(x+.21*sign,y,z+.1),(x+.36*sign,y,z+h*.54),
                          (x+.315*sign,y,z+h*.84),(x+.16*sign,y,z+h+.22)],
                         [.16,.13,.08,.006],'gold',7)
                sp((x,y,z+.23),(x,y,z+h+.12),.23,'fire')
            else:
                band(z+.15,z+h,.458,.055,dark)
                for i in range(4):
                    a=pi*i/2
                    sp((x+.435*cos(a),y+.435*sin(a),z+.15),(x,y,z+h+.05),.052,'gold',.017)
                band(z+.24,z+h+.11,.32,.024,hue)
                sp((x,y,z+h-.11),(x,y,z+h+.35),.116,'edge')
        # Pointed arch and portcullis.
        tube([(s*.48,-1.72,.42),(s*.48,-1.72,1.15),(s*.36,-1.72,1.37),(0,-1.72,1.62)],.102,'gold')
        for j in range(3):
            sp((s*(.07+.139*j),-1.76,.39),(s*(.07+.139*j),-1.76,1.45-.12*j),.037,hue,.032)
    plate([(-.49,-1.69,.35),(.49,-1.69,.35),(.49,-1.69,1.16),(0,-1.69,1.59),(-.49,-1.69,1.16)],'shadow',.03)
    for k in range(3):
        lathe(0,-1.93+.12*k,[(.048+k*.13,.77),(.172+k*.13,.73)],'stone',4,.31,pi/4)
    tier(.97,1.23,.14,'bronze',1.07)
    tier(1.11,1.08,.15,hue,.93)
    tier(1.26,1,.18,'ink',1.10)
    tier(1.44,1.1,.06,'gold')
    tier(1.50,.88,.048,light)
    for i in range(6):
        a=pi*i/3
        tube([(r*cos(a),r*sin(a),h) for r,h in [(.97,1.19),(1.17,1.63),(1.08,1.94),(.92,2.23)]],
             [.175,.14,.09,.008],'gold',6)
    # Independent orbit and faceted heart.
    joint('Orbit',(0,0,2.31))
    for j in range(4):
        a=j*pi/2
        tube([(1.19*cos(a+i*.12),1.19*sin(a+i*.12),2.29) for i in range(11)],.038,'edge',6)
        oval((1.19*cos(a),1.19*sin(a),2.29),(.115,.115,.184),hue,6)
    joint('Heart',(0,0,2.59))
    lathe(0,0,[(1.7,.016),(2.38,.78),(2.91,.74),(3.42,.29),(3.65,.012)],hue,6)
    lathe(0,0,[(2.36,.80),(2.48,.80)],'gold',6)
    for i in range(6):
        a=i*pi/3
        def point(r,z,t=0):
            return (r*cos(a+t),r*sin(a+t),z)
        tube([point(.016,1.69),point(.787,2.39),point(.751,2.92),point(.025,3.65)],
             [.018,.056,.025,.007],'edge',5)
        plate([point(.795,2.52),point(.705,2.90,.30),point(.40,3.36),point(.705,2.90,-.30)],light,.045)
    rig=rig_model(name)
    rig.animation_data_create()
    rig.animation_data.action=bpy.data.actions.new("Idle")
    scene=bpy.context.scene
    scene.frame_end=120
    for frame in range(121):
        a=frame*pi/60
        for bone in rig.pose.bones:
            bone.rotation_mode='XYZ'
            if bone.name=='Heart':
                bone.location.y=.12*sin(2*a)
                bone.rotation_euler.y=a
            elif bone.name=='Orbit':
                bone.rotation_euler.y=-a
                bone.rotation_euler.x=.27
            else:continue
            for key in ('location','rotation_euler'):
                bone.keyframe_insert(data_path=key,frame=frame)
    scene.frame_set(0)
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            v=area.spaces.active
            v.shading.color_type='MATERIAL'
            v.overlay.show_overlays=False
            v.region_3d.view_distance=7.6
            v.region_3d.view_location=(0,0,1.5)
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.preferences.filepaths.file_preview_type='NONE'
    bpy.ops.wm.save_as_mainfile(filepath=str(source/(name+'.blend')),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(game/(name+'.glb')),export_format='GLB',
                              export_animation_mode='ACTIONS',export_force_sampling=True)

for red in (False,True):
    build(red)
