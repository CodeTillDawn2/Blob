"""
DEFINITIVE CONCEPT TRAILER (v4) — MOTE: SEWER ESCAPE
672 frames @ 24 fps = 28.0 seconds | 1280x720 HD H.264 MP4 | Cycles OPTIX + GPU OIDN

Tells the full evolved micro-to-macro story of Mote on one seamless sewer-to-sunlight map:
  Act 1 (1..66):    MICRO-SCALE STEALTH (0.20 m droplet flattened in dark puddle as giant Rat + vision cone stalks past!)
  Act 2 (67..126):  WALL STICK & RUBBER-BAND SLINGSHOT HUNT (suction on damp brick wall, aim beads, snatch hovering House Fly!)
  Act 3 (127..192): SILENT TENTACLE LOCKPICKING (small Mote picks 3-pin brass lock with tentacle -> padlock drops -> door swings!)
  Act 4 (193..264): FLATTEN, SLIP & CURVED SEWER TUBE FLOW (under low sluice gate -> brick crack -> curved glass pipe!)
  Act 5 (265..336): RIGID BRIDGE, CARRY WEIGHT & SUPERSONIC HURL (carry Brass Weight across 2.1m chasm -> drop on Pressure Plate -> hurl supersonic Tin Bolt cracking Armored Beetle!)
  Act 6 (337..412): ZERO-CLIPPING C1 L-PATH LEDGE FLOW & JAIL-BAR STRAIN (hug 90-deg cistern corner -> split in parallel ribbons through iron bars!)
  Act 7 (413..478): SCALE REVERSAL — RIP IRON DOOR OFF HINGES! (giant Mote tears heavy Warren Iron Door flying across chamber!)
  Act 8 (479..562): SPIRAL-WRAPPING TENTACLE & GRUESOME ACID DISSOLUTION (1.3-turn wrap on Sewer Rat -> flesh melts -> pale skeleton -> brass ring drops!)
  Act 9 (563..672): SUNLIT MANHOLE EMERGENCE & TITAN SCALE-LOD CLIMAX (climb sunlit shaft -> shatter cast-iron manhole lid -> emerge as blazing golden Titan!)

Usage:
  blender --background --python render_mote_concept_v4.py -- --mode preview
  blender --background --python render_mote_concept_v4.py -- --mode full
"""

import bpy
import bmesh
import math
import os
import sys
import random
from mathutils import Vector, Euler, Matrix

MODELS_DIR = os.environ.get("MOTE_MODELS_DIR", r"D:\Github\Blob\godot\assets\models")
OUT_VIDEO = os.environ.get("MOTE_OUT_VIDEO", r"D:\Github\Blob\godot\docs\mote_powers_showcase.mp4")
SCRATCH_DIR = os.environ.get("MOTE_SCRATCH_DIR", os.path.dirname(os.path.abspath(__file__)))
PREVIEW_DIR = os.path.join(SCRATCH_DIR, "concept_v4_previews")
os.makedirs(PREVIEW_DIR, exist_ok=True)
if os.path.dirname(OUT_VIDEO):
    os.makedirs(os.path.dirname(OUT_VIDEO), exist_ok=True)

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import render_mote_showcase as rms
import render_mote_showcase_v2 as v2

TOTAL_FRAMES = 672
FPS = 24
CLEARANCE = 0.018

# Seamless sewer-to-sunlight world coordinates along +Y:
BASIN_Y = 0.0            # Act 1: Micro-stealth puddle + patrolling Rat (y = -1..2.5)
WALL_HUNT_Y = 4.5        # Act 2: Damp left wall (x = -1.6) + hovering House Fly
LOCK_DOOR_Y = 8.6        # Act 3: Small-scale Tentacle Lockpicking Door
GATE_Y = 12.2            # Act 4a: Low iron sluice gate (Flatten)
CRACK_Y = 15.0           # Act 4b: Narrow brick fissure (Slip)
TUBE_Y0 = 17.6           # Act 4c: Curved translucent sewer pipe (y = 17.6..21.2)
TUBE_Y1 = 21.2
CHASM_Y0 = 24.4          # Act 5a: 2.1m flooded sluice chasm (y = 24.4..26.5)
CHASM_Y1 = 26.5
PLATE_Y = 28.1           # Act 5b: Counterweight Pressure Plate + Armored Beetle at y = 31.2
BEETLE_Y = 31.4
LEDGE_WALL_Y = 34.4      # Act 6a: 1.55m Raised Stone Cistern Ledge (C1 L-Path Flow!)
LEDGE_LIP_Z = 1.55
JAIL_Y = 38.2            # Act 6b: Iron Storm Grate Jail Bars (z = LEDGE_LIP_Z)
RIP_DOOR_Y = 42.4        # Act 7: Heavy Warren Iron Door ripped off hinges!
RAT_Y = 46.2             # Act 8: Sewer Rat spiral-wrap & gruesome acid dissolution!
SHAFT_Y = 51.8           # Act 9: Sunlit Brick Emergence Manhole Shaft (z = 1.55 -> 5.05 Street!)
STREET_Z = 5.05


def parse_mode():
    mode = "preview"
    if "--" in sys.argv:
        args = sys.argv[sys.argv.index("--") + 1:]
        for i, a in enumerate(args):
            if a == "--mode" and i + 1 < len(args):
                mode = args[i + 1]
    return mode


def eval_tube_v4(u):
    p0 = Vector((0.0, TUBE_Y0, 0.24))
    p1 = Vector((1.05, TUBE_Y0 + 1.15, 1.25))
    p2 = Vector((-0.65, TUBE_Y1 - 1.15, 1.08))
    p3 = Vector((0.0, TUBE_Y1, 0.24))
    omu = 1.0 - u
    pos = (omu**3)*p0 + 3*(omu**2)*u*p1 + 3*omu*(u**2)*p2 + (u**3)*p3
    tang = 3*(omu**2)*(p1-p0) + 6*omu*u*(p2-p1) + 3*(u**2)*(p3-p2)
    tang = tang.normalized() if tang.length > 1e-5 else Vector((0, 1, 0))
    up_ref = Vector((0, 0, 1)) if abs(tang.z) < 0.9 else Vector((1, 0, 0))
    right = tang.cross(up_ref).normalized()
    up = right.cross(tang).normalized()
    return pos, tang, right, up


def eval_lpath_v4(s, lip_h, bend_max, corner_r):
    arc_len = corner_r * bend_max
    if s <= lip_h:
        return (LEDGE_WALL_Y - corner_r, s, 0.0, 1.0, -1.0, 0.0)
    elif s <= lip_h + arc_len and bend_max > 1e-5:
        a = (s - lip_h) / corner_r
        ca, sa = math.cos(a), math.sin(a)
        return (LEDGE_WALL_Y - corner_r * ca, lip_h + corner_r * sa, sa, ca, -ca, sa)
    else:
        rem = s - (lip_h + arc_len)
        ca, sa = math.cos(bend_max), math.sin(bend_max)
        return (LEDGE_WALL_Y - corner_r * ca + sa * rem, lip_h + corner_r * sa + ca * rem, sa, ca, -ca, sa)


def make_trans_mat(name, color, alpha=0.28, emit=1.2):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix = nt.nodes.new("ShaderNodeMixShader")
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*color, 1.0)
    em.inputs["Strength"].default_value = emit
    mix.inputs["Fac"].default_value = alpha
    nt.links.new(tr.outputs["BSDF"], mix.inputs[1])
    nt.links.new(em.outputs["Emission"], mix.inputs[2])
    nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])
    return mat, em


def build_vision_cone_mesh(name, length=3.2, half_deg=38.0):
    bm = bmesh.new()
    segs = 14
    hr = math.radians(half_deg)
    v0 = bm.verts.new((0.0, 0.0, 0.03))
    ring = []
    for i in range(segs + 1):
        a = rms.lerp(-hr, hr, i / float(segs))
        ring.append(bm.verts.new((math.sin(a) * length, math.cos(a) * length, 0.03)))
    for i in range(segs):
        bm.faces.new((v0, ring[i], ring[i + 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name + "Mesh")
    bm.to_mesh(mesh); bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def build_translucent_pipe_v4():
    bm = bmesh.new()
    steps, radial, r_pipe = 36, 16, 0.25
    rings = []
    for i in range(steps + 1):
        pos, _, right, up = eval_tube_v4(i / float(steps))
        rings.append([bm.verts.new(pos + (right * math.cos(k/radial*2*math.pi) + up * math.sin(k/radial*2*math.pi)) * r_pipe) for k in range(radial)])
    for i in range(steps):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(radial):
            kn = (k + 1) % radial
            bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new("SewerGlassPipeMesh"); bm.to_mesh(mesh); bm.free()
    for p in mesh.polygons: p.use_smooth = True
    obj = bpy.data.objects.new("SewerGlassPipe", mesh); bpy.context.collection.objects.link(obj)

    mat = bpy.data.materials.new("SewerGlassPipeMat"); mat.use_nodes = True
    nt = mat.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix = nt.nodes.new("ShaderNodeMixShader")
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    gl = nt.nodes.new("ShaderNodeBsdfPrincipled")
    lw = nt.nodes.new("ShaderNodeLayerWeight"); lw.inputs["Blend"].default_value = 0.22
    gl.inputs["Base Color"].default_value = (0.55, 0.86, 0.90, 1.0)
    gl.inputs["Roughness"].default_value = 0.08
    nt.links.new(lw.outputs["Facing"], mix.inputs["Fac"])
    nt.links.new(tr.outputs["BSDF"], mix.inputs[1])
    nt.links.new(gl.outputs["BSDF"], mix.inputs[2])
    nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])
    obj.data.materials.append(mat)

    iron = rms.make_pbr_mat("PipeCollarV4", (0.20, 0.22, 0.24), 0.34, 0.88)
    for u in (0.0, 1.0):
        pos, tang, _, _ = eval_tube_v4(u)
        bpy.ops.mesh.primitive_torus_add(major_radius=r_pipe * 1.15, minor_radius=0.045, location=pos)
        tor = bpy.context.active_object
        tor.rotation_euler = tang.to_track_quat('Z', 'Y').to_euler()
        tor.data.materials.append(iron)


def build_sewer_world_v4():
    scene = bpy.context.scene
    w = bpy.data.worlds.new("SewerWorldV4"); scene.world = w; w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.025, 0.042, 0.048, 1.0)
    bg.inputs["Strength"].default_value = 0.72

    mat_floor = rms.make_pbr_mat("SewerFloorV4", (0.17, 0.21, 0.19), 0.62, 0.04, 0.26)
    mat_brick = rms.make_pbr_mat("WetBrickV4", (0.26, 0.21, 0.18), 0.72, 0.0, 0.28)
    mat_moss = rms.make_pbr_mat("MossStoneV4", (0.19, 0.28, 0.21), 0.68, 0.0, 0.24)
    mat_trim = rms.make_pbr_mat("TrimStoneV4", (0.34, 0.32, 0.27), 0.56, 0.0, 0.14)
    mat_iron = rms.make_pbr_mat("RustIronV4", (0.20, 0.18, 0.17), 0.36, 0.88)
    mat_brass = rms.make_pbr_mat("BrassV4", (0.92, 0.70, 0.22), 0.22, 0.94)
    mat_water = rms.make_pbr_mat("SewerWaterV4", (0.05, 0.22, 0.17), 0.10, 0.15)
    mat_puddle = rms.make_pbr_mat("StealthPuddleV4", (0.03, 0.10, 0.09), 0.08, 0.22)
    mat_street = rms.make_pbr_mat("StreetAsphaltV4", (0.34, 0.35, 0.37), 0.78, 0.0, 0.18)

    def box(name, loc, size, mat):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
        o = bpy.context.active_object; o.name = name; o.scale = size; o.data.materials.append(mat)
        return o

    # Lower Sewer Deck (y = -4 .. 24.4)
    box("LowerDeck", (0, 10.2, -0.25), (9.0, 28.4, 0.50), mat_floor)
    # Shadow Stealth Puddle in Act 1 Drip Basin
    box("BasinPuddle", (0.0, 0.0, 0.008), (2.2, 2.2, 0.016), mat_puddle)
    # Micro-scale rubble pebbles & moss tufts around Act 1 puddle (look HUGE next to 0.20m Mote!)
    rng = random.Random(42)
    for i in range(28):
        px = rng.uniform(-2.0, 2.0); py = rng.uniform(-1.6, 2.2)
        if abs(px) < 0.35 and abs(py) < 0.35: continue
        rad = rng.uniform(0.035, 0.085)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=rad, location=(px, py, rad * 0.45))
        p = bpy.context.active_object; p.scale = (rng.uniform(0.8, 1.5), rng.uniform(0.8, 1.5), rng.uniform(0.4, 0.8))
        p.data.materials.append(mat_moss if rng.random() < 0.45 else mat_brick)

    # Act 2 Sticky Brick Wall on Left (x = -1.65, y = 2.6..6.6)
    box("HuntStickyWall", (-1.85, WALL_HUNT_Y, 1.65), (0.40, 4.2, 3.3), mat_moss)

    # Act 3 Lockpick Door Frame Walls at y = LOCK_DOOR_Y (opening x in [-0.75, +0.75])
    box("LockWallL", (-2.6, LOCK_DOOR_Y, 1.6), (3.7, 0.45, 3.2), mat_brick)
    box("LockWallR", (2.6, LOCK_DOOR_Y, 1.6), (3.7, 0.45, 3.2), mat_brick)
    box("LockLintel", (0.0, LOCK_DOOR_Y, 2.85), (1.6, 0.45, 0.7), mat_brick)

    # Act 4a Low Iron Sluice Gate at y = GATE_Y (clearance 0.34 m)
    box("GatePostL", (-2.6, GATE_Y, 1.6), (3.4, 0.45, 3.2), mat_brick)
    box("GatePostR", (2.6, GATE_Y, 1.6), (3.4, 0.45, 3.2), mat_brick)
    box("GateBeam", (0.0, GATE_Y, 0.40), (2.2, 0.18, 0.14), mat_iron)
    for gx in (-0.85, -0.42, 0.0, 0.42, 0.85):
        bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.035, depth=2.6, location=(gx, GATE_Y, 1.70))
        bpy.context.active_object.data.materials.append(mat_iron)

    # Act 4b Narrow Vertical Brick Crack at y = CRACK_Y (0.36 m slot)
    box("CrackWallL", (-2.28, CRACK_Y, 1.7), (4.2, 0.65, 3.4), mat_brick)
    box("CrackWallR", (2.28, CRACK_Y, 1.7), (4.2, 0.65, 3.4), mat_brick)

    # Act 4c Curved Sewer Glass Pipe Partition & Pipe (y = 17.6..21.2)
    box("PipeWall", (-0.95, TUBE_Y0 + 0.12, 1.7), (6.5, 0.42, 3.4), mat_brick)
    build_translucent_pipe_v4()

    # Act 5a 2.1m Flooded Sluice Chasm (y = 24.4..26.5) + Far Deck (y = 26.5..34.4)
    box("ChasmWater", (0.0, (CHASM_Y0 + CHASM_Y1) * 0.5, -1.65), (9.0, 2.5, 0.30), mat_water)
    box("ChasmEdgeA", (0.0, CHASM_Y0 - 0.12, -0.02), (9.0, 0.24, 0.08), mat_trim)
    box("ChasmEdgeB", (0.0, CHASM_Y1 + 0.12, -0.02), (9.0, 0.24, 0.08), mat_trim)
    box("MidDeck", (0.0, 30.45, -0.25), (9.0, 7.9, 0.50), mat_floor)

    # Act 5b Counterweight Pressure Plate at y = PLATE_Y
    box("PlateFrame", (0.0, PLATE_Y, 0.025), (1.35, 1.35, 0.05), mat_iron)
    plate_pad = box("PlatePad", (0.0, PLATE_Y, 0.075), (1.15, 1.15, 0.07), mat_brass)
    plate_mat = rms.make_emissive_mat("PlateGlowV4", (1.0, 0.40, 0.14), 1.8)
    plate_pad.data.materials.clear(); plate_pad.data.materials.append(plate_mat)

    # Act 6a Raised Stone Cistern Deck (y = 34.4..55.0, top at z = 1.55)
    box("UpperCistern", (0.0, 44.7, LEDGE_LIP_Z * 0.5), (9.0, 20.6, LEDGE_LIP_Z), mat_moss)
    box("CisternLipTrim", (0.0, LEDGE_WALL_Y + 0.14, LEDGE_LIP_Z - 0.055), (9.0, 0.28, 0.11), mat_trim)

    # Act 6b Iron Storm Grate Jail Bars at y = JAIL_Y
    box("JailPostL", (-3.1, JAIL_Y, LEDGE_LIP_Z + 1.6), (2.4, 0.45, 3.2), mat_brick)
    box("JailPostR", (3.1, JAIL_Y, LEDGE_LIP_Z + 1.6), (2.4, 0.45, 3.2), mat_brick)
    for k in range(-6, 7):
        bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.028, depth=3.1, location=(k * 0.32, JAIL_Y, LEDGE_LIP_Z + 1.55))
        bpy.context.active_object.data.materials.append(mat_iron)
    box("JailRail", (0.0, JAIL_Y, LEDGE_LIP_Z + 2.55), (4.0, 0.09, 0.09), mat_iron)

    # Act 7 Heavy Warren Iron Door Frame at y = RIP_DOOR_Y (compact right jamb pillar so camera is 100% unobstructed!)
    box("RipWallL", (-2.65, RIP_DOOR_Y, LEDGE_LIP_Z + 1.65), (3.1, 0.50, 3.3), mat_brick)
    box("RipWallR", (1.36, RIP_DOOR_Y, LEDGE_LIP_Z + 1.65), (0.58, 0.50, 3.3), mat_brick)
    box("RipLintel", (0.0, RIP_DOOR_Y, LEDGE_LIP_Z + 3.0), (2.9, 0.50, 0.65), mat_brick)

    # Act 9 Sunlit Brick Emergence Manhole Shaft (y = SHAFT_Y, rising from z = 1.55 to STREET_Z = 5.05!)
    box("ShaftBack", (0.0, SHAFT_Y + 1.75, 3.3), (4.4, 0.50, 3.6), mat_brick)
    box("ShaftLeft", (-1.95, SHAFT_Y, 3.3), (0.50, 3.8, 3.6), mat_brick)
    box("ShaftRight", (1.95, SHAFT_Y, 3.3), (0.50, 3.8, 3.6), mat_brick)
    # Sunlit Street Asphalt Plaza & Curb surrounding manhole opening (z = STREET_Z = 5.05)
    box("StreetNorth", (0.0, SHAFT_Y + 4.8, STREET_Z - 0.25), (16.0, 6.2, 0.50), mat_street)
    box("StreetLeft", (-4.8, SHAFT_Y, STREET_Z - 0.25), (6.0, 4.0, 0.50), mat_street)
    box("StreetRight", (4.8, SHAFT_Y, STREET_Z - 0.25), (6.0, 4.0, 0.50), mat_street)
    box("StreetSouth", (0.0, SHAFT_Y - 3.6, STREET_Z - 0.25), (16.0, 3.6, 0.50), mat_street)
    box("StreetCurb", (-1.5, SHAFT_Y + 4.2, STREET_Z + 0.14), (16.0, 0.45, 0.28), mat_trim)
    # Warm sunlit city backdrop buildings & golden-blue sky wall so Act 9 bursts into daylight!
    mat_bldg = rms.make_pbr_mat("CityBldgV4", (0.64, 0.56, 0.46), 0.72, 0.0, 0.15)
    mat_sky = rms.make_emissive_mat("DaylightSkyV4", (0.72, 0.86, 1.0), 1.45)
    box("SunlitSkyWall", (-2.0, SHAFT_Y + 10.5, STREET_Z + 5.5), (28.0, 0.4, 14.0), mat_sky)
    box("CityBldgA", (-5.5, SHAFT_Y + 7.6, STREET_Z + 3.2), (3.8, 2.4, 6.4), mat_bldg)
    box("CityBldgB", (-0.8, SHAFT_Y + 8.2, STREET_Z + 4.0), (3.4, 2.2, 8.0), mat_bldg)
    box("CityBldgC", (3.8, SHAFT_Y + 7.8, STREET_Z + 2.8), (3.2, 2.2, 5.6), mat_bldg)

    # Outer Sewer Side Wall (Left) for atmospheric framing without ever blocking right-side camera
    box("FarLeftSewerWall", (-4.6, 26.0, 2.8), (0.5, 62.0, 6.4), mat_brick)

    # Atmospheric Sewer Zone Lighting + Dramatic Golden Sunbeam at Emergence Shaft!
    lights = [
        ("L1", (2.2, 0.4, 2.6), (0.55, 0.95, 0.85), 140.0),
        ("L2", (2.4, 4.5, 3.0), (0.62, 0.92, 1.0), 160.0),
        ("L3", (2.2, 8.2, 2.8), (1.0, 0.85, 0.58), 160.0),
        ("L4", (2.4, 14.0, 3.0), (0.58, 0.96, 0.82), 180.0),
        ("L5", (2.6, 19.6, 3.2), (0.55, 0.92, 1.0), 190.0),
        ("L6", (2.6, 27.6, 3.4), (0.60, 0.96, 1.0), 220.0),
        ("L7", (2.4, 34.8, 4.6), (0.95, 0.88, 0.65), 220.0),
        ("L8", (2.4, 41.8, 4.8), (1.0, 0.72, 0.46), 240.0),
        ("L9", (2.6, 46.2, 4.8), (0.92, 0.98, 0.85), 240.0),
    ]
    for nm, loc, col, en in lights:
        ld = bpy.data.lights.new(nm, 'POINT'); ld.energy = en; ld.color = col; ld.shadow_soft_size = 1.4
        lo = bpy.data.objects.new(nm, ld); lo.location = loc; bpy.context.collection.objects.link(lo)

    # Blazing Golden Sunbeam Spotlight pouring down the Manhole Emergence Shaft!
    sd = bpy.data.lights.new("Sunbeam", 'SPOT'); sd.energy = 1400.0; sd.color = (1.0, 0.90, 0.62)
    sd.spot_size = math.radians(46.0); sd.spot_blend = 0.45; sd.shadow_soft_size = 0.65
    so = bpy.data.objects.new("Sunbeam", sd); so.location = (0.0, SHAFT_Y + 0.3, 9.6)
    so.rotation_euler = (Vector((0.0, SHAFT_Y, 1.6)) - so.location).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.collection.objects.link(so)

    # Warm Daylight Area Light illuminating the Sunlit Street Plaza!
    ad = bpy.data.lights.new("StreetSun", 'AREA'); ad.energy = 900.0; ad.size = 6.0; ad.color = (1.0, 0.95, 0.82)
    ao = bpy.data.objects.new("StreetSun", ad); ao.location = (4.0, SHAFT_Y - 2.0, 10.5)
    ao.rotation_euler = (Vector((0.0, SHAFT_Y + 1.5, STREET_Z)) - ao.location).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.collection.objects.link(ao)

    # Visible Volumetric-Style Golden Sunbeam Shaft Cone extending seamlessly past top of frame
    bpy.ops.mesh.primitive_cone_add(vertices=24, radius1=1.55, radius2=0.72, depth=10.5, location=(0.0, SHAFT_Y, 6.2))
    beam = bpy.context.active_object; beam.name = "GoldenSunbeamCone"
    bmat, _ = make_trans_mat("SunbeamMat", (1.0, 0.90, 0.54), alpha=0.10, emit=1.4)
    beam.data.materials.append(bmat)

    return plate_pad, plate_mat


def build_captions_v4(cam):
    # Camera lens=38mm on 36x20.25mm sensor -> at z=-1.68, top edge is y=+0.4476.
    # Place clean dark banner & crisp text comfortably inside top 10% (y=0.398)!
    bpy.ops.mesh.primitive_plane_add(size=1.0)
    bar = bpy.context.active_object; bar.name = "CapBar4"; bar.parent = cam
    bar.location = (0.0, 0.398, -1.68); bar.scale = (1.64, 0.086, 1.0)
    bmat = bpy.data.materials.new("CapBar4Mat"); bmat.use_nodes = True
    nt = bmat.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); mix = nt.nodes.new("ShaderNodeMixShader")
    tr = nt.nodes.new("ShaderNodeBsdfTransparent"); em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (0.012, 0.026, 0.032, 1.0); em.inputs["Strength"].default_value = 1.0
    mix.inputs["Fac"].default_value = 0.80
    nt.links.new(tr.outputs["BSDF"], mix.inputs[1]); nt.links.new(em.outputs["Emission"], mix.inputs[2])
    nt.links.new(mix.outputs["Shader"], out.inputs["Surface"]); bar.data.materials.append(bmat)

    tmat = rms.make_emissive_mat("CapTxt4", (0.96, 1.0, 0.97), 2.5)
    acts = [
        (1, 66, "MICRO-SCALE STEALTH (0.20m)  |  HIDE IN SHADOW PUDDLES FROM PREDATORS"),
        (67, 126, "WALL STICK & RUBBER-BAND SLINGSHOT  |  HUNT HOVERING HOUSE FLIES"),
        (127, 192, "SILENT TENTACLE LOCKPICKING  |  PICK 3-PIN LOCKS WHILE SMALL"),
        (193, 264, "FLATTEN, SLIP & TUBE FLOW  |  INFILTRATE GATES, CRACKS & PIPES"),
        (265, 336, "RIGID BRIDGE, CARRY WEIGHT & SUPERSONIC HURL  |  CRACK ARMORED BEETLES"),
        (337, 412, "ZERO-CLIPPING LEDGE FLOW & JAIL-BAR STRAIN  |  SPLIT & REFORM"),
        (413, 478, "SCALE REVERSAL  |  GROW BIG ENOUGH TO RIP DOORS OFF THEIR HINGES!"),
        (479, 562, "SPIRAL-WRAP TENTACLE & GRUESOME DISSOLUTION  |  FLESH -> BONES -> BRASS"),
        (563, 672, "EMERGE INTO SUNLIGHT  |  SHATTER MANHOLE LID & GROW INTO A TITAN!"),
    ]
    out_list = []
    for i, (fs, fe, txt) in enumerate(acts):
        td = bpy.data.curves.new(f"C4_{i}", 'FONT'); td.body = txt
        td.align_x = 'CENTER'; td.align_y = 'CENTER'; td.size = 0.036
        to = bpy.data.objects.new(f"C4_{i}", td); to.parent = cam
        to.location = (0.0, 0.398, -1.66); to.data.materials.append(tmat)
        bpy.context.collection.objects.link(to); out_list.append((to, fs, fe))
    return out_list


def compute_state_v4(f):
    t_sec = (f - 1) / float(FPS)

    # Progressive Hero Scale Growth across the entire 28-second Sewer Escape journey!
    #   Act 1 (0.24m) -> Act 2 (0.34m) -> Act 3 (0.46m) -> Act 4 (0.62m) -> Act 5 (0.86m)
    #   -> Act 6 (1.00m) -> Act 7 (1.38m) -> Act 8 (1.52m) -> Act 9 (2.35m Titan!)
    if f <= 66:
        side = 0.24
    elif f <= 126:
        side = rms.lerp(0.24, 0.36, rms.smoothstep(104, 126, f))
    elif f <= 192:
        side = rms.lerp(0.36, 0.48, rms.smoothstep(127, 192, f))
    elif f <= 264:
        side = rms.lerp(0.48, 0.68, rms.smoothstep(193, 264, f))
    elif f <= 336:
        side = rms.lerp(0.68, 0.96, rms.smoothstep(265, 336, f))
    elif f <= 412:
        side = 1.00
    elif f <= 478:
        side = rms.lerp(1.00, 1.42, rms.smoothstep(413, 445, f))
    elif f <= 562:
        side = rms.lerp(1.42, 1.58, rms.smoothstep(515, 562, f))
    else:
        side = rms.lerp(1.58, 2.35, rms.smoothstep(615, 672, f))
    vol = side ** 3

    # Mode A: Curved Sewer Pipe Flow (frames 228..262)
    if 228 <= f <= 262:
        u_prog = rms.smoothstep(228, 262, f)
        pos, tang, _, _ = eval_tube_v4(u_prog)
        return {
            "mode": "tube", "t_sec": t_sec, "vol": vol, "cube_side": side,
            "u_prog": u_prog, "tube_r": 0.21,
            "hx": pos.x, "hy": pos.y, "hz": pos.z, "sx": 0.42, "sy": 1.35, "sz": 0.42,
            "yaw": 0.0, "pitch": 0.0,
            "slip_w": 0.0, "bar_w": 0.0, "flat_w": 0.0, "rigid_w": 0.0, "sling_w": 0.0, "digest_w": 0.0, "stealth_w": 0.0,
        }

    # Mode B: Exact C1 Zero-Clipping L-Path Ledge Flow onto Cistern (frames 339..374)
    if 339 <= f <= 374:
        ht = 0.325; cr = ht + CLEARANCE
        if f <= 349:
            p = rms.smoothstep(339, 349, f)
            uz = math.log(2.40) * p
            sz = side * math.exp(uz); sx = side * math.exp(-uz * 0.5); sy = sx
            return {
                "mode": "lpath", "t_sec": t_sec, "vol": vol, "cube_side": side,
                "s_tail": 0.0, "stream_len": sz, "width_x": sx, "thick_d": sy,
                "half_thick": sy * 0.5, "corner_r": sy * 0.5 + CLEARANCE,
                "bend_rad": 0.0, "flow_rip": False,
                "hx": 0.0, "hy": LEDGE_WALL_Y - sy * 0.5 - CLEARANCE, "hz": 0.0,
                "sx": sx, "sy": sy, "sz": sz, "yaw": 0.0, "pitch": 0.0,
                "slip_w": 0.0, "bar_w": 0.0, "flat_w": 0.0, "rigid_w": 0.0, "sling_w": 0.0, "digest_w": 0.0, "stealth_w": 0.0,
            }
        elif f <= 368:
            p_b = rms.smoothstep(349, 355, f); p_f = rms.smoothstep(350, 368, f)
            tot_arc = LEDGE_LIP_Z + cr * (math.pi * 0.5) + 0.14
            return {
                "mode": "lpath", "t_sec": t_sec, "vol": vol, "cube_side": side,
                "s_tail": rms.lerp(0.0, tot_arc, p_f), "stream_len": 2.40,
                "width_x": 0.645, "thick_d": 0.645, "half_thick": ht, "corner_r": cr,
                "bend_rad": p_b * (math.pi * 0.5), "flow_rip": True,
                "hx": 0.0, "hy": LEDGE_WALL_Y + 0.6, "hz": LEDGE_LIP_Z,
                "sx": 0.645, "sy": 2.40, "sz": 0.645, "yaw": 0.0, "pitch": 0.0,
                "slip_w": 0.0, "bar_w": 0.0, "flat_w": 0.0, "rigid_w": 0.0, "sling_w": 0.0, "digest_w": 0.0, "stealth_w": 0.0,
            }
        else:
            p = rms.smoothstep(368, 374, f)
            uz = math.log(2.40) * (1.0 - p); sl = side * math.exp(uz); wx = side * math.exp(-uz * 0.5)
            tot_arc = LEDGE_LIP_Z + cr * (math.pi * 0.5) + 0.14
            return {
                "mode": "lpath", "t_sec": t_sec, "vol": vol, "cube_side": side,
                "s_tail": rms.lerp(tot_arc, tot_arc + 0.35, p), "stream_len": sl,
                "width_x": wx, "thick_d": wx, "half_thick": wx * 0.5, "corner_r": wx * 0.5 + CLEARANCE,
                "bend_rad": math.pi * 0.5, "flow_rip": False,
                "hx": 0.0, "hy": LEDGE_WALL_Y + 0.95, "hz": LEDGE_LIP_Z,
                "sx": wx, "sy": sl, "sz": wx, "yaw": 0.0, "pitch": 0.0,
                "slip_w": 0.0, "bar_w": 0.0, "flat_w": 0.0, "rigid_w": 0.0, "sling_w": 0.0, "digest_w": 0.0, "stealth_w": 0.0,
            }

    # Mode C: Standard / Morph / Stealth / Wall-Stick / Slingshot / Jail-Bar / Door-Rip / Emergence!
    hx, hy, hz = 0.0, 0.0, 0.0
    ux = uy = uz = 0.0
    yaw = pitch = 0.0
    slip_w = bar_w = flat_w = rigid_w = sling_w = digest_w = stealth_w = 0.0

    if f <= 66:
        # Act 1: Micro-Droplet flattens into stealth puddle as giant Rat patrols past!
        hy = 0.0
        flat_w = rms.smoothstep(10, 22, f) * (1.0 - rms.smoothstep(56, 66, f))
        stealth_w = flat_w
        uz = math.log(0.28) * flat_w; ux = -uz * 0.5; uy = -uz * 0.5
    elif f <= 126:
        # Act 2: Glide onto Left Brick Wall, Wall-Stick climb, Draw Rubber-Band Slingshot & snatch Fly!
        if f <= 86:
            p = rms.smoothstep(67, 86, f)
            hx = rms.lerp(0.0, -1.48, p); hy = rms.lerp(0.2, WALL_HUNT_Y - 0.5, p)
            hz = rms.lerp(0.0, 1.35, rms.smoothstep(74, 86, f))
            ux = math.log(0.46) * rms.smoothstep(72, 84, f); uy = -ux * 0.5; uz = -ux * 0.5
        elif f <= 104:
            # Rubber-band pullback on wall aiming at hovering House Fly at (0.35, 5.2, 1.45)!
            p = rms.smoothstep(86, 104, f); sling_w = p
            aim = (Vector((0.35, WALL_HUNT_Y + 0.75, 1.45)) - Vector((-1.48, WALL_HUNT_Y - 0.5, 1.35))).normalized()
            yaw = math.atan2(-aim.x, aim.y); pitch = math.asin(rms.clamp(aim.z, -0.7, 0.7))
            hx = -1.48 - aim.x * (0.28 * p); hy = (WALL_HUNT_Y - 0.5) - aim.y * (0.28 * p); hz = 1.35 - aim.z * (0.28 * p)
            uy = math.log(rms.lerp(1.0, 2.7, p)); ux = -uy * 0.5; uz = -uy * 0.5
        else:
            # Launch & snatch Fly in mid-air -> land cleanly!
            p = rms.smoothstep(104, 122, f)
            ps = Vector((-1.48, WALL_HUNT_Y - 0.5, 1.35)); pe = Vector((0.15, WALL_HUNT_Y + 1.3, 0.0))
            pos = ps.lerp(pe, p) + Vector((0, 0, math.sin(p * math.pi) * 0.65))
            hx, hy, hz = pos.x, pos.y, pos.z
            uy = math.log(1.8) * math.sin(p * math.pi); ux = -uy * 0.5; uz = -uy * 0.5
    elif f <= 192:
        # Act 3: Approach Locked Maintenance Door (y=8.6), pick 3-pin lock silently -> glide through!
        if f <= 172:
            hy = rms.lerp(WALL_HUNT_Y + 1.6, LOCK_DOOR_Y - 0.82, rms.smoothstep(127, 142, f))
        else:
            hy = rms.lerp(LOCK_DOOR_Y - 0.82, LOCK_DOOR_Y + 1.4, rms.smoothstep(172, 192, f))
        wob = 0.04 * math.sin(t_sec * 4.5); uz = wob; ux = -wob * 0.5; uy = -wob * 0.5
    elif f <= 227:
        # Act 4a & 4b: Flatten under low sluice gate (y=12.2) -> Slip through brick crack (y=15.0)!
        if f <= 209:
            hy = rms.lerp(LOCK_DOOR_Y + 1.4, GATE_Y + 1.3, rms.smoothstep(193, 209, f))
            flat_w = rms.smoothstep(194, 199, f) * (1.0 - rms.smoothstep(205, 209, f))
            uz = math.log(0.28) * flat_w; ux = -uz * 0.5; uy = -uz * 0.5
        else:
            hy = rms.lerp(GATE_Y + 1.3, TUBE_Y0 - 0.15, rms.smoothstep(210, 227, f))
            slip_w = rms.smoothstep(211, 216, f) * (1.0 - rms.smoothstep(222, 226, f))
            ux = math.log(0.32) * slip_w; uz = -ux * 0.35; uy = -ux * 0.65
    elif f <= 336:
        # Act 5: Rigid Bridge across 2.1m chasm -> Drop Brass Weight on Plate -> Supersonic Hurl Tin Bolt at Beetle!
        if f <= 298:
            hy = rms.lerp(TUBE_Y1 + 0.8, CHASM_Y1 + 1.15, rms.smoothstep(265, 296, f))
            rigid_w = rms.smoothstep(266, 274, f) * (1.0 - rms.smoothstep(290, 298, f))
            uy = math.log(2.95) * rigid_w; ux = -uy * 0.45; uz = -uy * 0.55
        else:
            hy = rms.lerp(CHASM_Y1 + 1.15, PLATE_Y + 0.9, rms.smoothstep(298, 314, f))
            # Compress slightly when charging supersonic Tin Bolt hurl (frames 310..324)!
            sling_w = rms.smoothstep(310, 322, f) * (1.0 - rms.smoothstep(322, 327, f)) * 0.7
            uy = -0.18 * sling_w; ux = -uy * 0.5; uz = -uy * 0.5
    elif f <= 338:
        hy = LEDGE_WALL_Y - 0.5 - CLEARANCE
    elif f <= 412:
        # Act 6b: Multi-Crack Jail-Bar Straining at y = JAIL_Y (z = LEDGE_LIP_Z)!
        hz = LEDGE_LIP_Z
        hy = rms.lerp(LEDGE_WALL_Y + 1.2, JAIL_Y + 1.85, rms.smoothstep(375, 412, f))
        bar_w = rms.smoothstep(382, 393, f) * (1.0 - rms.smoothstep(397, 408, f))
        uy = math.log(1.65) * bar_w; ux = -uy * 0.5; uz = -uy * 0.5
    elif f <= 478:
        # Act 7: Giant Mote storms up to Heavy Warren Iron Door & RIPS IT CLEAN OFF ITS HINGES!
        hz = LEDGE_LIP_Z
        if f <= 442:
            hy = rms.lerp(JAIL_Y + 1.85, RIP_DOOR_Y - 1.05, rms.smoothstep(413, 434, f))
        else:
            hy = rms.lerp(RIP_DOOR_Y - 1.05, RIP_DOOR_Y + 1.75, rms.smoothstep(444, 478, f))
        wob = 0.05 * math.sin(t_sec * 5.5); uz = wob; ux = -wob * 0.5; uy = -wob * 0.5
    elif f <= 562:
        # Act 8: Spiral-Wrap Tentacle & Gruesome Dissolution on Sewer Rat!
        hz = LEDGE_LIP_Z
        hy = rms.lerp(RIP_DOOR_Y + 1.75, RAT_Y - 0.45, rms.smoothstep(479, 504, f))
        digest_w = rms.smoothstep(502, 514, f) * (1.0 - rms.smoothstep(552, 562, f))
        wob = 0.045 * digest_w * math.sin(t_sec * 5.2); uz = wob; ux = -wob * 0.5; uy = -wob * 0.5
    else:
        # Act 9: Ascend Sunlit Brick Manhole Shaft -> SHATTER Manhole Lid -> Emerge as Golden Titan!
        if f <= 608:
            p = rms.smoothstep(563, 608, f)
            hy = rms.lerp(RAT_Y - 0.45, SHAFT_Y, rms.smoothstep(563, 582, f))
            hz = rms.lerp(LEDGE_LIP_Z, STREET_Z - 0.35, rms.smoothstep(578, 608, f))
            uz = math.log(1.35) * math.sin(p * math.pi); ux = -uz * 0.5; uy = -uz * 0.5
        else:
            p = rms.smoothstep(608, 660, f)
            hy = rms.lerp(SHAFT_Y, SHAFT_Y + 3.2, p)
            hz = STREET_Z
            wob = 0.035 * math.sin(t_sec * 3.8); uz = wob; ux = -wob * 0.5; uy = -wob * 0.5

    sx = side * math.exp(ux); sy = side * math.exp(uy); sz = side * math.exp(uz)
    return {
        "mode": "box", "t_sec": t_sec, "vol": vol, "cube_side": side,
        "hx": hx, "hy": hy, "hz": hz, "sx": sx, "sy": sy, "sz": sz,
        "yaw": yaw, "pitch": pitch,
        "slip_w": slip_w, "bar_w": bar_w, "flat_w": flat_w, "rigid_w": rigid_w, "sling_w": sling_w, "digest_w": digest_w, "stealth_w": stealth_w,
    }


def map_point_v4(rest_co, st, pulse_amp=1.0):
    h = rms.clamp(rest_co.z, 0.0, 1.0)
    if st["mode"] == "lpath":
        rip = 1.0 + (0.055 * math.sin(h * 9.0 - st["t_sec"] * 8.5) * math.sin(h * math.pi) * pulse_amp if st["flow_rip"] else 0.0)
        s = st["s_tail"] + h * st["stream_len"]
        u_raw = -rest_co.y * st["thick_d"]
        u_out = u_raw * rip if u_raw > 0.0 else max(u_raw, -st["half_thick"])
        py, pz, _, _, ny, nz = eval_lpath_v4(s, LEDGE_LIP_Z, st["bend_rad"], st["corner_r"])
        return Vector((rest_co.x * st["width_x"] * rip, py + ny * u_out, pz + nz * u_out))
    elif st["mode"] == "tube":
        u_along = rms.clamp(st["u_prog"] + rest_co.y * 0.28, 0.0, 1.0)
        pos, _, right, up = eval_tube_v4(u_along)
        xy = Vector((rest_co.x, rest_co.z - 0.5))
        rlen = xy.length
        if rlen > 1e-4:
            xy = (xy / rlen) * max(abs(xy.x), abs(xy.y))
        wave = 1.0 + 0.09 * math.sin(rest_co.y * 12.0 - st["t_sec"] * 10.0) * pulse_amp
        rad = st["tube_r"] * 1.92 * wave
        return pos + right * (xy.x * rad) + up * (xy.y * rad)
    else:
        co = rest_co.copy()
        if st["bar_w"] > 0.001:
            xw = st["hx"] + co.x * st["sx"]
            yw = st["hy"] + co.y * st["sy"]
            near_bars = (1.0 - rms.smoothstep(0.06, 0.34, abs(yw - JAIL_Y))) * st["bar_w"]
            pitch_b = 0.32
            bx = round(xw / pitch_b) * pitch_b
            dx = xw - bx
            if near_bars > 0.001 and abs(dx) < 0.068:
                co.x += ((1.0 if dx >= 0.0 else -1.0) * (0.068 - abs(dx)) * near_bars) / max(0.2, st["sx"])
            gap_c = rms.clamp(abs(dx) / (pitch_b * 0.5), 0.0, 1.0)
            co.y *= (1.0 + gap_c * 0.28 * st["bar_w"] * (1.0 - rms.smoothstep(0.15, 0.5, abs(co.y))))
        if st["flat_w"] > 0.001:
            sk = 1.0 + 0.14 * st["flat_w"] * math.sin((1.0 - h) * math.pi * 0.78)
            co.x *= sk; co.y *= sk
        if st["sling_w"] > 0.001:
            mid = math.cos(rms.clamp(co.y * math.pi, -1.57, 1.57))
            pinch = 1.0 - 0.30 * st["sling_w"] * mid
            co.x *= pinch; co.z = 0.5 + (co.z - 0.5) * pinch
        p_loc = Vector((co.x * st["sx"], co.y * st["sy"], (co.z - 0.5) * st["sz"]))
        if abs(st["yaw"]) > 1e-4 or abs(st["pitch"]) > 1e-4:
            p_loc = Euler((st["pitch"], 0.0, st["yaw"]), 'XYZ').to_matrix() @ p_loc
        return Vector((st["hx"] + p_loc.x, st["hy"] + p_loc.y, st["hz"] + st["sz"] * 0.5 + p_loc.z))


def set_emissive_color(mat, rgba):
    if not mat or not mat.use_nodes:
        return
    nodes = mat.node_tree.nodes
    if "Emission" in nodes:
        nodes["Emission"].inputs["Color"].default_value = rgba
        return
    for n in nodes:
        if n.type == 'EMISSION':
            n.inputs["Color"].default_value = rgba
            return
        if n.type == 'BSDF_PRINCIPLED':
            if "Base Color" in n.inputs:
                n.inputs["Base Color"].default_value = rgba
            if "Emission Color" in n.inputs:
                n.inputs["Emission Color"].default_value = rgba
            elif "Emission" in n.inputs:
                n.inputs["Emission"].default_value = rgba
            return


def build_and_render():
    mode = parse_mode()
    rms.clear_scene()
    scene = bpy.context.scene
    f_start = int(os.environ.get("MOTE_F_START", "1"))
    f_end = int(os.environ.get("MOTE_F_END", str(TOTAL_FRAMES)))
    scene.frame_start = f_start
    scene.frame_end = f_end
    scene.render.fps = FPS

    plate_pad, plate_mat = build_sewer_world_v4()

    # Hero High-Res Membrane + Internals
    outer_mesh = v2.create_subdivided_membrane()
    jelly_mat, jelly_tint_node, jelly_rim_node = rms.make_crystal_jelly_material()
    outer_mesh.data.materials.append(jelly_mat)
    outer_rest = [v.co.copy() for v in outer_mesh.data.vertices]

    hero_objs, _ = rms.import_glb("mote_hero.glb")
    orig_outer = next((o for o in hero_objs if "OuterMembrane" in o.name), None)
    if orig_outer: orig_outer.hide_render = True; orig_outer.hide_viewport = True
    nucleus_root = next((o for o in hero_objs if "NucleusRoot" in o.name), None)
    nucleus_core = next((o for o in hero_objs if "NucleusCore" in o.name), None)
    nucleus_aura = next((o for o in hero_objs if "NucleusAura" in o.name), None)
    sensory_pearls = next((o for o in hero_objs if "SensoryPearls" in o.name), None)
    inner_bubbles = next((o for o in hero_objs if "InnerBubbles" in o.name), None)
    key_relic = next((o for o in hero_objs if "SuspendedKeyRelic" in o.name), None)

    for obj in (nucleus_root, key_relic, inner_bubbles):
        if obj: obj.parent = None
    if inner_bubbles:
        inner_bubbles.location = (0, 0, 0); inner_bubbles.rotation_euler = (0, 0, 0); inner_bubbles.scale = (1, 1, 1)
    if nucleus_core:
        nucleus_core.data.materials.clear(); nucleus_core.data.materials.append(rms.make_emissive_mat("CG4", (1.0, 0.78, 0.16), 5.0))
    if sensory_pearls:
        sensory_pearls.data.materials.clear(); sensory_pearls.data.materials.append(rms.make_emissive_mat("PG4", (0.84, 1.0, 0.96), 6.2))
    if nucleus_aura:
        am, at, _ = rms.make_crystal_jelly_material(); at.outputs["Color"].default_value = (0.35, 0.98, 0.88, 1.0)
        nucleus_aura.data.materials.clear(); nucleus_aura.data.materials.append(am)
    if inner_bubbles:
        inner_bubbles.data.materials.clear(); inner_bubbles.data.materials.append(rms.make_emissive_mat("BG4", (0.75, 1.0, 0.90), 0.85))

    bubble_groups = []
    if inner_bubbles:
        bm_b = bmesh.new(); bm_b.from_mesh(inner_bubbles.data); visited = set()
        for v in bm_b.verts:
            if v.index in visited: continue
            st_l = [v]; comp = []
            while st_l:
                cur = st_l.pop()
                if cur.index in visited: continue
                visited.add(cur.index); comp.append(cur)
                for e in cur.link_edges:
                    o = e.other_vert(cur)
                    if o.index not in visited: st_l.append(o)
            c = sum((x.co for x in comp), Vector((0, 0, 0))) / max(1, len(comp))
            bubble_groups.append((c.copy(), [(x.index, x.co - c) for x in comp]))
        bm_b.free()

    mote_ld = bpy.data.lights.new("MoteL4", 'POINT'); mote_ld.energy = 30.0; mote_ld.color = (0.38, 1.0, 0.70)
    mote_l = bpy.data.objects.new("MoteL4", mote_ld); bpy.context.collection.objects.link(mote_l)

    # --- ACT 1: Giant Patrolling Sewer Rat + Live Red-Amber Vision Cone ---
    _, patrol_rat = rms.import_glb("prey_rat.glb")
    patrol_rat.scale = (1.35, 1.35, 1.35)
    vcone = build_vision_cone_mesh("RatVisionCone", 2.9, 36.0)
    vcone_mat, _ = make_trans_mat("VConeMat", (1.0, 0.28, 0.14), alpha=0.28, emit=2.0)
    vcone.data.materials.append(vcone_mat)

    # --- ACT 2: Hovering House Fly ---
    _, fly_root = rms.import_glb("prey_fly.glb")
    fly_root.scale = (1.25, 1.25, 1.25)

    # --- ACT 3: Lockpickable Maintenance Door (hinged at x = -0.75) + Brass Padlock + Glowing 3-Pin Tumbler Bar ---
    mat_iron = rms.make_pbr_mat("DoorIron4", (0.22, 0.20, 0.19), 0.38, 0.86)
    mat_brass = rms.make_pbr_mat("DoorBrass4", (0.94, 0.72, 0.20), 0.20, 0.94)
    lock_hinge = bpy.data.objects.new("LockHinge", None); lock_hinge.location = (-0.75, LOCK_DOOR_Y, 0.0)
    bpy.context.collection.objects.link(lock_hinge)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.75, 0.0, 1.25))
    lock_door = bpy.context.active_object; lock_door.scale = (1.50, 0.18, 2.50); lock_door.data.materials.append(mat_iron); lock_door.parent = lock_hinge
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.52, LOCK_DOOR_Y - 0.16, 0.95))
    padlock = bpy.context.active_object; padlock.scale = (0.18, 0.12, 0.24); padlock.data.materials.append(mat_brass)

    # Floating 3-pin tumbler bar above lock door
    t_bar = bpy.data.objects.new("TumblerBar", None); t_bar.location = (0.0, LOCK_DOOR_Y - 0.22, 1.66)
    bpy.context.collection.objects.link(t_bar)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0)); trk = bpy.context.active_object
    trk.scale = (1.10, 0.04, 0.12); trk.data.materials.append(rms.make_pbr_mat("TrkM", (0.05, 0.08, 0.10), 0.6)); trk.parent = t_bar
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.12, -0.02, 0)); swt = bpy.context.active_object
    swt.scale = (0.28, 0.05, 0.15); swt.data.materials.append(rms.make_emissive_mat("SwtM", (0.20, 1.0, 0.55), 3.0)); swt.parent = t_bar
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, -0.04, 0)); cur_pin = bpy.context.active_object
    cur_pin.scale = (0.07, 0.06, 0.22); cur_pin.data.materials.append(rms.make_emissive_mat("CurM", (1.0, 0.92, 0.28), 4.0)); cur_pin.parent = t_bar

    # --- ACT 5: Carryable Brass Counterweight, Supersonic Tin Bolt & Armored Giant Beetle ---
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.17, depth=0.24, location=(0, 24.0, 0.12))
    brass_wt = bpy.context.active_object; brass_wt.data.materials.append(mat_brass)
    bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.055, depth=0.22, location=(0, 28.0, 0.45))
    tin_bolt = bpy.context.active_object; tin_bolt.rotation_euler = (math.pi * 0.5, 0, 0)
    tin_bolt.data.materials.append(rms.make_emissive_mat("SupersonicBoltMat", (1.0, 0.52, 0.18), 4.2))
    _, beetle_root = rms.import_glb("prey_beetle.glb")
    beetle_root.scale = (1.55, 1.55, 1.55)
    beetle_root.location = (0.0, BEETLE_Y, 0.16)
    beetle_root.rotation_euler = (0.0, 0.0, math.pi)

    # --- ACT 6b: Strained Brass BottleCap left behind jail bars ---
    bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.09, depth=0.04, location=(-0.18, JAIL_Y - 0.45, LEDGE_LIP_Z + 0.02))
    strained_cap = bpy.context.active_object; strained_cap.data.materials.append(mat_brass); strained_cap.hide_render = True

    # --- ACT 7: Heavy Warren Iron Door ripped flying off its hinges! ---
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, RIP_DOOR_Y, LEDGE_LIP_Z + 1.35))
    rip_door = bpy.context.active_object; rip_door.scale = (2.10, 0.22, 2.70); rip_door.data.materials.append(mat_iron)

    # --- ACT 8: Sewer Rat Prey for Spiral-Wrapping Tentacle + Gruesome Dissolution (flesh -> skeleton -> brass ring!) ---
    rat_objs, rat_prey = rms.import_glb("prey_rat.glb")
    rat_prey.scale = (1.45, 1.45, 1.45)
    rat_flesh = next((o for o in rat_objs if "OrganicFlesh" in o.name), None)
    rat_skel = next((o for o in rat_objs if "InnerSkeleton" in o.name), None)
    rat_ring = next((o for o in rat_objs if "NonOrganic_BrassRing" in o.name), None)
    flesh_mat, flesh_d_node = rms.make_gruesome_dissolve_material("RatGFlesh", (0.48, 0.34, 0.32), (0.34, 0.06, 0.14), (0.64, 0.04, 0.06), (0.68, 1.0, 0.18), 10.5)
    skel_mat, skel_d_node = rms.make_gruesome_dissolve_material("RatGBone", (0.90, 0.86, 0.76), (0.66, 0.64, 0.50), (0.44, 0.40, 0.28), (0.72, 1.0, 0.28), 11.5)
    if rat_flesh: rat_flesh.data.materials.clear(); rat_flesh.data.materials.append(flesh_mat)
    if rat_skel: rat_skel.data.materials.clear(); rat_skel.data.materials.append(skel_mat)
    if rat_ring:
        rat_ring.data.materials.clear(); rat_ring.data.materials.append(mat_brass)
        ring_loc_off = rat_ring.location.copy() * 1.45
        rat_ring.parent = None
        rat_ring.scale = (1.45, 1.45, 1.45)
    fizz_bubbles = rms.create_acid_fizz_bubbles(rat_prey)

    # --- ACT 9: Cast-Iron Manhole Lid Shattered Into Sky ---
    bpy.ops.mesh.primitive_cylinder_add(vertices=28, radius=1.22, depth=0.16, location=(0.0, SHAFT_Y, STREET_Z + 0.08))
    manhole_lid = bpy.context.active_object; manhole_lid.data.materials.append(mat_iron)

    # Coiling Tentacle + Trajectory Aim Beads
    tent_obj, tent_rings, tent_radial = v2.create_coiling_tentacle_mesh()
    tm, tt, tr = rms.make_crystal_jelly_material()
    tt.outputs["Color"].default_value = (0.28, 0.96, 0.58, 1.0); tr.outputs["Color"].default_value = (0.65, 1.0, 0.45, 1.0)
    tent_obj.data.materials.append(tm); tent_obj.hide_render = True

    bead_mat = rms.make_emissive_mat("AimBead4", (1.0, 0.80, 0.18), 2.4)
    aim_beads = []
    for i in range(10):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.048 * rms.lerp(1.1, 0.48, i / 9.0))
        b = bpy.context.active_object; b.data.materials.append(bead_mat); b.hide_render = True
        aim_beads.append(b)

    cam_d = bpy.data.cameras.new("Cam4"); cam_d.lens = 38.0
    cam = bpy.data.objects.new("Cam4", cam_d); bpy.context.collection.objects.link(cam); scene.camera = cam
    cap_objs = build_captions_v4(cam)

    max_pen = 0.0

    def update_frame(f):
        nonlocal max_pen
        st = compute_state_v4(f)
        t_sec = st["t_sec"]

        # 1. Deform outer membrane & verify zero clipping on cistern ledge
        for v, rco in zip(outer_mesh.data.vertices, outer_rest):
            p = map_point_v4(rco, st, 1.0)
            v.co = p
            if 339 <= f <= 374 and p.y > LEDGE_WALL_Y and p.z < LEDGE_LIP_Z:
                max_pen = max(max_pen, min(p.y - LEDGE_WALL_Y, LEDGE_LIP_Z - p.z))
        outer_mesh.data.update()

        # 2. Spherical bubbles + Nucleus + Key Relic
        if inner_bubbles:
            verts = inner_bubbles.data.vertices
            bscale = rms.clamp(st["cube_side"] * 0.92, 0.20, 2.2)
            for c_rest, vlist in bubble_groups:
                cw = map_point_v4(c_rest, st, 0.35)
                for vi, loc_off in vlist:
                    verts[vi].co = cw + loc_off * bscale
            inner_bubbles.data.update()

        if nucleus_root:
            if st["mode"] == "lpath":
                py, pz, _, _, _, _ = eval_lpath_v4(st["s_tail"] + 0.56 * st["stream_len"], LEDGE_LIP_Z, st["bend_rad"], st["corner_r"])
                nucleus_root.location = Vector((0.0, py, pz)); cu = 0.62
            elif st["mode"] == "tube":
                pos, _, _, _ = eval_tube_v4(st["u_prog"])
                nucleus_root.location = pos; cu = 0.28
            else:
                aside = rms.smoothstep(502, 514, f) * (1.0 - rms.smoothstep(552, 562, f))
                nucleus_root.location = map_point_v4(Vector((-0.20 * aside, 0.14 * aside, 0.50)), st, 0.0)
                cu = rms.clamp(min(st["sx"], st["sy"], st["sz"]) * 0.88, 0.16, st["cube_side"] * 0.92)
            nucleus_root.scale = (cu, cu, cu)
            mote_l.location = nucleus_root.location

        if key_relic:
            key_relic.location = map_point_v4(Vector((0.18, 0.14, 0.28)), st, 0.3)
            key_relic.rotation_euler = (0.48, -0.52, -0.75 + t_sec * 0.5)
            ks = rms.clamp(min(st["sx"], st["sy"], st["sz"]), 0.18, 1.45)
            key_relic.scale = (ks, ks, ks)

        # 3. Dynamic Jelly Palette (Stealth dim -> Emerald -> Rigid Cyan -> Supersonic Amber -> Golden Titan!)
        rigid_w = st["rigid_w"]; sling_w = st["sling_w"]; stealth_w = st["stealth_w"]
        titan_w = rms.smoothstep(585, 665, f)
        r_j = rms.lerp(0.30, 0.44, rigid_w); g_j = rms.lerp(0.95, 0.96, rigid_w); b_j = rms.lerp(0.68, 1.0, rigid_w)
        r_j = rms.lerp(r_j, 0.98, sling_w * 0.5); g_j = rms.lerp(g_j, 0.85, sling_w * 0.3); b_j = rms.lerp(b_j, 0.28, sling_w * 0.5)
        r_j = rms.lerp(r_j, 0.78, titan_w); g_j = rms.lerp(g_j, 0.90, titan_w); b_j = rms.lerp(b_j, 0.20, titan_w)
        dim = 1.0 - stealth_w * 0.48
        jelly_tint_node.outputs["Color"].default_value = (r_j * dim, g_j * dim, b_j * dim, 1.0)
        jelly_rim_node.outputs["Color"].default_value = (
            rms.lerp(0.40, 1.0, max(sling_w, titan_w)) * dim,
            rms.lerp(1.0, 0.84, titan_w) * dim,
            rms.lerp(0.80, 0.22, max(sling_w, titan_w)) * dim, 1.0
        )
        mote_ld.energy = rms.lerp(28.0, 145.0, max(sling_w * 0.6, titan_w)) * dim

        # 4. Act-Specific World Props & Creatures
        # Act 1: Giant Patrolling Sewer Rat + Vision Cone sweeping right past tiny flattened Mote!
        if f <= 74:
            p = rms.smoothstep(1, 68, f)
            patrol_rat.location = Vector((rms.lerp(-1.55, 1.65, p), rms.lerp(1.05, 0.95, p), 0.16))
            yaw_r = -math.pi * 0.5 + 0.15 * math.sin(t_sec * 3.0)
            patrol_rat.rotation_euler = (0.0, 0.0, yaw_r)
            snout_off = Euler((0.0, 0.0, yaw_r), 'XYZ').to_matrix() @ Vector((0.0, 0.34, -0.10))
            vcone.location = patrol_rat.location + snout_off
            vcone.rotation_euler = (0.0, 0.0, yaw_r)
            patrol_rat.hide_render = False; vcone.hide_render = False
        else:
            patrol_rat.hide_render = True; vcone.hide_render = True

        # Act 2: Hovering House Fly + Wall Slingshot Beads
        if 67 <= f <= 116:
            fly_root.hide_render = False
            fly_root.location = Vector((0.35 + 0.16 * math.sin(t_sec * 7.0), WALL_HUNT_Y + 0.75 + 0.12 * math.cos(t_sec * 5.0), 1.45 + 0.14 * math.sin(t_sec * 9.0)))
            fly_root.rotation_euler = (0.0, 0.0, math.pi + 0.4 * math.sin(t_sec * 6.0))
        else:
            fly_root.hide_render = True

        # Aim beads (shared cleanly between Act 2 Slingshot & Act 5 Supersonic Tin Bolt Hurl!)
        if 87 <= f <= 104:
            ps = Vector((-1.48, WALL_HUNT_Y - 0.5, 1.35)); pe = Vector((0.35, WALL_HUNT_Y + 0.75, 1.45))
            set_emissive_color(bead_mat, (1.0, 0.84, 0.24, 1.0))
            for idx, b in enumerate(aim_beads):
                u = (idx + 1) / 11.0
                b.location = ps.lerp(pe, u) + Vector((0, 0, math.sin(u * math.pi) * 0.45)); b.hide_render = False
        elif 310 <= f <= 322:
            ps = Vector((0.0, PLATE_Y + 1.05, 0.45)); pe = Vector((0.0, BEETLE_Y, 0.35))
            set_emissive_color(bead_mat, (1.0, 0.38, 0.12, 1.0)) # Fiery Supersonic Orange!
            for idx, b in enumerate(aim_beads):
                u = (idx + 1) / 11.0
                b.location = ps.lerp(pe, u) + Vector((0, 0, math.sin(u * math.pi) * 0.12)); b.hide_render = False
        else:
            for b in aim_beads: b.hide_render = True

        # Act 3: Lockpick Door, Tumbler Bar & Padlock Drop
        if 142 <= f <= 170:
            t_bar.hide_render = False
            for c in t_bar.children: c.hide_render = False
            cur_pin.location.x = math.sin((f - 142) * 0.28) * 0.48
        else:
            t_bar.hide_render = True
            for c in t_bar.children: c.hide_render = True
        if f < 171:
            lock_hinge.rotation_euler = (0, 0, 0)
            padlock.location = Vector((0.52, LOCK_DOOR_Y - 0.16, 0.95)); padlock.rotation_euler = (0, 0, 0)
        else:
            op = rms.smoothstep(171, 188, f)
            lock_hinge.rotation_euler = (0, 0, math.radians(95.0) * op)
            dp = rms.smoothstep(171, 180, f)
            padlock.location = Vector((0.52, LOCK_DOOR_Y - 0.16 - 0.25 * dp, rms.lerp(0.95, 0.10, dp * dp)))
            padlock.rotation_euler = (dp * 1.4, dp * 0.8, 0.4)

        # Act 5: Brass Counterweight carried inside belly -> Dropped onto Pressure Plate -> Supersonic Tin Bolt cracks Beetle!
        if 265 <= f <= 300:
            brass_wt.hide_render = False
            brass_wt.location = map_point_v4(Vector((0.0, 0.08, 0.44)), st, 0.2)
            brass_wt.rotation_euler = (t_sec * 0.9, t_sec * 1.2, 0.0)
        elif f <= 345:
            brass_wt.hide_render = False
            dp = rms.smoothstep(300, 308, f)
            brass_wt.location = Vector((0.0, rms.lerp(CHASM_Y1 + 1.35, PLATE_Y, dp), rms.lerp(0.38, 0.16, dp) + math.sin(dp * math.pi) * 0.22))
            brass_wt.rotation_euler = (0, 0, 0)
        else:
            brass_wt.hide_render = True

        # Pressure Plate flips glowing AMBER -> EMERALD on weight drop!
        plate_on = (f >= 307)
        plate_pad.location.z = 0.032 if plate_on else 0.075
        set_emissive_color(plate_mat, (0.20, 1.0, 0.55, 1.0) if plate_on else (1.0, 0.38, 0.14, 1.0))

        # Supersonic Tin Bolt flies & cracks Armored Beetle!
        if 322 <= f <= 336:
            tin_bolt.hide_render = False
            bp = rms.smoothstep(322, 327, f)
            tin_bolt.location = Vector((0.0, rms.lerp(PLATE_Y + 1.1, BEETLE_Y + 0.55, bp), 0.36))
            tin_bolt.rotation_euler = (math.pi * 0.5, f * 0.8, 0.0)
        else:
            tin_bolt.hide_render = True
        if f >= 327:
            kp = rms.smoothstep(327, 336, f)
            beetle_root.location = Vector((0.0, BEETLE_Y + kp * 0.85, 0.16 + math.sin(kp * math.pi) * 0.35))
            beetle_root.rotation_euler = (kp * 0.45, kp * math.pi, math.pi + kp * 0.8) # Flipped & stunned!
        else:
            beetle_root.location = Vector((0.0, BEETLE_Y, 0.16))
            beetle_root.rotation_euler = (0.0, 0.0, math.pi)

        # Act 6b: Strained Brass Cap pops out behind Jail Bars!
        strained_cap.hide_render = not (386 <= f <= 415)

        # Act 7: Heavy Warren Iron Door RIPPED CLEAN OFF ITS HINGES!
        if f < 442:
            rip_door.location = Vector((0.0, RIP_DOOR_Y, LEDGE_LIP_Z + 1.35))
            rip_door.rotation_euler = (0.0, 0.0, 0.0)
        else:
            rp = rms.smoothstep(442, 466, f)
            rip_door.location = Vector((rms.lerp(0.0, -1.65, rp), rms.lerp(RIP_DOOR_Y, RIP_DOOR_Y + 3.4, rp), LEDGE_LIP_Z + rms.lerp(1.35, 0.14, rp * rp) + math.sin(rp * math.pi) * 1.15))
            rip_door.rotation_euler = (rp * 1.57, rp * 0.65, rp * 1.2)

        # Act 8: Sewer Rat Spiral-Wrap + Slow Gruesome Dissolution + Brass Ring Dropped!
        belly = Vector((0.0, st["hy"], st["hz"] + st["sz"] * 0.52))
        rat_stand = Vector((0.0, RAT_Y, LEDGE_LIP_Z + 0.22))
        if f < 498:
            rat_prey.hide_render = False
            rat_prey.location = rat_stand + Vector((0.02 * math.sin(t_sec * 25.0) if f >= 488 else 0.0, 0.0, 0.0))
            rat_prey.rotation_euler = (0, 0, math.pi + 0.45)
            flesh_d_node.outputs[0].default_value = 0.0; skel_d_node.outputs[0].default_value = 0.0
            if rat_ring:
                rat_ring.location = rat_prey.location + Vector((0.0, -0.22, 0.16)); rat_ring.rotation_euler = (0, 0, 0)
        elif f <= 508:
            p = rms.smoothstep(498, 508, f)
            rat_prey.hide_render = False
            rat_prey.location = rat_stand.lerp(belly + Vector((0.12, -0.05, 0.04)), p)
            rat_prey.rotation_euler = (0.25 * p, -0.18 * p, math.pi + 0.45)
            flesh_d_node.outputs[0].default_value = 0.0; skel_d_node.outputs[0].default_value = 0.0
            if rat_ring: rat_ring.location = rat_prey.location + Vector((0.0, -0.15, 0.12))
        elif f <= 556:
            fd = rms.smoothstep(509, 540, f); sd = rms.smoothstep(537, 555, f)
            rat_prey.hide_render = (f >= 555)
            rat_prey.location = belly + Vector((0.12 + 0.02 * math.sin(t_sec * 22.0), -0.05, 0.04))
            rat_prey.rotation_euler = (0.25, -0.18, math.pi + 0.45 + (f - 508) * 0.015)
            flesh_d_node.outputs[0].default_value = fd; skel_d_node.outputs[0].default_value = sd
            if rat_ring:
                if f < 544:
                    rat_ring.location = belly + Vector((-0.24, 0.16, 0.10)); rat_ring.rotation_euler = (f * 0.05, f * 0.07, 0.2)
                else:
                    dp = rms.smoothstep(544, 558, f)
                    rat_ring.location = (belly + Vector((-0.24, 0.16, 0.10))).lerp(Vector((-0.35, RAT_Y - 0.4, LEDGE_LIP_Z + 0.06)), dp) + Vector((0, 0, math.sin(dp * math.pi) * 0.35))
                    rat_ring.rotation_euler = (math.pi * 0.5, 0.0, 0.4)
        else:
            rat_prey.hide_render = True
            if rat_ring:
                rat_ring.location = Vector((-0.35, RAT_Y - 0.4, LEDGE_LIP_Z + 0.06)); rat_ring.rotation_euler = (math.pi * 0.5, 0.0, 0.4)

        for b_obj, bx, by, bo, bs in fizz_bubbles:
            if 509 <= f <= 554:
                c = (t_sec * bs + bo) % 1.0
                b_obj.location = (bx * (1.0 - 0.3 * c), by * (1.0 - 0.3 * c), -0.18 + c * 0.58)
                sc = math.sin(c * math.pi) * 0.95; b_obj.scale = (sc, sc, sc); b_obj.hide_render = False
            else:
                b_obj.hide_render = True

        # Shared Procedural Coiling Tentacle (Act 3 Lockpick, Act 7 Door Rip, Act 8 Spiral-Wrap Rat!)
        if 142 <= f <= 170:
            anc = Vector((0.0, st["hy"] + st["sy"] * 0.45, st["hz"] + st["sz"] * 0.50))
            v2.update_coiling_tentacle(tent_obj, tent_rings, tent_radial, anc, Vector((0.52, LOCK_DOOR_Y - 0.15, 0.95)), 0.92, 0.18, t_sec)
        elif 434 <= f <= 452:
            anc = Vector((0.0, st["hy"] + st["sy"] * 0.45, st["hz"] + st["sz"] * 0.55))
            v2.update_coiling_tentacle(tent_obj, tent_rings, tent_radial, anc, Vector((0.25, RIP_DOOR_Y, LEDGE_LIP_Z + 1.25)), 1.0, 0.65, t_sec)
        elif 482 <= f <= 510:
            anc = Vector((0.0, st["hy"] + st["sy"] * 0.45, st["hz"] + st["sz"] * 0.50))
            if f <= 488: rp = rms.lerp(0.05, 0.45, rms.smoothstep(482, 488, f)); wp = 0.0
            elif f <= 498: p = rms.smoothstep(488, 498, f); rp = rms.lerp(0.45, 1.0, p); wp = p
            elif f <= 506: rp = 1.0; wp = 1.0
            else: p = rms.smoothstep(506, 510, f); rp = 1.0 - p; wp = 1.0 - p
            v2.update_coiling_tentacle(tent_obj, tent_rings, tent_radial, anc, rat_prey.location + Vector((0, 0, 0.12)), rp, wp, t_sec)
        else:
            tent_obj.hide_render = True

        # Act 9: Cast-Iron Manhole Lid Shattered Into Sky (visible spinning arc!)
        if f < 602:
            manhole_lid.location = Vector((0.0, SHAFT_Y, STREET_Z + 0.08)); manhole_lid.rotation_euler = (0, 0, 0)
        else:
            lp = rms.smoothstep(602, 650, f)
            manhole_lid.location = Vector((rms.lerp(0.0, -2.6, lp), rms.lerp(SHAFT_Y, SHAFT_Y + 1.8, lp), STREET_Z + 0.08 + math.sin(lp * math.pi) * 2.9))
            manhole_lid.rotation_euler = (lp * 4.5, lp * 2.8, lp * 1.9)

        # 5. Clean Unobstructed Multi-Shot Cinematic Camera (zero wall clipping!)
        if f <= 66:
            # Shot 1: Low macro close-up — tiny flattened 0.24m Mote in puddle vs towering Rat + Vision Cone!
            p = rms.smoothstep(1, 66, f)
            cam_pos = Vector((rms.lerp(1.55, 1.85, p), rms.lerp(-1.65, -1.45, p), rms.lerp(0.68, 0.92, p)))
            look_at = Vector((rms.lerp(0.0, 0.25, p), rms.lerp(0.35, 0.65, p), 0.25))
        elif f <= 126:
            # Shot 2: Wall Stick + Slingshot Hunt for Hovering House Fly!
            p = rms.smoothstep(67, 126, f)
            cam_pos = Vector((rms.lerp(2.55, 2.85, p), rms.lerp(2.6, 4.2, p), rms.lerp(1.75, 2.05, p)))
            look_at = Vector((rms.lerp(-0.65, -0.10, p), rms.lerp(4.2, 5.1, p), rms.lerp(1.20, 1.05, p)))
        elif f <= 192:
            # Shot 3: Silent 3-Pin Tentacle Lockpicking Door (frames Mote + tentacle + padlock + tumbler bar!)
            p = rms.smoothstep(127, 192, f)
            cam_pos = Vector((rms.lerp(2.25, 2.45, p), rms.lerp(5.05, 5.45, p), rms.lerp(1.28, 1.48, p)))
            look_at = Vector((0.05, LOCK_DOOR_Y - 0.35, 0.98))
        elif f <= 227:
            # Shot 4a: Flatten under Sluice Gate -> Slip through Brick Crack!
            p = rms.smoothstep(193, 227, f)
            cam_pos = Vector((rms.lerp(1.35, 0.55, p), rms.lerp(9.9, 13.0, p), rms.lerp(1.10, 1.35, p)))
            look_at = Vector((0.0, st["hy"] + 0.6, max(0.35, st["sz"] * 0.5)))
        elif f <= 264:
            # Shot 4b: Curved Translucent Sewer Pipe Flow!
            p = rms.smoothstep(228, 264, f)
            cam_pos = Vector((4.2, rms.lerp(18.0, 20.6, p), 2.35))
            look_at = Vector((0.15, rms.lerp(18.4, 20.8, p), 0.72))
        elif f <= 336:
            # Shot 5: Rigid Bridge across Chasm -> Drop Weight on Plate -> Supersonic Tin Bolt cracks Beetle!
            p = rms.smoothstep(265, 336, f)
            cam_pos = Vector((rms.lerp(3.6, 3.8, p), rms.lerp(23.5, 28.4, p), rms.lerp(2.05, 1.95, p)))
            look_at = Vector((0.0, rms.lerp(25.8, 30.8, p), rms.lerp(0.35, 0.40, p)))
        elif f <= 375:
            # Shot 6a: Zero-Clipping C1 L-Path Ledge Flow onto Stone Cistern!
            p = rms.smoothstep(337, 375, f)
            cam_pos = Vector((rms.lerp(3.8, 4.1, p), rms.lerp(33.1, 34.2, p), rms.lerp(1.65, 2.75, p)))
            look_at = Vector((0.0, rms.lerp(34.1, 35.0, p), rms.lerp(1.20, 2.02, p)))
        elif f <= 412:
            # Shot 6b: Multi-Crack Jail-Bar Ribbon Straining!
            p = rms.smoothstep(376, 412, f)
            cam_pos = Vector((rms.lerp(1.75, 1.60, p), rms.clamp(st["hy"] - 2.25, 35.8, 37.0), rms.lerp(3.10, 3.00, p)))
            look_at = Vector((0.0, st["hy"] + 0.35, LEDGE_LIP_Z + 0.65))
        elif f <= 478:
            # Shot 7: Scale Reversal — RIP Heavy Warren Iron Door Clean Off Its Hinges! (Unobstructed corridor view!)
            p = rms.smoothstep(413, 478, f)
            rp_cam = rms.smoothstep(442, 470, f)
            cam_pos = Vector((rms.lerp(2.05, 2.55, p), rms.lerp(38.4, 39.4, p), rms.lerp(3.05, 3.45, p)))
            look_at = Vector((rms.lerp(0.0, -0.45, rp_cam), rms.lerp(42.0, 43.2, p), LEDGE_LIP_Z + 1.25))
        elif f <= 562:
            # Shot 8: Spiral-Wrap Tentacle -> Close-Up Gruesome Flesh Melt -> Skeleton & Brass Ring!
            if f <= 504:
                p = rms.smoothstep(479, 504, f)
                cam_pos = Vector((rms.lerp(3.3, 2.9, p), rms.lerp(44.0, 44.5, p), rms.lerp(3.0, 2.85, p)))
                look_at = Vector((0.0, rms.lerp(45.4, 46.0, p), LEDGE_LIP_Z + 0.65))
            else:
                p = rms.smoothstep(504, 562, f)
                cam_pos = Vector((rms.lerp(2.90, 2.50, math.sin(p * math.pi)), rms.lerp(43.8, 44.2, p), rms.lerp(2.98, 2.88, p)))
                look_at = Vector((0.05, st["hy"], st["hz"] + st["sz"] * 0.52))
        else:
            # Shot 9: Sunlit Manhole Emergence -> Shatter Lid -> Heroic Golden Titan on Sunlit Street!
            p = rms.smoothstep(563, 672, f)
            cam_pos = Vector((rms.lerp(4.2, 6.6, p), rms.lerp(46.8, 48.6, p), rms.lerp(5.1, 7.6, p)))
            look_at = Vector((rms.lerp(0.0, -0.25, p), rms.lerp(51.5, 52.8, p), rms.lerp(4.2, STREET_Z + 1.45, p)))

        cam.location = cam_pos
        cam.rotation_euler = (look_at - cam_pos).to_track_quat('-Z', 'Y').to_euler()
        for tobj, fs, fe in cap_objs:
            vis = (fs <= f <= fe)
            tobj.hide_render = not vis; tobj.hide_viewport = not vis

    for fr in range(1, TOTAL_FRAMES + 1):
        update_frame(fr)
    print(f"V4 PENETRATION CHECK (ALL {TOTAL_FRAMES} FRAMES): max_pen = {max_pen:.6f} m")
    assert max_pen < 1e-4

    bpy.app.handlers.frame_change_pre.clear()
    bpy.app.handlers.frame_change_pre.append(lambda scn, dg=None: update_frame(scn.frame_current))

    scene.render.engine = 'CYCLES'
    prefs = bpy.context.preferences.addons['cycles'].preferences
    chosen_backend = 'CPU'
    for backend in ('OPTIX', 'CUDA'):
        try:
            prefs.compute_device_type = backend
            prefs.get_devices()
            if [d for d in prefs.devices if d.type == backend]:
                for d in prefs.devices: d.use = (d.type == backend)
                chosen_backend = backend
                break
        except Exception:
            continue
    print(f"V4 CYCLES BACKEND: {chosen_backend}")
    scene.cycles.device = 'GPU' if chosen_backend in ('OPTIX', 'CUDA') else 'CPU'
    scene.cycles.samples = 8
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.08
    scene.cycles.use_denoising = True
    scene.cycles.denoiser = 'OPENIMAGEDENOISE'
    if hasattr(scene.cycles, 'denoising_use_gpu'): scene.cycles.denoising_use_gpu = True
    if hasattr(scene.cycles, 'denoising_quality'): scene.cycles.denoising_quality = 'FAST'
    if hasattr(scene.cycles, 'denoising_prefilter'): scene.cycles.denoising_prefilter = 'FAST'
    scene.cycles.max_bounces = 4
    scene.cycles.transparent_max_bounces = 6
    scene.render.use_persistent_data = True
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.view_settings.view_transform = 'AgX' if 'AgX' in [i.identifier for i in scene.view_settings.bl_rna.properties['view_transform'].enum_items] else 'Filmic'
    scene.view_settings.exposure = 0.18

    if mode == "preview":
        scene.render.image_settings.file_format = 'PNG'
        for fr, fn in [
            (36, "v4_01_micro_stealth.png"),
            (98, "v4_02_wall_slingshot_fly.png"),
            (158, "v4_03_tentacle_lockpick.png"),
            (318, "v4_05_plate_and_supersonic_hurl.png"),
            (395, "v4_06_jail_bars.png"),
            (452, "v4_07_door_ripped_off.png"),
            (534, "v4_08_rat_dissolve.png"),
            (618, "v4_09_sunlit_emergence.png"),
        ]:
            scene.frame_set(fr); update_frame(fr)
            p = os.path.join(PREVIEW_DIR, fn)
            scene.render.filepath = p
            bpy.ops.render.render(write_still=True)
            print(f"V4 PREVIEW: {p}")
    else:
        if hasattr(scene.render.image_settings, "media_type"):
            scene.render.image_settings.media_type = 'VIDEO'
        scene.render.image_settings.file_format = 'FFMPEG'
        scene.render.ffmpeg.format = 'MPEG4'
        scene.render.ffmpeg.codec = 'H264'
        scene.render.ffmpeg.constant_rate_factor = 'MEDIUM'
        scene.render.ffmpeg.ffmpeg_preset = 'GOOD'
        scene.render.filepath = OUT_VIDEO
        bpy.ops.render.render(animation=True)
        print(f"V4 CONCEPT VIDEO SAVED: {OUT_VIDEO}")


if __name__ == "__main__":
    build_and_render()
