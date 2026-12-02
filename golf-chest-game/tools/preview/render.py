"""Render a parts dump (from run.mjs) with Blender, as a preview of what Studio will show.

    python render.py <dump.json> <out.png> [--view front|top|side|iso|back] [--size 1280x720]
                     [--target x,y,z --dist d] [--no-labels]

Runs with the `bpy` module (pip install bpy) or inside Blender (blender -b -P render.py -- ...).
Roblox is Y-up with -Z as the front; Blender is Z-up, so (x, y, z) maps to (x, -z, y).
Studded faces get the default Roblox square stud texture as an overlay (colour x 2 x texture),
like the lihfolk-stud-voxel skill does.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
STUD_PNG = os.path.join(HERE, "roblox_square_studs.png")

argv = sys.argv
if "--" in argv:
    argv = argv[argv.index("--") + 1:]
else:
    argv = argv[1:]
dump_path, out_path = argv[0], argv[1]
opts = {"view": "iso", "size": "1280x720", "labels": True, "target": None, "dist": None, "fov": 40.0}
i = 2
while i < len(argv):
    a = argv[i]
    if a == "--view":
        opts["view"] = argv[i + 1]; i += 2
    elif a == "--size":
        opts["size"] = argv[i + 1]; i += 2
    elif a == "--target":
        opts["target"] = [float(v) for v in argv[i + 1].split(",")]; i += 2
    elif a == "--dist":
        opts["dist"] = float(argv[i + 1]); i += 2
    elif a == "--fov":
        opts["fov"] = float(argv[i + 1]); i += 2
    elif a == "--no-labels":
        opts["labels"] = False; i += 1
    else:
        i += 1

data = json.load(open(dump_path))

# --- scene reset --------------------------------------------------------------------
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
P = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # roblox -> blender
P_inv = P.inverted()


def rb_to_bl(v):
    return Vector((v[0], -v[2], v[1]))


# --- materials ----------------------------------------------------------------------
stud_img = bpy.data.images.load(STUD_PNG) if os.path.exists(STUD_PNG) else None
mat_cache = {}


def make_material(color, material, transparency, studded):
    key = (round(color[0], 3), round(color[1], 3), round(color[2], 3), material, round(transparency, 2), studded)
    if key in mat_cache:
        return mat_cache[key]
    m = bpy.data.materials.new(name=f"m{len(mat_cache)}")
    m.use_nodes = True
    nt = m.node_tree
    nodes, links = nt.nodes, nt.links
    bsdf = nodes.get("Principled BSDF")
    out = nodes.get("Material Output")
    # Roblox colours are sRGB; Blender wants linear
    lin = [c ** 2.2 for c in color]
    base = nodes.new("ShaderNodeRGB")
    base.outputs[0].default_value = (*lin, 1.0)
    col_socket = base.outputs[0]
    if studded and stud_img is not None:
        tc = nodes.new("ShaderNodeTexCoord")
        mp = nodes.new("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = (1 / 8.0, 1 / 8.0, 1 / 8.0)  # image = 8 x 8 studs
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = stud_img
        tex.projection = "BOX"
        tex.projection_blend = 0.0
        tex.image.colorspace_settings.name = "Non-Color"
        links.new(tc.outputs["Object"], mp.inputs["Vector"])
        links.new(mp.outputs["Vector"], tex.inputs["Vector"])
        mul = nodes.new("ShaderNodeMix")
        mul.data_type = "RGBA"
        mul.blend_type = "MULTIPLY"
        mul.inputs["Factor"].default_value = 1.0
        links.new(col_socket, mul.inputs[6])
        scale2 = nodes.new("ShaderNodeMath")
        scale2.operation = "MULTIPLY"
        scale2.inputs[1].default_value = 2.0
        links.new(tex.outputs["Color"], scale2.inputs[0])
        links.new(scale2.outputs[0], mul.inputs[7])
        col_socket = mul.outputs[2]
    links.new(col_socket, bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.55
    if material == "Neon":
        links.new(base.outputs[0], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 4.0
    elif material in ("Metal", "DiamondPlate", "Foil"):
        bsdf.inputs["Metallic"].default_value = 0.8
        bsdf.inputs["Roughness"].default_value = 0.3
    elif material in ("Glass", "Ice", "ForceField"):
        bsdf.inputs["Roughness"].default_value = 0.05
    alpha = 1.0 - transparency
    if material == "Glass":
        alpha = min(alpha, 0.55)
    if alpha < 0.999:
        bsdf.inputs["Alpha"].default_value = alpha
        try:
            m.surface_render_method = "BLENDED"
        except Exception:
            pass
        try:
            m.blend_method = "BLEND"
        except Exception:
            pass
    mat_cache[key] = m
    return m


# --- meshes -------------------------------------------------------------------------
def box_mesh(sx, sy, sz):
    hx, hy, hz = sx / 2, sy / 2, sz / 2
    v = [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz),
         (-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]
    f = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (0, 4, 7, 3)]
    return v, f


def wedge_mesh(sx, sy, sz):
    # Roblox WedgePart: full height at the back (+Z), slope down to the front (-Z)
    hx, hy, hz = sx / 2, sy / 2, sz / 2
    v = [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz), (-hx, hy, hz), (hx, hy, hz)]
    f = [(0, 1, 2, 3), (3, 2, 5, 4), (0, 4, 5, 1), (0, 3, 4), (1, 5, 2)]
    return v, f


def corner_wedge_mesh(sx, sy, sz):
    hx, hy, hz = sx / 2, sy / 2, sz / 2
    v = [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz), (hx, hy, -hz)]
    f = [(0, 1, 2, 3), (0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0)]
    return v, f


def cylinder_mesh(sx, sy, sz, n=20):
    # axis along X
    v, f = [], []
    hx = sx / 2
    for i in range(n):
        a = 2 * math.pi * i / n
        v.append((-hx, math.cos(a) * sy / 2, math.sin(a) * sz / 2))
        v.append((hx, math.cos(a) * sy / 2, math.sin(a) * sz / 2))
    for i in range(n):
        j = (i + 1) % n
        f.append((2 * i, 2 * j, 2 * j + 1, 2 * i + 1))
    f.append(tuple(2 * i for i in range(n))[::-1])
    f.append(tuple(2 * i + 1 for i in range(n)))
    return v, f


def ball_mesh(sx, sy, sz, rings=10, segs=16):
    v, f = [], []
    for r in range(rings + 1):
        th = math.pi * r / rings
        for s in range(segs):
            ph = 2 * math.pi * s / segs
            v.append((math.sin(th) * math.cos(ph) * sx / 2, math.cos(th) * sy / 2, math.sin(th) * math.sin(ph) * sz / 2))
    for r in range(rings):
        for s in range(segs):
            a = r * segs + s
            b = r * segs + (s + 1) % segs
            f.append((a, b, b + segs, a + segs))
    return v, f


meshes = {}
bmin = Vector((1e9, 1e9, 1e9))
bmax = Vector((-1e9, -1e9, -1e9))
coll = bpy.data.collections.new("parts")
scene.collection.children.link(coll)
for idx, p in enumerate(data["parts"]):
    sx, sy, sz = p["s"]
    sh = p["sh"]
    if sh == "Wedge":
        v, f = wedge_mesh(sx, sy, sz)
    elif sh == "CornerWedge":
        v, f = corner_wedge_mesh(sx, sy, sz)
    elif sh == "Cylinder":
        v, f = cylinder_mesh(sx, sy, sz)
    elif sh == "Ball":
        d = min(sx, sy, sz)
        v, f = ball_mesh(d, d, d)
    else:
        v, f = box_mesh(sx, sy, sz)
    # roblox local -> blender local
    v = [(x, -z, y) for (x, y, z) in v]
    me = bpy.data.meshes.new(f"p{idx}")
    me.from_pydata(v, [], f)
    me.update()
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(p["n"], me)
    c = p["cf"]
    M = Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1)))
    ob.matrix_world = P @ M @ P_inv
    studded = len(p["st"]) > 0
    if sh == "Block" and studded and len(p["st"]) < 6:
        # face order of box_mesh: Front(-Z), Back(+Z), Bottom, Top, Right, Left
        order = ["Front", "Back", "Bottom", "Top", "Right", "Left"]
        ob.data.materials.append(make_material(p["c"], p["m"], p["t"], False))
        ob.data.materials.append(make_material(p["c"], p["m"], p["t"], True))
        for fi, poly in enumerate(me.polygons):
            poly.material_index = 1 if order[fi] in p["st"] else 0
    else:
        ob.data.materials.append(make_material(p["c"], p["m"], p["t"], studded))
    if p["m"] == "Neon" or p["t"] > 0.3:
        ob.visible_shadow = False
    coll.objects.link(ob)
    if p["t"] < 0.95:
        for corner in v:
            w = ob.matrix_world @ Vector(corner)
            bmin = Vector((min(bmin[k], w[k]) for k in range(3)))
            bmax = Vector((max(bmax[k], w[k]) for k in range(3)))

center = (bmin + bmax) / 2
extent = (bmax - bmin).length

# --- labels (billboards, surface text, showcase names) ------------------------------
font = None
for cand in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",):
    if os.path.exists(cand):
        font = bpy.data.fonts.load(cand)


def text_mat(color):
    key = ("txt",) + tuple(round(c, 3) for c in color)
    if key in mat_cache:
        return mat_cache[key]
    m = bpy.data.materials.new("txt")
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    lin = [c ** 2.2 for c in color]
    bsdf.inputs["Base Color"].default_value = (*lin, 1)
    bsdf.inputs["Emission Color"].default_value = (*lin, 1)
    bsdf.inputs["Emission Strength"].default_value = 1.0
    mat_cache[key] = m
    return m


def add_text(text, loc, size, color, rot=None, face_camera=True, outline=True):
    cu = bpy.data.curves.new("t", "FONT")
    cu.body = text
    if font:
        cu.font = font
    cu.align_x = "CENTER"
    cu.align_y = "CENTER"
    cu.size = size
    cu.extrude = 0.02
    ob = bpy.data.objects.new("text", cu)
    ob.location = loc
    ob.data.materials.append(text_mat(color))
    coll.objects.link(ob)
    if rot is not None:
        ob.matrix_world = rot
        ob.location = loc
    labels.append(ob)
    if outline:
        cu2 = cu.copy()
        cu2.offset = size * 0.06
        cu2.extrude = 0.01
        ob2 = bpy.data.objects.new("text_outline", cu2)
        ob2.data.materials.clear()
        ob2.data.materials.append(text_mat((0.08, 0.08, 0.12)))
        ob2.location = loc
        if rot is not None:
            ob2.matrix_world = rot
            ob2.location = loc
        coll.objects.link(ob2)
        labels.append(ob2)
        outlines.append((ob, ob2))
    return ob


labels, outlines = [], []
FACE_NORMALS = {"Front": (0, 0, -1), "Back": (0, 0, 1), "Top": (0, 1, 0), "Bottom": (0, -1, 0), "Left": (-1, 0, 0), "Right": (1, 0, 0)}
if opts["labels"]:
    for g in data.get("guis", []):
        c = g["cf"]
        M = Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1)))
        lines = g["lines"]
        if not lines:
            continue
        if g["k"] == "BillboardGui":
            w, h = g["wh"]
            base = M.to_translation()
            off = g["off"]
            pos_rb = Vector((base[0] + off[0], base[1] + off[1], base[2] + off[2]))
            total = sum(l["h"] for l in lines) or 1
            y = h / 2
            for l in lines:
                lh = h * l["h"] / total
                y -= lh / 2
                p = rb_to_bl((pos_rb[0], pos_rb[1] + y, pos_rb[2]))
                size = min(lh * 0.9, w / max(1, len(l["text"])) * 1.6)
                add_text(l["text"], p, size, l["c"])
                y -= lh / 2
        else:
            n = Vector(FACE_NORMALS.get(g["face"], (0, 0, -1)))
            ps = g["ps"]
            half = abs(n[0]) * ps[0] / 2 + abs(n[1]) * ps[1] / 2 + abs(n[2]) * ps[2] / 2
            local = n * (half + 0.06)
            world_rb = M @ local
            p = rb_to_bl(world_rb)
            # face size (the two axes that are not the normal)
            dims = [ps[k] for k in range(3) if abs(n[k]) < 0.5]
            fw, fh = (dims + [2, 2])[:2]
            if abs(n[1]) > 0.5:
                fw, fh = ps[0], ps[2]
            nrm_world = (M.to_3x3() @ n)
            nb = rb_to_bl(nrm_world).normalized()
            up = Vector((0, 0, 1)) if abs(nb.z) < 0.9 else rb_to_bl(M.to_3x3() @ Vector((0, 0, -1))).normalized()
            right = up.cross(nb).normalized()
            up = nb.cross(right).normalized()
            R = Matrix((right, up, nb)).transposed().to_4x4()
            total = sum(l["h"] for l in lines) or 1
            y = fh / 2
            for l in lines:
                lh = fh * l["h"] / total
                y -= lh / 2
                pp = p + up * y
                size = min(lh * 0.8, fw / max(1, len(l["text"])) * 1.5)
                add_text(l["text"], pp, size, l["c"], rot=R)
                y -= lh / 2
    for lab in data.get("labels", []):
        add_text(lab["text"], rb_to_bl(lab["p"]), 1.6, (1, 1, 1))

# --- camera, light, world -----------------------------------------------------------
target = Vector(opts["target"]) if opts["target"] else center
if opts["target"]:
    target = rb_to_bl(opts["target"])
view = opts["view"]
dirs = {
    "iso": Vector((0.75, 1.0, 0.75)),  # front-right-above (roblox front = blender +Y)
    "front": Vector((0.0, 1.0, 0.25)),
    "side": Vector((1.0, 0.0, 0.25)),
    "back": Vector((-0.4, -1.0, 0.5)),
    "top": Vector((0.0, 0.25, 1.0)),
    "low": Vector((0.3, 1.0, 0.12)),
}
d = dirs.get(view, dirs["iso"]).normalized()
w, h = [int(x) for x in opts["size"].split("x")]
fov = math.radians(opts["fov"])
dist = opts["dist"] or (extent / 2) / math.tan(fov / 2) * 1.05 + 2
cam_data = bpy.data.cameras.new("cam")
cam_data.angle = fov
cam_data.clip_end = 20000
cam = bpy.data.objects.new("cam", cam_data)
scene.collection.objects.link(cam)
cam.location = target + d * dist
cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
scene.camera = cam

# billboards face the camera
for ob in labels:
    if ob.name.startswith("text") and ob.matrix_world.to_3x3().is_identity:
        pass
cam_rot = cam.matrix_world.to_3x3()
for ob in labels:
    m3 = ob.matrix_world.to_3x3()
    if abs(m3.determinant() - 1) < 1e-3 and (m3 - Matrix.Identity(3)).median_scale < 1e-6 if hasattr(m3, "median_scale") else True:
        pass
for ob in labels:
    # surface texts already have a rotation; plain ones look at the camera
    if ob.rotation_mode and ob.matrix_world.to_3x3() == Matrix.Identity(3):
        ob.rotation_euler = cam.rotation_euler
for a, b in outlines:
    b.location = a.location - (cam.location - a.location).normalized() * 0.03

sun_data = bpy.data.lights.new("sun", "SUN")
sun_data.energy = 3.2
sun_data.angle = math.radians(8)
sun = bpy.data.objects.new("sun", sun_data)
sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(30))
scene.collection.objects.link(sun)
fill_data = bpy.data.lights.new("fill", "SUN")
fill_data.energy = 0.8
fill = bpy.data.objects.new("fill", fill_data)
fill.rotation_euler = (math.radians(60), 0, math.radians(200))
scene.collection.objects.link(fill)

world = bpy.data.worlds.new("w")
world.use_nodes = True
bg = world.node_tree.nodes.get("Background")
bg.inputs[0].default_value = (0.35, 0.62, 0.95, 1)
bg.inputs[1].default_value = 0.9
scene.world = world

# --- render -------------------------------------------------------------------------
engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in engines else ("BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else "CYCLES")
if os.environ.get("PREVIEW_ENGINE"):
    engine = os.environ["PREVIEW_ENGINE"]
scene.render.engine = engine
if engine == "CYCLES":
    scene.cycles.samples = int(os.environ.get("PREVIEW_SAMPLES", "24"))
    scene.cycles.use_denoising = True
    scene.cycles.device = "CPU"
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x = w
scene.render.resolution_y = h
scene.render.filepath = out_path
scene.render.image_settings.file_format = "PNG"
bpy.ops.render.render(write_still=True)
print("rendered", out_path, "engine", engine, "parts", len(data["parts"]))
