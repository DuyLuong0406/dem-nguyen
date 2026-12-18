extends Node3D

# Pháo tre: ném pháo vào quái ngẫu nhiên gần đó, pháo nổ lan và đẩy lùi quái.

var player: Node3D
var weapon_name := "Pháo tre"
var level := 1
var max_level := 6

var damage := 30.0
var count := 1
var radius := 2.2
var interval := 1.6
var fuse := 0.45
var evolved := false

var timer := 0.0
var bombs: Array = []   # {node, pos, left}

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		_throw()
	for i in range(bombs.size() - 1, -1, -1):
		var b: Dictionary = bombs[i]
		b["left"] -= delta
		var node: MeshInstance3D = b["node"]
		node.rotation.z += delta * 12.0
		if b["left"] <= 0.0:
			_explode(b["pos"])
			node.queue_free()
			bombs.remove_at(i)

func _throw() -> void:
	var near: Array = []
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(player.global_position) < 11.0:
			near.append(e)
	var n := count + int(player.amount_bonus)
	for i in n:
		var pos: Vector3
		if near.is_empty():
			pos = player.global_position + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
		else:
			pos = (near.pick_random() as Node3D).global_position
		var stick := CylinderMesh.new()
		stick.top_radius = 0.1
		stick.bottom_radius = 0.1
		stick.height = 0.45
		var mi := MeshInstance3D.new()
		mi.mesh = stick
		mi.material_override = Fx.glow_mat(Color(1.0, 0.15, 0.1), 1.0)
		mi.top_level = true
		add_child(mi)
		mi.global_position = Vector3(pos.x, 0.3, pos.z)
		var fuse_glow := Fx.glow_sprite(Color(1.0, 0.7, 0.2), 0.6, 1.8)   # ngòi đang cháy
		fuse_glow.position.y = 0.3
		mi.add_child(fuse_glow)
		var sp := Fx.trail(fuse_glow, Color(1.0, 0.6, 0.15), 0.15, 10)
		if sp != null:
			sp.initial_velocity_min = 1.0
			sp.initial_velocity_max = 2.5
			sp.gravity = Vector3(0, -4, 0)
		bombs.append({"node": mi, "pos": Vector3(pos.x, 0.0, pos.z), "left": fuse})

func _explode(pos: Vector3) -> void:
	var scene := get_tree().current_scene
	var r: float = player.area(radius)
	Fx.burst(scene, pos + Vector3(0, 0.4, 0), Color(1.0, 0.75, 0.2), 14, 0.18, 7.0, 0.4)
	Fx.hit(scene, pos + Vector3(0, 0.5, 0), Color(1.0, 0.7, 0.3))
	Fx.ring(scene, pos + Vector3(0, 0.05, 0), r, Color(1.0, 0.3, 0.15), 0.3)
	Sound.play(get_tree(), "hit")
	var dmg: float = damage * player.damage_mult
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off := e.global_position - pos
		off.y = 0.0
		if off.length() < r:
			player.deal_damage(e, dmg, self)
			if is_instance_valid(e):
				e.knockback(off.normalized() * 8.0)

# Tiến hóa: Pháo Đại Tết
func evolve() -> void:
	evolved = true
	weapon_name = "Pháo Đại Tết"
	count += 3
	radius *= 1.3

func upgrade() -> void:
	level += 1
	if level == max_level:
		count += 2
		damage *= 1.5
		return
	match level:
		2: count += 1
		3: damage *= 1.3
		4: radius *= 1.2
		5: interval *= 0.85

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Ném thêm 1 quả pháo"
		3: return "Sát thương +30%"
		4: return "Vụ nổ rộng thêm 20%"
		5: return "Ném nhanh hơn 15%"
	return "TỐI ĐA: thêm 2 quả pháo, sát thương +50%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi vụ nổ", "%.1f" % (damage * player.damage_mult)],
		["Số pháo", str(count + int(player.amount_bonus))],
		["Bán kính nổ", "%.1f m" % player.area(radius)],
	]
