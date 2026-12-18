extends Node3D

const CELL := 2.0          # kích thước một ô lưới
const HALF := 90.0         # nửa cạnh bản đồ (bản đồ 180 x 180)
const OUTSIDE := 55.0      # bề rộng dải cảnh làng quê bên ngoài ranh giới (chỉ để ngắm)
const START_CLEAR := 12.0  # bán kính luôn trống quanh điểm xuất phát

const EMPTY := 0
const WATER := 1
const ROCK := 2

# Bit của collision layer: layer 2 = 2, layer 3 = 4
const LAYER_WATER := 2
const LAYER_SOLID := 4

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

# Các thông số chỉnh được (menu debug cũng chỉnh được)
var water_threshold := 0.32   # cao hơn = ít hồ hơn
var rock_threshold := -0.45   # thấp hơn = ít bãi đá hơn
var obstacle_count := 300
var obstacle_spacing := 3.0

var world_seed: int = 0
var cells: int = 0
var grid := PackedByteArray()
var obstacles: Array = []   # [{pos: Vector2, r: float}]
var _materials: Dictionary = {}

func generate(seed_value: int) -> void:
	world_seed = seed_value
	for child in get_children():
		remove_child(child)
		child.queue_free()
	obstacles.clear()

	cells = int(HALF * 2.0 / CELL)
	grid.resize(cells * cells)
	grid.fill(EMPTY)

	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.035

	for z in cells:
		for x in cells:
			var i := z * cells + x
			if x == 0 or z == 0 or x == cells - 1 or z == cells - 1:
				grid[i] = ROCK   # viền bản đồ
				continue
			var p := cell_center(x, z)
			if p.length() < START_CLEAR:
				continue
			var n := noise.get_noise_2d(p.x, p.y)
			if n > water_threshold:
				grid[i] = WATER
			elif n < rock_threshold:
				grid[i] = ROCK

	_fill_unreachable()
	_build_ground()
	_build_cells(WATER)
	_build_cells(ROCK)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_place_obstacles(rng)
	_build_border(rng)
	_build_outside(rng)
	_build_grass(rng)

# ---------- Truy vấn (main.gd dùng để sinh quái) ----------

func cell_center(x: int, z: int) -> Vector2:
	return Vector2(-HALF + (x + 0.5) * CELL, -HALF + (z + 0.5) * CELL)

func world_to_cell(pos: Vector3) -> Vector2i:
	return Vector2i(floori((pos.x + HALF) / CELL), floori((pos.z + HALF) / CELL))

func get_cell(c: Vector2i) -> int:
	if c.x < 0 or c.y < 0 or c.x >= cells or c.y >= cells:
		return ROCK
	return grid[c.y * cells + c.x]

# Vị trí có đứng được không: ô trống và không sát chướng ngại vật
func is_walkable(pos: Vector3, margin: float = 0.8) -> bool:
	if get_cell(world_to_cell(pos)) != EMPTY:
		return false
	var p := Vector2(pos.x, pos.z)
	for o: Dictionary in obstacles:
		var r: float = o["r"] + margin
		if p.distance_squared_to(o["pos"]) < r * r:
			return false
	return true

# ---------- Sinh địa hình ----------

# Loang từ điểm xuất phát: ô trống nào không tới được thì lấp thành đá
func _fill_unreachable() -> void:
	var visited := PackedByteArray()
	visited.resize(cells * cells)
	visited.fill(0)
	var start := world_to_cell(Vector3.ZERO)
	var queue: Array[Vector2i] = [start]
	visited[start.y * cells + start.x] = 1
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for d: Vector2i in DIRS:
			var nb := c + d
			if nb.x < 0 or nb.y < 0 or nb.x >= cells or nb.y >= cells:
				continue
			var i := nb.y * cells + nb.x
			if visited[i] == 1 or grid[i] != EMPTY:
				continue
			visited[i] = 1
			queue.append(nb)
	for i in cells * cells:
		if grid[i] == EMPTY and visited[i] == 0:
			grid[i] = ROCK

var ground_mat: StandardMaterial3D

func ground_material() -> StandardMaterial3D:
	return ground_mat

func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2((HALF + OUTSIDE) * 2.0 + 20.0, (HALF + OUTSIDE) * 2.0 + 20.0)
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground_mat = StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.27, 0.35, 0.22)
	ground.material_override = ground_mat
	add_child(ground)

# Gộp các ô liền nhau trên cùng một hàng thành một hình chữ nhật,
# để có ít khối va chạm hơn, rồi vẽ tất cả bằng một MultiMesh (một lệnh vẽ)
func _build_cells(type: int) -> void:
	var rects: Array[Rect2] = []
	for z in cells:
		var x := 0
		while x < cells:
			if grid[z * cells + x] != type:
				x += 1
				continue
			if type == ROCK and _is_frame(x, z):   # viền bản đồ: vẫn chặn đường nhưng vẽ bằng rặng tre
				x += 1
				continue
			var start := x
			while x < cells and grid[z * cells + x] == type:
				x += 1
			rects.append(Rect2(-HALF + start * CELL, -HALF + z * CELL, (x - start) * CELL, CELL))
	if rects.is_empty():
		return

	# Hình hiển thị không vẽ theo ô vuông nữa: một tấm phẳng phủ cả bản đồ, shader đọc "mặt nạ" ô
	# (làm mờ + bẻ cong bằng noise) nên mép hồ và bãi đá lồi lõm tự nhiên. Va chạm vẫn theo ô.
	if type == ROCK:
		_build_cliffs(rects)
		_build_mask_plane(ROCK, 0.03)
	else:
		_build_mask_plane(WATER, 0.1)
		_build_shore()

	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WATER if type == WATER else LAYER_SOLID
	body.collision_mask = 0
	add_child(body)
	for r in rects:
		var box := BoxShape3D.new()
		box.size = Vector3(r.size.x, 3.0, r.size.y)
		var cs := CollisionShape3D.new()
		cs.shape = box
		cs.position = Vector3(r.position.x + r.size.x / 2.0, 1.5, r.position.y + r.size.y / 2.0)
		body.add_child(cs)

# ---------- Chướng ngại vật ----------

func _place_obstacles(rng: RandomNumberGenerator) -> void:
	var density := FastNoiseLite.new()
	density.seed = world_seed + 1
	density.frequency = 0.05
	var placed := 0
	var tries := 0
	while placed < obstacle_count and tries < obstacle_count * 40:
		tries += 1
		var p := Vector2(rng.randf_range(-HALF, HALF), rng.randf_range(-HALF, HALF))
		if p.length() < START_CLEAR:
			continue
		# Mọc thành cụm: nơi noise mật độ cao thì dễ được chấp nhận hơn
		var d := (density.get_noise_2d(p.x, p.y) + 1.0) * 0.5
		if rng.randf() > d * d * 2.0:
			continue
		if not is_walkable(Vector3(p.x, 0.0, p.y), obstacle_spacing):
			continue
		_spawn_obstacle(p, rng)
		placed += 1

func _spawn_obstacle(p: Vector2, rng: RandomNumberGenerator) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_SOLID
	body.collision_mask = 0
	body.position = Vector3(p.x, 0.0, p.y)
	body.rotation.y = rng.randf() * TAU
	add_child(body)

	var radius: float = _make_prop(body, rng)
	if radius <= 0.0:   # chưa có file mô hình: dùng khối hình cũ
		var roll := rng.randf()
		if roll < 0.55:
			radius = _make_tree(body, rng)
		elif roll < 0.85:
			radius = _make_rock(body, rng)
		else:
			radius = _make_grave(body)

	# Va chạm hình trụ để quái trượt quanh dễ dàng
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 3.0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 1.5
	body.add_child(cs)
	obstacles.append({"pos": p, "r": radius})

# Cảnh vật dựng bằng Blender (assets/blender/build_props.py): [tên, tỉ lệ xuất hiện, bán kính va chạm, co giãn ngẫu nhiên]
const PROPS := [
	["pine", 30.0, 0.45, 0.3], ["bamboo", 15.0, 0.7, 0.2], ["banyan", 5.0, 0.95, 0.15],
	["rock", 20.0, 0.95, 0.4], ["grave", 13.0, 0.7, 0.1], ["haystack", 7.0, 0.85, 0.15],
	["lantern", 6.0, 0.35, 0.0], ["shrine", 2.0, 0.95, 0.0], ["well", 2.0, 1.0, 0.0],
]
static var _prop_meshes: Dictionary = {}
static var _prop_mat: StandardMaterial3D

static func prop_mesh(kind: String) -> Mesh:
	if not _prop_meshes.has(kind):
		var m: Mesh = null
		var path := "res://assets/models/props/%s.glb" % kind
		if ResourceLoader.exists(path):
			var n: Node = (load(path) as PackedScene).instantiate()
			var mis := n.find_children("*", "MeshInstance3D", true, false)
			if not mis.is_empty():
				m = (mis[0] as MeshInstance3D).mesh
			n.free()
		_prop_meshes[kind] = m
	return _prop_meshes[kind]

func _make_prop(body: Node3D, rng: RandomNumberGenerator) -> float:
	var total := 0.0
	for pr: Array in PROPS:
		total += float(pr[1])
	var pick := rng.randf() * total
	var chosen: Array = PROPS[0]
	for pr: Array in PROPS:
		pick -= float(pr[1])
		if pick <= 0.0:
			chosen = pr
			break
	var mesh := prop_mesh(String(chosen[0]))
	if mesh == null:
		return 0.0
	if _prop_mat == null:
		_prop_mat = StandardMaterial3D.new()
		_prop_mat.vertex_color_use_as_albedo = true
		_prop_mat.roughness = 0.9
		_prop_mat.vertex_color_is_srgb = true   # màu Blender lưu theo sRGB, không bật thì cảnh vật bị nhạt
	var s: float = 1.0 + rng.randf_range(-float(chosen[3]), float(chosen[3]))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _prop_mat
	mi.scale = Vector3.ONE * s
	body.add_child(mi)
	if chosen[0] == "lantern":   # ngọn lửa ma trong đèn đá
		var g := Fx.glow_sprite(Color(0.5, 0.85, 1.0), 1.2, 1.2)
		g.position.y = 1.2 * s
		body.add_child(g)
	elif chosen[0] == "grave":
		var g := Fx.glow_sprite(Color(1.0, 0.45, 0.15), 0.35, 1.5)   # đốm nhang cháy
		g.position = Vector3(0, 0.48, 1.05) * s
		body.add_child(g)
	return float(chosen[2]) * s

func _make_tree(body: Node3D, rng: RandomNumberGenerator) -> float:
	var s := rng.randf_range(0.8, 1.4)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.2 * s
	trunk.bottom_radius = 0.28 * s
	trunk.height = 1.2 * s
	_add_mesh(body, trunk, Color(0.4, 0.27, 0.17), 0.6 * s)
	var crown := CylinderMesh.new()
	crown.top_radius = 0.0      # bán kính đỉnh 0 = hình nón
	crown.bottom_radius = 1.1 * s
	crown.height = 2.4 * s
	_add_mesh(body, crown, Color(0.16, 0.32, 0.18), 2.4 * s)
	return 0.45 * s

func _make_rock(body: Node3D, rng: RandomNumberGenerator) -> float:
	var r := rng.randf_range(0.6, 1.3)
	var sphere := SphereMesh.new()
	sphere.radius = r
	sphere.height = r * 2.0
	sphere.radial_segments = 8   # ít mặt cho trông góc cạnh kiểu low-poly
	sphere.rings = 4
	_add_mesh(body, sphere, Color(0.45, 0.45, 0.47), r * 0.35, Vector3(1.0, 0.7, 0.85))
	return r * 0.9

func _make_grave(body: Node3D) -> float:
	var stone := BoxMesh.new()
	stone.size = Vector3(0.8, 1.1, 0.25)
	_add_mesh(body, stone, Color(0.62, 0.62, 0.6), 0.55)
	var mound := BoxMesh.new()
	mound.size = Vector3(1.0, 0.25, 1.6)
	_add_mesh(body, mound, Color(0.35, 0.28, 0.2), 0.12)
	return 0.6

func _add_mesh(parent: Node3D, mesh: Mesh, color: Color, y: float, scale_v: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color)
	mi.position.y = y
	mi.scale = scale_v
	parent.add_child(mi)

func _mat(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		_materials[color] = m
	return _materials[color]


# ---------- Vách đá, ranh giới rặng tre, làng quê bên ngoài ----------

func _is_frame(x: int, z: int) -> bool:
	return x == 0 or z == 0 or x == cells - 1 or z == cells - 1

func _prop_material() -> StandardMaterial3D:
	if _prop_mat == null:
		_prop_mat = StandardMaterial3D.new()
		_prop_mat.vertex_color_use_as_albedo = true
		_prop_mat.roughness = 0.9
		_prop_mat.vertex_color_is_srgb = true
	return _prop_mat

# Vẽ nhiều bản của một mô hình bằng một MultiMesh (một lệnh vẽ)
func _scatter(kind: String, xforms: Array, shadows: bool = false, mat: Material = null) -> void:
	var mesh := prop_mesh(kind)
	if mesh == null or xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat if mat != null else _prop_material()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

func _xf(pos: Vector3, yaw: float, sc: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), pos)

# Bãi đá thành vách núi: mỗi ô đá vài tảng đá chồng lên nhau, xoay và to nhỏ khác nhau
func _build_cliffs(rects: Array[Rect2]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 7
	var xs: Array = []
	for r: Rect2 in rects:
		var n := int(r.size.x / CELL)
		for k in n:
			var c := Vector3(r.position.x + (k + 0.5) * CELL, 0.0, r.position.y + r.size.y * 0.5)
			var cell := world_to_cell(c)
			var inner := 0   # ô càng ở sâu trong bãi đá thì đá càng to, càng cao -> mép thoai thoải
			for d: Vector2i in DIRS:
				if get_cell(cell + d) == ROCK:
					inner += 1
			var big := 0.75 + inner * 0.22
			for j in 2 + int(inner >= 3):
				var off := Vector3(rng.randf_range(-0.9, 0.9), 0.0, rng.randf_range(-0.9, 0.9))
				var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
				var sc := big * rng.randf_range(0.8, 1.3)
				xs.append(Transform3D(b.scaled(Vector3(sc, sc * rng.randf_range(0.7, 1.3), sc)), c + off + Vector3(0, -0.1, 0)))
			if inner == 4 and rng.randf() < 0.6:   # đỉnh núi chồng thêm tảng
				var sc2 := rng.randf_range(1.0, 1.5)
				xs.append(_xf(c + Vector3(rng.randf_range(-0.4, 0.4), 1.0, rng.randf_range(-0.4, 0.4)), rng.randf() * TAU, sc2))
	var cliff := _prop_material().duplicate() as StandardMaterial3D
	cliff.albedo_color = Color(0.62, 0.6, 0.56)   # đá núi tối và ấm hơn đá rải lẻ, đỡ bị ánh trăng làm tím
	_scatter("rock", xs, true, cliff)

# Ranh giới: rặng tre dày hai lớp chạy quanh mép bản đồ, có va chạm để không ai đi ra
func _build_border(rng: RandomNumberGenerator) -> void:
	var xs: Array = []
	var edge := HALF - CELL * 0.5
	var steps := int(HALF * 2.0 / 2.4)
	for side in 4:
		for i in steps + 1:
			var t := -HALF + i * 2.4
			for layer in 2:
				var d := edge + layer * 2.2 + rng.randf_range(-0.4, 0.4)
				var along := t + rng.randf_range(-0.6, 0.6) + layer * 1.2
				var pos := Vector3(along, 0, d) if side == 0 else Vector3(along, 0, -d) if side == 1 else Vector3(d, 0, along) if side == 2 else Vector3(-d, 0, along)
				xs.append(_xf(pos, rng.randf() * TAU, rng.randf_range(0.9, 1.25)))
	_scatter("hedge_bamboo", xs, true)
	# Va chạm cho viền (4 tấm tường mỏng ngay mép trong)
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_SOLID
	body.collision_mask = 0
	add_child(body)
	for side in 4:
		var box := BoxShape3D.new()
		var cs := CollisionShape3D.new()
		if side < 2:
			box.size = Vector3(HALF * 2.0 + 8.0, 4.0, CELL)
			cs.position = Vector3(0, 2.0, edge * (1.0 if side == 0 else -1.0))
		else:
			box.size = Vector3(CELL, 4.0, HALF * 2.0 + 8.0)
			cs.position = Vector3(edge * (1.0 if side == 2 else -1.0), 2.0, 0)
		cs.shape = box
		body.add_child(cs)

# Làng quê bên ngoài ranh giới: ruộng lúa, nhà tranh, cổng làng, đình, cây cối. Không có va chạm.
func _build_outside(rng: RandomNumberGenerator) -> void:
	var lists := {}
	for k: String in ["paddy", "house", "pine", "banyan", "haystack", "bamboo", "lantern", "gate", "dinh", "fence", "well", "grave"]:
		lists[k] = []
	var inner := HALF + 4.0
	var outer := HALF + OUTSIDE
	# Ruộng lúa: thửa 6x6 xếp thành cánh đồng ở vài góc
	for field in 10:
		var ang := rng.randf() * TAU
		var d := rng.randf_range(inner + 10.0, outer - 10.0)
		var c := Vector2(cos(ang), sin(ang)) * d
		c = c.clamp(Vector2.ONE * -outer, Vector2.ONE * outer)
		if absf(c.x) < inner + 6.0 and absf(c.y) < inner + 6.0:
			continue
		for ix in 4:
			for iz in 3:
				var p := Vector3(c.x + ix * 6.4, 0.0, c.y + iz * 6.4)
				if absf(p.x) < inner + 3.0 and absf(p.z) < inner + 3.0:
					continue
				lists["paddy"].append(_xf(p, 0.0, 1.0))
	# Cổng làng ở giữa 4 cạnh, quay vào trong; nhà và cây rải quanh
	for side in 4:
		var yaw := side * PI / 2.0
		var dir := Vector3(sin(yaw), 0, cos(yaw))
		lists["gate"].append(_xf(dir * (inner + 2.0), yaw + PI, 1.3))
		for f in 6:   # hàng rào tre hai bên cổng
			var right := Vector3(dir.z, 0, -dir.x)
			for s in [-1.0, 1.0]:
				lists["fence"].append(_xf(dir * (inner + 2.0) + right * s * (3.5 + f * 2.0), yaw, 1.0))
	lists["dinh"].append(_xf(Vector3(0, 0, -(inner + 18.0)), 0.0, 1.4))
	var tries := 0
	var placed: Array[Vector2] = []
	while placed.size() < 260 and tries < 4000:
		tries += 1
		var p := Vector2(rng.randf_range(-outer, outer), rng.randf_range(-outer, outer))
		if absf(p.x) < inner and absf(p.y) < inner:
			continue
		var ok := true
		for q: Vector2 in placed:
			if q.distance_squared_to(p) < 9.0:
				ok = false
				break
		if not ok:
			continue
		placed.append(p)
		var roll := rng.randf()
		var kind := "pine"
		if roll < 0.1:
			kind = "house"
		elif roll < 0.16:
			kind = "banyan"
		elif roll < 0.26:
			kind = "haystack"
		elif roll < 0.42:
			kind = "bamboo"
		elif roll < 0.47:
			kind = "lantern"
		elif roll < 0.5:
			kind = "well"
		elif roll < 0.55:
			kind = "grave"
		lists[kind].append(_xf(Vector3(p.x, 0, p.y), rng.randf() * TAU, rng.randf_range(0.85, 1.25)))
	for k: String in lists:
		_scatter(k, lists[k], k in ["house", "dinh", "gate", "banyan"])


# ---------- Mặt nước: gợn sóng, phản chiếu (SSR + fresnel), lấp lánh ánh trăng, bọt ven bờ ----------

# Hàm dùng chung: đọc mặt nạ ô, làm mờ 5 điểm và bẻ cong mép bằng noise -> hình dạng tròn trịa, lồi lõm
const MASK_FN := """
uniform sampler2D mask : filter_linear, repeat_disable;
uniform float map_half = 90.0;
uniform float cell_n = 90.0;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float shape(vec2 p) {
	vec2 muv = (p + map_half) / (2.0 * map_half);
	vec2 wob = vec2(texture(sparkle, p * 0.045).r, texture(sparkle, p * 0.045 + vec2(0.37, 0.71)).r) - 0.5;
	muv += wob * 1.6 / cell_n;
	float t = 1.0 / cell_n;
	float m = 0.0;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			float w = (i == 0 ? 2.0 : 1.0) * (j == 0 ? 2.0 : 1.0);   // trọng số 1-2-1: làm mờ mịn, mép không vỡ vụn
			m += texture(mask, muv + vec2(float(i), float(j)) * t).r * w;
		}
	}
	return m / 16.0;
}
"""

const ROCKBED_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D sparkle : filter_linear_mipmap, repeat_enable;
""" + MASK_FN + """
void fragment() {
	float m = shape(wpos.xz);
	if (m < 0.4) discard;
	float n = texture(sparkle, wpos.xz * 0.18).r;
	float n2 = texture(sparkle, wpos.xz * 0.9).r;
	vec3 col = mix(vec3(0.03, 0.028, 0.024), vec3(0.075, 0.068, 0.055), n) * (0.85 + n2 * 0.3);
	ALBEDO = mix(vec3(0.055, 0.085, 0.04), col, smoothstep(0.4, 0.58, m));   // màu tuyến tính (shader không tự đổi sRGB)   // rìa lẫn vào cỏ
	ROUGHNESS = 1.0;
}
"""

const WATER_SHADER := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform vec3 deep : source_color = vec3(0.02, 0.07, 0.1);
uniform vec3 shallow : source_color = vec3(0.06, 0.2, 0.24);
uniform vec3 sky : source_color = vec3(0.16, 0.22, 0.38);
uniform sampler2D wave_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D wave_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D sparkle : filter_linear_mipmap, repeat_enable;
""" + MASK_FN + """
void fragment() {
	float m = shape(wpos.xz);
	if (m < 0.5) discard;
	float edge = smoothstep(0.5, 0.66, m);   // 0 sát bờ -> 1 giữa hồ
	vec2 uv = wpos.xz * 0.06;
	vec3 na = texture(wave_a, uv + TIME * vec2(0.012, 0.007)).rgb;
	vec3 nb = texture(wave_b, uv * 1.7 - TIME * vec2(0.009, 0.015)).rgb;
	NORMAL_MAP = normalize(mix(na, nb, 0.5));
	NORMAL_MAP_DEPTH = 1.0;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float var_n = texture(sparkle, wpos.xz * 0.02).r;
	float ripple = smoothstep(0.55, 0.75, (na.r + nb.g) * 0.5);   // vệt gợn sóng sáng
	ALBEDO = mix(mix(deep, shallow, var_n * 0.8), sky, fres * 0.6) + vec3(0.1, 0.16, 0.2) * ripple;
	ALBEDO = mix(vec3(0.16, 0.2, 0.17), ALBEDO, edge);   // nước nông đục màu bùn ven bờ
	ROUGHNESS = 0.04;
	METALLIC = 0.0;
	SPECULAR = 0.9;
	float sp = texture(sparkle, wpos.xz * 0.35 + TIME * vec2(0.05, -0.03)).r * texture(sparkle, wpos.xz * 0.27 - TIME * vec2(0.04, 0.06)).r;
	float foam = (1.0 - smoothstep(0.5, 0.545, m)) * (0.55 + 0.45 * sin(TIME * 1.8 + (wpos.x - wpos.z) * 0.9));
	EMISSION = vec3(0.75, 0.85, 1.0) * smoothstep(0.52, 0.6, sp) * 0.35 + sky * fres * 0.2 + vec3(0.45, 0.55, 0.6) * foam * 0.5;
}
"""

const FOAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float edge = 1.0 - UV.y;   // sáng sát bờ, mờ dần ra giữa hồ
	float wave = 0.5 + 0.5 * sin(TIME * 1.6 + (wpos.x + wpos.z) * 1.3);
	ALBEDO = vec3(0.55, 0.7, 0.8);
	ALPHA = pow(edge, 3.0) * (0.08 + 0.14 * wave);
}
"""

static var _water_mat: ShaderMaterial

static func water_material() -> ShaderMaterial:
	if _water_mat == null:
		var sh := Shader.new()
		sh.code = WATER_SHADER
		_water_mat = ShaderMaterial.new()
		_water_mat.shader = sh
		for pair: Array in [["wave_a", 0.02, 1], ["wave_b", 0.035, 7]]:
			var n := FastNoiseLite.new()
			n.frequency = pair[1]
			n.seed = pair[2]
			var t := NoiseTexture2D.new()
			t.width = 256
			t.height = 256
			t.seamless = true
			t.as_normal_map = true
			t.bump_strength = 6.0
			t.noise = n
			_water_mat.set_shader_parameter(pair[0], t)
		var sn := FastNoiseLite.new()
		sn.frequency = 0.08
		var st := NoiseTexture2D.new()
		st.width = 128
		st.height = 128
		st.seamless = true
		st.noise = sn
		_water_mat.set_shader_parameter("sparkle", st)
	return _water_mat

# Bọt sóng ven bờ + lá sen, hoa sen và lau sậy rải trên mặt hồ
func _build_shore() -> void:
	var foam: Array = []
	var pads: Array = []
	var reeds: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 11
	for z in cells:
		for x in cells:
			if grid[z * cells + x] != WATER:
				continue
			var c := cell_center(x, z)
			for d: Vector2i in DIRS:
				var nb := get_cell(Vector2i(x, z) + d)
				if nb == WATER:
					continue
				# dải bọt: rộng 1 ô, mép ngoài nằm ở bờ, quay vào trong hồ
				var dir := Vector3(d.x, 0, d.y)
				var pos := Vector3(c.x, 0.13, c.y) + dir * (CELL * 0.5 - 0.45)
				var basis := Basis(Vector3.UP, atan2(dir.x, dir.z))
				foam.append(Transform3D(basis.scaled(Vector3(CELL, 1.0, 0.9)), pos))
				if rng.randf() < 0.35:
					reeds.append(_xf(Vector3(c.x, 0.0, c.y) + dir * (CELL * 0.5 + 0.1) + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8)) * Vector3(absf(dir.z), 0, absf(dir.x)), rng.randf() * TAU, rng.randf_range(0.5, 0.8)))
			if rng.randf() < 0.12:
				pads.append(_xf(Vector3(c.x + rng.randf_range(-0.6, 0.6), 0.12, c.y + rng.randf_range(-0.6, 0.6)), rng.randf() * TAU, rng.randf_range(0.6, 1.0)))
	if false and not foam.is_empty():   # bọt ven bờ trông thành ô vuông trên lưới, tạm tắt
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var pm := PlaneMesh.new()
		pm.size = Vector2(1, 1)   # UV.y = 0 ở phía +Z... đặt sao cho mép bờ sáng nhất
		pm.orientation = PlaneMesh.FACE_Y
		mm.mesh = pm
		mm.instance_count = foam.size()
		for i in foam.size():
			mm.set_instance_transform(i, foam[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var fm := ShaderMaterial.new()
		var fs := Shader.new()
		fs.code = FOAM_SHADER
		fm.shader = fs
		mmi.material_override = fm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	var lily := Models.mesh("lotus")
	if lily != null and not pads.is_empty():
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.mesh = lily
		mm2.instance_count = pads.size()
		for i in pads.size():
			mm2.set_instance_transform(i, pads[i])
		var mi2 := MultiMeshInstance3D.new()
		mi2.multimesh = mm2
		mi2.material_override = Models.mat(Color(0.9, 0.9, 0.95), 0.0)
		mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi2)
	_scatter("bamboo", reeds)


# Cỏ và hoa dại rải khắp mặt đất (chỉ để nhìn, không va chạm), mọc thành từng đám theo noise
func _build_grass(rng: RandomNumberGenerator) -> void:
	var patch := FastNoiseLite.new()
	patch.seed = world_seed + 3
	patch.frequency = 0.06
	var grass: Array = []
	var flowers: Array = []
	var lim := HALF + OUTSIDE * 0.6
	var tries := 0
	while grass.size() < 4200 and tries < 20000:
		tries += 1
		var p := Vector2(rng.randf_range(-lim, lim), rng.randf_range(-lim, lim))
		if get_cell(world_to_cell(Vector3(p.x, 0, p.y))) == WATER:
			continue
		var d := patch.get_noise_2d(p.x, p.y)
		if d < -0.1:
			continue
		var xf := _xf(Vector3(p.x, 0.0, p.y), rng.randf() * TAU, rng.randf_range(0.7, 1.3))
		if d > 0.35 and rng.randf() < 0.3:
			flowers.append(xf)
		else:
			grass.append(xf)
	_scatter("grass", grass)
	_scatter("flowers", flowers)


var _rock_mat: ShaderMaterial

# Tấm phẳng phủ bản đồ, shader vẽ hồ / bãi đá theo mặt nạ ô
func _build_mask_plane(type: int, y: float) -> void:
	var img := Image.create(cells, cells, false, Image.FORMAT_R8)
	for z in cells:
		for x in cells:
			var on := grid[z * cells + x] == type and not (type == ROCK and _is_frame(x, z))
			img.set_pixel(x, z, Color(1, 1, 1) if on else Color(0, 0, 0))
	var tex := ImageTexture.create_from_image(img)
	var mat: ShaderMaterial
	if type == WATER:
		mat = water_material()
	else:
		if _rock_mat == null:
			var sh := Shader.new()
			sh.code = ROCKBED_SHADER
			_rock_mat = ShaderMaterial.new()
			_rock_mat.shader = sh
			_rock_mat.set_shader_parameter("sparkle", water_material().get_shader_parameter("sparkle"))
		mat = _rock_mat
	mat.set_shader_parameter("mask", tex)
	mat.set_shader_parameter("map_half", HALF)
	mat.set_shader_parameter("cell_n", float(cells))
	var pm := PlaneMesh.new()
	pm.size = Vector2(HALF * 2.0, HALF * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
