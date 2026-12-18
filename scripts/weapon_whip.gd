extends Node3D

# Roi mây: quất một đường dài sang ngang (bên phải, từ cấp 2 quất cả bên trái).

var player: Node3D
var weapon_name := "Roi mây"
var level := 1
var max_level := 5

var damage := 22.0
var length := 4.5
var width := 1.3
var interval := 1.4
var both_sides := false
var evolved := false

var timer := 0.0

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		_lash(1.0)
		if both_sides:
			get_tree().create_timer(0.15, false).timeout.connect(_lash.bind(-1.0))

func _lash(side: float) -> void:
	if not is_inside_tree():
		return
	Sound.play(get_tree(), "whip", 0.1)
	var fwd: Vector3 = player.last_move_dir
	var right := Vector3(-fwd.z, 0, fwd.x) * side
	var center: Vector3 = player.global_position
	var len_m: float = player.area(length)
	var half_w: float = player.area(width) * 0.5
	var c0 := center + right * 0.4 + Vector3(0, 0.5, 0)
	Fx.streak(get_tree().current_scene, c0, c0 + right * len_m, half_w * 1.6, Color(0.95, 0.75, 0.3) if evolved else Color(0.5, 0.95, 0.35), 0.22)
	var dmg: float = damage * player.damage_mult
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off := e.global_position - center
		off.y = 0.0
		var along := off.dot(right)
		if along > 0.0 and along < len_m + 0.8 and absf(off.dot(fwd)) < half_w + 0.5:
			player.deal_damage(e, dmg, self)
			if evolved:
				player.heal(0.2)

# Tiến hóa: Roi Rồng Mây (cặp Hút máu)
func evolve() -> void:
	evolved = true
	weapon_name = "Roi Rồng Mây"
	damage *= 3.0
	length *= 1.3
	both_sides = true

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 1.6
		interval *= 0.8
		return
	match level:
		2: both_sides = true
		3: damage *= 1.3
		4: length *= 1.25

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Quất cả bên trái"
		3: return "Sát thương +30%"
		4: return "Roi dài thêm 25%"
	return "TỐI ĐA: sát thương +60%, quất nhanh hơn 20%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi lần quất", "%.1f" % (damage * player.damage_mult)],
		["Độ dài roi", "%.1f m" % player.area(length)],
		["Hai bên", "Có" if both_sides else "Không"],
	]
