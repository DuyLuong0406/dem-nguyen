extends Node3D

# Hoa sen: thả hoa sen nở dưới chân quái, hoa tỏa sóng nước đốt quái quanh đó vài giây.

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

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		_plant()
	var dmg: float = damage * player.damage_mult
	var r: float = player.area(radius)
	for i in range(flowers.size() - 1, -1, -1):
		var f: Dictionary = flowers[i]
		f["left"] -= delta
		f["tick"] -= delta
		var node: MeshInstance3D = f["node"]
		node.rotation.y += delta * 1.5
		if f["tick"] <= 0.0:
			f["tick"] = pulse
			for e: Node3D in get_tree().get_nodes_in_group("enemy"):
				var off: Vector3 = e.global_position - f["pos"]
				off.y = 0.0
				if off.length() < r:
					player.deal_damage(e, dmg, self)
		if f["left"] <= 0.0:
			node.queue_free()
			flowers.remove_at(i)

func _plant() -> void:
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
		# Bông sen ở giữa: vài cánh hoa phát sáng
		for k in 6:
			var petal := MeshInstance3D.new()
			var pm := SphereMesh.new()
			pm.radius = 0.22
			pm.height = 0.18
			pm.radial_segments = 6
			pm.rings = 3
			petal.mesh = pm
			petal.material_override = _petal_mat()
			petal.scale = Vector3(1.0, 1.0, 2.2) / mi.scale.x
			var ang := TAU * k / 6.0
			petal.position = Vector3(sin(ang) * 0.28 / mi.scale.x, 0.12, cos(ang) * 0.28 / mi.scale.x)
			petal.rotation.y = ang
			mi.add_child(petal)
		mi.global_position = pos + Vector3(0, 0.16, 0)   # nổi trên mặt nước (mặt hồ cao 0.1) để khỏi nhấp nháy
		flowers.append({"node": mi, "pos": pos, "left": player.dur(life), "tick": 0.0})

# Tiến hóa: Sen Ngàn Cánh
func evolve() -> void:
	evolved = true
	weapon_name = "Sen Ngàn Cánh"
	count += 2
	radius *= 1.4
	damage *= 1.5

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
		4: return "Hoa nở rộng thêm 20%"
		5: return "Hoa tồn tại lâu thêm 30%"
	return "TỐI ĐA: thêm 1 hoa, sát thương +60%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi nhịp", "%.1f" % (damage * player.damage_mult)],
		["Số hoa", str(count + int(player.amount_bonus))],
		["Bán kính", "%.1f m" % player.area(radius)],
	]

static var _pm: StandardMaterial3D
static func _petal_mat() -> StandardMaterial3D:
	if _pm == null:
		_pm = Fx.glow_mat(Color(1.0, 0.65, 0.85), 1.4)
	return _pm
