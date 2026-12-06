"""Headless Blender 3D-to-2D stylized prop renderer for Gold Miner Classic (diamond, TNT crate, strength potion).
Produces crisp 256x256 RGBA transparent PNGs with warm studio lighting & dark ink outlines (Freestyle/solidify).
"""
import bpy
import bmesh
import math
import os
import sys

OUT_DIR = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."
os.makedirs(OUT_DIR, exist_ok=True)


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 4
    scene.render.film_transparent = True
    scene.render.resolution_x = 256
    scene.render.resolution_y = 256
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"

    # Orthographic front-3/4 studio camera
    cam_data = bpy.data.cameras.new("Cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 2.75
    cam = bpy.data.objects.new("Cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (0.0, -5.0, 0.35)
    cam.rotation_euler = (math.radians(86), 0.0, 0.0)
    scene.camera = cam

    # Crisp directional Sun key + cool fill + warm rim so diamond facets and TNT pop vibrantly
    sun_d = bpy.data.lights.new("SunKey", type="SUN")
    sun_d.energy = 4.2
    sun_d.color = (1.0, 0.96, 0.88)
    sun_o = bpy.data.objects.new("SunKey", sun_d)
    sun_o.rotation_euler = (math.radians(42), math.radians(18), math.radians(-35))
    scene.collection.objects.link(sun_o)

    for name, loc, energy, col, size in [
        ("Fill", (3.2, -2.5, 1.5), 140, (0.72, 0.90, 1.0), 3.0),
        ("Rim", (-2.2, 2.8, 2.5), 220, (1.0, 0.88, 0.58), 2.0),
    ]:
        ld = bpy.data.lights.new(name, type="AREA")
        ld.energy = energy
        ld.color = col
        ld.size = size
        lo = bpy.data.objects.new(name, ld)
        lo.location = loc
        direction = (-lo.location).to_track_quat("-Z", "Y")
        lo.rotation_euler = direction.to_euler()
        scene.collection.objects.link(lo)

    # Soft warm ambient world
    world = bpy.data.worlds.new("StudioWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.35, 0.28, 0.22, 1.0)
        bg.inputs[1].default_value = 0.7
    scene.world = world
    return scene


def make_mat(name, color, roughness=0.35, metallic=0.0, emission=None, emission_strength=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission is not None:
        bsdf.inputs["Emission"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return m


def add_ink_outline(obj, thickness=0.05, color=(0.11, 0.06, 0.03)):
    m = bpy.data.materials.new(obj.name + "_Ink")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    geom = nt.nodes.new("ShaderNodeNewGeometry")
    trans = nt.nodes.new("ShaderNodeBsdfTransparent")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*color, 1.0)
    em.inputs["Strength"].default_value = 1.0
    mix = nt.nodes.new("ShaderNodeMixShader")
    # With use_flip_normals=True, outer-facing front shell has Backfacing=1 -> Transparent; silhouette back shell has Backfacing=0 -> Ink!
    nt.links.new(geom.outputs["Backfacing"], mix.inputs["Fac"])
    nt.links.new(em.outputs["Emission"], mix.inputs[1])
    nt.links.new(trans.outputs["BSDF"], mix.inputs[2])
    nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])

    obj.data.materials.append(m)
    mod = obj.modifiers.new("InkOutline", "SOLIDIFY")
    mod.thickness = thickness
    mod.offset = 1.0
    mod.use_flip_normals = True
    mod.material_offset = len(obj.data.materials) - 1


def render_diamond(out_path):
    scene = reset_scene()
    mesh = bpy.data.meshes.new("DiamondMesh")
    obj = bpy.data.objects.new("Diamond", mesh)
    scene.collection.objects.link(obj)

    bm = bmesh.new()
    n = 8
    top_r, mid_r = 0.56, 0.96
    top_z, mid_z, bot_z = 0.52, 0.14, -0.96
    top_v = [bm.verts.new((math.cos(2 * math.pi * i / n) * top_r, math.sin(2 * math.pi * i / n) * top_r, top_z)) for i in range(n)]
    mid_v = [bm.verts.new((math.cos(2 * math.pi * (i + 0.5) / n) * mid_r, math.sin(2 * math.pi * (i + 0.5) / n) * mid_r, mid_z)) for i in range(n)]
    bot_v = bm.verts.new((0.0, 0.0, bot_z))

    bm.faces.new(top_v)
    for i in range(n):
        ni = (i + 1) % n
        bm.faces.new([top_v[i], mid_v[i], top_v[ni]])
        bm.faces.new([top_v[ni], mid_v[i], mid_v[ni]])
        bm.faces.new([mid_v[i], bot_v, mid_v[ni]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    m_crown = make_mat("DiaCrown", (0.78, 0.98, 1.0), roughness=0.05, metallic=0.1, emission=(0.55, 0.92, 1.0), emission_strength=0.45)
    m_bright = make_mat("DiaBright", (0.32, 0.92, 1.0), roughness=0.08, metallic=0.15, emission=(0.18, 0.75, 0.98), emission_strength=0.35)
    m_mid = make_mat("DiaMid", (0.10, 0.68, 0.95), roughness=0.12, metallic=0.2)
    m_deep = make_mat("DiaDeep", (0.04, 0.42, 0.78), roughness=0.15, metallic=0.25)
    for m in (m_crown, m_bright, m_mid, m_deep):
        obj.data.materials.append(m)
    for idx, p in enumerate(obj.data.polygons):
        p.use_smooth = False
        if idx == 0:
            p.material_index = 0
        else:
            p.material_index = 1 + (idx % 3)
    add_ink_outline(obj, thickness=0.055, color=(0.04, 0.16, 0.36))
    obj.rotation_euler = (math.radians(-18), math.radians(14), math.radians(24))
    obj.location = (0.0, 0.0, 0.14)

    scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)


def render_tnt(out_path):
    scene = reset_scene()
    scene.camera.data.ortho_scale = 2.95
    red_wood = make_mat("RedWood", (0.76, 0.14, 0.10), roughness=0.52)
    dark_trim = make_mat("DarkTrim", (0.36, 0.14, 0.08), roughness=0.6)
    band_yel = make_mat("YellowBand", (0.96, 0.78, 0.18), roughness=0.4)
    iron = make_mat("Iron", (0.26, 0.28, 0.32), roughness=0.35, metallic=0.75)
    ink_txt = make_mat("InkText", (0.14, 0.05, 0.03), roughness=0.7)

    root = bpy.data.objects.new("TNTRoot", None)
    scene.collection.objects.link(root)

    bpy.ops.mesh.primitive_cube_add(size=1.45)
    box = bpy.context.active_object
    box.data.materials.append(red_wood)
    add_ink_outline(box, 0.045)
    box.parent = root

    # Yellow center hazard band (wider than 1.45 red box so clearly visible!)
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    band = bpy.context.active_object
    band.scale = (1.50, 1.50, 0.44)
    band.data.materials.append(band_yel)
    band.parent = root

    # Wooden frame rails top & bottom
    for z in (-0.64, 0.64):
        bpy.ops.mesh.primitive_cube_add(size=1.0)
        rail = bpy.context.active_object
        rail.scale = (1.52, 1.52, 0.18)
        rail.location = (0, 0, z)
        rail.data.materials.append(dark_trim)
        rail.parent = root

    # Iron corner rivets on front
    for sx in (-0.56, 0.56):
        for sz in (-0.56, 0.56):
            bpy.ops.mesh.primitive_uv_sphere_add(radius=0.075, segments=12, ring_count=8)
            rv = bpy.context.active_object
            rv.location = (sx, -0.78, sz)
            rv.data.materials.append(iron)
            rv.parent = root

    # Crisp 3D "TNT" embossed text on front band
    bpy.ops.object.text_add()
    txt = bpy.context.active_object
    txt.data.body = "TNT"
    txt.data.align_x = "CENTER"
    txt.data.align_y = "CENTER"
    txt.data.extrude = 0.04
    txt.data.bevel_depth = 0.015
    txt.scale = (0.56, 0.56, 0.56)
    txt.rotation_euler = (math.radians(90), 0.0, 0.0)
    txt.location = (0.0, -0.80, -0.02)
    txt.data.materials.append(ink_txt)
    txt.parent = root

    # Coiled fuse on top
    bpy.ops.mesh.primitive_cylinder_add(radius=0.055, depth=0.35, vertices=12)
    fuse = bpy.context.active_object
    fuse.location = (0.0, 0.0, 0.88)
    fuse.rotation_euler = (0.0, math.radians(18), 0.0)
    fuse.data.materials.append(make_mat("Fuse", (0.76, 0.62, 0.38), roughness=0.8))
    fuse.parent = root

    root.rotation_euler = (math.radians(-10), math.radians(8), math.radians(-16))
    root.location = (0.0, 0.0, -0.04)

    scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)


def render_strength_potion(out_path):
    scene = reset_scene()
    scene.camera.data.ortho_scale = 2.75

    ruby = make_mat("RubyLiquid", (0.92, 0.11, 0.22), roughness=0.12, metallic=0.05, emission=(0.75, 0.05, 0.14), emission_strength=0.4)
    glass = make_mat("GlassNeck", (0.78, 0.92, 0.98), roughness=0.10, metallic=0.1)
    cork = make_mat("Cork", (0.66, 0.42, 0.20), roughness=0.78)
    gold = make_mat("GoldRing", (0.96, 0.74, 0.18), roughness=0.22, metallic=0.8)

    root = bpy.data.objects.new("PotionRoot", None)
    scene.collection.objects.link(root)

    # Round potion flask body
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.76, segments=24, ring_count=16)
    belly = bpy.context.active_object
    belly.location = (0, 0, -0.25)
    belly.scale = (1.0, 0.85, 0.92)
    belly.data.materials.append(ruby)
    add_ink_outline(belly, 0.048, (0.22, 0.04, 0.07))
    belly.parent = root

    # Specular white gloss highlight blob on front-left of flask
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.18, segments=14, ring_count=10)
    gloss = bpy.context.active_object
    gloss.location = (-0.34, -0.60, -0.05)
    gloss.scale = (0.65, 0.35, 1.35)
    gloss.data.materials.append(make_mat("Gloss", (1.0, 0.88, 0.90), roughness=0.1, emission=(1.0, 0.88, 0.90), emission_strength=0.6))
    gloss.parent = root

    # Bottle neck & rim
    bpy.ops.mesh.primitive_cylinder_add(radius=0.26, depth=0.45, vertices=20)
    neck = bpy.context.active_object
    neck.location = (0, 0, 0.55)
    neck.data.materials.append(glass)
    add_ink_outline(neck, 0.04, (0.14, 0.22, 0.30))
    neck.parent = root

    bpy.ops.mesh.primitive_torus_add(major_radius=0.29, minor_radius=0.075, major_segments=20, minor_segments=10)
    collar = bpy.context.active_object
    collar.location = (0, 0, 0.42)
    collar.data.materials.append(gold)
    collar.parent = root

    # Cork stopper
    bpy.ops.mesh.primitive_cylinder_add(radius=0.21, depth=0.34, vertices=16)
    stopper = bpy.context.active_object
    stopper.location = (0, 0, 0.88)
    stopper.data.materials.append(cork)
    add_ink_outline(stopper, 0.038)
    stopper.parent = root

    # Gold star medallion on belly
    bpy.ops.mesh.primitive_cylinder_add(radius=0.24, depth=0.08, vertices=5)
    emblem = bpy.context.active_object
    emblem.location = (0.05, -0.66, -0.25)
    emblem.rotation_euler = (math.radians(90), 0.0, math.radians(18))
    emblem.data.materials.append(gold)
    emblem.parent = root

    root.rotation_euler = (math.radians(-8), math.radians(-12), 0.0)
    scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)


render_diamond(os.path.join(OUT_DIR, "diamond_raw.png"))
render_tnt(os.path.join(OUT_DIR, "tnt_raw.png"))
render_strength_potion(os.path.join(OUT_DIR, "icon_strength_raw.png"))
print("Rendered 3 Blender RGBA props successfully.")
