extends Node3D

# Rương báu: tinh anh (có tỉ lệ) và boss (chắc chắn) rớt ra.
# Người chơi chạm vào thì HUD mở rương và tặng nâng cấp ngẫu nhiên.

@export var pickup_range: float = 1.3

var player: Node3D
var t: float = 0.0
var body: Node3D

func _ready() -> void:
	add_to_group("chest")
	player = get_tree().get_first_node_in_group("player")

	body = Node3D.new()
	add_child(body)
	_add_box(Vector3(0.9, 0.55, 0.6), Vector3(0, 0.28, 0), Color(0.45, 0.26, 0.12))   # thân gỗ
	_add_box(Vector3(0.95, 0.22, 0.65), Vector3(0, 0.66, 0), Color(0.55, 0.32, 0.15))  # nắp
	_add_box(Vector3(0.14, 0.8, 0.67), Vector3(0, 0.42, 0), Color(1.0, 0.8, 0.3), true) # đai vàng phát sáng

	Fx.ring(get_tree().current_scene, Vector3(global_position.x, 0.05, global_position.z), 2.0, Color(1.0, 0.8, 0.3), 0.5)

func _add_box(size: Vector3, pos: Vector3, color: Color, glow: bool = false) -> void:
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
	body.add_child(mi)

func _physics_process(delta: float) -> void:
	t += delta
	body.position.y = 0.15 + sin(t * 3.0) * 0.1   # nhấp nhô cho dễ thấy
	body.rotation.y += delta * 1.2
	if player == null or player.is_dead:
		return
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	if to_player.length() < pickup_range:
		Fx.burst(get_tree().current_scene, global_position + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.35), 20, 0.18, 7.0, 0.5)
		get_tree().call_group("hud", "open_chest")
		queue_free()
