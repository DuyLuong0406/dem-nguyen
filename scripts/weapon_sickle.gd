extends Node3D

# Lưỡi liềm: tung nhiều lưỡi liềm xoắn ốc tỏa ra từ người như cánh quạt nở, càng xa càng nhanh; quái trúng bị chảy máu thêm.

var player: Node3D
var weapon_name := "Lưỡi liềm"
var level := 1
var max_level := 6

var damage := 9.0
var count := 3
var reach := 6.0
var flight := 1.6
var interval := 2.2
var evolved := false

var timer := 0.0
var blades: Array = []   # {node, t, angle, hit_out, hit_back}

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		_throw()
	var dmg: float = damage * player.damage_mult
	var r_max: float = player.area(reach)
	for i in range(blades.size() - 1, -1, -1):
		var b: Dictionary = blades[i]
		b["t"] += delta
		var k: float = b["t"] / flight
		var r: float = r_max * k
		var a: float = b["angle"] + k * PI * 1.5
		var node: MeshInstance3D = b["node"]
		node.global_position = player.global_position + Vector3(cos(a) * r, 0.9, sin(a) * r)
		node.rotation.y += delta * 18.0
		var hits: Dictionary = b["hit_out"]
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			if hits.has(e):
				continue
			var off := e.global_position - node.global_position
			off.y = 0.0
			if off.length() < 0.8 * e.size_mult:
				hits[e] = true
				player.deal_damage(e, dmg, self)
				_bleed(e, dmg * 0.4)
		if k >= 1.0:
			node.queue_free()
			blades.remove_at(i)

# Chảy máu: thêm 3 lần sát thương nhỏ trong 1.5 giây
func _bleed(e: Node3D, per_tick: float) -> void:
	var wr: WeakRef = weakref(e)   # quái có thể chết trước khi máu chảy xong
	for t in 3:
		get_tree().create_timer(0.5 * (t + 1), false).timeout.connect(func() -> void:
			var x: Variant = wr.get_ref()
			if x != null and not (x as Node).is_queued_for_deletion():
				player.deal_damage(x, per_tick / 3.0, self))

func _throw() -> void:
	Sound.play(get_tree(), "sickle", 0.1)
	var n: int = count + int(player.amount_bonus)
	var base := randf() * TAU
	for i in n:
		var mi := MeshInstance3D.new()
		mi.mesh = _sickle_mesh()
		mi.material_override = _blade_mat(evolved)
		var handle := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(0.1, 0.1, 0.55)
		handle.mesh = hb
		handle.material_override = _handle_mat()
		handle.position = Vector3(0.47, 0, -0.52)   # nối liền gốc lưỡi
		handle.rotation.y = -0.2
		mi.add_child(handle)
		mi.scale = Vector3.ONE * 1.6
		mi.top_level = true
		add_child(mi)
		var tip := Node3D.new()   # vệt sáng bám theo sống lưỡi, không phải tâm (tâm lưỡi liềm rỗng)
		tip.position = Vector3(-0.35, 0, 0.35)
		mi.add_child(tip)
		Fx.trail(tip, Color(0.45, 0.6, 0.8) if not evolved else Color(0.9, 0.75, 0.35), 0.22, 14)
		blades.append({"node": mi, "t": 0.0, "angle": base + i * TAU / n, "hit_out": {}, "hit_back": {}})

# Tiến hóa: Liềm Trăng Khuyết
func evolve() -> void:
	evolved = true
	weapon_name = "Liềm Trăng Khuyết"
	count += 2
	damage *= 1.8
	reach *= 1.2

func upgrade() -> void:
	level += 1
	if level == max_level:
		count += 1
		damage *= 1.6
		return
	match level:
		2: count += 1
		3: damage *= 1.35
		4: reach *= 1.2
		5: interval *= 0.85

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Ném thêm 1 liềm"
		3: return "Sát thương +35%"
		4: return "Bay xa thêm 20%"
		5: return "Ném nhanh hơn 15%"
	return "TỐI ĐA: thêm 1 liềm, sát thương +60%"

func get_stats() -> Array:
	return [
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
		["Số liềm", str(count + int(player.amount_bonus))],
		["Tầm bay", "%.1f m" % player.area(reach)],
	]

# ---- Hình lưỡi liềm: lưỡi cong hình chữ C, bản rộng ở gốc, nhọn dần ra mũi, có cán gỗ ----
static var _mesh: ArrayMesh
static var _mats: Dictionary = {}

static func _sickle_mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	var a0 := deg_to_rad(-35.0)
	var a1 := deg_to_rad(215.0)
	var big := 0.5
	var steel := Color(0.72, 0.78, 0.85)
	var edge := Color(1.0, 1.0, 1.0)
	var prev_o := Vector3.ZERO
	var prev_i := Vector3.ZERO
	for i in n + 1:
		var t := float(i) / n
		var a := lerpf(a0, a1, t)
		var w := 0.26 * pow(1.0 - t, 0.6) + 0.01   # bản lưỡi thu nhỏ dần thành mũi nhọn
		var o := Vector3(cos(a) * big, 0, sin(a) * big)
		var inn := Vector3(cos(a) * (big - w), 0, sin(a) * (big - w))
		if i > 0:
			for v: Array in [[prev_o, steel], [prev_i, edge], [o, steel], [o, steel], [prev_i, edge], [inn, edge]]:
				st.set_color(v[1])
				st.set_normal(Vector3.UP)
				st.add_vertex(v[0])
		prev_o = o
		prev_i = inn
	_mesh = st.commit()
	return _mesh

static func _blade_mat(gold: bool) -> StandardMaterial3D:
	var key := "gold" if gold else "steel"
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(1.0, 0.85, 0.4) if gold else Color.WHITE
		m.metallic = 0.6
		m.roughness = 0.3
		m.emission_enabled = true
		m.emission = Color(1.0, 0.8, 0.35) if gold else Color(0.6, 0.75, 0.9)
		m.emission_energy_multiplier = 0.6
		_mats[key] = m
	return _mats[key]

static func _handle_mat() -> StandardMaterial3D:
	if not _mats.has("wood"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.45, 0.28, 0.14)
		_mats["wood"] = m
	return _mats["wood"]
