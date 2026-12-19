"""Blender 5.3. Bake two scenery kits in camera-local coordinates, batched by paint."""
import bpy
import bmesh
from math import sin, cos, atan2, hypot, pi
from mathutils import Matrix, Vector
from pathlib import Path
from random import Random

out = Path(__file__).resolve().parents[1] / "assets/models/environment"
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = Random(302)
ink, trim, chalk, brick, red, yellow, glass, teal, blue, mint, sand, bark = (
    "203448", "45627a", "ffedcc", "df7651", "c33826", "ffad12", "256795",
    "099697", "408bbb", "83c639", "c9996c", "764734")
batches = {}


def part(color, point, dims, sides=0, top=1, bevel=0, roll=0, slope=0):
    bm = batches.setdefault(color, bmesh.new()) if color not in batches else batches[color]
    if sides == -1:
        verts = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=.5)["verts"]
    elif sides:
        verts = bmesh.ops.create_cone(bm, cap_ends=True, segments=sides,
            radius1=.5, radius2=top*.5, depth=1)["verts"]
    else:
        verts = bmesh.ops.create_cube(bm, size=1)["verts"]
    x,y,z = point
    w,h,d = dims
    transform = Matrix.Rotation(roll, 4, "Y") @ Matrix.Rotation(slope, 4, "Z") @ Matrix.Diagonal((w,d,h,1))
    bmesh.ops.transform(bm, verts=verts, matrix=Matrix.Translation(Vector((x,-z,y))) @ transform)
    if bevel:
        edges = {e for v in verts for e in v.link_edges}
        bmesh.ops.bevel(bm, geom=list(edges)+verts, offset=bevel, segments=1, affect="EDGES")


def rail(c,x,y,z,X,Y,t=.09,d=.11):
    part(c,((x+X)/2,(y+Y)/2,z),(hypot(X-x,Y-y),t,d),roll=-atan2(Y-y,X-x))


def export(name):
    bpy.ops.object.select_all(action="DESELECT")
    for color,bm in batches.items():
        mesh = bpy.data.meshes.new(color)
        bm.to_mesh(mesh)
        bm.free()
        ob = bpy.data.objects.new(color,mesh)
        bpy.context.collection.objects.link(ob)
        ob.select_set(True)
        mat = bpy.data.materials.new(color)
        mat.diffuse_color = tuple((v/255)**2.2 for v in bytes.fromhex(color))+(1,)
        mat.roughness = .42 if color in (trim,glass,teal) else .78
        mat.use_nodes = True
        shader = mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = mat.diffuse_color
        shader.inputs["Roughness"].default_value = mat.roughness
        mesh.materials.append(mat)
    batches.clear()
    bpy.ops.export_scene.gltf(filepath=str(out/(name+".glb")),use_selection=True,export_animations=False)


def windows(x,y,z,w,n):
    part(ink,(x,y,z),(w+.22,1.42,.13),bevel=.045)
    part(glass,(x,y,z+.07),(w,1.23,.08))
    part(blue,(x,y+.33,z+.12),(w,.54,.04))
    for i in range(n+1):
        part(chalk,(x-w/2+w*i/n,y,z+.16),(.064,1.32,.09))
    for dy in (-.66,.04,.66):
        part(chalk,(x,y+dy,z+.17),(w+.22,.085,.18))


def depot(x,z,w,eave):
    part(brick,(x,eave/2,z-2),(w,eave,4),bevel=.06)
    part(bark,(x,.31,z),(w,.62,.12))
    apex=eave+1.55
    for i in range(12):
        part(red,(x,eave+.064+i*.128,z-.32),(w*(1-i/12),.14,.64))
    for s in (-1,1):
        edge=x+s*(w/2+.42)
        rail(ink,edge,eave-.1,z-1.98,x,apex,.32,4.7)
        rail(chalk,edge,eave,z+.27,x,apex+.1,.17,.26)
        rail(trim,edge,eave+.11,z+.27,x,apex+.21,.08,.34)
        part(chalk,(x+s*(w/2-.16),eave/2,z+.04),(.32,eave,.28))
        windows(x+s*w*.335,eave-.99,z+.1,w*.22,4)
        for j in range(15):
            part(rng.choice([red,sand,bark]),(x+s*rng.uniform(w*.21,w*.44),rng.uniform(.7,eave-1.78),z+.07),(.33,.13,.15))
    part(ink,(x,1.61,z+.12),(3.84,3.22,.24))
    for i in range(11):
        part(trim,(x,.43+i*.25,z+.24),(3.48,.224,.12),bevel=.018)
    for s in (-1,1):
        part(yellow,(x+s*1.94,.55,z+.52),(.14,1.1,.14),12)
        part(ink,(x+s*1.94,.87,z+.52),(.15,.16,.15),12)
    for s in (-1,1):
        for dx in (2.21, w/2-.57):
            part(trim,(x+s*dx,1.77,z+.09),(.16,3.54,.16))
        part(ink,(x+s*1.49,3.16,z+.39),(.52,.16,.27),bevel=.03)
        part(chalk,(x+s*1.49,3.11,z+.48),(.43,.09,.18))
        for i in range(5):
            rail(chalk,x+s*(i*.94+.15),eave+.04,z+.28,x+s*(i*.94+.15),apex-.1-i*.239,.054,.09)
    part(teal,(x,3.4,z+.46),(4.5,.18,1),bevel=.06)
    windows(x,eave+.1,z+.1,2.55,5)


depot(3.85,-9.4,11,3.86)
depot(-9,-10,11,3.92)
# Riveted water tank with taper, twin bands and crossed steel braces.
for x in (-5.9,-4.05):
    for z in (-9,-10.5):
        part(ink,(x,2.9,z),(.17,5.8,.17))
for y in (.5,2.95):
    for a,b in [(-5.9,-4.05),(-4.05,-5.9)]:
        rail(trim,a,y,-9,b,y+2.44)
for y,h,w,r,c in [(5.32,.9,1.6,1.85,trim),(6.93,2.38,2.94,1,teal),(6.98,.55,2.96,1,chalk),
                   (5.8,.16,3.1,1,ink),(8,.18,3.1,1,chalk),(8.41,.73,3.42,.06,red)]:
    part(c,(-5,y,-9.75),(w,h,w),32,r)
for x in (-7.9,-6.5,-4.8,7.4,9.6):
    part(bark,(x,1.35,-4),(.39,2.7,.4),9,.65)
    for j in range(13):
        part(rng.choice([mint,"55aa48","278665"]),(x+rng.uniform(-1,1),rng.uniform(1.75,3.55),-4+rng.random()),(1.69,1.9,1.5),-1)
for x in (-13,-7,5,12):
    part("51899a",(x,1,-22),(16,14,12),-1)
    for i in range(4):
        part("c4dcee",(x+i*1.25,9+rng.random()*1.5,-19),(4,1.65,2),-1)
# Concrete and striped barricades, cones, chipped masonry and expansion joints.
for x in (-5.4,5.3):
    for h,w,t in [(.18,2.75,.34),(.54,2.46,.54),(.86,2.4,.14)]:
        part(ink,(x,h,-1.8),(w,t,.65),bevel=.055)
    for i in range(5):
        part(yellow,(x-1+i*.47,.57,-1.463),(.24,.64,.035),roll=.37)
    for a in (-.84,.84):
        part(red,(x+a,1,-1.8),(.18,.22,.18),12)
for x,z in [(-3.75,.25),(3.78,.42),(4.38,.75),(-4.4,.74)]:
    part(ink,(x,.08,z),(.57,.12,.57),bevel=.04)
    for h,w,r,c in [(.47,.48,.18,"ff6014"),(.53,.272,.74,chalk)]:
        part(c,(x,h,z),(w,.7 if c!=chalk else .13,w),16,r)
for i in range(65):
    size=rng.uniform(.14,.62)
    part(rng.choice([brick,sand,bark,chalk,trim]),(rng.gauss(3.15,.7),size*.35,-3+rng.random()),(size*1.4,size,size),-1,roll=rng.random())
for i in range(-4,5):
    part(chalk,(i*1.34,.035,-1.66),(.85,.012,.105))
export("sunworks")

# Garage open hangar and inspection turntable, viewed down the same axis.
for y,h,r,c in [(-.21,.28,32,trim),(-.08,.09,6.6,ink),(-.025,.034,6.39,yellow),(-.004,.02,6.18,trim)]:
    part(c,(0,y,0),(r,h,r),48)
for i in range(36):
    a=2*pi*i/36
    part(chalk if i%3==0 else ink,(2.98*sin(a),.009,2.98*cos(a)),(.32,.014,.085),slope=a)
for side in (-1,1):
    x=side*6.5
    part(ink,(x,3.65,-5),(6.4,7.5,.32))
    windows(x,4.75,-4.8,5,7)
    for k in range(3):
        q=x+side*(k-1)*1.85
        part(blue if k else red,(q,.94,-4),(1.76,2,.98),bevel=.06)
        for j in range(6):
            part(ink,(q,.18+j*.29,-3.49),(1.61,.064,.05))
            part(chalk,(q,.26+j*.29,-3.46),(.84,.04,.05))
        part(trim,(q,2,-4),(1.81,.11,1.06))
    for q in [side*3.43,side*8.9]:
        part(trim,(q,3.4,-4.46),(.46,7,.7))
        part(yellow,(q,1.27,-4.08),(.46,2.73,.08))
        for j in range(5):
            part(ink,(q,.3+j*.51,-4.03),(.51,.25,.05),roll=.38)
    for i in range(8):
        rail(yellow,x-3+i*.75,5.87,-4.1,x-2.25+i*.75,6.62)
for y in [5.85,6.62]:
    part(trim,(0,y,-4.15),(20,.22,.66))
    part(yellow,(0,y,-3.8),(20,.075,.06))
for x in (-7,-4,0,4,7):
    part(ink,(x,5.59,-4.12),(1.44,.32,.67),bevel=.06)
    part(chalk,(x,5.46,-3.91),(1.24,.11,.47))
export("motor_hall")

# Restore architectural details to the eight existing Sun Valley homes. Keep
# the original footprint and all sightlines into the playable courtyard.
for i in range(8):
    x,z=-15.5+4.4*i,-15.5-(i%3)*1.15
    y=2.45+(i%2)*1.75
    front=z+1.94
    for side in (-1,1):
        rail(chalk,x+side*2.07,y-.05,front+.12,x,y+1,.1,.09)
        for floor in range(1+i%2):
            cx=x+side
            cy=1.48+floor*1.85
            part(glass,(cx,cy,front),(.82,.84,.045))
            part(blue,(cx,cy+.2,front+.03),(.8,.4,.03))
            for a in (-.415,0,.415):
                part(chalk,(cx+a,cy,front+.07),(.05,.91,.055))
                part(chalk,(cx,cy+a,front+.07),(.89,.05,.055))
        part(chalk,(x+side*.433,.96,front),(.08,1.92,.14))
        part(mint,(x+side,.35,front+.22),(1.24,.76,.63),-1)
    part(ink,(x,y+.39,front),(.57,.3,.1))
    part(blue,(x,1.33,front),(.53,.52,.09))
    part(yellow,(x+.25,.85,front+.1),(.09,.09,.11),-1)
    part(trim,(x,1.98,front+.28),(1.32,.13,.83),bevel=.04)
    part(sand,(x,.13,front+.34),(1.24,.23,.74),bevel=.04)
    part(bark,(x+1.3,y+1.33,z-.7),(.58,.14,.61))
# Irregular clumps instead of a sphere on a stick.
for x,z in [(-10,-7),(-8,-9.5),(9,-8),(11.5,-5),(-11.5,2),(12.5,3),(-9.5,8.5),(10.5,9.5)]:
    part(bark,(x,1.03,z),(.39,2.1,.39),8,.58)
    for k in range(7):
        a=k*2.4
        part([teal,"39844a",mint][k//3],(x+cos(a)*.65,1.76+k*.26,z+sin(a)*.59),(1.89,2,1.8),-1)
for x,z in [(-7.5,-6.5),(8,-6),(-8,7),(8.5,7.5)]:
    for j in range(4):
        part(trim,(x+rng.uniform(-.5,.5),.24,z+rng.random()),(.94,.79,1.1),-1,roll=j)
for i in range(17):
    part(bark,(-8+i,.57,-7.4),(.15,1.16,.15),bevel=.03)
for h in (.34,.89):
    part(sand,(0,h,-7.4),(16,.13,.11))
for i in range(6):
    x,z=(-6.5 if i%2==0 else 6.5),-5+i*2.4
    part(ink,(x,.06,z),(.5,.11,.5),bevel=.03)
    part("ff6014",(x,.39,z),(.42,.61,.42),12,.18)
    part(chalk,(x,.42,z),(.238,.099,.238),12,.77)
# Retrofit the two flat street buildings, outside the simulation boundary.
for side,x in [(-1,-8.68),(1,7.92)]:
    z=-7.78
    paint=teal if side<0 else red
    for a in [-1.87,-.62,.63,1.88]:
        part(ink,(x+a,2.1,z),(1.09,.84,.13))
        part(glass,(x+a,2.1,z+.08),(.98,.74,.06))
        part(blue,(x+a,2.26,z+.12),(.98,.31,.04))
        for j in [-.5,0,.5]:
            part(chalk,(x+a+j,2.1,z+.16),(.054,.8,.06))
        part(chalk,(x+a,2.1,z+.17),(1,.05,.07))
        part(chalk,(x+a,1.67,z+.16),(1.17,.1,.27))
    # Two bays with slatted canopies and inset shutters.
    for a in [-1.22,1.22]:
        part(ink,(x+a,.75,z),(2.19,1.53,.16))
        for j in range(8):
            part(trim,(x+a,.17+j*.164,z+.12),(2.03,.145,.13))
        for j in range(9):
            part(paint if j%2==0 else chalk,(x+a-.98+j*.245,1.56,z+.26),(.245,.12,.72),roll=0,slope=0)
        part(paint,(x+a,1.47,z+.59),(2.2,.12,.08))
    for a in [-2.94,2.94,0]:
        part(bark,(x+a,1.74,z),(.18,3.48,.26))
    part(paint,(x,3.23,z),(6.34,.28,.35))
    part(chalk,(x,3.45,z),(6.48,.1,.41))
    # Roof truss and chimney stacks.
    for a in (-1,1):
        rail(ink,x,4.74,z-1.21,x+3.34*a,3.51,.18,2.94)
        rail(chalk,x,4.77,z+.29,x+3.34*a,3.54,.085,.09)
        for k in range(10):
            part(paint,(x+a*(.15+.3*k),3.52+(10-k)*.054,z+.03),(.31,(10-k)*.108,.23))
    part(trim,(x+side*2.25,4.2,-9.52),(.48,1.87,.52))
    part(ink,(x+side*2.25,5.18,-9.52),(.61,.18,.67))
    part(ink,(x,4.01,z+.18),(.91,.38,.11))
    for k in range(3):
        part(chalk,(x,3.9+k*.11,z+.26),(.82,.035,.06))
export("valley_trim")
