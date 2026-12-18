extends Node3D

# Nỏ thần: bắn tên nặng vào quái gần nhất, tên xuyên qua mọi quái trên đường bay.

var player: Node3D
var weapon_name := "Nỏ thần"
var level := 1
var max_level := 6

var damage := 30.0
var count := 1
var interval := 1.5
var bolt_speed := 22.0
var bolt_range := 16.0
var evolved := false

var timer := 0.0
var bolts: Array = []   # {node, dir, left, hit}

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		_fire()
	var dmg: float = damage * player.damage_mult
	for i in range(bolts.size() - 1, -1, -1):
		var b: Dictionary = bolts[i]
		var node: MeshInstance3D = b["node"]
		var step: float = player.pspeed(bolt_speed) * delta
		node.global_position += b["dir"] * step
		b["left"] -= step
		if player.is_blocked(node.global_position):   # tên cắm vào tường
			player.projectile_hit_wall(node.global_position)
			b["left"] = 0.0
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			if b["hit"].has(e):
				continue
			var off: Vector3 = e.global_position - node.global_position
			off.y = 0.0
			if off.length() < 0.8 * e.size_mult:
				b["hit"][e] = true
				player.deal_damage(e, dmg, self)
		if b["left"] <= 0.0:
			node.queue_free()
			bolts.remove_at(i)

func _fire() -> void:
	var target: Node3D = player._find_nearest_enemy()
	var base_dir: Vector3 = player.last_move_dir
	if target != null:
		base_dir = target.global_position - player.global_position
		base_dir.y = 0.0
		base_dir = base_dir.normalized()
	var n: int = count + int(player.amount_bonus)
	for i in n:
		var ang := (i - (n - 1) / 2.0) * 0.18
		var dir := base_dir.rotated(Vector3.UP, ang)
		var box := BoxMesh.new()
		box.size = Vector3(0.1, 0.1, 0.9)
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.material_override = Fx.glow_mat(Color(1.0, 0.85, 0.35), 2.0)
		mi.top_level = true
		add_child(mi)
		var head := Fx.glow_sprite(Color(1.0, 0.8, 0.3), 0.8, 1.4)
		head.position = Vector3(0, 0, -0.45)
		mi.add_child(head)
		Fx.trail(mi, Color(1.0, 0.75, 0.3), 0.28, 16)
		mi.global_position = player.global_position + Vector3(0, 0.8, 0)
		mi.look_at(mi.global_position + dir, Vector3.UP)
		bolts.append({"node": mi, "dir": dir, "left": bolt_range, "hit": {}})
	Sound.play(get_tree(), "shoot", 0.2)

# Tiến hóa: Nỏ Thần Kim Quy
func evolve() -> void:
	evolved = true
	weapon_name = "Nỏ Thần Kim Quy"
	count += 3
	damage *= 1.5

func upgrade() -> void:
	level += 1
	if level == max_level:
		count += 1
		damage *= 1.6
		return
	match level:
		2: damage *= 1.3
		3: count += 1
		4: interval *= 0.85
		5: damage *= 1.3

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Sát thương +30%"
		3: return "Bắn thêm 1 mũi tên"
		4: return "Bắn nhanh hơn 15%"
		5: return "Sát thương +30%"
	return "TỐI ĐA: thêm 1 mũi tên, sát thương +60%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi mũi", "%.1f" % (damage * player.damage_mult)],
		["Số mũi tên", str(count + int(player.amount_bonus))],
		["Hồi chiêu", "%.2f giây" % player.cd(interval)],
	]
