extends Node3D

# Vật phẩm nhặt được (dựng bằng code): "gold" = vàng, "heal" = gà nướng hồi máu.
# Nằm trong nhóm "gem" nên kỹ năng Thu hồn cũng hút về được.

@export var pickup_range: float = 0.9
@export var move_speed: float = 12.0

var kind: String = "gold"
var value: int = 1
var pull: bool = false
var player: Node3D
var visual: Node3D
var t: float = 0.0
var _spd := 0.0
var _hop := 0.4
var _hop_v := Vector3.ZERO

func _ready() -> void:
	add_to_group("gem")
	player = get_tree().get_first_node_in_group("player")
	visual = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	if kind == "gold":
		var coin := CylinderMesh.new()
		var r := 0.22 if value < 5 else (0.32 if value < 20 else 0.45)
		coin.top_radius = r
		coin.bottom_radius = r
		coin.height = 0.08
		coin.material = mat
		mat.albedo_color = Color(1.0, 0.8, 0.2)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.75, 0.1)
		mat.emission_energy_multiplier = 0.8
		(visual as MeshInstance3D).mesh = coin
		visual.rotation.x = PI / 2.0   # dựng đứng đồng xu
	elif kind == "magnet":   # bùa hút: lá bùa đỏ chữ vàng, hút hết ngọc trên bản đồ về
		var pb := BoxMesh.new()
		pb.size = Vector3(0.36, 0.55, 0.03)
		pb.material = mat
		mat.albedo_color = Color(0.85, 0.15, 0.1)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.3, 0.15)
		mat.emission_energy_multiplier = 1.2
		(visual as MeshInstance3D).mesh = pb
		var glow := Fx.glow_sprite(Color(1.0, 0.4, 0.2), 1.4, 1.0)
		add_child(glow)
	else:
		var box := BoxMesh.new()
		box.size = Vector3(0.45, 0.3, 0.35)
		box.material = mat
		mat.albedo_color = Color(0.85, 0.45, 0.15)
		(visual as MeshInstance3D).mesh = box
	add_child(visual)
	var a := randf() * TAU
	_hop_v = Vector3(cos(a), 0, sin(a)) * randf_range(1.0, 3.0)

func _physics_process(delta: float) -> void:
	t += delta
	visual.position.y = sin(t * 4.0) * 0.08
	if _hop > 0.0:   # văng ra rồi rơi xuống, nảy nhẹ
		_hop -= delta
		global_position += _hop_v * delta
		visual.position.y += absf(sin((1.0 - _hop / 0.4) * PI * 1.5)) * 1.0 * (_hop / 0.4 + 0.3)
	if kind == "gold" or kind == "magnet":
		visual.rotation.y += delta * 4.0
	if player == null:
		return
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	if dist < pickup_range:
		_collect()
	elif pull:
		global_position += to_player.normalized() * minf(30.0 * delta, dist)
	elif dist < player.pickup_range:
		_spd = maxf(_spd, move_speed * 0.4) + 45.0 * delta
		global_position += to_player.normalized() * minf(_spd * delta, dist)

func _collect() -> void:
	if kind == "gold":
		player.add_gold(value)
		Sound.chain(get_tree(), "coin")
		Fx.burst(get_tree().current_scene, global_position + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.3), 5, 0.08, 3.0, 0.3)
	elif kind == "magnet":
		for g in get_tree().get_nodes_in_group("gem"):
			if g != self:
				g.pull = true
		Sound.play(get_tree(), "evolve", 0.0)
		Fx.ring(get_tree().current_scene, Vector3(global_position.x, 0.06, global_position.z), 12.0, Color(1.0, 0.4, 0.2), 0.6)
		get_tree().call_group("hud", "announce", "HÚT HỒN!", Color(1.0, 0.5, 0.3))
	else:
		player.heal(value)
		Sound.play(get_tree(), "heal", 0.0)
		DamageNumber.spawn(get_tree().current_scene, global_position + Vector3(0, 1.2, 0), value, Color(0.4, 1.0, 0.5), 1.0)
	queue_free()

# Tạo một vật phẩm tại vị trí pos (y được đặt sát đất)
static func drop(parent: Node, pos: Vector3, drop_kind: String, amount: int) -> void:
	var p: Node3D = load("res://scripts/pickup.gd").new()
	p.kind = drop_kind
	p.value = amount
	parent.add_child(p)
	p.global_position = Vector3(pos.x + randf_range(-0.4, 0.4), 0.35, pos.z + randf_range(-0.4, 0.4))
