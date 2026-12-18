extends Node3D

# Rắc vôi: rắc một vòng vôi trắng dưới chân quái gần đó; ma bước vào vòng bị đốt liên tục.

var player: Node3D
var weapon_name := "Rắc vôi"
var level := 1
var max_level := 5

var damage := 8.0        # mỗi nhịp
var radius := 2.0
var duration := 3.0
var interval := 3.5
var pools := 1
var tick := 0.4

var timer := 0.0
var zones: Array = []    # {node, pos, life, tick}

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		for i in pools + int(player.amount_bonus):
			_spawn_zone()
	_update_zones(delta)

func _spawn_zone() -> void:
	Sound.play(get_tree(), "lime", 0.1)
	var center: Vector3 = player.global_position
	var target := center + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
	var enemies := get_tree().get_nodes_in_group("enemy")
	if not enemies.is_empty():
		var near: Array = []
		for e: Node3D in enemies:
			if e.global_position.distance_to(center) < 10.0:
				near.append(e)
		if not near.is_empty():
			var pick: Node3D = near.pick_random()
			target = pick.global_position
	target.y = 0.06

	var mi := Fx.area(Color(0.6, 1.0, 0.6) if evolved else Color(0.85, 0.85, 0.8), 0.9, 0.1)
	mi.top_level = true
	add_child(mi)
	mi.global_position = target
	Fx.burst(get_tree().current_scene, target + Vector3(0, 0.3, 0), Color(1, 1, 1), 14, 0.12, 5.0, 0.5)
	var r: float = player.area(radius)
	mi.scale = Vector3(r, 1.0, r)
	zones.append({"node": mi, "pos": target, "life": player.dur(duration), "tick": 0.0, "r": r})

func _update_zones(delta: float) -> void:
	var dmg: float = damage * player.damage_mult
	for i in range(zones.size() - 1, -1, -1):
		var z: Dictionary = zones[i]
		z["life"] -= delta
		z["tick"] -= delta
		if z["tick"] <= 0.0:
			z["tick"] = tick
			var p: Vector3 = z["pos"]
			var zr: float = z["r"] + 0.4
			Fx.burst(get_tree().current_scene, p + Vector3(randf_range(-1, 1), 0.2, randf_range(-1, 1)) * z["r"] * 0.6, Color(0.95, 0.95, 0.9), 3, 0.1, 2.0, 0.4)
			var r2 := zr * zr
			for e: Node3D in get_tree().get_nodes_in_group("enemy"):
				var dx := e.global_position.x - p.x
				var dz := e.global_position.z - p.z
				if dx * dx + dz * dz <= r2:
					player.deal_damage(e, dmg, self)
		if z["life"] <= 0.0:
			(z["node"] as Node).queue_free()
			zones.remove_at(i)

var evolved := false

# Tiến hóa: Vôi Trừ Tà
func evolve() -> void:
	evolved = true
	weapon_name = "Vôi Trừ Tà"
	pools += 2
	radius *= 1.3
	damage *= 1.3
	duration += 1.0

func upgrade() -> void:
	level += 1
	if level == max_level:   # cấp tối đa: mạnh vọt lên
		pools += 1
		damage *= 1.6
		return
	match level:
		2, 5:
			pools += 1
		3:
			radius *= 1.25
		_:
			damage *= 1.3
			duration += 0.5

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: thêm 1 vòng vôi, sát thương +60%"
	match level + 1:
		2, 5:
			return "Rắc thêm 1 vòng vôi"
		3:
			return "Vòng vôi rộng thêm 25%"
	return "Sát thương +30%, tồn tại lâu hơn 0.5 giây"

func get_stats() -> Array:
	return [
		["Sát thương mỗi nhịp", "%.1f" % (damage * player.damage_mult)],
		["Số vòng mỗi lần", str(pools + int(player.amount_bonus))],
		["Bán kính", "%.1f" % player.area(radius)],
		["Tồn tại", "%.1f giây" % player.dur(duration)],
	]
