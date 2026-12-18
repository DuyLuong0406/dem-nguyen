# Dựng quái low-poly cho Đêm Nguyên, màu nằm trong vertex color (game nhân thêm màu loại quái / tinh anh).
# Chạy: blender -b -P build_enemies.py -- <thư mục ra> [ảnh xem trước]
# Quy ước: khối cao ~1, tâm ở gốc (z từ -0.5 đến 0.5), mặt nhìn về -Y (vào Godot thành +Z).
import bpy, sys, math, os

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = args[0] if args else "."
PREVIEW = args[1] if len(args) > 1 else ""

def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()

def paint(o, rgb):
    me = o.data
    attr = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    for d in attr.data:
        d.color = (*rgb, 1.0)
    for p in me.polygons:
        p.use_smooth = False
    return o

def cyl(parts, rgb, r1, r2, depth, loc, verts=8, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    parts.append(paint(bpy.context.object, rgb))

def ball(parts, rgb, r, loc, scale=(1, 1, 1), seg=10, rings=6):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, radius=r, location=loc)
    o = bpy.context.object
    o.scale = scale
    parts.append(paint(o, rgb))

def box(parts, rgb, size, loc, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = size
    parts.append(paint(o, rgb))

WHITE = (0.95, 0.95, 0.97)
EYE = (0.02, 0.02, 0.04)
GLOW = (1.0, 1.0, 0.85)

def eyes(parts, z, y, gap=0.1, r=0.06, color=EYE):
    ball(parts, color, r, (-gap, y, z), seg=6, rings=4)
    ball(parts, color, r, (gap, y, z), seg=6, rings=4)

def build(kind):
    parts = []
    if kind == "ghost":   # Ma thường: tấm vải trắng trùm, đuôi rách, mắt đen
        ball(parts, WHITE, 0.34, (0, 0, 0.12), (1, 1, 1.1), 10, 7)
        cyl(parts, WHITE, 0.42, 0.3, 0.5, (0, 0, -0.2), 10)
        for i in range(5):   # mép vải rách
            a = i / 5 * math.tau
            cyl(parts, WHITE, 0.09, 0.0, 0.18, (math.cos(a) * 0.32, math.sin(a) * 0.32, -0.52), 4, (math.pi, 0, 0))
        eyes(parts, 0.18, -0.3, 0.11, 0.065)
        ball(parts, EYE, 0.05, (0, -0.31, 0.02), (1, 1, 1.4), 6, 4)   # miệng
        for sx in (-1, 1):   # tay giơ ra
            cyl(parts, WHITE, 0.08, 0.04, 0.3, (sx * 0.38, -0.1, 0.0), 6, (0.6, sx * 0.9, 0))
    elif kind == "wisp":   # Ma trơi: ngọn lửa xanh nhiều lớp, mặt nhỏ
        cyl(parts, (0.7, 1.0, 0.9), 0.3, 0.0, 0.85, (0, 0, 0.02), 7)
        cyl(parts, (0.4, 0.95, 0.8), 0.36, 0.05, 0.6, (0, 0, -0.1), 7, (0, 0, 0.4))
        ball(parts, (0.85, 1.0, 0.95), 0.26, (0, 0, -0.22), seg=8, rings=5)
        for i in range(3):
            a = i / 3 * math.tau + 0.5
            cyl(parts, (0.5, 1.0, 0.85), 0.1, 0.0, 0.35, (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.15), 5, (math.cos(a) * 0.4, math.sin(a) * 0.4, 0))
        eyes(parts, -0.15, -0.24, 0.08, 0.045)
    elif kind == "buffalo":   # Trâu ma: thân trâu đen, sừng cong, mắt đỏ
        DARK = (0.3, 0.27, 0.3)
        box(parts, DARK, (0.7, 1.0, 0.55), (0, 0.05, 0.0))
        box(parts, DARK, (0.5, 0.42, 0.42), (0, -0.6, 0.1))
        box(parts, (0.5, 0.45, 0.45), (0.3, 0.12, 0.2), (0, -0.82, 0.02))
        for sx in (-1, 1):
            cyl(parts, (0.9, 0.85, 0.75), 0.07, 0.01, 0.45, (sx * 0.38, -0.6, 0.36), 6, (0.3, sx * 1.2, 0))
            for sy in (-0.3, 0.38):
                cyl(parts, DARK, 0.09, 0.08, 0.3, (sx * 0.25, sy, -0.38), 6)
        eyes(parts, 0.17, -0.81, 0.15, 0.055, (1.0, 0.15, 0.1))
        cyl(parts, DARK, 0.05, 0.01, 0.35, (0, 0.6, 0.05), 5, (1.2, 0, 0))   # đuôi
    elif kind == "boss":   # Ma Chúa: áo choàng tím sẫm, sừng, vương miện vàng, mắt lửa
        ROBE = (0.55, 0.45, 0.6)
        cyl(parts, ROBE, 0.48, 0.22, 0.75, (0, 0, -0.12), 10)
        ball(parts, (0.85, 0.82, 0.88), 0.22, (0, -0.02, 0.36), seg=10, rings=7)
        cyl(parts, (1.0, 0.8, 0.3), 0.2, 0.22, 0.1, (0, -0.02, 0.52), 8)
        for i in range(5):
            a = i / 5 * math.tau
            cyl(parts, (1.0, 0.8, 0.3), 0.04, 0.0, 0.14, (math.cos(a) * 0.19, -0.02 + math.sin(a) * 0.19, 0.62), 4)
        for sx in (-1, 1):
            cyl(parts, (0.15, 0.1, 0.12), 0.06, 0.0, 0.3, (sx * 0.2, 0.0, 0.55), 6, (0, sx * 0.7, 0))
            box(parts, ROBE, (0.18, 0.4, 0.5), (sx * 0.45, -0.05, 0.05), (0, sx * 0.35, 0))   # vai áo choàng
            cyl(parts, (0.9, 0.85, 0.95), 0.06, 0.03, 0.4, (sx * 0.5, -0.15, -0.15), 6, (0.4, 0, 0))   # vuốt
        eyes(parts, 0.38, -0.2, 0.08, 0.05, (1.0, 0.3, 0.1))
        cyl(parts, (0.3, 0.1, 0.35), 0.5, 0.48, 0.06, (0, 0.05, -0.5), 10)
    elif kind == "drowned":   # Ma da: người chết đuối xanh rêu, tóc dài ướt rủ, tay vươn ra
        SKIN = (0.55, 0.75, 0.7)
        HAIR = (0.08, 0.12, 0.12)
        cyl(parts, SKIN, 0.3, 0.2, 0.7, (0, 0, -0.15), 8)
        ball(parts, SKIN, 0.2, (0, -0.02, 0.32), seg=8, rings=6)
        ball(parts, HAIR, 0.23, (0, 0.04, 0.36), (1, 1, 1.05), 8, 6)
        for i in range(7):   # tóc rủ xuống
            a = math.pi * (0.15 + 0.7 * i / 6)
            cyl(parts, HAIR, 0.06, 0.02, 0.6, (math.cos(a) * 0.2, 0.08 + math.sin(a) * 0.12, 0.05), 4)
        for sx in (-1, 1):   # tay dài vươn tới trước
            cyl(parts, SKIN, 0.06, 0.04, 0.55, (sx * 0.22, -0.32, 0.05), 6, (1.3, 0, 0))
        for i in range(4):   # rong rêu quấn
            a = i / 4 * math.tau
            cyl(parts, (0.2, 0.45, 0.25), 0.05, 0.0, 0.25, (math.cos(a) * 0.28, math.sin(a) * 0.28, -0.42), 4)
        eyes(parts, 0.32, -0.19, 0.07, 0.045, (0.85, 1.0, 0.9))
    elif kind == "fireghost":   # Ma lửa: đầu lâu bốc lửa cam, tàn lửa bay quanh
        cyl(parts, (1.0, 0.75, 0.2), 0.32, 0.0, 0.9, (0, 0, 0.05), 7)
        cyl(parts, (1.0, 0.45, 0.1), 0.38, 0.05, 0.6, (0, 0, -0.12), 7, (0, 0, 0.5))
        ball(parts, (0.95, 0.9, 0.8), 0.22, (0, -0.06, -0.08), seg=8, rings=6)
        box(parts, (0.95, 0.9, 0.8), (0.24, 0.16, 0.1), (0, -0.1, -0.27))
        eyes(parts, -0.05, -0.25, 0.08, 0.06, (0.15, 0.02, 0.0))
        for i in range(4):
            a = i / 4 * math.tau + 0.3
            ball(parts, (1.0, 0.6, 0.15), 0.06, (math.cos(a) * 0.42, math.sin(a) * 0.42, 0.1 + 0.1 * (i % 2)), seg=5, rings=3)
    elif kind == "jiangshi":   # Cương thi: áo quan triều xanh, mũ, bùa vàng trên trán, tay giơ thẳng
        ROBE = (0.25, 0.35, 0.55)
        box(parts, ROBE, (0.5, 0.36, 0.7), (0, 0, -0.12))
        box(parts, (0.15, 0.15, 0.2), (0.52, 0.38, 0.08), (0, 0, -0.46))
        ball(parts, (0.75, 0.85, 0.75), 0.18, (0, -0.02, 0.36), seg=8, rings=6)
        cyl(parts, (0.12, 0.12, 0.15), 0.2, 0.18, 0.12, (0, 0, 0.5), 8)
        box(parts, (0.12, 0.12, 0.15), (0.5, 0.08, 0.05), (0, 0, 0.45))
        box(parts, (1.0, 0.85, 0.25), (0.1, 0.02, 0.22), (0, -0.2, 0.34))   # lá bùa
        box(parts, (0.8, 0.1, 0.1), (0.04, 0.025, 0.14), (0, -0.215, 0.34))
        for sx in (-1, 1):
            box(parts, ROBE, (0.13, 0.5, 0.13), (sx * 0.2, -0.38, 0.15))
            box(parts, (0.75, 0.85, 0.75), (0.1, 0.1, 0.1), (sx * 0.2, -0.66, 0.15))
        eyes(parts, 0.38, -0.17, 0.07, 0.035, (0.9, 0.2, 0.15))
    elif kind == "bomber":   # Quỷ bộc: bụng phình đỏ có dây ngòi, sừng nhỏ, miệng cười
        RED = (0.85, 0.3, 0.2)
        ball(parts, RED, 0.42, (0, 0, -0.08), (1, 1, 0.95), 10, 7)
        ball(parts, (1.0, 0.75, 0.3), 0.25, (0, -0.25, -0.12), (1, 0.6, 1), 8, 5)   # bụng sáng
        for sx in (-1, 1):
            cyl(parts, (0.25, 0.15, 0.1), 0.06, 0.0, 0.2, (sx * 0.18, 0, 0.36), 5, (0, sx * 0.4, 0))
            cyl(parts, RED, 0.07, 0.05, 0.25, (sx * 0.3, 0, -0.45), 6)
        cyl(parts, (0.3, 0.25, 0.2), 0.03, 0.03, 0.3, (0, 0.05, 0.45), 4, (0.5, 0, 0))   # ngòi
        ball(parts, (1.0, 0.9, 0.4), 0.06, (0, 0.13, 0.58), seg=5, rings=3)
        eyes(parts, 0.15, -0.36, 0.12, 0.06, (1.0, 0.95, 0.4))
        box(parts, EYE, (0.25, 0.04, 0.05), (0, -0.4, 0.02))
    elif kind == "mirror":   # Ma gương: hồn mặc áo trắng ôm tấm gương tròn nứt
        cyl(parts, (0.85, 0.8, 0.95), 0.34, 0.15, 0.8, (0, 0.05, -0.1), 8)
        ball(parts, (0.9, 0.88, 1.0), 0.18, (0, 0.05, 0.38), seg=8, rings=6)
        cyl(parts, (0.75, 0.6, 0.3), 0.3, 0.3, 0.05, (0, -0.25, 0.0), 12, (math.pi / 2, 0, 0))   # khung gương
        cyl(parts, (0.7, 0.9, 1.0), 0.25, 0.25, 0.06, (0, -0.26, 0.0), 12, (math.pi / 2, 0, 0))   # mặt gương
        box(parts, (0.3, 0.4, 0.5), (0.02, 0.07, 0.36), (0.03, -0.3, 0.0), (0, 0.4, 0))   # vết nứt
        eyes(parts, 0.4, -0.12, 0.06, 0.035)
    elif kind == "waterboss":   # Thủy quái: rắn nước khổng lồ, vây lưng, râu dài, mắt vàng
        SCALE = (0.25, 0.5, 0.5)
        for i in range(4):   # thân uốn khúc nhô khỏi mặt nước
            ball(parts, SCALE, 0.3 - i * 0.04, (math.sin(i * 1.3) * 0.15, 0.15 + i * 0.25, -0.35 + i * 0.05), (1, 1.2, 0.9), 8, 6)
        cyl(parts, SCALE, 0.3, 0.22, 0.6, (0, -0.1, 0.0), 8, (0.5, 0, 0))   # cổ
        box(parts, SCALE, (0.42, 0.55, 0.3), (0, -0.35, 0.35))   # đầu
        box(parts, (0.6, 0.8, 0.7), (0.36, 0.3, 0.1), (0, -0.5, 0.22))   # hàm
        for i in range(4):   # vây lưng
            cyl(parts, (0.9, 0.6, 0.3), 0.1, 0.0, 0.3, (0, 0.05 + i * 0.22, 0.15 - i * 0.05), 4)
        for sx in (-1, 1):
            cyl(parts, (0.9, 0.85, 0.6), 0.03, 0.005, 0.6, (sx * 0.25, -0.65, 0.3), 4, (1.3, sx * 0.5, 0))   # râu
            cyl(parts, (0.95, 0.9, 0.8), 0.04, 0.0, 0.25, (sx * 0.12, -0.25, 0.55), 5, (-0.4, sx * 0.3, 0))   # sừng
        eyes(parts, 0.45, -0.58, 0.14, 0.06, (1.0, 0.85, 0.1))
        cyl(parts, (0.2, 0.4, 0.5), 0.55, 0.5, 0.06, (0, 0.1, -0.5), 12)   # vũng nước dưới chân
    elif kind == "fox":   # Hồ ly chín đuôi: thân cáo trắng cam, chín đuôi xòe quạt, lửa đầu đuôi
        FUR = (0.95, 0.75, 0.5)
        box(parts, FUR, (0.36, 0.7, 0.35), (0, 0.05, -0.15))
        box(parts, FUR, (0.3, 0.32, 0.28), (0, -0.4, 0.15))
        cyl(parts, (0.98, 0.95, 0.9), 0.1, 0.02, 0.22, (0, -0.62, 0.1), 5, (1.57, 0, 0))   # mõm
        for sx in (-1, 1):
            cyl(parts, FUR, 0.09, 0.0, 0.22, (sx * 0.1, -0.38, 0.38), 4)   # tai
            for sy in (-0.2, 0.3):
                cyl(parts, (0.98, 0.95, 0.9), 0.06, 0.05, 0.3, (sx * 0.13, sy, -0.42), 5)
        for i in range(9):   # chín đuôi xòe
            a = -1.1 + 2.2 * i / 8
            tip = (math.sin(a) * 0.55, 0.45 + math.cos(a) * 0.2, 0.25 + math.cos(a) * 0.3)
            cyl(parts, FUR, 0.07, 0.03, 0.6, ((tip[0]) * 0.55, 0.38, tip[2] * 0.6 - 0.05), 5, (-0.9, a, 0))
            ball(parts, (1.0, 0.95, 0.85), 0.07, tip, seg=5, rings=3)
        eyes(parts, 0.22, -0.56, 0.08, 0.035, (1.0, 0.3, 0.2))
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = kind
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    # vật liệu hiển thị vertex color (chỉ để xem trước trong Blender)
    m = bpy.data.materials.new(kind + "_vc")
    m.use_nodes = True
    vc = m.node_tree.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    m.node_tree.links.new(vc.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    o.data.materials.append(m)
    return o

KINDS = ["ghost", "wisp", "buffalo", "boss", "drowned", "fireghost", "jiangshi", "bomber", "mirror", "waterboss", "fox"]
os.makedirs(OUT, exist_ok=True)
for k in KINDS:
    clear()
    build(k)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, k + ".glb"), export_format="GLB", export_apply=True,
        export_vertex_color="ACTIVE", export_all_vertex_colors=True)
    print("EXPORTED", k)

if PREVIEW:
    clear()
    xs = {"ghost": -6.6, "wisp": -5.4, "buffalo": -4.0, "boss": -1.9, "drowned": 0.2, "fireghost": 1.3,
        "jiangshi": 2.4, "bomber": 3.5, "mirror": 4.6, "waterboss": 6.6, "fox": 9.2}
    sc_map = {"ghost": 1.0, "wisp": 0.8, "buffalo": 1.3, "boss": 2.0, "drowned": 1.0, "fireghost": 0.9,
        "jiangshi": 1.0, "bomber": 1.0, "mirror": 1.0, "waterboss": 2.2, "fox": 2.0}
    for k in KINDS:
        o = build(k)
        o.scale = (sc_map[k],) * 3
        o.location = (xs[k], 0, 0.5 * sc_map[k])
    bpy.ops.object.camera_add(location=(1.4, -19.0, 2.2), rotation=(math.radians(85), 0, 0))
    bpy.context.scene.camera = bpy.context.object
    bpy.context.object.data.lens = 38
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "VERTEX"
    sc.display.shading.show_cavity = True
    sc.display.shading.show_object_outline = True
    sc.render.resolution_x = 1800
    sc.render.resolution_y = 560
    sc.render.filepath = PREVIEW
    bpy.ops.render.render(write_still=True)
    print("PREVIEW", PREVIEW)
