extends Node3D

# Gậy trúc: quét gậy một vòng quanh người, đánh và đẩy lùi mọi quái ở gần.

var player: Node3D
var weapon_name := "Gậy trúc"
var level := 1
var max_level := 5

var damage := 24.0
var radius := 3.0
var interval := 2.0
var push := 10.0
var evolved := false

var timer := 0.0
var spin := 0.0
var stick: MeshInstance3D

func _ready() -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.07
	c.bottom_radius = 0.07
	c.height = 1.0
	stick = MeshInstance3D.new()
	stick.mesh = c
	stick.material_override = Fx.glow_mat(Color(0.55, 0.8, 0.3), 0.4)
	stick.top_level = true
	stick.visible = false
	add_child(stick)

func _physics_process(delta: float) -> void:
	timer += delta
	if spin > 0.0:
		spin -= delta
		var r: float = player.area(radius)
		var a := (1.0 - spin / 0.3) * TAU
		stick.visible = spin > 0.0
		stick.scale = Vector3(1, r, 1)
		stick.global_position = player.global_position + Vector3(cos(a), 0.0, sin(a)) * r * 0.5 + Vector3(0, 0.9, 0)
		stick.global_rotation = Vector3(0, -a, PI / 2)
	if timer >= player.cd(interval):
		timer = 0.0
		_sweep()

func _sweep() -> void:
	spin = 0.3
	var p: Vector3 = player.global_position
	var r: float = player.area(radius)
	var dmg: float = damage * player.damage_mult
	Fx.slash(get_tree().current_scene, Vector3(p.x, 0.4, p.z), randf() * TAU, r, Color(0.55, 0.95, 0.35), 330, 0.3, 0.6)
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off := e.global_position - p
		off.y = 0.0
		if off.length() < r + 0.4 * e.size_mult:
			player.deal_damage(e, dmg, self)
			if is_instance_valid(e):
				e.knockback(off.normalized() * push)
	Sound.play(get_tree(), "hit", 0.2)

# Tiến hóa: Gậy Tre Thánh Gióng
func evolve() -> void:
	evolved = true
	weapon_name = "Gậy Tre Thánh Gióng"
	damage *= 2.0
	radius *= 1.3
	push *= 1.5

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 1.8
		interval *= 0.8
		return
	match level:
		2: damage *= 1.35
		3: radius *= 1.2
		4: interval *= 0.85

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Sát thương +35%"
		3: return "Quét rộng thêm 20%"
		4: return "Quét nhanh hơn 15%"
	return "TỐI ĐA: sát thương +80%, quét nhanh hơn 20%"

func get_stats() -> Array:
	return [
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
		["Bán kính", "%.1f m" % player.area(radius)],
		["Hồi chiêu", "%.2f giây" % player.cd(interval)],
	]
