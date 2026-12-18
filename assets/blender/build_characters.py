# Dựng 7 nhân vật low-poly cho Đêm Nguyên rồi xuất .glb (chạy: blender -b -P build_characters.py -- <thư mục ra>)
# Quy ước: cao ~2m, chân ở z=0, mặt nhìn về -Y (vào Godot thành +Z).
import bpy, sys, math, os

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."
PREVIEW = sys.argv[sys.argv.index("--") + 2] if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 2 else ""

def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for block in (bpy.data.meshes, bpy.data.materials):
        for b in list(block):
            if b.users == 0:
                block.remove(b)

MATS = {}
def mat(name, rgb, rough=0.8, emit=0.0):
    key = (name, rgb, emit)
    if key in MATS:
        return MATS[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = rough
    if emit > 0:
        bsdf.inputs["Emission Color"].default_value = (*rgb, 1)
        bsdf.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = (*rgb, 1)
    MATS[key] = m
    return m

def finish(obj, material, parts):
    obj.data.materials.append(material)
    for p in obj.data.polygons:
        p.use_smooth = False
    parts.append(obj)
    return obj

def cyl(parts, m, r1, r2, depth, loc, verts=8, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    return finish(bpy.context.object, m, parts)

def ball(parts, m, r, loc, scale=(1, 1, 1), seg=10, rings=6):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, radius=r, location=loc)
    o = bpy.context.object
    o.scale = scale
    return finish(o, m, parts)

def box(parts, m, size, loc, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = size
    return finish(o, m, parts)

SKIN = (0.93, 0.74, 0.58)
HAIR = (0.08, 0.06, 0.06)
PANTS = (0.12, 0.1, 0.12)
STRAW = (0.86, 0.74, 0.45)
RED = (0.75, 0.1, 0.06)
GOLD = (1.0, 0.75, 0.25)

def base_body(parts, robe, belt=RED, bulky=1.0):
    # chân, áo (thân hình nón cụt), thắt lưng, tay, đầu, tóc
    for sx in (-0.13, 0.13):
        cyl(parts, mat("pants", PANTS), 0.1, 0.09, 0.55, (sx, 0, 0.28), 6)
        box(parts, mat("shoe", (0.05, 0.04, 0.04)), (0.12, 0.2, 0.08), (sx, -0.03, 0.04))
    cyl(parts, mat("robe", robe), 0.42 * bulky, 0.26 * bulky, 0.85, (0, 0, 0.9), 8)
    cyl(parts, mat("robe_top", robe), 0.26 * bulky, 0.2, 0.22, (0, 0, 1.43), 8)
    cyl(parts, mat("belt", belt), 0.31 * bulky, 0.31 * bulky, 0.08, (0, 0, 1.12), 8)
    for sx in (-1, 1):
        cyl(parts, mat("sleeve", robe), 0.1 * bulky, 0.08 * bulky, 0.6, (sx * 0.33 * bulky, 0, 1.18), 6, (0, -sx * 0.22, 0))
        ball(parts, mat("skin", SKIN), 0.07, (sx * 0.4 * bulky, 0, 0.9), seg=6, rings=4)
    ball(parts, mat("skin", SKIN), 0.2, (0, 0, 1.72), seg=10, rings=7)
    ball(parts, mat("eye", (0.03, 0.03, 0.05)), 0.025, (-0.07, -0.18, 1.74), seg=6, rings=4)
    ball(parts, mat("eye", (0.03, 0.03, 0.05)), 0.025, (0.07, -0.18, 1.74), seg=6, rings=4)

def hair(parts, bun=True):
    ball(parts, mat("hair", HAIR), 0.21, (0, 0.03, 1.77), (1, 1, 0.85), seg=10, rings=6)
    if bun:
        ball(parts, mat("hair", HAIR), 0.09, (0, 0.17, 1.82), seg=8, rings=5)

def lantern(parts, loc):
    x, y, z = loc
    cyl(parts, mat("pole", (0.35, 0.22, 0.1)), 0.02, 0.02, 0.6, (x, y, z + 0.25), 5)
    ball(parts, mat("lantern", (1.0, 0.25, 0.1), 0.5, 2.5), 0.13, (x, y - 0.02, z - 0.1), (1, 1, 1.25), seg=8, rings=6)
    cyl(parts, mat("gold", GOLD, 0.4), 0.07, 0.07, 0.04, (x, y - 0.02, z + 0.06), 8)
    cyl(parts, mat("gold", GOLD, 0.4), 0.07, 0.07, 0.04, (x, y - 0.02, z - 0.26), 8)

def build(cid):
    parts = []
    if cid == "canh_dem":   # Người canh đêm: áo nâu, nón lá, đèn lồng
        base_body(parts, (0.42, 0.3, 0.2))
        hair(parts, False)
        cyl(parts, mat("straw", STRAW), 0.55, 0.02, 0.32, (0, 0, 2.0), 12)
        lantern(parts, (0.45, -0.1, 0.95))
    elif cid == "thay_phap":   # Thầy pháp: áo lam, khăn đóng đen, lá bùa
        base_body(parts, (0.2, 0.35, 0.7), GOLD)
        hair(parts, False)
        cyl(parts, mat("khan", (0.08, 0.08, 0.12)), 0.22, 0.22, 0.14, (0, 0, 1.9), 10)
        box(parts, mat("bua", (1.0, 0.85, 0.3), 0.6, 0.6), (0.14, 0.02, 0.22), (0.42, -0.12, 1.0), (0.3, 0, 0))
        box(parts, mat("chu_sa", RED), (0.03, 0.025, 0.15), (0.42, -0.135, 1.0), (0.3, 0, 0))
    elif cid == "vo_su":   # Võ sư: áo cam, khăn đỏ, côn
        base_body(parts, (0.9, 0.45, 0.2), RED, 1.2)
        hair(parts, True)
        cyl(parts, mat("headband", RED), 0.205, 0.205, 0.06, (0, 0, 1.8), 10)
        cyl(parts, mat("staff", (0.45, 0.3, 0.15)), 0.03, 0.03, 1.8, (0.52, -0.05, 1.0), 6)
    elif cid == "ba_dong":   # Bà đồng: áo tím, khăn vấn đỏ, quạt
        base_body(parts, (0.55, 0.25, 0.7), GOLD)
        hair(parts, False)
        cyl(parts, mat("khan_van", RED), 0.23, 0.2, 0.12, (0, 0, 1.88), 12)
        bpy.ops.mesh.primitive_circle_add(vertices=8, radius=0.22, fill_type="TRIFAN", location=(0.45, -0.12, 1.05), rotation=(math.pi / 2, 0, 0))
        finish(bpy.context.object, mat("fan", (0.95, 0.3, 0.2)), parts)
    elif cid == "thay_lang":   # Thầy lang: áo xanh lá, gùi thuốc
        base_body(parts, (0.3, 0.6, 0.35), (0.55, 0.35, 0.15))
        hair(parts, True)
        cyl(parts, mat("basket", (0.6, 0.45, 0.25)), 0.2, 0.15, 0.5, (0, 0.32, 1.25), 8)
        ball(parts, mat("herb", (0.3, 0.75, 0.3)), 0.12, (0, 0.32, 1.55), seg=6, rings=4)
    elif cid == "ong_tu":   # Ông từ: áo vàng nghệ, đầu hói, râu bạc, chuông
        base_body(parts, (0.9, 0.65, 0.25), RED)
        cyl(parts, mat("beard", (0.95, 0.95, 0.9)), 0.1, 0.01, 0.3, (0, -0.15, 1.5), 6, (math.pi, 0, 0))
        cyl(parts, mat("bell", GOLD, 0.3), 0.07, 0.12, 0.16, (0.45, -0.1, 0.85), 8)
    elif cid == "linh_canh":   # Lính canh: áo xám như giáp, nón chóp có tua đỏ, nỏ
        base_body(parts, (0.5, 0.5, 0.55), RED, 1.1)
        hair(parts, False)
        cyl(parts, mat("helm", (0.2, 0.2, 0.22), 0.5), 0.3, 0.02, 0.4, (0, 0, 2.0), 10)
        ball(parts, mat("tassel", RED), 0.06, (0, 0, 2.22), seg=6, rings=4)
        box(parts, mat("crossbow", (0.4, 0.27, 0.15)), (0.06, 0.55, 0.06), (0.45, -0.25, 1.0))
        box(parts, mat("bow", (0.3, 0.2, 0.12)), (0.5, 0.05, 0.05), (0.45, -0.5, 1.0))
    elif cid == "ngu_phu":   # Ngư phủ: áo xanh bạc màu, nón lá rộng vành, tù và đeo hông, mái chèo
        base_body(parts, (0.3, 0.5, 0.6), (0.55, 0.4, 0.2))
        hair(parts, False)
        cyl(parts, mat("straw", STRAW), 0.62, 0.02, 0.26, (0, 0, 1.98), 12)
        cyl(parts, mat("conch", (0.95, 0.85, 0.7)), 0.1, 0.02, 0.3, (-0.38, -0.08, 0.95), 6, (0, 1.2, 0.3))
        cyl(parts, mat("oar", (0.5, 0.35, 0.18)), 0.03, 0.03, 1.7, (0.5, 0.05, 1.0), 6, (0.15, 0, 0))
        box(parts, mat("oar", (0.5, 0.35, 0.18)), (0.16, 0.04, 0.4), (0.5, 0.08, 0.25))
    elif cid == "muc_dong":   # Mục đồng: áo nâu ngắn, nón nhỏ, sáo trúc, con quay đỏ
        base_body(parts, (0.55, 0.38, 0.2), (0.3, 0.55, 0.3), 0.9)
        hair(parts, True)
        cyl(parts, mat("straw", STRAW), 0.4, 0.02, 0.24, (0, 0, 1.97), 10)
        cyl(parts, mat("flute", (0.75, 0.7, 0.4)), 0.025, 0.025, 0.5, (-0.36, -0.12, 1.05), 6, (0, 1.4, 0))
        cyl(parts, mat("top", RED), 0.12, 0.01, 0.16, (0.42, -0.1, 0.86), 8)
    # gộp thành một khối
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = cid
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    return o

IDS = ["canh_dem", "thay_phap", "vo_su", "ba_dong", "thay_lang", "ong_tu", "linh_canh", "ngu_phu", "muc_dong"]
os.makedirs(OUT, exist_ok=True)
for cid in IDS:
    clear()
    MATS.clear()
    build(cid)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, cid + ".glb"), export_format="GLB", use_selection=False, export_apply=True)
    print("EXPORTED", cid)

if PREVIEW:
    clear()
    MATS.clear()
    for i, cid in enumerate(IDS):
        o = build(cid)
        o.location.x = (i - 4) * 1.1
    bpy.ops.object.camera_add(location=(0, -9.5, 2.6), rotation=(math.radians(84), 0, 0))
    cam = bpy.context.object
    cam.data.lens = 40
    bpy.context.scene.camera = cam
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "MATERIAL"
    sc.display.shading.show_cavity = True
    sc.display.shading.show_object_outline = True
    sc.render.resolution_x = 1400
    sc.render.resolution_y = 520
    sc.render.film_transparent = False
    sc.world.color = (0.08, 0.06, 0.1) if sc.world else None
    sc.render.filepath = PREVIEW
    bpy.ops.render.render(write_still=True)
    print("PREVIEW", PREVIEW)
