# Dựng hình các vũ khí cho Đêm Nguyên (màu trong vertex color).
# Chạy: blender -b --factory-startup -P build_weapons.py -- <thư mục ra> [ảnh xem trước]
# Quy ước: tâm ở gốc tọa độ, mũi/hướng bay là +Y của Blender (vào Godot thành -Z, đúng hướng look_at), trên là +Z.
import bpy, sys, math, os, random

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = args[0] if args else "."
PREVIEW = args[1] if len(args) > 1 else ""

def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()

REMAP = {}   # bản tiến hóa: đổi màu theo bảng này

def paint(o, rgb, jitter=0.0):
    rgb = REMAP.get(tuple(rgb), rgb)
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


RED = (0.8, 0.12, 0.08)
DRED = (0.5, 0.06, 0.05)
GOLD = (0.98, 0.76, 0.28)
BRONZE = (0.72, 0.48, 0.22)
DBRONZE = (0.38, 0.24, 0.12)
BAMBOO = (0.55, 0.68, 0.3)
BAMBOO2 = (0.75, 0.78, 0.42)
WOOD = (0.45, 0.28, 0.15)
PAPER = (0.96, 0.9, 0.72)
STRAW = (0.86, 0.76, 0.5)
BLACK = (0.05, 0.04, 0.05)
WHITE = (0.95, 0.95, 0.93)
STEEL = (0.75, 0.82, 0.9)
PINK = (1.0, 0.6, 0.75)
PINK2 = (0.95, 0.4, 0.6)
LEAFG = (0.35, 0.6, 0.3)
CERAMIC = (0.42, 0.3, 0.22)
JADE = (0.4, 0.75, 0.6)

def petal(parts, rgb, length, width, ang, tilt, z, r0=0.05):
    # cánh hoa: quả cầu dẹt kéo dài, xòe ra theo góc ang, nghiêng lên tilt
    d = r0 + length * 0.5 * math.cos(tilt)
    ball(parts, rgb, 0.5, (math.cos(ang) * d, math.sin(ang) * d, z + length * 0.5 * math.sin(tilt)),
         (length, width, 0.12), 8, 5, 0.05)
    o = parts[-1]
    o.rotation_euler = (0, -tilt, ang)

# Bản tiến hóa: đổi màu toàn bộ + thêm chi tiết riêng
EVO = {
    "lantern": {RED: (0.2, 0.75, 0.95), DRED: (0.1, 0.4, 0.6), GOLD: (0.85, 0.95, 1.0)},
    "drum": {BRONZE: (0.98, 0.74, 0.3), DBRONZE: (0.6, 0.22, 0.1), GOLD: (1.0, 0.95, 0.6)},
    "dart": {BAMBOO: (0.95, 0.78, 0.3), BAMBOO2: (1.0, 0.92, 0.5), RED: (0.35, 0.85, 0.95)},
    "bolt": {WOOD: (0.25, 0.6, 0.48), BRONZE: GOLD, RED: GOLD},
    "hat": {STRAW: (1.0, 0.86, 0.45), (0.65, 0.55, 0.32): (0.9, 0.55, 0.2), RED: (0.35, 0.9, 0.85)},
    "mirror": {DRED: (0.12, 0.12, 0.18), GOLD: (1.0, 0.9, 0.5), STEEL: (0.85, 0.95, 1.0), RED: (0.35, 0.85, 0.65)},
    "firecracker": {GOLD: (1.0, 0.9, 0.4)},
    "stamp": {BRONZE: JADE, DBRONZE: (0.18, 0.42, 0.32), RED: (1.0, 0.8, 0.3)},
    "fan": {(0.4, 0.62, 0.3): (0.96, 0.96, 0.92), (0.62, 0.75, 0.38): (0.75, 0.85, 1.0), BAMBOO2: GOLD, RED: (0.4, 0.85, 1.0)},
    "bell": {BRONZE: (0.32, 0.28, 0.45), DBRONZE: (0.2, 0.18, 0.3), GOLD: (0.5, 0.95, 1.0), RED: (0.4, 0.9, 1.0)},
    "urn": {CERAMIC: (0.09, 0.08, 0.12), (0.55, 0.42, 0.3): GOLD},
    "brush": {BAMBOO2: GOLD, BLACK: (1.0, 0.82, 0.3)},
    "staff": {BAMBOO: (0.22, 0.22, 0.26), BAMBOO2: (0.42, 0.42, 0.48), BRONZE: GOLD},
    "sword": {STEEL: (1.0, 0.9, 0.55), WHITE: (1.0, 1.0, 0.85), GOLD: (1.0, 0.55, 0.2), DRED: RED},
    "lime": {(0.92, 0.9, 0.82): (0.75, 0.95, 0.82), (0.85, 0.82, 0.72): (0.6, 0.85, 0.7)},
    "lotus": {PINK: (1.0, 0.85, 0.45), PINK2: (1.0, 0.68, 0.3)},
    "dragon_head": {RED: (0.98, 0.72, 0.25), GOLD: (1.0, 0.35, 0.12), (0.35, 0.75, 0.45): (1.0, 0.3, 0.1)},
    "dragon_body": {RED: (0.98, 0.72, 0.25), GOLD: (1.0, 0.35, 0.12), (0.35, 0.75, 0.45): (1.0, 0.3, 0.1)},
}

def evo_extras(base, parts):
    if base == "lantern":   # ngọn lửa hồn trên nóc
        for i in range(3):
            a = i / 3 * math.tau
            cyl(parts, (0.6, 1.0, 1.0), 0.07, 0.0, 0.3, (math.cos(a) * 0.08, math.sin(a) * 0.08, 0.62), 5, j=0)
    elif base == "drum":   # tia sét quấn quanh tang trống
        for i in range(6):
            a = i / 6 * math.tau
            for k in range(3):
                box(parts, (1.0, 0.95, 0.4), (0.06, 0.06, 0.2), (math.cos(a) * (0.8 + k * 0.08), math.sin(a) * (0.8 + k * 0.08), 0.15 - k * 0.15), (0, (k % 2) * 0.9 - 0.45, a), 0)
    elif base == "bolt":   # vuốt rùa vàng ở mũi
        for a in (0, math.tau / 3, 2 * math.tau / 3):
            cyl(parts, GOLD, 0.03, 0.0, 0.18, (math.cos(a) * 0.08, 0.5, math.sin(a) * 0.08), 4, (-math.pi / 2 - 0.4, 0, a), 0)
    elif base == "hat":   # dải lụa bay
        for i in range(4):
            a = i / 4 * math.tau
            box(parts, (0.35, 0.9, 0.85), (0.08, 0.5, 0.01), (math.cos(a) * 0.55, math.sin(a) * 0.55, -0.1), (0.3, 0, a), 0)
    elif base == "mirror":   # 8 viên ngọc ở 8 góc
        for i in range(8):
            a = i / 8 * math.tau + math.pi / 8
            ball(parts, (0.4, 1.0, 0.8), 0.05, (math.cos(a) * 0.5, math.sin(a) * 0.5, 0.04), seg=6, rings=4, j=0)
    elif base == "firecracker":   # thêm vòng pháo và nút giấy vàng
        for i in range(6):
            a = i / 6 * math.tau + 0.2
            cyl(parts, RED, 0.06, 0.06, 0.3, (math.cos(a) * 0.24, math.sin(a) * 0.24, -0.02), 8, j=0.06)
        cyl(parts, (1.0, 0.9, 0.4), 0.3, 0.3, 0.06, (0, 0, 0.1), 14, j=0)
        ball(parts, (1.0, 0.9, 0.4), 0.08, (0, 0, 0.3), seg=6, rings=4, j=0)
    elif base == "stamp":   # mũ miện vàng trên đầu nghê
        for i in range(5):
            cyl(parts, (1.0, 0.8, 0.3), 0.03, 0.0, 0.16, (-0.12 + i * 0.06, 0.25, 0.6), 4, j=0)
    elif base == "fan":   # đầu lông vũ xanh viền quạt
        for i in range(9):
            a = math.radians(-60 + i * 15)
            ball(parts, (0.5, 0.85, 1.0), 0.05, (math.sin(a) * 0.45, 0.45 + math.cos(a) * 0.4, 0.03), (1, 1.6, 0.4), 6, 3, 0)
    elif base == "bell":   # lửa hồn bay quanh chuông
        for i in range(3):
            a = i / 3 * math.tau
            ball(parts, (0.55, 1.0, 1.0), 0.06, (math.cos(a) * 0.32, math.sin(a) * 0.32, 0.05), (1, 1, 1.5), 6, 4, 0)
    elif base == "urn":   # 7 ngôi sao vàng hình chòm Bắc Đẩu
        pts = [(-0.2, 0.15), (-0.08, 0.2), (0.04, 0.16), (0.12, 0.08), (0.18, -0.05), (0.06, -0.12), (0.2, -0.18)]
        for (x, z) in pts:
            ball(parts, (1.0, 0.85, 0.35), 0.035, (x, -0.39, z), seg=5, rings=3, j=0)
    elif base == "staff":   # đầu gậy bốc lửa
        cyl(parts, (1.0, 0.5, 0.1), 0.1, 0.0, 0.4, (0, 1.38, 0), 6, (-math.pi / 2, 0, 0), 0)
        cyl(parts, (1.0, 0.85, 0.3), 0.06, 0.0, 0.25, (0, 1.32, 0), 6, (-math.pi / 2, 0, 0), 0)
    elif base == "sword":   # chắn kiếm hình cánh
        for sx in (-1, 1):
            box(parts, (1.0, 0.55, 0.2), (0.22, 0.05, 0.05), (sx * 0.24, -0.12, 0), (0, 0, sx * 0.5), 0)
    elif base == "lime":   # lá bùa đỏ dán trên bình
        box(parts, (0.85, 0.1, 0.08), (0.1, 0.02, 0.22), (0, -0.3, 0.02), j=0)
    elif base == "lotus":   # thêm vòng cánh thứ ba
        for i in range(10):
            petal(parts, (1.0, 0.92, 0.6), 0.5, 0.24, i / 10 * math.tau + 0.15, 0.25, 0.03)
    elif base == "dragon_head":   # bờm lửa
        for k in range(4):
            cyl(parts, (1.0, 0.45, 0.1), 0.07, 0.0, 0.3, (0, -0.1 - k * 0.1, 0.25), 4, (-0.6, 0, 0), 0)

def build(kind):
    global REMAP
    base = kind[4:] if kind.startswith("evo_") else kind
    REMAP = EVO.get(base, {}) if kind != base else {}
    random.seed(len(base) * 7 + 3)
    parts = []
    kind = base
    if kind == "lantern":   # đèn lồng giấy đỏ: thân bầu, nan tre, nắp đáy vàng, tua đỏ
        ball(parts, RED, 0.3, (0, 0, 0), (1, 1, 1.25), 12, 8, 0.04)
        for z, r in ((0.0, 0.3), (0.2, 0.25), (-0.2, 0.25)):   # nan tre ngang
            bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=0.012, major_segments=16, minor_segments=3, location=(0, 0, z))
            parts.append(paint(bpy.context.object, DRED, 0))
        cyl(parts, GOLD, 0.15, 0.13, 0.09, (0, 0, 0.38), 10)
        cyl(parts, GOLD, 0.13, 0.15, 0.09, (0, 0, -0.38), 10)
        cyl(parts, GOLD, 0.02, 0.02, 0.12, (0, 0, 0.47), 4)
        cyl(parts, RED, 0.05, 0.015, 0.3, (0, 0, -0.57), 6)
        ball(parts, GOLD, 0.035, (0, 0, -0.44), seg=6, rings=4)
    elif kind == "danbau":   # đàn bầu: thân hộp gỗ dài, bầu tròn, cần đàn cong, dây bạc
        box(parts, WOOD, (0.22, 1.1, 0.12), (0, 0, 0))
        box(parts, (0.62, 0.42, 0.25), (0.18, 1.0, 0.03), (0, 0, 0.075))
        ball(parts, (0.85, 0.65, 0.3), 0.1, (0, 0.3, 0.16), seg=8, rings=5)
        cyl(parts, BAMBOO, 0.02, 0.015, 0.5, (0, 0.3, 0.42), 6)
        cyl(parts, STEEL, 0.006, 0.006, 0.9, (0, -0.15, 0.09), 4, (math.pi / 2 - 0.08, 0, 0))
        ball(parts, GOLD, 0.03, (0, 0.3, 0.68), seg=6, rings=4)
    elif kind == "net":   # lưới cá: vòng phao tre, mắt lưới đan chéo, chì nhỏ quanh mép
        bpy.ops.mesh.primitive_torus_add(major_radius=1.0, minor_radius=0.04, major_segments=20, minor_segments=4)
        parts.append(paint(bpy.context.object, BAMBOO, 0.05))
        for k in range(-3, 4):
            w = math.sqrt(max(1.0 - (k / 3.5) ** 2, 0.05)) * 2.0
            box(parts, STRAW, (0.02, w, 0.015), (k * 0.28, 0, 0), j=0.03)
            box(parts, STRAW, (w, 0.02, 0.015), (0, k * 0.28, 0), j=0.03)
        for k in range(8):
            a = math.tau * k / 8
            ball(parts, (0.4, 0.4, 0.42), 0.05, (math.cos(a), math.sin(a), 0), seg=6, rings=3)
    elif kind == "flail":   # chùy gai: quả cầu sắt, gai nhọn tỏa, vòng móc xích
        IRON = (0.35, 0.33, 0.33)
        ball(parts, IRON, 0.3, (0, 0, 0), seg=10, rings=7, j=0.05)
        for k in range(10):
            a = math.tau * k / 10
            z = 0.18 if k % 2 == 0 else -0.18
            d = (math.cos(a), math.sin(a), z)
            cyl(parts, (0.6, 0.58, 0.55), 0.06, 0.0, 0.2, (d[0] * 0.32, d[1] * 0.32, d[2] * 0.6), 5,
                (math.acos(max(-1, min(1, d[2] * 0.6 / 0.4))) if False else math.pi / 2 - z, 0, a - math.pi / 2))
        cyl(parts, (0.6, 0.58, 0.55), 0.06, 0.0, 0.22, (0, 0, 0.36), 5)
        cyl(parts, (0.6, 0.58, 0.55), 0.06, 0.0, 0.22, (0, 0, -0.36), 5, (math.pi, 0, 0))
        bpy.ops.mesh.primitive_torus_add(major_radius=0.08, minor_radius=0.025, location=(0, 0, 0.42), major_segments=10, minor_segments=4, rotation=(math.pi / 2, 0, 0))
        parts.append(paint(bpy.context.object, IRON, 0))
    elif kind == "paper_doll":   # hình nhân giấy: thân dẹt trắng ngà, đầu tròn, tay dang, bùa đỏ trước ngực
        box(parts, PAPER, (0.42, 0.06, 0.55), (0, 0, 0.55), j=0.03)
        box(parts, PAPER, (0.18, 0.06, 0.4), (-0.12, 0, 0.12), j=0.03)
        box(parts, PAPER, (0.18, 0.06, 0.4), (0.12, 0, 0.12), j=0.03)
        box(parts, PAPER, (0.75, 0.05, 0.1), (0, 0, 0.72), (0, 0.15, 0), j=0.03)
        cyl(parts, PAPER, 0.17, 0.17, 0.06, (0, 0, 1.0), 12, (math.pi / 2, 0, 0), j=0.02)
        box(parts, BLACK, (0.05, 0.02, 0.03), (-0.06, 0.04, 1.03))
        box(parts, BLACK, (0.05, 0.02, 0.03), (0.06, 0.04, 1.03))
        box(parts, RED, (0.06, 0.02, 0.03), (0, 0.04, 0.95))
        box(parts, RED, (0.13, 0.02, 0.32), (0, 0.04, 0.55), j=0.02)
        box(parts, GOLD, (0.06, 0.025, 0.2), (0, 0.055, 0.55), j=0.0)
    elif kind == "stone_dog":   # chó đá giữ cổng: thân khối, đầu vuông, bờm xoăn, mắt đỏ, mõm hướng +Y
        STONE = (0.58, 0.58, 0.6)
        box(parts, STONE, (0.42, 0.75, 0.38), (0, 0, 0.42))
        box(parts, STONE, (0.44, 0.42, 0.42), (0, 0.42, 0.78))
        box(parts, (0.48, 0.48, 0.5), (0.3, 0.2, 0.16), (0, 0.66, 0.68))
        for x in (-0.13, 0.13):
            box(parts, (1.0, 0.25, 0.15), (0.07, 0.04, 0.06), (x, 0.64, 0.86), j=0.0)
            box(parts, STONE, (0.1, 0.12, 0.12), (x, 0.36, 1.03))
            for y in (-0.25, 0.25):
                box(parts, STONE, (0.12, 0.14, 0.28), (x * 1.3, y, 0.14))
        for i in range(5):
            ico(parts, (0.5, 0.5, 0.53), 0.09, (-0.2 + i * 0.1, 0.28, 0.98), sub=1, j=0.05)
        cyl(parts, STONE, 0.06, 0.03, 0.35, (0, -0.48, 0.6), 6, (-0.8, 0, 0))
        box(parts, RED, (0.46, 0.08, 0.06), (0, 0.38, 0.58), j=0.0)
    elif kind == "crow":   # quạ đen: thân thoi, mỏ vàng, cánh dang, đuôi xòe
        ball(parts, BLACK, 0.14, (0, 0, 0), (1, 1.9, 1), 8, 5, 0.04)
        ball(parts, BLACK, 0.1, (0, 0.24, 0.06), seg=8, rings=5)
        cyl(parts, GOLD, 0.035, 0.005, 0.14, (0, 0.38, 0.05), 5, (-math.pi / 2, 0, 0))
        box(parts, (0.12, 0.1, 0.16), (0.55, 0.22, 0.03), (-0.33, 0, 0.03), (0, -0.2, 0))
        box(parts, (0.12, 0.1, 0.16), (0.55, 0.22, 0.03), (0.33, 0, 0.03), (0, 0.2, 0))
        box(parts, (0.12, 0.1, 0.16), (0.2, 0.25, 0.02), (0, -0.33, 0.0))
        box(parts, (1.0, 0.85, 0.3), (0.025, 0.02, 0.025), (-0.05, 0.3, 0.1), j=0.0)
        box(parts, (1.0, 0.85, 0.3), (0.025, 0.02, 0.025), (0.05, 0.3, 0.1), j=0.0)
    elif kind == "earth_god":   # ông Địa: bụng phệ áo vàng cam, đầu tròn cười, mũ đen, quạt lá
        ROBE = (0.9, 0.55, 0.18)
        ball(parts, ROBE, 0.62, (0, 0, 0.62), (1, 0.9, 1), 14, 9, 0.04)
        ball(parts, (1.0, 0.85, 0.7), 0.34, (0, 0.62 * 0.3, 0.68), (1, 0.6, 0.9), 10, 6, 0.02)
        ball(parts, (1.0, 0.84, 0.7), 0.33, (0, 0, 1.45), seg=12, rings=8, j=0.02)
        cyl(parts, BLACK, 0.3, 0.34, 0.14, (0, 0, 1.75), 12)
        box(parts, BLACK, (0.3, 0.02, 0.03), (0, 0.31, 1.47), j=0.0)
        box(parts, DRED, (0.16, 0.02, 0.04), (0, 0.32, 1.36), j=0.0)
        for x in (-0.12, 0.12):
            box(parts, BLACK, (0.08, 0.02, 0.02), (x, 0.3, 1.55), j=0.0)
        cyl(parts, ROBE, 0.13, 0.1, 0.5, (-0.62, 0.05, 0.75), 8, (0, 0.9, 0))
        cyl(parts, ROBE, 0.13, 0.1, 0.5, (0.62, 0.05, 0.75), 8, (0, -0.9, 0))
        cyl(parts, LEAFG, 0.28, 0.28, 0.03, (0.85, 0.2, 1.05), 10, (math.pi / 2, 0, 0.4))
        cyl(parts, WOOD, 0.22, 0.24, 0.1, (-0.22, 0.05, 0.05), 8)
        cyl(parts, WOOD, 0.22, 0.24, 0.1, (0.22, 0.05, 0.05), 8)
    elif kind == "ghost_soldier":   # âm binh: áo giáp lam mờ, nón chóp, giáo dài chĩa +Y
        ARM = (0.35, 0.5, 0.75)
        cyl(parts, ARM, 0.22, 0.3, 0.75, (0, 0, 0.5), 8)
        ball(parts, (0.75, 0.85, 1.0), 0.17, (0, 0, 1.03), seg=8, rings=5)
        cyl(parts, (0.15, 0.18, 0.3), 0.32, 0.02, 0.28, (0, 0, 1.25), 10)
        box(parts, (0.15, 0.2, 0.4), (0.5, 0.12, 0.08), (0, 0.05, 0.75))
        cyl(parts, WOOD, 0.025, 0.025, 1.7, (0.28, 0.35, 0.75), 6, (math.pi / 2, 0, 0))
        cyl(parts, STEEL, 0.06, 0.0, 0.22, (0.28, 1.25, 0.75), 6, (-math.pi / 2, 0, 0))
        box(parts, RED, (0.1, 0.02, 0.12), (0.28, 1.1, 0.75), j=0.0)
    elif kind == "drum":   # trống đồng: tang phình, mặt có ngôi sao và vòng hoa văn, tượng cóc ở mép
        cyl(parts, BRONZE, 0.7, 0.72, 0.12, (0, 0, 0.22), 24, j=0.03)
        cyl(parts, BRONZE, 0.74, 0.6, 0.3, (0, 0, 0.02), 24, j=0.03)
        cyl(parts, BRONZE, 0.6, 0.66, 0.22, (0, 0, -0.24), 24, j=0.03)
        for r in (0.62, 0.48, 0.34):
            bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=0.012, major_segments=32, minor_segments=4, location=(0, 0, 0.285))
            parts.append(paint(bpy.context.object, DBRONZE, 0))
        for i in range(12):   # ngôi sao 12 cánh giữa mặt trống
            a = i / 12 * math.tau
            cyl(parts, GOLD, 0.045, 0.0, 0.24, (math.cos(a) * 0.13, math.sin(a) * 0.13, 0.29), 3, (math.pi / 2, 0, a - math.pi / 2), 0)
        cyl(parts, GOLD, 0.08, 0.08, 0.03, (0, 0, 0.29), 12, j=0)
        for i in range(4):   # cóc trên mép trống
            a = i / 4 * math.tau + 0.4
            ball(parts, DBRONZE, 0.07, (math.cos(a) * 0.62, math.sin(a) * 0.62, 0.32), (1.3, 1, 0.8), 6, 4)
        for i in range(4):   # quai trống
            a = i / 4 * math.tau
            bpy.ops.mesh.primitive_torus_add(major_radius=0.07, minor_radius=0.018, major_segments=8, minor_segments=4,
                location=(math.cos(a) * 0.72, math.sin(a) * 0.72, 0.05), rotation=(math.pi / 2, 0, a + math.pi / 2))
            parts.append(paint(bpy.context.object, DBRONZE, 0))
    elif kind == "dart":   # phi tiêu tre: thân tre có đốt, mũi sắt, đuôi lông
        cyl(parts, BAMBOO, 0.035, 0.035, 0.7, (0, 0, 0), 6, (math.pi / 2, 0, 0))
        for y in (-0.15, 0.12):
            cyl(parts, BAMBOO2, 0.045, 0.045, 0.03, (0, y, 0), 6, (math.pi / 2, 0, 0))
        cyl(parts, STEEL, 0.06, 0.0, 0.18, (0, 0.44, 0), 4, (-math.pi / 2, 0, 0), 0)
        for a in (0, math.pi / 2):
            box(parts, RED, (0.16, 0.16, 0.01), (0, -0.33, 0), (0, a, math.pi / 4))
    elif kind == "bolt":   # tên nỏ: cán gỗ, mũi đồng hình lá, lông đuôi đỏ
        cyl(parts, WOOD, 0.035, 0.035, 0.95, (0, 0, 0), 6, (math.pi / 2, 0, 0))
        ball(parts, BRONZE, 0.5, (0, 0.55, 0), (0.12, 0.26, 0.03), 6, 4, 0)
        ball(parts, BRONZE, 0.5, (0, 0.55, 0), (0.03, 0.26, 0.12), 6, 4, 0)
        for a in (0, math.tau / 3, 2 * math.tau / 3):
            box(parts, RED, (0.01, 0.22, 0.09), (math.cos(a) * 0.05, -0.38, math.sin(a) * 0.05), (0, -a, 0))
    elif kind == "hat":   # nón lá: chóp nón, vòng nan, quai đỏ
        cyl(parts, STRAW, 0.55, 0.0, 0.32, (0, 0, 0.1), 20, j=0.05)
        for k, r in enumerate((0.47, 0.37, 0.27, 0.17)):
            z = 0.1 - 0.16 + 0.32 * (1 - r / 0.55)
            bpy.ops.mesh.primitive_torus_add(major_radius=r + 0.004, minor_radius=0.008, major_segments=24, minor_segments=3, location=(0, 0, z))
            parts.append(paint(bpy.context.object, (0.65, 0.55, 0.32), 0))
        bpy.ops.mesh.primitive_torus_add(major_radius=0.35, minor_radius=0.012, major_segments=16, minor_segments=3, location=(0, 0, -0.1), rotation=(0.3, 0, 0))
        parts.append(paint(bpy.context.object, RED, 0))
    elif kind == "mirror":   # gương bát quái: khung bát giác gỗ đỏ, vạch quẻ vàng, mặt gương bạc
        cyl(parts, DRED, 0.5, 0.5, 0.06, (0, 0, 0), 8, (0, 0, math.pi / 8), 0.03)
        cyl(parts, STEEL, 0.2, 0.2, 0.08, (0, 0, 0.01), 16, j=0)
        cyl(parts, WHITE, 0.08, 0.08, 0.085, (0.05, 0.05, 0.012), 10, j=0)
        for i in range(8):
            a = i / 8 * math.tau
            for k in range(3):
                broken = (i >> k) & 1
                r = 0.27 + k * 0.06
                if broken:
                    for s in (-1, 1):
                        box(parts, GOLD, (0.06, 0.03, 0.02), (math.cos(a) * r + math.cos(a + math.pi / 2) * s * 0.045,
                            math.sin(a) * r + math.sin(a + math.pi / 2) * s * 0.045, 0.035), (0, 0, a + math.pi / 2), 0)
                else:
                    box(parts, GOLD, (0.15, 0.03, 0.02), (math.cos(a) * r, math.sin(a) * r, 0.035), (0, 0, a + math.pi / 2), 0)
        cyl(parts, RED, 0.04, 0.01, 0.25, (0, -0.58, 0), 6, (math.pi / 2, 0, 0))
    elif kind == "firecracker":   # bánh pháo: 5 ống pháo đỏ bó lại, đai giấy vàng, ngòi
        for i in range(5):
            a = i / 5 * math.tau
            r = 0.0 if i == 0 else 0.11
            cyl(parts, RED, 0.07, 0.07, 0.42 if i == 0 else 0.36, (math.cos(a) * r, math.sin(a) * r, 0), 8, j=0.06)
        for i in range(4):
            a = i / 4 * math.tau + 0.4
            cyl(parts, RED, 0.07, 0.07, 0.36, (math.cos(a) * 0.12, math.sin(a) * 0.12, 0), 8, j=0.06)
        cyl(parts, GOLD, 0.21, 0.21, 0.08, (0, 0, 0), 14, j=0)
        cyl(parts, (0.3, 0.25, 0.2), 0.012, 0.012, 0.2, (0.03, 0, 0.3), 4, (0.3, 0.2, 0))
        ball(parts, (1.0, 0.85, 0.4), 0.03, (0.06, -0.03, 0.4), seg=5, rings=3, j=0)
    elif kind == "stamp":   # ấn đồng: đế vuông, chữ đỏ dưới đáy, núm hình nghê, tua đỏ
        box(parts, BRONZE, (1.0, 1.0, 0.38), (0, 0, -0.15), j=0.03)
        box(parts, DBRONZE, (1.04, 1.04, 0.06), (0, 0, 0.05), j=0)
        box(parts, RED, (0.8, 0.8, 0.02), (0, 0, -0.345), j=0)
        ball(parts, BRONZE, 0.25, (0, -0.05, 0.25), (1.2, 1.4, 0.8), 8, 5)
        ball(parts, BRONZE, 0.16, (0, 0.25, 0.4), (1, 1, 1), 8, 5)
        for s in (-1, 1):
            cyl(parts, DBRONZE, 0.04, 0.0, 0.15, (s * 0.08, 0.25, 0.55), 4, (0, s * 0.4, 0))
            ball(parts, GOLD, 0.03, (s * 0.07, 0.38, 0.43), seg=5, rings=3, j=0)
        cyl(parts, RED, 0.05, 0.02, 0.35, (0.35, -0.35, 0.25), 6, (0.5, 0.5, 0))
    elif kind == "fan":   # quạt ba tiêu: lá quạt hình bầu dục có gân, cán tre (cán ở -Y, lá hướng +Y)
        ball(parts, (0.4, 0.62, 0.3), 0.5, (0, 0.45, 0), (0.95, 0.85, 0.04), 16, 6, 0.04)
        for i in range(9):
            a = math.radians(-60 + i * 15)
            box(parts, (0.62, 0.75, 0.38), (0.018, 0.55, 0.015), (math.sin(a) * 0.22, 0.12 + math.cos(a) * 0.27, 0.025), (0, 0, -a), 0)
        cyl(parts, BAMBOO2, 0.035, 0.03, 0.55, (0, -0.25, 0), 6, (math.pi / 2, 0, 0))
        cyl(parts, RED, 0.05, 0.05, 0.05, (0, -0.05, 0), 8, (math.pi / 2, 0, 0))
    elif kind == "bell":   # chuông gió: chuông đồng, quả lắc, dải giấy đỏ
        cyl(parts, BRONZE, 0.22, 0.12, 0.3, (0, 0, 0), 12, j=0.04)
        ball(parts, BRONZE, 0.12, (0, 0, 0.15), (1, 1, 0.6), 10, 5)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.05, minor_radius=0.015, major_segments=8, minor_segments=4, location=(0, 0, 0.27), rotation=(math.pi / 2, 0, 0))
        parts.append(paint(bpy.context.object, DBRONZE, 0))
        bpy.ops.mesh.primitive_torus_add(major_radius=0.22, minor_radius=0.015, major_segments=16, minor_segments=4, location=(0, 0, -0.15))
        parts.append(paint(bpy.context.object, GOLD, 0))
        ball(parts, GOLD, 0.05, (0, 0, -0.18), seg=6, rings=4, j=0)
        box(parts, RED, (0.12, 0.01, 0.4), (0, 0, -0.42), j=0)
    elif kind == "urn":   # hũ hồn: hũ sành bụng phình, nắp, dán bùa đỏ, khói hồn
        ball(parts, CERAMIC, 0.4, (0, 0, 0), (1, 1, 0.9), 14, 8, 0.05)
        cyl(parts, CERAMIC, 0.2, 0.24, 0.15, (0, 0, 0.38), 14)
        cyl(parts, CERAMIC, 0.26, 0.2, 0.08, (0, 0, 0.48), 14)
        ball(parts, GOLD, 0.05, (0, 0, 0.55), seg=6, rings=4, j=0)
        box(parts, (0.95, 0.85, 0.4), (0.14, 0.02, 0.36), (0, -0.39, 0.12), (-0.25, 0, 0), 0)
        box(parts, RED, (0.04, 0.025, 0.26), (0, -0.4, 0.12), (-0.25, 0, 0), 0)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.36, minor_radius=0.02, major_segments=18, minor_segments=4, location=(0, 0, 0.12))
        parts.append(paint(bpy.context.object, (0.55, 0.42, 0.3), 0))
    elif kind == "brush":   # bút lông: cán tre dài, đầu lông đen nhọn ở +Y, khâu đồng, dây treo đỏ
        cyl(parts, BAMBOO2, 0.04, 0.035, 0.9, (0, -0.15, 0), 8, (math.pi / 2, 0, 0))
        cyl(parts, GOLD, 0.05, 0.05, 0.06, (0, 0.3, 0), 8, (math.pi / 2, 0, 0), 0)
        ball(parts, BLACK, 0.06, (0, 0.38, 0), (1, 1.2, 1), 8, 5, 0)
        cyl(parts, BLACK, 0.06, 0.0, 0.2, (0, 0.48, 0), 8, (-math.pi / 2, 0, 0), 0)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.05, minor_radius=0.01, major_segments=8, minor_segments=3, location=(0, -0.62, 0), rotation=(0, math.pi / 2, 0))
        parts.append(paint(bpy.context.object, RED, 0))
    elif kind == "staff":   # gậy trúc: thân trúc dài nhiều đốt, đầu bịt đồng, tua đỏ
        cyl(parts, BAMBOO, 0.06, 0.06, 2.4, (0, 0, 0), 8, (math.pi / 2, 0, 0), 0.06)
        for k in range(-5, 6):
            cyl(parts, BAMBOO2, 0.072, 0.072, 0.05, (0, k * 0.2, 0), 8, (math.pi / 2, 0, 0), 0)
        for s in (-1, 1):
            cyl(parts, BRONZE, 0.075, 0.075, 0.14, (0, s * 1.18, 0), 8, (math.pi / 2, 0, 0), 0)
        cyl(parts, RED, 0.04, 0.01, 0.3, (0, 1.05, -0.18), 6)
    elif kind == "sword":   # gươm: lưỡi thẳng sáng xanh, chắn đồng, chuôi quấn đỏ, mũi ở +Y
        box(parts, STEEL, (0.13, 1.0, 0.025), (0, 0.35, 0), j=0)
        box(parts, WHITE, (0.03, 1.0, 0.03), (0, 0.35, 0), j=0)
        cyl(parts, STEEL, 0.093, 0.0, 0.18, (0, 0.94, 0), 4, (-math.pi / 2, 0, math.pi / 4), 0)
        box(parts, GOLD, (0.32, 0.06, 0.08), (0, -0.17, 0), j=0)
        cyl(parts, DRED, 0.03, 0.03, 0.26, (0, -0.33, 0), 6, (math.pi / 2, 0, 0))
        ball(parts, GOLD, 0.045, (0, -0.48, 0), seg=6, rings=4, j=0)
    elif kind == "lime":   # bình vôi: bình gốm trắng ngà bụng tròn, quai cong trên miệng
        ball(parts, (0.92, 0.9, 0.82), 0.3, (0, 0, 0), (1, 1, 0.85), 12, 7, 0.04)
        cyl(parts, (0.85, 0.82, 0.72), 0.1, 0.12, 0.1, (0, 0, 0.27), 10)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.18, minor_radius=0.03, major_segments=14, minor_segments=5, location=(0, 0, 0.3), rotation=(math.pi / 2, 0, 0))
        parts.append(paint(bpy.context.object, (0.55, 0.65, 0.75), 0))
        for i in range(5):
            a = i / 5 * math.tau
            ball(parts, (0.45, 0.6, 0.75), 0.03, (math.cos(a) * 0.29, math.sin(a) * 0.29, 0.02), seg=5, rings=3, j=0)
        ball(parts, WHITE, 0.06, (0.0, 0.0, 0.36), (1.5, 1.5, 0.5), 6, 4, 0)
    elif kind == "lotus":   # hoa sen: 2 lớp cánh hồng, đài sen vàng, lá sen dưới
        cyl(parts, LEAFG, 0.75, 0.75, 0.02, (0, 0, 0), 16, j=0.04)
        for i in range(8):
            petal(parts, PINK, 0.42, 0.22, i / 8 * math.tau, 0.5, 0.05)
        for i in range(6):
            petal(parts, PINK2, 0.32, 0.18, i / 6 * math.tau + 0.3, 1.0, 0.08)
        cyl(parts, (1.0, 0.85, 0.35), 0.1, 0.13, 0.1, (0, 0, 0.18), 10, j=0)
    elif kind == "dragon_head":   # đầu rồng giấy: đầu đỏ, mõm vàng, sừng, mắt to, râu, bờm
        box(parts, RED, (0.4, 0.45, 0.32), (0, 0, 0), j=0.05)
        box(parts, GOLD, (0.32, 0.3, 0.18), (0, 0.33, -0.05), j=0.04)
        box(parts, (1.0, 0.95, 0.85), (0.28, 0.05, 0.05), (0, 0.48, -0.1), j=0)
        for s in (-1, 1):
            ball(parts, WHITE, 0.08, (s * 0.15, 0.17, 0.12), seg=8, rings=5, j=0)
            ball(parts, BLACK, 0.045, (s * 0.17, 0.23, 0.14), seg=6, rings=4, j=0)
            cyl(parts, GOLD, 0.04, 0.0, 0.35, (s * 0.12, -0.15, 0.3), 5, (-0.9, s * 0.4, 0), 0)
            cyl(parts, GOLD, 0.012, 0.006, 0.5, (s * 0.22, 0.45, -0.12), 4, (1.3, s * -0.5, 0), 0)
            box(parts, (0.35, 0.75, 0.45), (0.04, 0.2, 0.2), (s * 0.22, -0.1, 0.0), (0, 0, s * 0.3), 0.05)
        for k in range(3):
            cyl(parts, (0.35, 0.75, 0.45), 0.06, 0.0, 0.2, (0, -0.15 - k * 0.1, 0.2), 4, (-0.5, 0, 0), 0)
    elif kind == "dragon_body":   # đốt thân rồng giấy: khung tròn bọc giấy đỏ, vảy vàng, vây xanh
        cyl(parts, RED, 0.2, 0.2, 0.36, (0, 0, 0), 10, (math.pi / 2, 0, 0), 0.05)
        for y in (-0.17, 0.17):
            bpy.ops.mesh.primitive_torus_add(major_radius=0.205, minor_radius=0.025, major_segments=12, minor_segments=4, location=(0, y, 0), rotation=(math.pi / 2, 0, 0))
            parts.append(paint(bpy.context.object, GOLD, 0))
        for k in range(3):
            a = math.pi / 2 + (k - 1) * 0.5
            ball(parts, GOLD, 0.06, (math.cos(a) * 0.19, 0, math.sin(a) * 0.19), (1, 1.4, 0.5), 6, 4, 0)
        cyl(parts, (0.35, 0.75, 0.45), 0.08, 0.0, 0.2, (0, 0, 0.27), 4, (-0.3, 0, 0), 0)
        cyl(parts, (0.35, 0.75, 0.45), 0.05, 0.0, 0.2, (0, 0, -0.25), 4, (math.pi, 0, 0), 0)
    if REMAP or base in EVO and False:
        pass
    if REMAP:
        evo_extras(base, parts)
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = ("evo_" if REMAP else "") + kind
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    m = bpy.data.materials.new(kind + "_vc")
    m.use_nodes = True
    vc = m.node_tree.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    m.node_tree.links.new(vc.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    o.data.materials.append(m)
    return o

KINDS = ["lantern", "drum", "dart", "bolt", "hat", "mirror", "firecracker", "stamp", "fan", "bell", "urn",
         "brush", "staff", "sword", "lime", "lotus", "dragon_head", "dragon_body"]
KINDS = KINDS + ["evo_" + k for k in KINDS]
KINDS = KINDS + ["danbau", "net", "flail", "paper_doll", "stone_dog", "crow", "earth_god", "ghost_soldier"]
if os.environ.get("ONLY"):
    KINDS = os.environ["ONLY"].split(",")
os.makedirs(OUT, exist_ok=True)
for k in KINDS:
    clear()
    build(k)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, k + ".glb"), export_format="GLB", export_apply=True,
        export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_yup=True)
    print("EXPORTED", k)

if PREVIEW:
    clear()
    for i, k in enumerate([k for k in KINDS if k.startswith("evo_")]):
        o = build(k)
        o.location = ((i % 6) * 1.7 - 4.25, 0, 2.2 - (i // 6) * 1.6)
        o.rotation_euler = (0.5, 0, 0.5) if k != "evo_staff" else (0.5, 0, 0.9)
        if k == "evo_staff":
            o.scale = (0.5, 0.5, 0.5)
    bpy.ops.object.camera_add(location=(0, -12, 0.6), rotation=(math.radians(90), 0, 0))
    bpy.context.scene.camera = bpy.context.object
    bpy.context.object.data.lens = 42
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "VERTEX"
    sc.display.shading.show_cavity = True
    sc.display.shading.show_object_outline = True
    sc.render.resolution_x = 1400
    sc.render.resolution_y = 800
    sc.render.filepath = PREVIEW
    bpy.ops.render.render(write_still=True)
    print("PREVIEW", PREVIEW)
