extends Node3D
# Đạn của quái (cầu lửa Ma lửa, tia nước Thủy quái, lửa đuôi Hồ ly): bay thẳng, trúng người chơi thì gây sát thương.
# Không va chạm vật lý cho rẻ: mỗi khung chỉ so khoảng cách tới người chơi.

static var speed_mult: float = 1.0   # F1 chỉnh được
static var _meshes := {}             # màu -> QuadMesh phát sáng dùng chung

var vel := Vector3.ZERO
var damage: float = 5.0
var life: float = 4.0
var radius: float = 0.4
var color := Color(1.0, 0.5, 0.15)
var player: Node3D

static func fire(parent: Node, pos: Vector3, velocity: Vector3, dmg: float, col: Color, size: float = 0.9, lifetime: float = 4.0) -> void:
	if parent == null:
		return
	var s := new()
	s.vel = velocity * speed_mult
	s.damage = dmg
	s.color = col
	s.life = lifetime
	s.radius = size * 0.4
	parent.add_child(s)
	s.global_position = Vector3(pos.x, 0.8, pos.z)
	var key := "%s_%.2f" % [col.to_html(), size]
	if not _meshes.has(key):
		_meshes[key] = Fx.glow_sprite(col, size, 2.2).mesh
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(mi)
	Fx.trail(s, col, size * 0.45, 10)

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	global_position += vel * delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if player == null:
		return
	var off: Vector3 = player.global_position - global_position
	off.y = 0.0
	var r := radius + 0.45
	if off.length_squared() < r * r:
		player.take_damage(damage, null)
		Fx.burst(get_tree().current_scene, global_position, color, 8, 0.18, 4.0, 0.3)
		queue_free()
