extends Node3D

var player: Node3D
var weapon_name := "Lửa thiêng"
var level := 1
var max_level := 5

var damage := 4.5          # mỗi nhịp
var radius := 3.0
var tick_time := 0.5

var timer := 0.0
var disc: MeshInstance3D
var rim: MeshInstance3D
var t := 0.0

func _ready() -> void:
	position = Vector3(0, -0.95, 0)   # sát mặt sàn (người chơi đứng ở y = 1)

	# Vòng lửa: vùng phép viền sáng, vành bùa xoay (shader trong Fx.area)
	disc = Fx.area(Color(1.0, 0.45, 0.1), 1.0, 0.25)
	disc.position.y = 0.06
	add_child(disc)
	rim = Fx.area(Color(1.0, 0.75, 0.3), 0.45, -0.4)   # lớp thứ hai quay ngược, nhỏ hơn chút
	rim.position.y = 0.07
	add_child(rim)
	_update_visual()

func _update_visual() -> void:
	var r: float = player.area(radius)
	var flicker := 1.0 + sin(t * 9.0) * 0.03 + sin(t * 23.0) * 0.02
	disc.scale = Vector3(r, 1.0, r) * Vector3(flicker, 1.0, flicker)
	rim.scale = Vector3(r, 1.0, r) * 0.82
	(disc.material_override as ShaderMaterial).set_shader_parameter("strength", 0.85 + 0.15 * sin(t * 6.0))

func _physics_process(delta: float) -> void:
	t += delta
	_update_visual()   # Phạm vi có thể đổi bất cứ lúc nào
	timer += delta
	var tick: float = player.cd(tick_time)
	if timer < tick:
		return
	timer -= tick

	var dmg: float = damage * player.damage_mult
	var reach: float = player.area(radius) + 0.5   # cộng nửa thân quái để chạm mép cũng trúng
	var r2 := reach * reach
	var center := player.global_position

	# Tàn lửa bốc lên ở vài điểm trên vòng mỗi nhịp đốt
	var scene := get_tree().current_scene
	for k in 3:
		var a := randf() * TAU
		var p: Vector3 = center + Vector3(cos(a), 0.0, sin(a)) * randf_range(0.3, 1.0) * player.area(radius)
		Fx.burst(scene, Vector3(p.x, 0.15, p.z), Color(1.0, 0.5, 0.1) if not evolved else Color(1.0, 0.2, 0.1), 3, 0.12, 2.5, 0.45)
	for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
		var dx := enemy.global_position.x - center.x
		var dz := enemy.global_position.z - center.z
		if dx * dx + dz * dz <= r2:
			player.deal_damage(enemy, dmg, self)

var evolved := false

# Tiến hóa: Hỏa Ngục Thiêng
func evolve() -> void:
	evolved = true
	weapon_name = "Hỏa Ngục Thiêng"
	damage *= 2.0
	radius *= 1.4
	(disc.material_override as ShaderMaterial).set_shader_parameter("color", Color(1.0, 0.2, 0.08))
	(rim.material_override as ShaderMaterial).set_shader_parameter("color", Color(1.0, 0.55, 0.2))

func upgrade() -> void:
	level += 1
	if level == max_level:   # cấp tối đa: mạnh vọt lên
		radius *= 1.3
		damage *= 1.6
		_update_visual()
		return
	if level % 2 == 0:
		radius *= 1.25
		_update_visual()
	else:
		damage *= 1.3

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: vòng lửa rộng thêm 30%, sát thương +60%"
	if (level + 1) % 2 == 0:
		return "Vòng lửa rộng thêm 25%"
	return "Sát thương +30%"

func get_stats() -> Array:
	var dmg: float = damage * player.damage_mult
	return [
		["Sát thương mỗi nhịp", "%.1f" % dmg],
		["Nhịp đốt", "%.1f lần/giây" % (1.0 / player.cd(tick_time))],
		["Bán kính", "%.1f" % player.area(radius)],
		["Sát thương/giây (lý thuyết)", "%.1f" % (dmg / player.cd(tick_time))],
	]
