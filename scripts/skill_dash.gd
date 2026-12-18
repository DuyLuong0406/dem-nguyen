extends ActiveSkill

# Lướt [Space]. Cấp 3: lướt trúng quái gây sát thương. Cấp 5 (tối đa): để lại dải lửa trên đường lướt.

const MIN_COOLDOWN := 2.0   # dù giảm hồi chiêu bao nhiêu cũng không lướt liên tục được

var distance := 6.0
var dash_time := 0.16
var hit_damage := 0.0       # > 0 từ cấp 3
var fire_trail := false     # bật ở cấp 5
var fire_damage := 6.0      # mỗi lần đốt (0.3 giây một lần)
var fire_time := 3.0
var trails: Array = []      # {from, to, life, tick, nodes}

func _init() -> void:
	weapon_name = "Lướt"
	action_name = "skill_dash"
	key_code = KEY_SPACE
	key_label = "Space"
	base_cooldown = 4.5
	max_level = 5

func get_cooldown() -> float:
	return maxf(base_cooldown * maxf(player.cooldown_mult * player.active_cd_mult * player.dash_cd_mult, player.MIN_CD_MULT), MIN_COOLDOWN)

func _activate() -> void:
	var scene := get_tree().current_scene
	var color := Color(0.6, 0.85, 1.0)
	var from: Vector3 = player.global_position
	Fx.burst(scene, Vector3(from.x, 0.4, from.z), color, 10, 0.2, 5.0, 0.4)
	player.start_dash(player.last_move_dir, distance, dash_time)
	var hit: Array = []
	var steps := 6
	for i in steps:   # vệt bụi + gây sát thương dọc đường lướt
		await get_tree().create_timer(dash_time / steps).timeout
		if not is_inside_tree():
			return
		var p: Vector3 = player.global_position
		Fx.burst(scene, Vector3(p.x, 0.5, p.z), color, 3, 0.18, 2.0, 0.35)
		# Bóng mờ để lại trên đường lướt
		var cap := CapsuleMesh.new()
		cap.radius = 0.35
		cap.height = 1.5
		Fx.pop_mesh(scene, cap, Vector3(p.x, 0.75, p.z), color, 0.35, Vector3.ONE, Vector3(1.2, 0.9, 1.2))
		if hit_damage > 0.0:
			for e: Node3D in get_tree().get_nodes_in_group("enemy"):
				if hit.has(e):
					continue
				var off := e.global_position - p
				off.y = 0.0
				if off.length() < player.area(1.6):
					hit.append(e)
					player.deal_damage(e, hit_damage * player.damage_mult, self)
	if fire_trail:
		_make_trail(from, player.global_position)

func _make_trail(from: Vector3, to: Vector3) -> void:
	var scene := get_tree().current_scene
	var nodes: Array = []
	var length := Vector3(to.x - from.x, 0, to.z - from.z).length()
	var count := maxi(2, int(length / 0.8))
	for i in count + 1:
		var pos := from.lerp(to, float(i) / count)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.35
		cone.height = 0.9
		var mi := MeshInstance3D.new()
		mi.mesh = cone
		mi.material_override = Fx.glow_mat(Color(1.0, 0.45, 0.1), 3.0, 0.85, true)
		scene.add_child(mi)
		mi.global_position = Vector3(pos.x, 0.45, pos.z)
		nodes.append(mi)
	trails.append({"from": from, "to": to, "life": player.dur(fire_time), "tick": 0.0, "nodes": nodes})

func _tick(delta: float) -> void:
	for i in range(trails.size() - 1, -1, -1):
		var t: Dictionary = trails[i]
		t["life"] -= delta
		t["tick"] -= delta
		var flick := 0.8 + sin(Time.get_ticks_msec() * 0.02 + i) * 0.2
		for n: MeshInstance3D in t["nodes"]:
			if is_instance_valid(n):
				n.scale = Vector3(1, flick * clampf(t["life"], 0.0, 1.0), 1)
		if t["tick"] <= 0.0:
			t["tick"] = 0.3
			_burn(t["from"], t["to"])
		if t["life"] <= 0.0:
			for n: Node in t["nodes"]:
				if is_instance_valid(n):
					n.queue_free()
			trails.remove_at(i)

func _burn(a: Vector3, b: Vector3) -> void:
	var seg := Vector3(b.x - a.x, 0, b.z - a.z)
	var seg_len := seg.length()
	var dir := seg / seg_len if seg_len > 0.01 else Vector3.ZERO
	var r: float = player.area(1.0)
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off := Vector3(e.global_position.x - a.x, 0, e.global_position.z - a.z)
		var along := clampf(off.dot(dir), 0.0, seg_len)
		if (off - dir * along).length() < r:
			player.deal_damage(e, fire_damage * player.damage_mult, self)

func upgrade() -> void:
	level += 1
	match level:
		2: distance *= 1.25
		3: hit_damage = 18.0
		4: base_cooldown *= 0.8
		5:
			fire_trail = true
			hit_damage *= 1.5

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Lướt xa thêm 25%"
		3: return "Lướt trúng quái gây 18 sát thương"
		4: return "Hồi chiêu -20%"
		5: return "TỐI ĐA: để lại dải lửa đốt quái 3 giây, sát thương lướt +50%"
	return ""

func get_stats() -> Array:
	var s := get_base_stats() + [["Quãng lướt", "%.1f" % distance]]
	if hit_damage > 0.0:
		s.append(["Sát thương khi lướt trúng", "%.0f" % (hit_damage * player.damage_mult)])
	if fire_trail:
		s.append(["Dải lửa", "%.0f mỗi 0.3 giây, %.1f giây" % [fire_damage * player.damage_mult, player.dur(fire_time)]])
	return s
