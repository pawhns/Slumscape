# Builds prop_pistol_a and prop_baggie_a, renders a review sheet, saves items_test.blend.
# The pistol paint here is the 2026-12-09 noise paint: after a rebuild, run tools/texture_bake/author_items.py
# to repaint and re-embed its flat textures (style fix 6c).
# Runs in its own temporary scene, so whatever .blend is open is left as it was.
import bpy, bmesh, math, random
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = r"C:\slumscape\assets\blender\items"
OUT = r"C:\Users\pawhn\AppData\Local\Temp\claude\s\268772735249\scratchpad"

prev_scene = bpy.context.window.scene
sc = bpy.data.scenes.new("items_test")
bpy.context.window.scene = sc
random.seed(7)


def mat(name, rgb, rough=0.7, metal=0.0, alpha=1.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    lin = [(c / 255 / 12.92) if c / 255 <= 0.04045 else ((c / 255 + 0.055) / 1.055) ** 2.4 for c in rgb]
    b.inputs["Base Color"].default_value = (*lin, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Alpha"].default_value = alpha
    if alpha < 1:
        m.surface_render_method = 'BLENDED'
    return m


rng = np.random.default_rng(7)


def tex(name, rgb, noise=7, blotch=10, paint=None, tile=.08, rough=0.8, metal=0.0, alpha=1.0):
    """Small hand-made texture, point sampled: blotches, grain, then optional detail."""
    n = 64
    a = np.empty((n, n, 4), np.float32)
    a[..., :3] = np.array(rgb, np.float32)
    a[..., :3] += np.repeat(np.repeat(rng.normal(0, blotch, (8, 8)), 8, 0), 8, 1)[..., None]
    a[..., :3] += rng.normal(0, noise, (n, n))[..., None]
    a[..., 3] = alpha * 255
    if paint:
        paint(a, n)
    img = bpy.data.images.new(name, n, n, alpha=True)
    img.pixels.foreach_set((np.clip(a, 0, 255) / 255).astype(np.float32).ravel())
    img.pack()
    m = mat(name, rgb, rough, metal, alpha)
    nt = m.node_tree
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = img
    t.interpolation = 'Closest'
    b = nt.nodes["Principled BSDF"]
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    if alpha < 1:
        nt.links.new(t.outputs["Alpha"], b.inputs["Alpha"])
    m["tile"] = tile
    return m


def scratches(count, light):
    def paint(a, n):
        for _ in range(count):
            x, y, ln = rng.integers(n), rng.integers(n), rng.integers(3, 12)
            a[y, np.arange(x, x + ln) % n, :3] += light
    return paint


def stipple(a, n):
    a[::3, ::3, :3] += 28
    a[1::3, 1::3, :3] -= 12


def leaves(a, n):
    for colour, count, size in (((52, 70, 28), 90, 3), ((128, 150, 62), 70, 2), ((176, 112, 40), 45, 1), ((196, 204, 150), 60, 1)):
        for _ in range(count):
            x, y = rng.integers(n - size), rng.integers(n - size)
            a[y:y + size, x:x + size + 1, :3] = colour


def glints(a, n):
    for x0, w in ((9, 3), (15, 1), (47, 2)):
        for y in range(n):
            x = (x0 + y // 5 + int(rng.integers(2))) % (n - w)
            a[y, x:x + w] = (240, 246, 250, 130)
    a[:3, :, 3] = a[-3:, :, 3] = a[:, :2, 3] = a[:, -2:, 3] = 120  # heat-sealed edges


def box_uv(bm, tile):
    uv = bm.loops.layers.uv.verify()
    bm.normal_update()
    for f in bm.faces:
        k = max(range(3), key=lambda i: abs(f.normal[i]))
        i, j = [x for x in range(3) if x != k]
        for lp in f.loops:
            lp[uv].uv = (lp.vert.co[i] / tile + .5, lp.vert.co[j] / tile)


def obj_from(bm, name, m):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    box_uv(bm, m.get("tile", .08))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    sc.collection.objects.link(o)
    return o


def prism(pts, w, m, y=0.0, bevel=0.0):
    """Side profile in XZ, extruded across Y."""
    bm = bmesh.new()
    a = [bm.verts.new((x, y - w / 2, z)) for x, z in pts]
    b = [bm.verts.new((x, y + w / 2, z)) for x, z in pts]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel:
        es = [e for e in bm.edges if abs(e.verts[0].co.y - e.verts[1].co.y) < 1e-6]
        bmesh.ops.bevel(bm, geom=es, offset=bevel, segments=1, affect='EDGES')
    return obj_from(bm, "part", m)


def bvh(o):
    bpy.context.view_layer.update()
    vs = [o.matrix_world @ v.co for v in o.data.vertices]
    return vs, BVHTree.FromPolygons(vs, [list(f.vertices) for f in o.data.polygons])


def floating(parts, gap=.0006):
    """Indices of parts that don't touch the first part, directly or through others."""
    t = [bvh(o) for o in parts]

    def touch(a, b):
        return bool(t[a][1].overlap(t[b][1])) or any(
            t[y][1].find_nearest(v, gap)[0] is not None for x, y in ((a, b), (b, a)) for v in t[x][0])
    seen, todo = {0}, [0]
    while todo:
        a = todo.pop()
        for b in range(len(parts)):
            if b not in seen and touch(a, b):
                seen.add(b)
                todo.append(b)
    return [i for i in range(len(parts)) if i not in seen]


def join(parts, name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.name = name
    o.data.name = name + "_mesh"
    return o


def tris(o):
    o.data.calc_loop_triangles()
    return len(o.data.loop_triangles)


# ---- pistol: Glock 17 proportions (202 x 139 x 30 mm), muzzle toward +X, no branding
slide = tex("gun_slide", (52, 54, 58), 5, 5, scratches(26, 34), rough=0.45, metal=0.4)
frame = tex("gun_frame", (36, 36, 37), 6, 4, scratches(10, 14))
grip = tex("gun_grip", (30, 30, 30), 4, 3, stipple, tile=.05, rough=0.95)
steel = tex("gun_steel", (112, 110, 104), 8, 10, scratches(20, 40), rough=0.35, metal=0.7)
bore = mat("gun_bore", (6, 6, 6), 1.0)

p = [
    # slab slide: flat top, square nose, only a small chamfer
    prism([(-.094, .100), (.092, .100), (.092, .122), (.088, .127), (-.094, .127)], .027, slide, bevel=.0018),
    # frame with the long dust cover running to the muzzle
    prism([(-.092, .087), (.088, .087), (.090, .100), (-.092, .100)], .026, frame, bevel=.001),
    # grip: raked back, finger grooves on the front strap, hooked beavertail
    prism([(-.090, .090), (-.032, .090), (-.035, .076), (-.043, .068), (-.040, .059), (-.048, .050), (-.046, .041),
           (-.054, .032), (-.052, .023), (-.062, .004), (-.103, .000), (-.092, .036), (-.088, .066), (-.091, .081),
           (-.101, .094), (-.092, .098)], .030, frame, bevel=.003),
    prism([(-.104, -.007), (-.060, -.003), (-.062, .004), (-.103, .000)], .031, frame, bevel=.001),  # mag floor plate
    prism([(-.050, .052), (.012, .052), (.012, .058), (-.050, .058)], .011, frame),  # guard bottom
    prism([(.008, .052), (.015, .054), (.014, .062), (.017, .068), (.016, .088), (.009, .088)], .011, frame),  # squared guard front
    prism([(-.015, .088), (-.008, .088), (-.012, .074), (-.009, .064), (-.015, .063), (-.019, .076)], .006, frame),  # trigger
    prism([(-.0125, .080), (-.0095, .080), (-.0095, .067), (-.0135, .071)], .0025, steel),  # trigger safety blade
    prism([(.079, .127), (.085, .127), (.084, .132), (.080, .132)], .004, frame),  # front sight
    prism([(-.010, .114), (.030, .114), (.030, .1274), (-.010, .1274)], .0008, bore, y=-.0136),  # ejection port gap
    prism([(-.008, .1155), (.028, .1155), (.028, .1274), (-.008, .1274)], .0012, steel, y=-.0137),  # barrel hood in the port
    prism([(-.010, .127), (.030, .127), (.030, .1278), (-.010, .1278)], .0125, steel, y=-.0052),
    prism([(-.040, .093), (-.016, .093), (-.018, .097), (-.040, .097)], .002, steel, y=.0136),  # slide stop
    prism([(.003, .092), (.012, .092), (.012, .096), (.003, .096)], .029, steel),  # takedown tabs
    prism([(-.095, .106), (-.093, .106), (-.093, .121), (-.095, .121)], .012, bore),  # rear slide plate
]
for x in (.040, .055, .070):  # accessory rail
    p.append(prism([(x, .0825), (x + .010, .0825), (x + .010, .087), (x, .087)], .022, frame))
for s in (-1, 1):
    p.append(prism([(-.081, .074), (-.047, .074), (-.067, .013), (-.093, .011)], .0016, grip, y=s * .0154))
    p.append(prism([(-.090, .127), (-.081, .127), (-.082, .134), (-.090, .134)], .006, frame, y=s * .0068))
    for i in range(6):
        x = -.087 + i * .0062
        p.append(prism([(x, .103), (x + .0026, .103), (x + .0046, .124), (x + .002, .124)], .0008, bore, y=s * .0137))
for r, m, x in ((.0068, steel, .0925), (.0045, bore, .0933)):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=r, radius2=r, depth=.003)
    o = obj_from(bm, "muzzle", m)
    o.rotation_euler.y = math.pi / 2
    o.location = (x, 0, .114)
    p.append(o)
gun_floating = floating(p)
gun = join(p, "prop_pistol_a")

# ---- baggie: zip bag of Green
plastic = tex("bag_plastic", (196, 208, 212), 4, 0, glints, tile=.080, rough=0.5, alpha=0.16)
zipper = mat("bag_zip", (190, 40, 45), 0.5)
bud_a = tex("bud_green", (92, 118, 46), 12, 14, leaves, tile=.026, rough=0.95)
bud_b = tex("bud_dark", (68, 92, 38), 12, 14, leaves, tile=.026, rough=0.95)
W, H, NX, NZ = .062, .080, 5, 7

bm = bmesh.new()
front = []
for s in (-1, 1):
    g = []
    for j in range(NZ + 1):
        row = []
        for i in range(NX + 1):
            u, v = i / NX, j / NZ
            edge = i in (0, NX) or j in (0, NZ)
            if edge and s == 1:  # the two sheets share the sealed seam
                row.append(front[j][i])
                continue
            puff = max(0, 1 - (2 * u - 1) ** 2) ** .5 * max(0, math.sin(math.pi * min(v / .8, 1))) ** .7
            wrinkle = 0 if edge else random.uniform(-.0008, .0008)
            row.append(bm.verts.new(((u - .5) * W * (1 - .06 * math.sin(math.pi * v)), s * (puff * (.0095 + wrinkle) + (0 if edge else .00025)), v * H)))
        g.append(row)
    if s == -1:
        front = g
    for j in range(NZ):
        for i in range(NX):
            bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
p = [obj_from(bm, "bag", plastic)]
for z in (.068, .0725):
    half = W / 2 * (1 - .06 * math.sin(math.pi * z / H))
    p.append(prism([(-half, z), (half, z), (half, z + .0022), (-half, z + .0022)], .0042, zipper))
shell = bvh(p[0])[1]


def half_depth(x, z):
    hit = shell.ray_cast(Vector((x, -1, z)), Vector((0, 1, 0)))[0]
    return None if hit is None else abs(hit.y)


buds = []
for k, (x, z) in enumerate([(-.0165, .0135), (.0005, .0125), (.017, .014), (-.0085, .0265), (.0085, .027), (.001, .040)]):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=.0092)
    spin = Matrix.Rotation(random.uniform(0, math.tau), 4, 'Y')
    bmesh.ops.transform(bm, matrix=spin, verts=bm.verts)
    for v in bm.verts:
        v.co *= random.uniform(.82, 1.12)
        v.co += Vector((x, 0, z))
        # squash each vertex to sit inside the plastic with a little air
        d = half_depth(v.co.x, v.co.z)
        assert d is not None, "bud vertex outside the bag outline"
        v.co.y *= min(1.0, max(d - .0012, .0003) / .0085)
    buds.append(obj_from(bm, "bud", bud_a if k % 2 else bud_b))
p += buds
# QC: no bud face may cross the plastic
bag_clips = sum(len(bvh(o)[1].overlap(shell)) for o in buds)
bag = join(p, "prop_baggie_a")
bag.location.x = .30

# ---- review renders: front, three-quarter, looking down from eye height
w = bpy.data.worlds.new("items_w")
sc.world = w
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (.22, .22, .23, 1)
for name, rot, e in (("key", (50, 0, 35), 3.0), ("fill", (65, 0, -60), 1.2), ("rim", (55, 0, 170), 2.0)):
    l = bpy.data.lights.new(name, 'SUN')
    l.energy = e
    o = bpy.data.objects.new(name, l)
    sc.collection.objects.link(o)
    o.rotation_euler = [math.radians(a) for a in rot]
cam = bpy.data.cameras.new("items_cam")
cam.lens = 85
cam.clip_start = .01
co = bpy.data.objects.new("items_cam", cam)
sc.collection.objects.link(co)
sc.camera = co
sc.render.engine = 'BLENDER_EEVEE'
sc.render.resolution_x, sc.render.resolution_y = 640, 480
sc.view_settings.view_transform = 'Standard'
bpy.context.view_layer.update()
rows = []
for obj, other, dist in ((gun, bag, .56), (bag, gun, .30)):
    obj.hide_render, other.hide_render = False, True
    c = sum((obj.matrix_world @ Vector(v) for v in obj.bound_box), Vector()) / 8
    row = []
    for i, (az, el) in enumerate(((0, 0), (38, 18), (15, 45), (180, 5), (90, 8), (-140, 30))):
        a, e = math.radians(az), math.radians(el)
        pos = c + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * dist
        co.location = pos
        co.rotation_euler = (c - pos).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = f"{OUT}\\{obj.name}_{i}.png"
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(sc.render.filepath)
        px = np.empty(640 * 480 * 4, dtype=np.float32)
        im.pixels.foreach_get(px)
        row.append(px.reshape(480, 640, 4))
        bpy.data.images.remove(im)
    rows += [np.concatenate(row[:3], axis=1), np.concatenate(row[3:], axis=1)]
gun.hide_render = bag.hide_render = False
img = bpy.data.images.new("sheet", 1920, 1920, alpha=True)
img.pixels.foreach_set(np.concatenate(rows[::-1], axis=0).ravel())  # image rows run bottom-up
img.filepath_raw = OUT + r"\items_review_3.png"
img.file_format = 'PNG'
img.save()
bpy.data.images.remove(img)

result = {"pistol_tris": tris(gun), "baggie_tris": tris(bag), "pistol_floating_parts": gun_floating, "bud_bag_intersections": bag_clips}
bpy.data.libraries.write(HERE + r"\items_test.blend", {sc}, fake_user=True)

# export: textures embedded, origin at the bottom centre like the street props
for o in (gun, bag):
    o.location = (0, 0, 0)
    co_ = [v.co for v in o.data.vertices]
    mid = lambda i: (min(c[i] for c in co_) + max(c[i] for c in co_)) / 2
    o.data.transform(Matrix.Translation((-mid(0), -mid(1), -min(c.z for c in co_))))
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f"C:/slumscape/game/assets/models/items/{o.name}.glb",
                              use_selection=True, use_active_scene=True)
bpy.context.window.scene = prev_scene
