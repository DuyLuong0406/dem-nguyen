extends Node3D

# Rương báu: tinh anh (có tỉ lệ) và boss (chắc chắn) rớt ra.
# Người chơi chạm vào thì HUD mở rương và tặng nâng cấp ngẫu nhiên.

@export var pickup_range: float = 1.3

var player: Node3D
var t: float = 0.0
var body: Node3D

var lid: Node3D
var golden := false               # rương vàng: hiếm, nhiều món hơn, pháo hoa
static var golden_chance := 0.12  # F1
var opening := false

func _ready() -> void:
	add_to_group("chest")
	player = get_tree().get_first_node_in_group("player")

	body = Node3D.new()
	add_child(body)
	if golden:
		scale = Vector3.ONE * 1.35
		var halo := Fx.glow_sprite(Color(1.0, 0.8, 0.3), 3.0, 1.0)
		halo.position.y = 0.6
		add_child(halo)
	var wood := Color(0.75, 0.55, 0.15) if golden else Color(0.45, 0.26, 0.12)
	_add_box(body, Vector3(0.9, 0.55, 0.6), Vector3(0, 0.28, 0), wood, golden)   # thân gỗ
	_add_box(body, Vector3(0.14, 0.57, 0.62), Vector3(0, 0.28, 0), Color(1.0, 0.8, 0.3), true) # đai vàng
	lid = Node3D.new()   # nắp xoay quanh mép sau
	lid.position = Vector3(0, 0.56, -0.32)
	body.add_child(lid)
	_add_box(lid, Vector3(0.95, 0.22, 0.65), Vector3(0, 0.11, 0.32), Color(0.55, 0.32, 0.15))
	_add_box(lid, Vector3(0.14, 0.24, 0.67), Vector3(0, 0.11, 0.32), Color(1.0, 0.8, 0.3), true)
	_add_box(lid, Vector3(0.16, 0.14, 0.06), Vector3(0, 0.0, 0.66), Color(1.0, 0.85, 0.4), true)  # khóa

	Fx.ring(get_tree().current_scene, Vector3(global_position.x, 0.05, global_position.z), 2.0, Color(1.0, 0.8, 0.3), 0.5)

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, glow: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if glow:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.5
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)

func _physics_process(delta: float) -> void:
	t += delta
	if opening:
		return
	body.position.y = 0.15 + sin(t * 3.0) * 0.1   # nhấp nhô cho dễ thấy
	body.rotation.y += delta * 1.2
	if player == null or player.is_dead:
		return
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	if to_player.length() < pickup_range:
		_open()

# Mở rương: rung rung, bật nắp, cột sáng vàng phụt lên, vàng bắn tung tóe, thời gian chậm lại, rồi mới hiện bảng
func _open() -> void:
	opening = true
	var scene := get_tree().current_scene
	var to_player := player.global_position - global_position
	body.rotation.y = atan2(to_player.x, to_player.z)
	body.position.y = 0.0
	Sound.play(get_tree(), "chest", 0.0)
	Fx.hitstop(get_tree(), 1.3 if golden else 0.9, 0.2 if golden else 0.25)
	var tw := create_tween().set_ignore_time_scale(true)
	for i in 4:   # lắc lắc như sắp bung
		tw.tween_property(body, "rotation:z", 0.12 if i % 2 == 0 else -0.12, 0.05)
	tw.tween_property(body, "rotation:z", 0.0, 0.05)
	tw.tween_property(lid, "rotation:x", -1.9, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.7
		cm.bottom_radius = 0.35
		cm.height = 8.0
		beam.mesh = cm
		beam.material_override = Fx.glow_mat(Color(1.0, 0.8, 0.35), 2.0, 0.55)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scene.add_child(beam)
		beam.global_position = global_position + Vector3(0, 4.3, 0)
		beam.scale = Vector3(0.2, 0.1, 0.2)
		var bt := beam.create_tween().set_ignore_time_scale(true)
		bt.tween_property(beam, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		bt.tween_property(beam, "scale", Vector3(0.05, 1.2, 0.05), 0.6)
		bt.tween_callback(beam.queue_free)
		Fx.burst(scene, global_position + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.35), 40, 0.16, 9.0, 0.9, true)
		if golden:   # pháo hoa nhiều màu bắn vòng vòng
			for k in 5:
				var col := Color.from_hsv(randf(), 0.7, 1.0)
				Fx.burst(scene, global_position + Vector3(randf_range(-1.5, 1.5), 2.5 + randf() * 2.0, randf_range(-1.5, 1.5)), col, 24, 0.14, 7.0, 1.0, true)
			Sound.play(get_tree(), "firecracker", 0.1)
		Fx.ring(scene, Vector3(global_position.x, 0.06, global_position.z), 3.5, Color(1.0, 0.8, 0.3), 0.5)
		Fx.shake(get_tree(), 0.25))
	tw.tween_interval(0.35)
	tw.tween_callback(func() -> void:
		get_tree().call_group("hud", "open_chest", golden)
		queue_free())
