extends Node3D

@export var pickup_range: float = 0.8
@export var move_speed: float = 12.0

var value: int = 1
var pull: bool = false
var player: Node3D

func _ready() -> void:
	add_to_group("gem")
	player = get_tree().get_first_node_in_group("player")
	if value >= 5:
		scale = Vector3.ONE * 1.8
	_body = get_child(0) as Node3D
	_phase = randf() * TAU
	var halo := Fx.glow_sprite(Color(0.3, 1.0, 0.45), 0.9, 0.45)   # quầng sáng xanh lục quanh ngọc
	halo.position.y = 0.05
	add_child(halo)

var _body: Node3D
var _phase := 0.0

func _physics_process(delta: float) -> void:
	if _body != null:   # ngọc nhấp nhô và xoay chậm
		_phase += delta
		_body.position.y = sin(_phase * 3.0) * 0.08
		_body.rotation.y = _phase * 1.5
	if player == null:
		return
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	if dist < pickup_range:
		player.add_xp(value)
		Sound.play(get_tree(), "gem", 0.15)
		queue_free()
	elif pull:
		global_position += to_player.normalized() * minf(30.0 * delta, dist)
	elif dist < player.pickup_range:
		global_position += to_player.normalized() * move_speed * delta
