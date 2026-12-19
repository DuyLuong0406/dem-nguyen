extends Node3D

@export var pickup_range: float = 0.8
@export var move_speed: float = 12.0

var value: int = 1
var pull: bool = false
var player: Node3D

func _ready() -> void:
	add_to_group("gem")
	player = get_tree().get_first_node_in_group("player")
	var tier := 2 if value >= 20 else (1 if value >= 5 else 0)
	scale = Vector3.ONE * [1.0, 1.5, 2.0][tier]
	_body = get_child(0) as Node3D
	_phase = randf() * TAU
	if _body is MeshInstance3D:   # pha lê bát diện thay khối hộp; ngọc to đổi màu: lục, lam, tím hồng
		(_body as MeshInstance3D).mesh = _crystal()
		(_body as MeshInstance3D).set_surface_override_material(0, _mat(tier))
	_tilt = randf_range(-0.3, 0.3)
	var halo := Fx.glow_sprite(TIER_COLOR[tier], 0.9, 0.45)
	halo.position.y = 0.05
	add_child(halo)

const TIER_COLOR := [Color(0.3, 1.0, 0.45), Color(0.35, 0.7, 1.0), Color(1.0, 0.4, 0.85)]
static var _mesh: Mesh
static var _mats: Array = []
var _tilt := 0.0

static func _crystal() -> Mesh:
	if _mesh == null:
		var m := SphereMesh.new()   # 4 cạnh, 2 tầng = viên kim cương bát diện, hơi dài
		m.radial_segments = 4
		m.rings = 2
		m.radius = 0.19
		m.height = 0.5
		_mesh = m
	return _mesh

static func _mat(tier: int) -> StandardMaterial3D:
	if _mats.is_empty():
		for c: Color in TIER_COLOR:
			var mt := StandardMaterial3D.new()
			mt.albedo_color = c.darkened(0.25)
			mt.emission_enabled = true
			mt.emission = c
			mt.emission_energy_multiplier = 0.9
			mt.metallic = 0.3
			mt.roughness = 0.15
			mt.rim_enabled = true
			mt.rim = 0.8
			_mats.append(mt)
	return _mats[tier]

var _body: Node3D
var _phase := 0.0
var _spd := 0.0
var _hop := 0.0        # nảy ra khi rớt: còn bao lâu
var _hop_v := Vector3.ZERO

# Gọi sau add_child: ngọc văng ra khỏi xác rồi rơi xuống
func toss() -> void:
	_hop = 0.35
	var a := randf() * TAU
	_hop_v = Vector3(cos(a), 0, sin(a)) * randf_range(1.5, 3.5)

func _physics_process(delta: float) -> void:
	if _body != null:   # ngọc nhấp nhô và xoay chậm
		_phase += delta
		_body.position.y = sin(_phase * 3.0) * 0.08
		_body.rotation = Vector3(_tilt, _phase * 1.5, 0.0)
		if _hop > 0.0:
			_hop -= delta
			global_position += _hop_v * delta
			var k := 1.0 - _hop / 0.35
			_body.position.y += sin(k * PI) * 0.9
	if player == null:
		return
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	if dist < pickup_range:
		player.add_xp(value)
		Sound.chain(get_tree(), "gem")
		queue_free()
	elif pull:
		global_position += to_player.normalized() * minf(30.0 * delta, dist)
	elif dist < player.pickup_range:
		_spd = maxf(_spd, move_speed * 0.4) + 45.0 * delta   # hút càng lúc càng nhanh
		global_position += to_player.normalized() * minf(_spd * delta, dist)
