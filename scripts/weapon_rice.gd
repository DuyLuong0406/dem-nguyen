extends Node3D

# Gạo muối: vốc gạo muối trừ tà ném tỏa hình quạt về phía quái gần nhất, trúng mọi quái trong quạt.

var player: Node3D
var weapon_name := "Gạo muối"
var level := 1
var max_level := 5

var damage := 15.0
var radius := 4.2
var arc := 70.0          # độ
var interval := 1.7
var evolved := false

var timer := 0.0

func _physics_process(delta: float) -> void:
	timer += delta
	if timer < player.cd(interval):
		return
	var target: Node3D = player._find_nearest_enemy()
	if target == null or target.global_position.distance_to(player.global_position) > player.area(radius) + 3.0:
		return
	timer = 0.0
	var base := target.global_position - player.global_position
	base.y = 0.0
	base = base.normalized()
	var n: int = 1 + int(player.amount_bonus)
	for i in n:
		_throw(base.rotated(Vector3.UP, TAU * i / n))
	Sound.play(get_tree(), "lime", 0.1)

func _throw(dir: Vector3) -> void:
	var p: Vector3 = player.global_position
	var r: float = player.area(radius)
	var half := deg_to_rad(arc) * 0.5
	var dmg: float = damage * player.damage_mult
	var scene := get_tree().current_scene
	var col := Color(1.0, 0.95, 0.8) if not evolved else Color(1.0, 0.85, 0.4)
	Fx.slash(scene, Vector3(p.x, 0.5, p.z), atan2(dir.x, dir.z), r, col, int(arc), 0.25, 0.15)
	for k in 5:   # hạt gạo bay tỏa
		var d := dir.rotated(Vector3.UP, randf_range(-half, half))
		Fx.burst(scene, p + d * r * randf_range(0.4, 0.95) + Vector3(0, 0.5, 0), col, 3, 0.07, 2.0, 0.3)
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off := e.global_position - p
		off.y = 0.0
		var dist := off.length()
		if dist > r + 0.4 or dist < 0.01:
			continue
		if absf(dir.signed_angle_to(off, Vector3.UP)) <= half + 0.15:
			player.deal_damage(e, dmg, self)
			if evolved and is_instance_valid(e) and e.has_method("apply_slow"):
				e.apply_slow(0.7, 1.0)

# Tiến hóa: Gạo Nếp Thần (cặp Ống tiền tre)
func evolve() -> void:
	evolved = true
	weapon_name = "Gạo Nếp Thần"
	arc = 150.0
	damage *= 1.8

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 1.6
		arc += 30.0
		return
	match level:
		2: damage *= 1.3
		3: radius += 1.0
		4: interval *= 0.85

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Sát thương +30%"
		3: return "Ném xa thêm 1m"
		4: return "Ném nhanh hơn 15%"
	return "TỐI ĐA: sát thương +60%, quạt rộng thêm 30 độ"

func get_stats() -> Array:
	return [
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
		["Tầm ném", "%.1f m" % player.area(radius)],
		["Độ rộng quạt", "%d độ" % roundi(arc)],
		["Hồi chiêu", "%.2f giây" % player.cd(interval)],
	]
