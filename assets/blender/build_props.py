# Dựng cảnh vật low-poly trong trận cho Đêm Nguyên (màu nằm trong vertex color).
# Chạy: blender -b --factory-startup -P build_props.py -- <thư mục ra> [ảnh xem trước]
# Quy ước: gốc tọa độ ở mặt đất (z = 0), đơn vị mét. Người chơi cao khoảng 2.
import bpy, sys, math, os, random

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = args[0] if args else "."
PREVIEW = args[1] if len(args) > 1 else ""

def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()

def paint(o, rgb, jitter=0.0):
    me = o.data
    attr = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    for p in me.polygons:
        p.use_smooth = False
        k = 1.0 + random.uniform(-jitter, jitter)   # mỗi mặt lệch màu chút cho đỡ phẳng
        for li in p.loop_indices:
            attr.data[li].color = (min(rgb[0] * k, 1), min(rgb[1] * k, 1), min(rgb[2] * k, 1), 1.0)
    return o

def cyl(parts, rgb, r1, r2, depth, loc, verts=8, rot=(0, 0, 0), j=0.08):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    parts.append(paint(bpy.context.object, rgb, j))

def ball(parts, rgb, r, loc, scale=(1, 1, 1), seg=8, rings=5, j=0.1):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, radius=r, location=loc)
    o = bpy.context.object
    o.scale = scale
    parts.append(paint(o, rgb, j))

def ico(parts, rgb, r, loc, scale=(1, 1, 1), sub=1, j=0.12):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=r, location=loc)
    o = bpy.context.object
    o.scale = scale
    o.rotation_euler = (random.uniform(0, 3), random.uniform(0, 3), random.uniform(0, 3))
    parts.append(paint(o, rgb, j))

def box(parts, rgb, size, loc, rot=(0, 0, 0), j=0.06):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = size
    parts.append(paint(o, rgb, j))

BARK = (0.36, 0.25, 0.17)
LEAF = (0.17, 0.33, 0.2)
LEAF2 = (0.22, 0.4, 0.22)
STONE = (0.47, 0.47, 0.5)
MOSS = (0.3, 0.4, 0.28)
WOOD = (0.45, 0.3, 0.18)
RED = (0.62, 0.14, 0.1)
TILE = (0.45, 0.2, 0.15)
STRAW = (0.78, 0.65, 0.35)
EARTH = (0.33, 0.25, 0.18)
GOLD = (0.95, 0.75, 0.3)
EMBER = (1.0, 0.45, 0.15)

def roof(parts, rgb, w, d, h, z):
    # Mái cong kiểu đình: 2 mái dốc + đầu đao cong vểnh ở 4 góc
    for s in (-1, 1):
        box(parts, rgb, (w, d * 0.58, 0.08), (0, s * d * 0.25, z + h * 0.5), (s * -0.62, 0, 0))
    box(parts, rgb, (w * 1.02, 0.12, 0.12), (0, 0, z + h * 0.95))
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(parts, rgb, 0.07, 0.02, 0.45, (sx * w * 0.5, sy * d * 0.5, z + 0.12), 5, (sy * 0.9, sx * -0.9, 0))

def build(kind):
    random.seed(hash(kind) & 0xffff)
    parts = []
    if kind == "pine":   # cây thông: 3 tầng tán nón, thân nâu
        cyl(parts, BARK, 0.24, 0.16, 1.4, (0, 0, 0.7), 7)
        for i, (r, h, z) in enumerate([(1.25, 1.5, 1.6), (1.0, 1.3, 2.4), (0.7, 1.2, 3.15)]):
            cyl(parts, LEAF if i % 2 == 0 else LEAF2, r, 0.05, h, (0, 0, z), 8, (0, 0, i * 0.4), 0.12)
    elif kind == "bamboo":   # bụi tre: nhiều thân cao, đốt sáng, ngọn lá
        for i in range(9):
            a = random.uniform(0, math.tau)
            d = random.uniform(0.1, 0.6)
            h = random.uniform(3.0, 4.6)
            tilt = (random.uniform(-0.15, 0.15), random.uniform(-0.15, 0.15), 0)
            x, y = math.cos(a) * d, math.sin(a) * d
            ax = (math.cos(tilt[0]) * math.sin(tilt[1]), -math.sin(tilt[0]), math.cos(tilt[0]) * math.cos(tilt[1]))   # trục thân sau khi nghiêng
            at = lambda L: (x + ax[0] * L, y + ax[1] * L, ax[2] * L)
            cyl(parts, (0.42, 0.55, 0.25), 0.07, 0.05, h, at(h / 2), 6, tilt)
            for k in range(1, int(h / 0.7)):
                cyl(parts, (0.6, 0.68, 0.32), 0.085, 0.085, 0.05, at(k * 0.7), 6, tilt)
            for k in range(3):
                la = random.uniform(0, math.tau)
                tp = at(h - 0.2 - k * 0.45)
                ico(parts, LEAF2, 0.35, (tp[0] + math.cos(la) * 0.3, tp[1] + math.sin(la) * 0.3, tp[2]), (1.4, 0.6, 0.35))
    elif kind == "banyan":   # cây đa: thân to, rễ phụ rủ xuống, tán rộng nhiều cụm
        cyl(parts, BARK, 0.6, 0.4, 2.4, (0, 0, 1.2), 9)
        for i in range(6):
            a = i / 6 * math.tau + 0.3
            cyl(parts, BARK, 0.18, 0.05, 1.0, (math.cos(a) * 0.55, math.sin(a) * 0.55, 0.3), 5, (math.sin(a) * 0.7, -math.cos(a) * 0.7, 0))
        for i in range(4):
            a = i / 4 * math.tau
            cyl(parts, BARK, 0.15, 0.25, 1.4, (math.cos(a) * 0.7, math.sin(a) * 0.7, 2.6), 6, (math.sin(a) * -0.9, math.cos(a) * 0.9, 0))
        for i in range(8):
            a = i / 8 * math.tau
            d = 1.5 if i % 2 else 1.2
            ico(parts, LEAF if i % 2 else LEAF2, 1.0, (math.cos(a) * d, math.sin(a) * d, 3.3 + (i % 3) * 0.2), (1.2, 1.2, 0.7))
        ico(parts, LEAF2, 1.3, (0, 0, 3.9), (1.3, 1.3, 0.7))
        for i in range(10):   # rễ phụ rủ từ tán
            a = random.uniform(0, math.tau)
            d = random.uniform(1.2, 2.1)
            cyl(parts, (0.4, 0.3, 0.2), 0.03, 0.03, 2.2, (math.cos(a) * d, math.sin(a) * d, 2.0), 4)
    elif kind == "rock":
        ico(parts, STONE, 1.0, (0, 0, 0.35), (1.0, 0.85, 0.7), 1)
        ico(parts, STONE, 0.55, (0.7, 0.3, 0.2), (1.0, 0.9, 0.7), 1)
        ico(parts, MOSS, 0.6, (-0.1, 0.05, 0.75), (1.1, 0.9, 0.3), 1)
    elif kind == "grave":   # mộ đất: nấm mộ, bia đá, bát hương có nén nhang
        ball(parts, EARTH, 0.8, (0, 0.35, 0.0), (0.9, 1.3, 0.55), 8, 5)
        box(parts, (0.6, 0.6, 0.58), (0.7, 0.18, 1.0), (0, -0.75, 0.5))
        cyl(parts, (0.6, 0.6, 0.58), 0.35, 0.35, 0.18, (0, -0.75, 1.0), 8, (math.pi / 2, 0, 0))
        box(parts, (0.3, 0.3, 0.3), (0.4, 0.02, 0.5), (0, -0.85, 0.55))
        cyl(parts, (0.55, 0.35, 0.2), 0.12, 0.1, 0.14, (0, -1.05, 0.07), 7)
        for dx in (-0.04, 0.0, 0.04):
            cyl(parts, (0.7, 0.2, 0.15), 0.01, 0.01, 0.35, (dx, -1.05, 0.3), 4)
            ball(parts, EMBER, 0.025, (dx, -1.05, 0.48), seg=4, rings=3)
    elif kind == "well":   # giếng làng: thành đá tròn, nóc gỗ, gáo dừa
        for i in range(12):
            a = i / 12 * math.tau
            box(parts, STONE, (0.42, 0.28, 0.7), (math.cos(a) * 0.75, math.sin(a) * 0.75, 0.35), (0, 0, a + math.pi / 2), 0.15)
        cyl(parts, (0.05, 0.08, 0.14), 0.62, 0.62, 0.05, (0, 0, 0.55), 12)
        for sx in (-1, 1):
            box(parts, WOOD, (0.12, 0.12, 1.7), (sx * 0.85, 0, 0.85))
        box(parts, WOOD, (1.9, 0.1, 0.1), (0, 0, 1.55))
        roof(parts, TILE, 2.0, 1.2, 0.45, 1.65)
        cyl(parts, (0.5, 0.35, 0.2), 0.13, 0.1, 0.12, (0.3, 0, 0.95), 7)
    elif kind == "shrine":   # miếu nhỏ ven đường: bệ đá, cột đỏ, mái ngói cong, đèn nhang
        box(parts, STONE, (1.6, 1.3, 0.35), (0, 0, 0.17))
        box(parts, (0.85, 0.8, 0.7), (1.1, 0.9, 0.9), (0, 0.05, 0.8))
        for sx in (-1, 1):
            for sy in (-1, 1):
                cyl(parts, RED, 0.07, 0.07, 1.1, (sx * 0.62, sy * 0.5, 0.9), 6)
        box(parts, (0.1, 0.06, 0.06), (0.5, 0.05, 0.55), (0, -0.43, 0.82))
        ball(parts, GOLD, 0.09, (0, -0.47, 0.82), seg=6, rings=4)
        roof(parts, TILE, 1.8, 1.5, 0.55, 1.4)
        box(parts, GOLD, (0.12, 0.12, 0.22), (0, 0, 2.05))
    elif kind == "haystack":   # đụn rơm
        cyl(parts, STRAW, 0.9, 0.5, 1.1, (0, 0, 0.55), 10, j=0.12)
        cyl(parts, STRAW, 0.55, 0.05, 0.8, (0, 0, 1.5), 10, j=0.12)
        cyl(parts, WOOD, 0.05, 0.05, 0.6, (0, 0, 2.0), 5)
    elif kind == "lantern":   # đèn đá có ngọn lửa ma
        box(parts, STONE, (0.6, 0.6, 0.15), (0, 0, 0.07))
        cyl(parts, STONE, 0.14, 0.14, 0.8, (0, 0, 0.55), 6)
        box(parts, STONE, (0.55, 0.55, 0.1), (0, 0, 0.98))
        for sx in (-1, 1):
            for sy in (-1, 1):
                box(parts, STONE, (0.08, 0.08, 0.35), (sx * 0.2, sy * 0.2, 1.2))
        ball(parts, (0.6, 0.95, 1.0), 0.13, (0, 0, 1.2), seg=6, rings=4, j=0)
        cyl(parts, STONE, 0.45, 0.05, 0.35, (0, 0, 1.55), 4, (0, 0, math.pi / 4))
    elif kind == "house":   # nhà tranh: tường đất, cột gỗ, mái rơm dày, cửa, hiên
        box(parts, (0.62, 0.5, 0.36), (3.2, 2.2, 1.6), (0, 0, 0.8))
        for sx in (-1, 1):
            for sy in (-1, 1):
                cyl(parts, WOOD, 0.08, 0.08, 1.9, (sx * 1.65, sy * 1.15, 0.95), 6)
        box(parts, (0.2, 0.13, 0.08), (0.7, 0.05, 1.1), (0, -1.12, 0.55))
        for sx in (-1, 1):
            box(parts, (0.95, 0.75, 0.35), (0.45, 0.05, 0.4), (sx * 1.0, -1.12, 1.0))
        for s in (-1, 1):
            box(parts, STRAW, (3.9, 1.75, 0.3), (0, s * 0.78, 2.15), (s * -0.62, 0, 0), 0.1)
        box(parts, (0.7, 0.6, 0.3), (4.0, 0.3, 0.25), (0, 0, 2.7))
        box(parts, (0.5, 0.4, 0.3), (3.4, 0.9, 0.12), (0, -1.6, 0.06))
    elif kind == "gate":   # cổng làng: hai trụ gạch, mái ngói cong, biển đỏ
        for sx in (-1, 1):
            box(parts, (0.7, 0.62, 0.5), (0.6, 0.6, 3.0), (sx * 1.6, 0, 1.5))
            box(parts, TILE, (0.8, 0.8, 0.2), (sx * 1.6, 0, 3.1))
            ball(parts, GOLD, 0.15, (sx * 1.6, 0, 3.35), seg=6, rings=4)
        box(parts, (0.7, 0.62, 0.5), (2.7, 0.5, 0.7), (0, 0, 2.6))
        box(parts, RED, (1.4, 0.06, 0.45), (0, -0.27, 2.6))
        box(parts, GOLD, (1.1, 0.07, 0.08), (0, -0.29, 2.6))
        roof(parts, TILE, 3.4, 1.2, 0.5, 2.95)
    elif kind == "fence":   # hàng rào tre: cọc tre và 2 thanh ngang, dài 2
        for i in range(7):
            h = random.uniform(1.1, 1.4)
            cyl(parts, (0.55, 0.62, 0.3), 0.05, 0.04, h, (-0.9 + i * 0.3, 0, h / 2), 5)
        for z in (0.4, 0.9):
            cyl(parts, (0.48, 0.52, 0.26), 0.03, 0.03, 2.0, (0, 0.05, z), 5, (0, math.pi / 2, 0))
    elif kind == "paddy":   # thửa ruộng 6x6: bờ đất, nước, khóm lúa xếp hàng
        box(parts, (0.18, 0.3, 0.3), (6.0, 6.0, 0.05), (0, 0, 0.03), j=0.02)
        for s in (-1, 1):
            box(parts, EARTH, (6.3, 0.35, 0.22), (0, s * 3.0, 0.1))
            box(parts, EARTH, (0.35, 6.3, 0.22), (s * 3.0, 0, 0.1))
        for ix in range(8):
            for iy in range(8):
                cyl(parts, (0.45, 0.65, 0.25) if (ix + iy) % 3 else (0.55, 0.7, 0.28), 0.12, 0.02, 0.5,
                    (-2.45 + ix * 0.7 + random.uniform(-0.05, 0.05), -2.45 + iy * 0.7, 0.28), 4, j=0.1)
    elif kind == "dinh":   # đình làng: nền đá, nhiều cột đỏ, mái lớn 2 tầng
        box(parts, STONE, (6.0, 4.0, 0.5), (0, 0, 0.25))
        for ix in range(4):
            for sy in (-1, 1):
                cyl(parts, RED, 0.14, 0.14, 2.2, (-2.4 + ix * 1.6, sy * 1.6, 1.6), 8)
        box(parts, (0.4, 0.15, 0.1), (4.6, 2.6, 1.8), (0, 0.2, 1.4))
        roof(parts, TILE, 6.8, 4.6, 1.0, 2.6)
        roof(parts, TILE, 4.0, 2.6, 0.7, 3.5)
        box(parts, GOLD, (0.5, 0.15, 0.3), (0, 0, 4.25))
        for sx in (-1, 1):
            cyl(parts, GOLD, 0.06, 0.0, 0.5, (sx * 2.2, 0, 4.3), 5, (0, sx * 0.6, 0))
    elif kind == "hedge_bamboo":   # khóm tre dày làm ranh giới (dày và cao hơn bụi tre thường)
        for i in range(16):
            a = random.uniform(0, math.tau)
            d = random.uniform(0.0, 1.1)
            h = random.uniform(4.0, 6.0)
            x, y = math.cos(a) * d, math.sin(a) * d
            cyl(parts, (0.4, 0.52, 0.24), 0.08, 0.05, h, (x, y, h / 2), 5)
            for k in range(3):
                la = random.uniform(0, math.tau)
                ico(parts, LEAF2 if k % 2 else LEAF, 0.6, (x + math.cos(la) * 0.4, y + math.sin(la) * 0.4, h - 0.3 - k * 0.6), (1.4, 0.8, 0.45))
    elif kind == "grass":   # khóm cỏ: vài lá mảnh xòe ra
        for i in range(7):
            a = i / 7 * math.tau + random.uniform(-0.3, 0.3)
            h = random.uniform(0.35, 0.6)
            cyl(parts, (0.26, 0.42, 0.22) if i % 2 else (0.32, 0.5, 0.25), 0.04, 0.0, h, (math.cos(a) * 0.08, math.sin(a) * 0.08, h / 2), 3,
                (math.sin(a) * 0.45, -math.cos(a) * 0.45, 0), 0.1)
    elif kind == "flowers":   # khóm hoa dại: thân xanh, bông trắng/vàng/tím
        cols = [(0.95, 0.95, 0.85), (1.0, 0.85, 0.35), (0.75, 0.55, 0.95), (1.0, 0.6, 0.7)]
        for i in range(6):
            a = random.uniform(0, math.tau)
            d = random.uniform(0.0, 0.3)
            h = random.uniform(0.25, 0.45)
            x, y = math.cos(a) * d, math.sin(a) * d
            cyl(parts, (0.3, 0.48, 0.24), 0.015, 0.015, h, (x, y, h / 2), 3)
            ball(parts, cols[i % 4], 0.06, (x, y, h), (1, 1, 0.6), 6, 3, 0.05)
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = kind
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)   # gốc về mặt đất (game chỉ lấy mesh)
    m = bpy.data.materials.new(kind + "_vc")
    m.use_nodes = True
    vc = m.node_tree.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    m.node_tree.links.new(vc.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    o.data.materials.append(m)
    return o

KINDS = ["pine", "bamboo", "banyan", "rock", "grave", "well", "shrine", "haystack", "lantern",
         "house", "gate", "fence", "paddy", "dinh", "hedge_bamboo", "grass", "flowers"]
os.makedirs(OUT, exist_ok=True)
for k in KINDS:
    clear()
    build(k)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, k + ".glb"), export_format="GLB", export_apply=True,
        export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_yup=True)
    print("EXPORTED", k)

if PREVIEW:
    clear()
    for i, k in enumerate(KINDS):
        o = build(k)
        o.location = ((i % 5) * 7.0 - 14.0, (i // 5) * 8.0, 0)
    bpy.ops.object.camera_add(location=(0, -24, 13), rotation=(math.radians(62), 0, 0))
    bpy.context.scene.camera = bpy.context.object
    bpy.context.object.data.lens = 32
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "VERTEX"
    sc.display.shading.show_cavity = True
    sc.display.shading.show_object_outline = True
    sc.render.resolution_x = 1400
    sc.render.resolution_y = 700
    sc.render.filepath = PREVIEW
    bpy.ops.render.render(write_still=True)
    print("PREVIEW", PREVIEW)
