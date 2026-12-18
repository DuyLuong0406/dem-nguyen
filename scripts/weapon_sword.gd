extends Node3D

var player: Node3D
var weapon_name := "Gươm khí"
var level := 1
var max_level := 6

var damage := 16.0
var reach := 3.8
var arc := 2.2          # tổng góc quét (radian, khoảng 126 độ)
var interval := 1.1
var both_sides := false

var timer := 0.0
var blade_mat: StandardMaterial3D

func _ready() -> void:
	blade_mat = StandardMaterial3D.new()
	blade_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blade_mat.albedo_color = Color(0.85, 1.0, 1.0)

func _physics_process(delta: float) -> void:
	timer += delta
	if timer < player.cd(interval):
		return
	var target := _nearest_enemy(player.area(reach) + 1.5)
	if target == null:
		return   # giữ nguyên bộ đếm: chém ngay khi có kẻ địch lại gần
	timer = 0.0
	var dir := target.global_position - player.global_position
	dir.y = 0.0
	dir = dir.normalized()
	# Số nhát = 1 (+1 nếu chém hai phía) + Số lượng; các nhát chia đều quanh người
	var n := (2 if both_sides else 1) + int(player.amount_bonus)
	for k in n:
		_slash(dir.rotated(Vector3.UP, TAU * k / n))

func _nearest_enemy(max_dist: float) -> Node3D:
	var best := max_dist * max_dist
	var nearest: Node3D = null
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var d := player.global_position.distance_squared_to(e.global_position)
		if d < best:
			best = d
			nearest = e
	return nearest

func _slash(dir: Vector3) -> void:
	Sound.play(get_tree(), "sword", 0.1)
	var dmg: float = damage * player.damage_mult
	var cos_half := cos(arc / 2.0)
	var r: float = player.area(reach)
	var reach_eff := r + 0.6   # cộng nửa thân quái
	var r2 := reach_eff * reach_eff
	var origin: Vector3 = player.global_position
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var to := e.global_position - origin
		to.y = 0.0
		var d2 := to.length_squared()
		if d2 > r2:
			continue
		if d2 > 0.0001 and to.normalized().dot(dir) < cos_half:
			continue
		player.deal_damage(e, dmg, self)
	_draw_slash(dir)

func _draw_slash(dir: Vector3) -> void:
	var scene := get_tree().current_scene
	var r: float = player.area(reach)
	var blade: MeshInstance3D = Models.make(Models.evo("sword", evolved), r / 1.45, Color.WHITE if evolved else Color(0.75, 1.0, 1.0), 0.8)
	blade.position = Vector3(0, 0, -r * 0.33)   # Godot: phía trước là -Z, chuôi gần người

	var pivot := Node3D.new()
	pivot.add_child(blade)
	scene.add_child(pivot)
	pivot.global_position = Vector3(player.global_position.x, 0.6, player.global_position.z)

	var yaw := atan2(-dir.x, -dir.z)
	pivot.rotation.y = yaw - arc / 2.0
	var tw := pivot.create_tween()
	tw.tween_property(pivot, "rotation:y", yaw + arc / 2.0, 0.14)
	tw.tween_callback(pivot.queue_free)

	# Bóng mờ của nhát chém: vài lưỡi trong suốt rải trên cung quét
	var ghost_color := Color(1.0, 0.85, 0.35) if evolved else Color(0.55, 1.0, 1.0)
	Fx.slash(scene, pivot.global_position - Vector3(0, 0.1, 0), atan2(dir.x, dir.z), r, ghost_color, int(rad_to_deg(arc)), 0.24, 0.35)
	var tip: Vector3 = player.global_position + dir * r * 0.8
	Fx.burst(scene, Vector3(tip.x, 0.5, tip.z), Color(0.85, 1.0, 1.0), 5, 0.15, 5.0, 0.3)

var evolved := false

# Tiến hóa: Thần Kiếm
func evolve() -> void:
	evolved = true
	weapon_name = "Thần Kiếm"
	both_sides = true
	damage *= 1.3
	reach *= 1.3
	interval *= 0.8

func upgrade() -> void:
	level += 1
	if level == max_level:   # cấp tối đa: mạnh vọt lên
		damage *= 1.6
		reach *= 1.2
		interval *= 0.85
		return
	match level:
		2: reach *= 1.2
		3: damage *= 1.3
		4: both_sides = true
		5: interval *= 0.8
		_:
			damage *= 1.3
			reach *= 1.15

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: sát thương +60%, tầm +20%, chém nhanh hơn 15%"
	match level + 1:
		2: return "Tầm chém +20%"
		3: return "Sát thương +30%"
		4: return "Chém cả hai phía"
		5: return "Chém nhanh hơn 20%"
		_: return "Sát thương +30%, tầm chém +15%"

func get_stats() -> Array:
	return [
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
		["Tầm chém", "%.1f" % player.area(reach)],
		["Chu kỳ", "%.2f giây" % player.cd(interval)],
		["Số nhát mỗi lần", str((2 if both_sides else 1) + int(player.amount_bonus))],
	]
