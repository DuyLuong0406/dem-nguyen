extends ActiveSkill

var duration := 2.5
var bubble: MeshInstance3D
var halo: MeshInstance3D
var rune: MeshInstance3D   # vòng bùa xoay dưới chân khi khiên bật
var t := 0.0

func _init() -> void:
	max_level = 4
	weapon_name = "Khiên thiêng"
	action_name = "skill_shield"
	key_code = KEY_E
	key_label = "E"
	base_cooldown = 18.0

func _setup() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.4
	sphere.height = 2.8
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.5, 0.8, 1.0, 0.3)
	bubble = MeshInstance3D.new()
	bubble.mesh = sphere
	bubble.material_override = mat
	bubble.hide()
	add_child(bubble)
	# Vòng bát quái (8 cạnh) xoay ngang quanh người khi khiên bật
	var torus := TorusMesh.new()
	torus.inner_radius = 1.45
	torus.outer_radius = 1.6
	torus.ring_segments = 8
	torus.rings = 8
	halo = MeshInstance3D.new()
	halo.mesh = torus
	halo.material_override = Fx.glow_mat(Color(0.55, 0.85, 1.0), 2.0, 0.8, true)
	halo.hide()
	add_child(halo)
	rune = Fx.area(Color(0.5, 0.85, 1.0), 1.0, 0.8)
	rune.scale = Vector3(1.8, 1, 1.8)
	rune.position.y = -0.93
	rune.hide()
	add_child(rune)

func _activate() -> void:
	player.shield_time = player.dur(duration)
	var p: Vector3 = player.global_position
	Fx.ring(get_tree().current_scene, Vector3(p.x, 0.05, p.z), 3.0, Color(0.5, 0.8, 1.0), 0.4)

func _tick(_delta: float) -> void:
	t += _delta
	var left: float = player.shield_time
	# Nhấp nháy báo hiệu sắp hết khiên
	bubble.visible = left > 0.0 and (left > 0.6 or int(left * 12.0) % 2 == 0)
	halo.visible = bubble.visible
	rune.visible = bubble.visible
	if bubble.visible:
		bubble.scale = Vector3.ONE * (1.0 + sin(t * 6.0) * 0.05)
		halo.rotation.y += _delta * 2.5
		halo.position.y = sin(t * 3.0) * 0.4

func upgrade() -> void:
	level += 1
	if level == max_level:   # cấp tối đa: mạnh vọt lên
		duration += 1.0
		base_cooldown *= 0.8
		return
	if level % 2 == 0:
		duration += 0.5
	else:
		base_cooldown *= 0.85

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: khiên lâu thêm 1 giây, hồi chiêu -20%"
	if (level + 1) % 2 == 0:
		return "Khiên kéo dài thêm 0.5 giây"
	return "Hồi chiêu -15%"

func get_stats() -> Array:
	return get_base_stats() + [["Thời gian miễn sát thương", "%.1f giây" % player.dur(duration)]]
