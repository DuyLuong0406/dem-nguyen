extends Node3D

# Tù và: thổi một hồi tù và, sóng âm hình nón lan dài về phía trước, đánh và đẩy bật quái.

var player: Node3D
var weapon_name := "Tù và"
var level := 1
var max_level := 6

var damage := 24.0
var length := 9.0
var arc := 40.0
var interval := 3.2
var push := 12.0
var evolved := false

var timer := 0.0

func _physics_process(delta: float) -> void:
	timer += delta
	if timer < player.cd(interval):
		return
	timer = 0.0
	var dir: Vector3 = player.last_move_dir
	var target: Node3D = player._find_nearest_enemy()
	if target != null:
		dir = target.global_position - player.global_position
		dir.y = 0.0
		dir = dir.normalized()
	var dirs := [dir]
	if evolved:
		dirs = [dir, dir.rotated(Vector3.UP, TAU / 3.0), dir.rotated(Vector3.UP, -TAU / 3.0)]
	for k in int(player.amount_bonus):
		dirs.append(dir.rotated(Vector3.UP, PI + (k - int(player.amount_bonus) * 0.5) * 0.6))
	for d: Vector3 in dirs:
		_blow(d)
	Sound.play(get_tree(), "boss_roar", 0.15)

func _blow(dir: Vector3) -> void:
	var p: Vector3 = player.global_position
	var L: float = player.area(length)
	var half := deg_to_rad(arc) * 0.5
	var dmg: float = damage * player.damage_mult
	var scene := get_tree().current_scene
	var col := Color(0.95, 0.85, 0.6) if not evolved else Color(0.6, 0.9, 1.0)
	for k in 4:   # các vòng sóng âm nối nhau dọc theo hướng thổi
		var t := (k + 1) / 4.0
		Fx.slash(scene, Vector3(p.x, 0.4, p.z) + dir * 0.2, atan2(dir.x, dir.z), L * t, col, int(arc), 0.18 + 0.06 * k, 0.85)
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off := e.global_position - p
		off.y = 0.0
		var dist := off.length()
		if dist > L + 0.4 or dist < 0.01:
			continue
		if absf(dir.signed_angle_to(off, Vector3.UP)) <= half + 0.1:
			player.deal_damage(e, dmg, self)
			if is_instance_valid(e) and e.has_method("knockback"):
				e.knockback(off / dist * push)

# Tiến hóa: Tù Và Gọi Gió (cặp Sừng trâu)
func evolve() -> void:
	evolved = true
	weapon_name = "Tù Và Gọi Gió"
	damage *= 1.6
	length += 3.0

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 1.6
		arc += 20.0
		return
	match level:
		2: damage *= 1.3
		3: length += 2.0
		4: interval *= 0.85
		5: push += 5.0

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Sát thương +30%"
		3: return "Sóng âm dài thêm 2m"
		4: return "Thổi nhanh hơn 15%"
		5: return "Đẩy lùi mạnh hơn"
	return "TỐI ĐA: sát thương +60%, nón rộng thêm 20 độ"

func get_stats() -> Array:
	return [
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
		["Tầm sóng", "%.1f m" % player.area(length)],
		["Hồi chiêu", "%.2f giây" % player.cd(interval)],
	]
