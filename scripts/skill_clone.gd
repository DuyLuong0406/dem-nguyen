extends ActiveSkill

# Phân thân [V]: gọi bóng ma đồng minh đi theo bạn, liên tục bắn tia vào quái gần nhất.

var duration := 6.0
var clones_n := 1
var damage := 22.0
var fire_every := 0.4
var evolved := false
var clones: Array = []   # {node, life, cd, angle}

func _init() -> void:
	weapon_name = "Phân thân"
	action_name = "skill_clone"
	key_code = KEY_V
	key_label = "V"
	base_cooldown = 20.0
	max_level = 4

func _activate() -> void:
	for c: Dictionary in clones:
		(c["node"] as Node).queue_free()
	clones.clear()
	for i in clones_n:
		var ghost := _make_ghost()
		ghost.top_level = true
		add_child(ghost)
		ghost.global_position = player.global_position
		ghost.scale = Vector3.ONE * 0.05
		ghost.create_tween().tween_property(ghost, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Fx.burst(get_tree().current_scene, player.global_position + Vector3(0, 0.8, 0), _color(), 10, 0.25, 4.0, 0.5, true)
		clones.append({"node": ghost, "life": player.dur(duration), "cd": 0.0, "angle": TAU * i / clones_n})
	Fx.ring(get_tree().current_scene, player.global_position + Vector3(0, 0.05, 0), 2.5, Color(0.6, 0.8, 1.0), 0.4)

func _tick(delta: float) -> void:
	for i in range(clones.size() - 1, -1, -1):
		var c: Dictionary = clones[i]
		c["life"] -= delta
		c["cd"] -= delta
		c["angle"] += delta * 1.2
		var node: Node3D = c["node"]
		var a: float = c["angle"]
		var want := player.global_position + Vector3(cos(a) * 1.9, 0.25 + sin(Time.get_ticks_msec() * 0.004 + i) * 0.15, sin(a) * 1.9)
		node.global_position = node.global_position.lerp(want, minf(delta * 8.0, 1.0))   # bay theo mượt, hơi trễ như bóng ma
		if c["cd"] <= 0.0:
			c["cd"] = fire_every
			var tgt := _shoot(node.global_position + Vector3(0, 0.9, 0))
			if tgt != null:   # quay mặt về phía quái vừa bắn
				var d := tgt.global_position - node.global_position
				node.rotation.y = atan2(d.x, d.z)
		if c["life"] <= 0.0:
			Fx.burst(get_tree().current_scene, node.global_position + Vector3(0, 0.8, 0), _color(), 8, 0.22, 3.0, 0.4)
			var tw := node.create_tween()
			tw.tween_property(node, "scale", Vector3(0.2, 1.6, 0.2), 0.2)
			tw.tween_callback(node.queue_free)
			clones.remove_at(i)

func _shoot(from: Vector3) -> Node3D:
	var target: Node3D = null
	var best := 100.0
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var d := e.global_position.distance_squared_to(from)
		if d < best:
			best = d
			target = e
	if target == null:
		return null
	var to := target.global_position + Vector3(0, 0.6, 0)
	var dir := to - from
	Fx.bolt(get_tree().current_scene, from, to, _color(), 0.14, 0.15)
	Fx.hit(get_tree().current_scene, from, _color())
	player.deal_damage(target, damage * player.damage_mult, self)
	return target

# Tiến hóa: Bách Quỷ Hộ Thân (cặp Áo tơi)
func evolve() -> void:
	evolved = true
	weapon_name = "Bách Quỷ Hộ Thân"
	clones_n += 1
	duration += 4.0
	damage *= 1.5

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 1.8
		fire_every = 0.35
		return
	match level:
		2: duration += 2.0
		3: clones_n += 1

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Phân thân tồn tại lâu thêm 2 giây"
		3: return "Gọi thêm 1 phân thân"
	return "TỐI ĐA: sát thương +80%, bắn nhanh hơn"

func get_stats() -> Array:
	return get_base_stats() + [
		["Số phân thân", str(clones_n)],
		["Sát thương mỗi tia", "%.1f" % (damage * player.damage_mult)],
		["Thời gian", "%.1f giây" % player.dur(duration)],
	]

# ---------- Hình bóng ma: bản sao nhân vật đang chơi, trong suốt, viền sáng, chân tan thành khói ----------

const GHOST_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 color : source_color = vec4(0.5, 0.8, 1.0, 1.0);
varying float h;
void vertex() { h = VERTEX.y; }
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float scan = 0.85 + 0.15 * sin(TIME * 8.0 + h * 30.0);
	float legs = smoothstep(0.0, 0.7, h);   // phần chân mờ dần như khói
	ALBEDO = color.rgb * (0.35 + rim * 1.6) * scan;
	ALPHA = legs;
	ALBEDO *= legs;
}
"""
static var _ghost_shader: Shader

func _color() -> Color:
	return Color(1.0, 0.8, 0.35) if evolved else Color(0.45, 0.75, 1.0)

func _make_ghost() -> Node3D:
	var root := Node3D.new()
	if _ghost_shader == null:
		_ghost_shader = Shader.new()
		_ghost_shader.code = GHOST_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _ghost_shader
	mat.set_shader_parameter("color", _color())
	var src: Node3D = player.get("model")
	if src != null and src.scene_file_path != "":
		var body: Node3D = (load(src.scene_file_path) as PackedScene).instantiate()
		body.scale = Vector3.ONE * 1.25
		root.add_child(body)
		for mi: Node in body.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = mat
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		var cap := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.35
		cm.height = 1.4
		cap.mesh = cm
		cap.position.y = 0.8
		cap.material_override = mat
		root.add_child(cap)
	var halo := Fx.glow_sprite(_color(), 2.2, 0.35)   # quầng sáng quanh bóng ma
	halo.position.y = 0.9
	root.add_child(halo)
	var wisp := Node3D.new()   # khói ma rơi lại sau lưng
	wisp.position.y = 0.3
	root.add_child(wisp)
	Fx.trail(wisp, _color(), 0.45, 16)
	return root
