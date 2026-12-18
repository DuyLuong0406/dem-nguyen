extends StaticBody3D

# Vật phá được: chum, vò, đèn lồng giấy. main.gd rải quanh người chơi.
# Vỡ khi trúng bùa phóng hoặc khi người chơi chạm vào; rơi vàng hoặc gà nướng.

const PICKUP := preload("res://scripts/pickup.gd")
const KINDS := [
	{"name": "chum", "color": Color(0.55, 0.32, 0.18), "radius": 0.45, "height": 0.9},
	{"name": "vò", "color": Color(0.4, 0.38, 0.35), "radius": 0.32, "height": 0.6},
	{"name": "đèn lồng", "color": Color(0.95, 0.25, 0.15), "radius": 0.3, "height": 0.55, "glow": true},
]

# Tỉ lệ rơi (menu F1 chỉnh được)
static var gold_chance: float = 0.85
static var heal_chance: float = 0.12

var player: Node3D
var broken: bool = false

# Vũ khí đánh vỡ được: vật này nằm chung nhóm "enemy" nên cần vài thuộc tính giống quái
var health: float = 1.0
var max_health: float = 1.0
var is_elite: bool = false
var is_boss: bool = false
var size_mult: float = 1.0
var slow_time: float = 0.0
var slow_mult: float = 1.0
var radius_sep: float = 0.5

func take_damage(_amount: float, _crit: bool = false) -> void:
	health = 0.0
	break_open()

func apply_slow(_mult: float, _time: float) -> void:
	pass

func knockback(_v: Vector3) -> void:
	pass
var tint: Color

func _ready() -> void:
	add_to_group("breakable")
	add_to_group("enemy")   # để mọi vũ khí đánh trúng được
	player = get_tree().get_first_node_in_group("player")
	collision_layer = 1
	collision_mask = 0

	var k: Dictionary = KINDS.pick_random()
	tint = k["color"]
	var radius: float = k["radius"]
	var height: float = k["height"]

	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.7
	mesh.bottom_radius = radius
	mesh.height = height
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	if k.get("glow", false):
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = 1.2
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position.y = height * 0.5
	add_child(mi)

	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = height * 0.5
	add_child(col)

func _physics_process(_delta: float) -> void:
	if player == null or broken:
		return
	var d := player.global_position - global_position
	d.y = 0.0
	if d.length() < 1.1:
		break_open()

func break_open() -> void:
	if broken:
		return
	broken = true
	var scene := get_tree().current_scene
	Fx.burst(scene, global_position + Vector3(0, 0.4, 0), tint, 12, 0.15, 5.0, 0.5)
	var roll := randf()
	if roll < gold_chance:
		PICKUP.drop(get_parent(), global_position, "gold", randi_range(2, 5))
	elif roll < gold_chance + heal_chance:
		PICKUP.drop(get_parent(), global_position, "heal", 20)
	Sound.play(get_tree(), "break", 0.12)
	queue_free()
