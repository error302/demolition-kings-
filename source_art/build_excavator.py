"""Excavator upper works and five-tooth bucket, measured in metres."""
from pathlib import Path
import sys
import bpy
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from scenery_export import ROOT, beam, export, finish, reset_scene, site

reset_scene()
paint = finish("Painted construction yellow", (.98,.51,.005), .38,.18)
dark = finish("Graphite", (.036,.053,.068),.61,.27)
glass = finish("Tinted safety glass", (.036,.145,.192),.19,.37)
trim = finish("Machined edges", (.37,.43,.47),.37,.61)
cab = site("Hydraulic upper works")
beam(cab,"Swing frame",(0,.09,0),(1.94,.23,2.24),dark,.07)
beam(cab,"Engine housing",(.45,.52,.34),(.86,.76,1.53),paint,.09)
beam(cab,"Rear counterweight",(0,.53,.94),(1.97,.86,.67),paint,.15)
beam(cab,"Rear inset",(0,.57,1.277),(1.42,.30,.025),dark)
for i in range(8):
    beam(cab,"Cooling slot",(.89,.54,-.20+.103*i),(.025,.39,.05),dark)
    beam(cab,"Vent slat",(-.52+i*.15,.56,1.30),(.057,.19,.035),trim)
beam(cab,"Operator cell",(-.56,.88,-.29),(.76,1.39,1.17),dark,.076)
beam(cab,"Glazing",(-.56,1.04,-.32),(.79,.89,1.18),glass,.056)
beam(cab,"Roof",(-.56,1.58,-.31),(.87,.12,1.31),paint,.045)
for x in (-.95,-.17):
    for z in (-.87,-.12,.23):
        beam(cab,"Pillar",(x,1.05,z),(.044,.98,.054),dark)
for x in (-.84,-.28):
    beam(cab,"Lamp",(x,1.57,-.97),(.17,.09,.08),trim)
beam(cab,"Stack",(.71,1.05,.50),(.115,.69,.115),dark,.04)
bucket = site("Five tooth ripper")
beam(bucket,"Mouth",(0,-.145,0),(.54,.113,.44),dark,.031)
beam(bucket,"Back plate",(0,.025,.18),(.54,.39,.1),dark,.032)
for x in (-.24,.24):
    beam(bucket,"Cheek",(x,.01,.05),(.06,.31,.36),dark,.025)
    beam(bucket,"Pin",(x,.105,.12),(.076,.094,.094),trim,.035)
for i in range(5):
    beam(bucket,"Forged tooth",(-.21+.105*i,-.153,-.247),(.066,.076,.13),trim,.016)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/"source_art"/"excavator.blend"))
export(cab,"excavator_cab.glb")
export(bucket,"excavator_bucket.glb")
