extends Node3D

# Chông tre: chông nhọn trồi lên thành hàng từ chân bạn tới chỗ quái, đâm và giữ chân quái giây lát.

var player: Node3D
var weapon_name := "Chông tre"
var level := 1
var max_level := 6

var damage := 20.0
var segments := 6
var spacing := 1.2
var interval := 2.8
var evolved := false

var timer := 0.0
static var _mesh: Mesh

func _physics_process(delta: float) -> void:
	timer += delta
	if timer < player.cd(interval):
		return
	timer = 0.0
	var dir: Vector3 = player.last_move_dir
	var target: Node3D = player._find_nearest_enemy()
	if target != null:
		dir = target.global_position - player.global_position
		dir.y = 0.0
		dir = dir.normalized()
	var lines := 4 if evolved else 1
	lines += int(player.amount_bonus)
	for i in lines:
		_line(dir.rotated(Vector3.UP, TAU * i / lines))
	Sound.play(get_tree(), "staff", 0.1)

func _spike_mesh() -> Mesh:
	if _mesh == null:
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.2
		c.height = 1.3
		c.radial_segments = 5
		_mesh = c
	return _mesh

func _line(dir: Vector3) -> void:
	var start: Vector3 = player.global_position
	var n := segments + (3 if evolved else 0)
	var dmg: float = damage * player.damage_mult
	var tree := get_tree()
	for k in n:
		var pos := start + dir * spacing * (k + 1)
		pos.y = 0.0
		tree.create_timer(0.05 * k, false).timeout.connect(_erupt.bind(pos, dmg))

func _erupt(pos: Vector3, dmg: float) -> void:
	if not is_inside_tree():
		return
	var scene := get_tree().current_scene
	if player.is_blocked(pos + Vector3(0, 0.5, 0)):
		return
	var col := Color(0.55, 0.7, 0.3) if not evolved else Color(0.9, 0.8, 0.3)
	for j in 3:
		var off := Vector3(randf_range(-0.35, 0.35), 0.4, randf_range(-0.35, 0.35))
		Fx.pop_mesh(scene, _spike_mesh(), pos + off, col, 0.45, Vector3(1, 0.2, 1), Vector3(1, 1.1, 1), randf() * TAU)
	var r: float = player.area(0.9)
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off2 := e.global_position - pos
		off2.y = 0.0
		if off2.length() < r + 0.4:
			player.deal_damage(e, dmg, self)
			if is_instance_valid(e) and e.has_method("apply_slow"):
				e.apply_slow(0.15, 0.6)

# Tiến hóa: Trận Chông Bát Quái (cặp Củ nghệ)
func evolve() -> void:
	evolved = true
	weapon_name = "Trận Chông Bát Quái"
	damage *= 1.5

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 1.7
		segments += 2
		return
	match level:
		2: segments += 2
		3: damage *= 1.3
		4: interval *= 0.85
		5: damage *= 1.2

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Hàng chông dài thêm 2 cọc"
		3: return "Sát thương +30%"
		4: return "Mọc nhanh hơn 15%"
		5: return "Sát thương +20%"
	return "TỐI ĐA: sát thương +70%, dài thêm 2 cọc"

func get_stats() -> Array:
	return [
		["Sát thương mỗi cọc", "%.1f" % (damage * player.damage_mult)],
		["Số cọc mỗi hàng", str(segments + (3 if evolved else 0))],
		["Hồi chiêu", "%.2f giây" % player.cd(interval)],
	]
