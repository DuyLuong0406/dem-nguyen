extends ActiveSkill

# Gọi Thần Đất [T]: ông Địa bụng to hiện ra cạnh bạn vài giây, cứ một lúc lại dậm đất làm choáng và đánh quái quanh ông.

var stay := 8.0
var radius := 5.0
var stun := 0.8
var damage := 26.0
var stomp_every := 1.5
var evolved := false
var god: Node3D
var left := 0.0
var stomp_t := 0.0

func _init() -> void:
	max_level = 4
	weapon_name = "Gọi Thần Đất"
	action_name = "skill_earthgod"
	key_code = KEY_T
	key_label = "T"
	base_cooldown = 26.0

func _box(parent: Node3D, size: Vector3, pos: Vector3, col: Color, glow: float = 0.3) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = Fx.glow_mat(col, glow)
	mi.position = pos
	parent.add_child(mi)

func _activate() -> void:
	if is_instance_valid(god):
		god.queue_free()
	god = Node3D.new()
	god.top_level = true
	add_child(god)
	var robe := Color(1.0, 0.8, 0.3) if evolved else Color(0.85, 0.55, 0.2)
	var model := Models.make("earth_god", 1.0, Color(1.0, 0.9, 0.6) if evolved else Color.WHITE, 0.3 if evolved else 0.05)
	if model != null:
		god.add_child(model)
	else:
		_body_boxes(robe)
	god.global_position = player.global_position + Vector3(1.5, 0, 0.5)
	god.global_position.y = 0.0
	god.scale = Vector3.ONE * (1.5 if evolved else 1.15)
	god.rotation.y = PI   # quay mặt về phía camera
	left = player.dur(stay) * player.summon_life
	stomp_t = 0.3
	Fx.burst(get_tree().current_scene, god.global_position + Vector3(0, 1, 0), Color(1.0, 0.8, 0.4), 16, 0.25, 4.0, 0.5)

func _body_boxes(robe: Color) -> void:
	var body := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.75
	sp.height = 1.4
	body.mesh = sp
	body.material_override = Fx.glow_mat(robe, 0.4)
	body.position.y = 0.8
	god.add_child(body)
	_box(god, Vector3(0.6, 0.55, 0.55), Vector3(0, 1.75, 0), Color(1.0, 0.85, 0.7), 0.3)    # đầu
	_box(god, Vector3(0.75, 0.12, 0.75), Vector3(0, 2.1, 0), Color(0.15, 0.12, 0.1), 0.1)  # mũ
	_box(god, Vector3(0.5, 0.2, 0.1), Vector3(0, 1.6, 0.3), Color(1, 1, 1), 0.6)         # râu

func _tick(delta: float) -> void:
	if not is_instance_valid(god):
		return
	left -= delta
	stomp_t -= delta
	# Đi theo sau người chơi chậm rãi
	var goal: Vector3 = player.global_position + Vector3(1.5, 0, 0.5)
	goal.y = 0.0
	god.global_position = god.global_position.lerp(goal, minf(delta * 2.0, 1.0))
	if stomp_t <= 0.0:
		stomp_t = stomp_every
		_stomp()
	if left <= 0.0:
		Fx.burst(get_tree().current_scene, god.global_position + Vector3(0, 1, 0), Color(1.0, 0.8, 0.4), 12, 0.2, 3.0, 0.5)
		god.queue_free()

func _stomp() -> void:
	var p := god.global_position
	var r: float = player.area(radius)
	var tw := god.create_tween()
	tw.tween_property(god, "position:y", 0.8, 0.12)
	tw.tween_property(god, "position:y", 0.0, 0.1)
	Fx.ring(get_tree().current_scene, p + Vector3(0, 0.06, 0), r, Color(0.8, 0.6, 0.3), 0.45)
	Fx.burst(get_tree().current_scene, p + Vector3(0, 0.2, 0), Color(0.55, 0.42, 0.3), 12, 0.3, 4.0, 0.5)
	Fx.shake(get_tree(), 0.15)
	Sound.play(get_tree(), "drum", 0.1)
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off := e.global_position - p
		off.y = 0.0
		if off.length() <= r:
			if e.has_method("apply_slow"):
				e.apply_slow(0.0, player.dur(stun))
			player.deal_damage(e, damage * player.damage_mult * player.summon_mult, self)

# Tiến hóa: Thổ Địa Hộ Làng (cặp Giáp)
func evolve() -> void:
	evolved = true
	weapon_name = "Thổ Địa Hộ Làng"
	damage *= 2.0
	radius += 2.0
	stay += 4.0

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 2.0
		stay += 3.0
		return
	if level % 2 == 0:
		radius += 1.0
		stay += 2.0
	else:
		damage *= 1.5
		stun += 0.3

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: sát thương x2, ở lại thêm 3 giây"
	if (level + 1) % 2 == 0:
		return "Phạm vi +1m, ở lại thêm 2 giây"
	return "Sát thương +50%, choáng lâu thêm 0.3 giây"

func get_stats() -> Array:
	return get_base_stats() + [
		["Ở lại", "%.1f giây" % (player.dur(stay) * player.summon_life)],
		["Phạm vi dậm", "%.1f m" % player.area(radius)],
		["Sát thương mỗi lần dậm", "%.1f" % (damage * player.damage_mult * player.summon_mult)],
	]
