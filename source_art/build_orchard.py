"""Blender 5.3 • First Swing garden court. One vertex-painted mesh per prefab.
World axes in metres: X across, Y up, Z toward the player. No physical nodes.
"""
from pathlib import Path
from math import pi, sin, cos
from random import Random
import bpy
import bmesh
from mathutils import Vector, Matrix

bpy.ops.wm.read_factory_settings(use_empty=True)
root = Path(__file__).resolve().parents[1]
rng = Random(9002)
bm = bmesh.new()
paint = bm.verts.layers.float_color.new("Color")
cream, gold, amber, red, brick = "f1c889", "ffc72e", "cb6e16", "c93222", "b64121"
pine, leaf, lime, wood, dark = "11655a", "4a9533", "93bf38", "704236", "243246"
aqua, petrol, white, stone = "138f98", "125364", "fff0c2", "887768"


def shape(c, x,y,z, w,h,d, n=0, taper=1, bevel=0, angle=0, tilt=0, turn=0, ao=.78):
    if n < 0:
        v=bmesh.ops.create_icosphere(bm,subdivisions=-n,radius=.5)["verts"]
    elif n:
        v=bmesh.ops.create_cone(bm,segments=n,radius1=.5,radius2=.5*taper,depth=1,cap_ends=True)["verts"]
    else:
        v=bmesh.ops.create_cube(bm,size=1)["verts"]
    mat=Matrix.Translation(Vector((x,-z,y))) @ Matrix.Rotation(turn,4,"Z") @ Matrix.Rotation(-angle,4,"Y") @ Matrix.Rotation(tilt,4,"X") @ Matrix.Diagonal((w,d,h,1))
    bmesh.ops.transform(bm,verts=v,matrix=mat)
    rgb=[(u/255)**1.83 for u in bytes.fromhex(c)]
    for a in v:
        k=ao+(1-ao)*max(0,min(1,(a.co.z-y)/h+.5))
        a[paint]=(*[ch*k for ch in rgb],1)
    if bevel:
        edges={e for a in v for e in a.link_edges}
        bmesh.ops.bevel(bm,geom=list(edges)+v,offset=bevel,segments=1,affect="EDGES")


def export(name,scale=(1,1,1)):
    global bm,paint
    bmesh.ops.scale(bm,vec=(1/scale[0],1/scale[2],1/scale[1]),verts=list(bm.verts))
    mesh=bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    ob=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(ob)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    mesh.color_attributes.active_color_index=0
    mesh.materials.append(material)
    bpy.ops.export_scene.gltf(filepath=str(root/"assets/models/environment"/(name+".glb")),export_format="GLB",use_selection=True,export_animations=False,export_vertex_color="MATERIAL")
    bm=bmesh.new()
    paint=bm.verts.layers.float_color.new("Color")


material=bpy.data.materials.new("Orchard enamel")
material.use_nodes=True
material.use_backface_culling=True
tint=material.node_tree.nodes.new("ShaderNodeVertexColor")
tint.layer_name="Color"
material.node_tree.links.new(tint.outputs["Color"],material.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
material.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value=.82

# Normalized skins use the existing front-face origin. Each arch is part
# of one panel and never spans a joint between two independent bodies.
def panel(upper):
    h=.88 if upper else 1.82
    def box(c,x,y,z,w,t,d,**args):
        shape(c,x,y-h*.5,z,w,t,d,**args)
    if not upper:
        for j in range(11):
            edge=-.54
            while edge < .53:
                end=min(.54,edge+(.18 if j%2 and edge<-.53 else .36))
                col=rng.choice(["d5532d","dd6239","c54b27","df6843","c64b32"])
                box(col,(end+edge)/2,.11+j*.155,.009,end-edge-.013,.143,.032,bevel=.006)
                edge=end
        # A pale voussoir arch over a deep blue, gridded fanlight.
        box(petrol,0,.98,.037,.75,.57,.048)
        box("397fa0",0,1.265,.048,.744,.042,.744,n=32,tilt=pi/2)
        for k in range(3):
            box(["295676","3278a2","65b4ca"][k],0,.8+k*.182,.066,.69,.18,.025)
        for k in (-1,0,1):
            box(cream,k*.207,1.0,.088,.029,.56,.03)
        for dy in (.73,.992,1.27):
            box(cream,0,dy,.09,.74,.036,.037)
        for k in range(1,6):
            a=k*pi/6
            box(cream,.177*cos(a),1.27+.177*sin(a),.083,.357,.028,.025,angle=a)
        for k in range(11):
            a=(k+.5)*pi/11
            box(white if k==5 else cream,.421*cos(a),1.27+.421*sin(a),.071,
                .153 if k==5 else .103,.114,.122,angle=a,bevel=.007)
        for side in (-1,1):
            box(cream,side*.423,.986,.059,.105,.575,.11,bevel=.008)
            box(white,side*.42,1.267,.085,.153,.072,.12,bevel=.008)
            for j in range(5):
                box(rng.choice([brick,"d56135"]),side*.546,.204+j*.34,-.24,.023,.317,.48)
        box(wood,0,.642,.05,.97,.072,.15)
        box(white,0,.697,.084,1,.087,.165,bevel=.013)
        # Painted double chevron on each valid strike course.
        box(brick,0,.36,.027,.56,.398,.036,bevel=.016)
        for j in (0,.135):
            for side in (-1,1):
                box(white,side*.089,.29+j,.054,.22,.055,.02,angle=side*.53)
        box(stone,0,.067,-.22,1.105,.134,.62,bevel=.013)
        box(cream,0,.157,.05,1.09,.05,.12,bevel=.006)
        box(wood,0,1.787,.04,1.08,.064,.11)
    else:
        box(petrol,0,.414,.015,1.08,.8,.045)
        for j in range(5):
            box(aqua,0,.16+j*.115,.042,1.07,.101,.03,bevel=.005)
        for side in (-1,1):
            box(cream,side*.475,.346,.075,.095,.57,.115,bevel=.009)
            box(white,side*.475,.56,.092,.131,.088,.154,bevel=.012)
        box(cream,0,.05,-.22,1.114,.1,.65,bevel=.013)
        box(wood,0,.642,-.22,1.115,.112,.69,bevel=.009)
        box(gold,0,.61,.127,1.1,.036,.026)
        # Lozenge and centre rivet for the teal frieze.
        box(petrol,0,.36,.082,.305,.305,.044,angle=pi/4)
        box(gold,0,.36,.109,.217,.217,.028,angle=pi/4)
        box(amber,0,.36,.124,.116,.04,.116,n=12,tilt=pi/2)
        for i in range(8):
            box(("dc4b20","b7351e","ef6930")[i%3],(i-3.5)*.138,.863,-.207,.144,.732,.152,n=10,tilt=pi/2+.105)
        box(red,0,.79,-.22,1.107,.18,.648)
        box(amber,0,.695,.134,1.10,.045,.055,bevel=.009)
    export("orchard_cap" if upper else "orchard_arch",(1.08,h,.48))


panel(False)
panel(True)

# The garden boundary is open behind the strike course. Keep the central
# collapse lane unobstructed and leave the road at the front free for access.
def shrub(x,y,z,s,flower=False):
    shape(pine,x,y,z,s*1.32,s*.84,s,-2,ao=.4)
    for i in range(6):
        a=2*pi*i/6
        shape(leaf if i%2 else lime,x+.36*s*cos(a),y+s*.23,z+s*.29*sin(a),s*.68,s*.6,s*.61,-1,ao=.48)
        if flower:
            shape(rng.choice(["fa4173","ff9040","efcd46"]),x+.33*s*cos(a),y+s*.51,z+s*.29*sin(a),.148,.143,.15,-1)


def tree(x,z,s,c):
    shape(wood,x,1.1*s,z,.23*s,2.2*s,.23*s,9,.65)
    for i in range(10):
        a=2.4*i
        r=.62 if i<7 else .29
        shape(c[i%3],x+r*s*cos(a),s*(1.85+.115*i),z+r*s*sin(a),1.42*s,1.38*s,1.15*s,-2,ao=.46)


for side in (-1,1):
    x=4.97*side
    shape("437746",x,.017,-4.98,1.61,.035,3.74,bevel=.015)
    tree(x,-5.32,1.2 if side<0 else .98,["b84b81","dc6998","fa978f"] if side<0 else ["2d9266","6bbb36","97c74e"])
    for i in range(4):
        shrub(side*(4.2+i*.35),.31,-4.52+.25*sin(i*3),.85,True)
    # Painted cast-iron lamps and raised terracotta pots.
    lx=3.76*side
    for y,w,h,col in [(.17,.36,.34,dark),(.39,.22,.1,amber),(1.26,.128,1.8,petrol),(2.12,.33,.14,dark),(2.37,.35,.43,"ffd071"),(2.6,.47,.085,petrol),(2.78,.12,.16,gold)]:
        shape(col,lx,y,-4.28,w,h,w,8)
    shape(petrol,lx,2.7,-4.28,.56,.2,.56,8,.18)
    for k in (-1,1):
        shape(dark,lx+k*.146,2.37,-4.115,.033,.46,.033)
    for j in range(2):
        px=side*(3.89+j*.7)
        pz=-3.34-j*.16
        shape("a34427",px,.27,pz,.43,.54,.43,12,1.49)
        shape("e57641",px,.51,pz,.69,.14,.69,12)
        shrub(px,.674,pz,.641,True)
    for k in range(11):
        shape("bc976a",5.36*side,.018,-2.7+k*.78,.68,.039,.758,bevel=.009)
    for k in range(8):
        shape("edb43c",3.55*side,.011,-1.85+k*.905,.086,.017,.55)
    # Shallow track impressions between the crane and the verge.
    for k in range(17):
        shape("957e63",side*1.0,.013,3.47+k*.133,.413,.01,.058,angle=0,turn=side*.08)
    for k in range(5):
        shape("979081",side*2.78,.011,-2+k*1.64,.021,.012,1.63)
    # Short masonry piers with lantern caps.
    for k in (1.65,3.55,5.46):
        shape("a75034",side*k,.65,-5.89,.34,1.3,.36,bevel=.024)
        shape(cream,side*k,1.328,-5.89,.48,.132,.48,bevel=.024)
        shape(petrol,side*k,1.438,-5.89,.33,.12,.33,4,.26)
for j in range(5):
    z=-4+j*2.12
    shape("979081",0,.009,z,10.23,.012,.016)
for i in range(29):
    x=(i-14)*.379
    if abs(abs(x)-1.65)<.2 or abs(abs(x)-3.55)<.2:
        continue
    shape("f2cb96",x,.68,-5.91,.28,1.29,.092,bevel=.017)
    shape(white,x,1.36,-5.91,.38,.128,.14,4,0)
for y in (.38,1.026):
    shape("996643",0,y,-5.98,11,.126,.12)
for i in range(15):
    shrub(-5+i*.717,.32,-5.29,.75+.14*cos(i*2),i%2==0)
# Soft edges to the lane. Small warm chips and exposed gravel.
for i in range(96):
    side=rng.choice((-1,1))
    r=rng.uniform(.035,.145)
    shape(rng.choice([stone,"ac805f","c39471"]),side*rng.uniform(3.1,5.27),.025,rng.uniform(-3.6,4.1),r,.059,r*.91,-1)
export("orchard_court")
