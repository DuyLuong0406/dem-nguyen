extends Node3D

# Hũ hồn: mở nắp hũ, một vòng hồn lan rộng từ chỗ bạn ra, trúng mọi quái nó đi qua.

var player: Node3D
var weapon_name := "Hũ hồn"
var level := 1
var max_level := 5

var damage := 12.0
var max_radius := 5.5
var interval := 3.5
var grow_time := 0.8
var evolved := false

var timer := 0.0
var waves: Array = []   # {center, t, hit, delay}

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		_open()
	var dmg: float = damage * player.damage_mult
	var r_max: float = player.area(max_radius)
	for i in range(waves.size() - 1, -1, -1):
		var w: Dictionary = waves[i]
		if w["delay"] > 0.0:
			w["delay"] -= delta
			if w["delay"] <= 0.0:
				w["center"] = player.global_position
				Fx.ring(get_tree().current_scene, Vector3(w["center"].x, 0.1, w["center"].z), r_max, Color(0.75, 0.6, 1.0), grow_time)
			continue
		w["t"] += delta
		var r: float = r_max * minf(w["t"] / grow_time, 1.0)
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			if w["hit"].has(e):
				continue
			var off: Vector3 = e.global_position - w["center"]
			off.y = 0.0
			if off.length() < r:
				w["hit"][e] = true
				player.deal_damage(e, dmg, self)
		if w["t"] >= grow_time:
			waves.remove_at(i)

func _open() -> void:
	var rings := 1 + int(player.amount_bonus) + (1 if evolved else 0)
	var jar: MeshInstance3D = Models.make("urn", 1.0, Color(0.85, 0.75, 1.0) if evolved else Color.WHITE, 0.2)   # hũ hồn bật nắp cạnh người
	if jar != null:
		var side: Vector3 = player.last_move_dir.rotated(Vector3.UP, PI / 2)
		Fx.pop_model(get_tree().current_scene, jar, player.global_position + side * 1.1 + Vector3(0, 0.3, 0), 0.4 * rings + 0.5, 0.4, 1.0)
	for i in rings:
		waves.append({"center": player.global_position, "t": 0.0, "hit": {}, "delay": 0.001 + i * 0.35})
	Sound.play(get_tree(), "skill", 0.2)

# Tiến hóa: Hũ Thất Tinh
func evolve() -> void:
	evolved = true
	weapon_name = "Hũ Thất Tinh"
	damage *= 2.0

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 1.8
		max_radius *= 1.2
		return
	match level:
		2: damage *= 1.35
		3: max_radius *= 1.2
		4: interval *= 0.8

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Sát thương +35%"
		3: return "Vòng hồn lan xa thêm 20%"
		4: return "Mở hũ nhanh hơn 20%"
	return "TỐI ĐA: sát thương +80%, lan xa thêm 20%"

func get_stats() -> Array:
	return [
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
		["Tầm lan", "%.1f m" % player.area(max_radius)],
		["Hồi chiêu", "%.2f giây" % player.cd(interval)],
	]
