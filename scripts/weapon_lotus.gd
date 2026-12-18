extends Node3D

# Hoa sen: thả nụ sen giữa đám quái, nụ nở rồi phóng cánh sen tỏa ra mọi hướng, cánh xuyên qua quái.
# Đứng gần hoa đang nở thì được hồi chút máu (Thầy lang).

var player: Node3D
var weapon_name := "Hoa sen"
var level := 1
var max_level := 6

var damage := 8.0
var count := 1
var radius := 1.8
var interval := 3.0
var life := 3.0
var pulse := 0.5
var evolved := false

var timer := 0.0
var flowers: Array = []   # {node, pos, left, tick}
var petals: Array = []    # {node, dir, dist, hits}
var petal_n := 8
const PETAL_SPEED := 9.0

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		_plant()
	var r: float = player.area(radius)
	for i in range(flowers.size() - 1, -1, -1):
		var f: Dictionary = flowers[i]
		f["left"] -= delta
		f["tick"] -= delta
		var node: MeshInstance3D = f["node"]
		node.rotation.y += delta * 1.5
		if f["tick"] <= 0.0:   # mỗi nhịp nở: một vòng cánh sen, xoay lệch nửa nhịp cho kín
			f["tick"] = pulse * 2.0
			f["wave"] += 1
			_bloom(f["pos"], f["wave"] * PI / petal_n)
			if player.global_position.distance_to(f["pos"]) < r + 1.0:
				player.heal(0.5 * (2.0 if evolved else 1.0))
		if f["left"] <= 0.0:
			node.queue_free()
			flowers.remove_at(i)
	var dmg: float = damage * player.damage_mult
	var reach_max: float = player.area(radius) * 3.0
	for i in range(petals.size() - 1, -1, -1):
		var pt: Dictionary = petals[i]
		var node: MeshInstance3D = pt["node"]
		var step: float = PETAL_SPEED * delta
		pt["dist"] += step
		node.global_position += pt["dir"] * step
		node.rotation.y += delta * 10.0
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			if pt["hits"].has(e):
				continue
			var off: Vector3 = e.global_position - node.global_position
			off.y = 0.0
			if off.length() < 0.6 * e.size_mult:
				pt["hits"][e] = true
				player.deal_damage(e, dmg, self)
		if pt["dist"] > reach_max:
			node.queue_free()
			petals.remove_at(i)

func _plant() -> void:
	Sound.play(get_tree(), "lotus", 0.1)
	var near: Array = []
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(player.global_position) < 9.0:
			near.append(e)
	var n: int = count + int(player.amount_bonus)
	for i in n:
		var pos: Vector3
		if near.is_empty():
			pos = player.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
		else:
			pos = (near.pick_random() as Node3D).global_position
		pos.y = 0.0
		var mi := Fx.area(Color(1.0, 0.45, 0.7), 1.0, 0.2)
		mi.scale = Vector3(player.area(radius), 1.0, player.area(radius))
		mi.top_level = true
		add_child(mi)
		# Bông sen nở giữa vùng nước
		var flower: MeshInstance3D = Models.make(Models.evo("lotus", evolved), 1.1 / mi.scale.x, Color.WHITE, 0.25)
		if flower != null:
			flower.scale = Vector3(1.1 / mi.scale.x, 1.1, 1.1 / mi.scale.z)
			flower.position.y = 0.05
			mi.add_child(flower)
		mi.global_position = pos + Vector3(0, 0.16, 0)   # nổi trên mặt nước (mặt hồ cao 0.1) để khỏi nhấp nháy
		flowers.append({"node": mi, "pos": pos, "left": player.dur(life), "tick": 0.4, "wave": 0})

# Tiến hóa: Sen Ngàn Cánh
func evolve() -> void:
	evolved = true
	weapon_name = "Sen Ngàn Cánh"
	count += 1
	petal_n = 14
	damage *= 1.5

func _bloom(pos: Vector3, offset: float) -> void:
	var scene := get_tree().current_scene
	for k in petal_n:
		var d := Vector3.FORWARD.rotated(Vector3.UP, offset + TAU * k / petal_n)
		var mi := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.25, 0.45, 0.06)
		mi.mesh = pm
		mi.material_override = _petal_mat()
		scene.add_child(mi)
		mi.global_position = pos + Vector3(0, 0.45, 0)
		mi.rotation = Vector3(PI / 2, atan2(d.x, d.z), 0)
		petals.append({"node": mi, "dir": d, "dist": 0.0, "hits": {}})
	Fx.ring(scene, Vector3(pos.x, 0.2, pos.z), 1.2, Color(1.0, 0.6, 0.8), 0.3)

func upgrade() -> void:
	level += 1
	if level == max_level:
		count += 1
		damage *= 1.6
		return
	match level:
		2: count += 1
		3: damage *= 1.35
		4: radius *= 1.2
		5: life *= 1.3

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Thả thêm 1 hoa sen"
		3: return "Sát thương +35%"
		4: return "Cánh sen bay xa thêm 20%"
		5: return "Hoa tồn tại lâu thêm 30%"
	return "TỐI ĐA: thêm 1 hoa, sát thương +60%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi cánh", "%.1f" % (damage * player.damage_mult)],
		["Số hoa", str(count + int(player.amount_bonus))],
		["Cánh mỗi lần nở", str(petal_n)],
	]

static var _pm: StandardMaterial3D
static func _petal_mat() -> StandardMaterial3D:
	if _pm == null:
		_pm = Fx.glow_mat(Color(1.0, 0.65, 0.85), 1.4)
	return _pm
