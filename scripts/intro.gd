extends CanvasLayer
# Phim mở đầu (~45 giây) dựng bằng cảnh 3D của menu: camera lia theo từng cảnh, phụ đề, tiếng động.
# Chỉ tự chạy lần đầu mở game (setting "intro_seen"); bấm phím/chuột bất kỳ để bỏ qua.
# Xem lại: Hướng dẫn > "Xem lại phần mở đầu", hoặc F1.

static var speed: float = 1.0   # tốc độ phim (F1), 2 = nhanh gấp đôi

# Mỗi cảnh: thời lượng, camera từ/tới, điểm nhìn từ/tới, phụ đề
const SHOTS := [
	{"dur": 7.0, "from": Vector3(0, 22, 26), "to": Vector3(0.5, 4.5, 13), "look_a": Vector3(9, 13, -45), "look_b": Vector3(3, 1.8, -6)},
	{"dur": 6.5, "from": Vector3(2.5, 2.4, -5), "to": Vector3(4.2, 2.2, -8.5), "look_a": Vector3(6.5, 2.2, -14), "look_b": Vector3(6.5, 2.0, -14)},
	{"dur": 8.0, "from": Vector3(-1.5, 2.6, 1), "to": Vector3(-1.0, 1.8, -3), "look_a": Vector3(-3, 1.0, -22), "look_b": Vector3(-2, 1.2, -14)},
	{"dur": 7.0, "from": Vector3(3.6, 1.7, 4.2), "to": Vector3(3.0, 1.5, 2.9), "look_a": Vector3(2.3, 1.4, 1), "look_b": Vector3(2.3, 1.3, 1)},
	{"dur": 6.5, "from": Vector3(1.5, 1.4, 6), "to": Vector3(1.0, 1.8, 7.5), "look_a": Vector3(-3, 3.5, -12), "look_b": Vector3(-3, 4.5, -12)},
	{"dur": 8.0, "from": Vector3(2.6, 2.0, 5.5), "to": Vector3(2.0, 13, 21), "look_a": Vector3(2.3, 1.4, 0), "look_b": Vector3(1.5, 0, -6)},
]

var main: Node
var scene  # menu_scene.gd (SubViewportContainer)
var t := 0.0
var shot := 0
var shot_t := 0.0
var done := false
var title_box: VBoxContainer
var fade: ColorRect
var ghosts: Array = []      # {node, start, delay}
var boss: Node3D
var shrine_light: OmniLight3D
var shrine_lamp: MeshInstance3D
var env: Environment
var events := {}            # việc đã làm trong cảnh (chỉ làm một lần)
var shake := 0.0
var embers: CPUParticles3D
var joss: CPUParticles3D
var film: ColorRect
var flash: ColorRect
var title_l: Label
var bars: Array = []

# Lớp phim nhựa: hạt nhiễu, viền tối, sáng chập chờn, vết xước dọc thỉnh thoảng
const FILM_SHADER := """
shader_type canvas_item;
uniform float time = 0.0;
uniform float grain = 0.06;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	float n = h(floor(FRAGCOORD.xy / 2.0) + floor(time * 24.0)) - 0.5;
	float vig = smoothstep(0.95, 0.35, length(uv - 0.5) * 1.25);
	float flick = 0.03 * sin(time * 37.0) * sin(time * 11.0);
	float sx = h(vec2(floor(time * 8.0), 7.0));
	float scratch = step(0.86, h(vec2(floor(time * 8.0), 3.0))) * smoothstep(0.0015, 0.0, abs(uv.x - sx)) * 0.35;
	vec3 tint = vec3(0.08, 0.05, 0.02);
	COLOR = vec4(tint + vec3(n * grain + scratch), (1.0 - vig) * 0.55 + abs(n) * grain + flick + scratch);
}
"""
# Chữ hiện ra như nét bút lông quét từ trái sang, mép loang mực
const INK_SHADER := """
shader_type canvas_item;
uniform float progress = 0.0;
uniform float x0 = 0.0;
uniform float x1 = 1000.0;
float h(float p) { return fract(sin(p * 91.3) * 43758.5); }
void fragment() {
	float k = (FRAGCOORD.x - x0) / max(x1 - x0, 1.0);
	float edge = progress * 1.2 - 0.1 + (h(floor(FRAGCOORD.y / 3.0)) - 0.5) * 0.06;
	COLOR.a *= smoothstep(edge, edge - 0.08, k);
}
"""

# Hạt bay lơ lửng (đom đóm, sương, tàn lửa)
func _particles(pos: Vector3, box: Vector3, amount: int, col: Color, size: float, vel: Vector3, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = vel.normalized() if vel.length() > 0 else Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = vel.length() * 0.5
	p.initial_velocity_max = vel.length() * 1.2
	p.gravity = Vector3.ZERO
	var m := SphereMesh.new()
	m.radius = size
	m.height = size * 2.0
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if col.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.5 if col.a >= 1.0 else 0.2
	m.material = mat
	p.mesh = m
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0))
	curve.add_point(Vector2(0.2, 1))
	curve.add_point(Vector2(0.8, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	return p

static func play_if_needed(m: Node, force: bool = false) -> void:
	if not force and SaveData.get_setting("intro_seen", false):
		return
	var i = load("res://scripts/intro.gd").new()
	i.main = m
	i.name = "Intro"
	m.add_child(i)

func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	scene = load("res://scripts/menu_scene.gd").new()
	add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.cinematic = true
	scene.lantern_power = 0.0
	scene.hero.visible = false
	_build_extras(scene.world)

	film = ColorRect.new()
	film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fm := ShaderMaterial.new()
	fm.shader = Shader.new()
	fm.shader.code = FILM_SHADER
	film.material = fm
	add_child(film)
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash = ColorRect.new()   # chớp sét
	flash.color = Color(0.85, 0.9, 1.0, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Viền đen điện ảnh trên/dưới, khép dần vào lúc mở phim
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		b.custom_minimum_size.y = 260
		if not top:
			b.grow_vertical = Control.GROW_DIRECTION_BEGIN
		b.create_tween().tween_property(b, "custom_minimum_size:y", 70.0, 2.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		bars.append(b)

	title_box = VBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.modulate.a = 0.0
	add_child(title_box)
	title_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	var title := Label.new()
	title.text = "Đêm Nguyên"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.title(title, 96)
	var ink := ShaderMaterial.new()
	ink.shader = Shader.new()
	ink.shader.code = INK_SHADER
	title.material = ink
	title_l = title
	title_box.add_child(title)
	var tag := Label.new()
	tag.text = "Giữ làng qua đêm nay"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 22)
	tag.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	title_box.add_child(tag)

	var skip := Label.new()
	skip.text = "Bấm phím bất kỳ để bỏ qua"
	skip.add_theme_font_size_override("font_size", 14)
	skip.add_theme_color_override("font_color", Color(1, 1, 1, 0.4))
	add_child(skip)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip.offset_right = -20
	skip.offset_top = 24

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.create_tween().tween_property(fade, "color:a", 0.0, 1.5)
	Sound.music(get_tree(), "menu")

# Thêm vào cảnh menu: đèn đình, mộ, đàn ma, Ma Chúa
func _build_extras(w: Node3D) -> void:
	for n in w.find_children("*", "WorldEnvironment", true, false):
		env = (n as WorldEnvironment).environment
	var lamp_mesh := BoxMesh.new()
	lamp_mesh.size = Vector3(0.35, 0.5, 0.35)
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(0.9, 0.2, 0.1)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.45, 0.15)
	lamp_mat.emission_energy_multiplier = 3.0
	shrine_lamp = MeshInstance3D.new()
	shrine_lamp.mesh = lamp_mesh
	shrine_lamp.material_override = lamp_mat
	shrine_lamp.position = Vector3(5.2, 2.3, -11.6)
	w.add_child(shrine_lamp)
	shrine_light = OmniLight3D.new()
	shrine_light.light_color = Color(1.0, 0.55, 0.25)
	shrine_light.light_energy = 3.0
	shrine_light.omni_range = 7.0
	shrine_light.position = shrine_lamp.position
	w.add_child(shrine_light)

	w.add_child(_particles(Vector3(0, 1.5, -6), Vector3(14, 2, 14), 60, Color(0.7, 1.0, 0.5), 0.05, Vector3(0, 0.15, 0), 5.0))   # đom đóm
	w.add_child(_particles(Vector3(-3, 0.3, -18), Vector3(10, 0.3, 6), 40, Color(0.6, 0.7, 0.9, 0.35), 0.9, Vector3(0.4, 0.05, 0.5), 7.0))   # sương bò
	embers = _particles(Vector3(0.45, 0.9, -0.2), Vector3(0.1, 0.1, 0.1), 30, Color(1.0, 0.55, 0.2), 0.04, Vector3(0, 1.0, 0), 1.6)
	embers.emitting = false
	scene.hero.add_child(embers)
	# Vàng mã bay lả tả trong gió (giấy vàng, giấy đỏ lật vòng)
	joss = CPUParticles3D.new()
	joss.position = Vector3(-1, 6, -10)
	joss.amount = 70
	joss.lifetime = 7.0
	joss.emitting = false
	joss.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	joss.emission_box_extents = Vector3(10, 1, 8)
	joss.direction = Vector3(0.6, -1, 0.4)
	joss.spread = 25.0
	joss.initial_velocity_min = 0.6
	joss.initial_velocity_max = 1.4
	joss.gravity = Vector3(0.4, -0.35, 0.3)
	joss.angular_velocity_min = -220.0
	joss.angular_velocity_max = 220.0
	joss.angle_min = 0.0
	joss.angle_max = 360.0
	var jq := QuadMesh.new()
	jq.size = Vector2(0.14, 0.1)
	var jm := StandardMaterial3D.new()
	jm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	jm.cull_mode = BaseMaterial3D.CULL_DISABLED
	jm.vertex_color_use_as_albedo = true
	jm.particles_anim_h_frames = 1
	jq.material = jm
	joss.mesh = jq
	var jg := Gradient.new()
	jg.colors = PackedColorArray([Color(0.95, 0.75, 0.3), Color(0.8, 0.2, 0.12)])
	joss.color_initial_ramp = jg
	w.add_child(joss)
	var grave_path := "res://assets/models/props/grave.glb"
	for i in 9:
		if ResourceLoader.exists(grave_path):
			var g: Node3D = (load(grave_path) as PackedScene).instantiate()
			g.position = Vector3(-7.0 + (i % 3) * 3.2 + randf() * 0.8, 0, -18.0 - floorf(i / 3.0) * 3.0)
			g.rotation.y = randf_range(-0.3, 0.3)
			w.add_child(g)

	var gm := StandardMaterial3D.new()
	gm.vertex_color_use_as_albedo = true
	gm.emission_enabled = true
	gm.emission = Color(0.35, 0.6, 0.9)
	gm.emission_energy_multiplier = 0.6
	var names := ["Ma thường", "Ma thường", "Ma trơi", "Cương thi", "Ma thường", "Ma lửa", "Ma trơi", "Ma thường", "Trâu ma", "Ma gương"]
	for i in names.size():
		var mesh: Mesh = load("res://scripts/enemy.gd").model_mesh(names[i])
		if mesh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = gm
		var start := Vector3(-8.0 + i * 1.5 + randf(), -1.6, -20.0 - randf() * 6.0)
		mi.position = start
		mi.visible = false
		w.add_child(mi)
		ghosts.append({"node": mi, "start": start, "delay": i * 0.45})

	var bm: Mesh = load("res://scripts/enemy.gd").model_mesh("Ma Chúa")
	if bm != null:
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(0.8, 0.15, 0.2)
		mat.emission_energy_multiplier = 0.8
		mi.material_override = mat
		boss = Node3D.new()
		boss.add_child(mi)
		boss.position = Vector3(-3.5, -9.0, -13.0)
		boss.scale = Vector3.ONE * 5.0
		boss.rotation.y = 0.35
		w.add_child(boss)

func _input(event: InputEvent) -> void:
	if done or t < 0.8:
		return
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed():
		get_viewport().set_input_as_handled()
		_finish()

func _process(delta: float) -> void:
	if done:
		return
	delta *= speed
	t += delta
	shot_t += delta
	var s: Dictionary = SHOTS[shot]
	if shot_t >= s["dur"]:
		if shot == SHOTS.size() - 1:
			_finish()
			return
		shot += 1
		shot_t = 0.0
		s = SHOTS[shot]
		_flash_cut()
	var k := smoothstep(0.0, 1.0, shot_t / s["dur"])
	var cam: Camera3D = scene.cam
	cam.position = (s["from"] as Vector3).lerp(s["to"], k)
	if shake > 0.0:
		shake = maxf(shake - delta * 1.5, 0.0)
		cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.25
	# Rung nhẹ như quay tay
	cam.position += Vector3(sin(t * 0.9) * 0.06, sin(t * 1.3) * 0.04, 0)
	cam.look_at((s["look_a"] as Vector3).lerp(s["look_b"], k) + Vector3(sin(t * 0.7) * 0.05, cos(t * 0.6) * 0.04, 0))
	(film.material as ShaderMaterial).set_shader_parameter("time", t)
	if flash.color.a > 0.0:
		flash.color.a = maxf(flash.color.a - delta * 3.0, 0.0)
	_animate(delta)

# Chớp sét: lóe trắng hai nhịp, sấm rền theo sau
func _lightning(power: float = 0.8) -> void:
	flash.color.a = power
	var tw := create_tween()
	tw.tween_interval(0.12)
	tw.tween_callback(func() -> void: flash.color.a = power * 0.6)
	Sound.play(get_tree(), "thunder", 0.1)

func _once(key: String) -> bool:
	if events.has(key):
		return false
	events[key] = true
	return true

func _animate(delta: float) -> void:
	# Cảnh 2: đèn đình chập chờn rồi tắt
	if shot == 1:
		var flick := 1.0 if shot_t < 2.5 else (0.0 if fmod(shot_t * 7.0, 1.0) < 0.5 else 1.0)
		if shot_t > 4.2:
			flick = 0.0
			if _once("lamp_off"):
				Sound.play(get_tree(), "break", 0.0)
				_lightning(0.4)
		shrine_light.light_energy = 3.0 * flick
		(shrine_lamp.material_override as StandardMaterial3D).emission_energy_multiplier = 3.0 * flick
	# Cảnh 3+: sương dày lên, ma trồi khỏi mộ rồi trôi về làng
	if shot >= 2:
		if env != null:
			env.fog_density = lerpf(env.fog_density, 0.06, delta * 0.5)
		var local := shot_t if shot == 2 else 99.0
		for g: Dictionary in ghosts:
			var n: Node3D = g["node"]
			var gt: float = local - g["delay"]
			if shot == 2 and gt < 0.0:
				continue
			n.visible = true
			var rise := clampf(gt / 1.5, 0.0, 1.0)
			var st: Vector3 = g["start"]
			n.position.y = lerpf(-1.6, 0.4, rise) + sin(t * 2.0 + st.x) * 0.15
			n.position.z += delta * 1.1 * rise
			n.look_at(n.position + Vector3(0, 0, 1))
		if shot == 2 and _once("ghosts"):
			Sound.play(get_tree(), "flute", 0.0)
			joss.emitting = true
	# Cảnh 4: người canh đêm hiện ra, thắp đèn lồng
	if shot >= 3:
		scene.hero.visible = true
		if shot == 3 and shot_t > 2.5:
			scene.lantern_power = minf(scene.lantern_power + delta * 1.5, 1.0)
			if _once("light"):
				Sound.play(get_tree(), "levelup", 0.0)
				embers.emitting = true
		elif shot > 3:
			scene.lantern_power = 1.0
	# Cảnh 5: Ma Chúa trồi lên sau rặng tre, gầm vang
	if shot == 4 and boss != null:
		boss.position.y = lerpf(boss.position.y, 0.6, delta * 1.2)
		if shot_t > 0.3 and _once("bolt1"):
			_lightning(0.9)
		if shot_t > 1.5 and _once("roar"):
			Sound.play(get_tree(), "boss_roar", 0.0)
			shake = 1.0
		if shot_t > 3.6 and _once("bolt2"):
			_lightning(0.7)
	# Cảnh 6: hiện tên game
	if shot == 5:
		scene.hero.position.z += delta * 0.9
		title_box.modulate.a = clampf((shot_t - 2.8) / 0.4, 0.0, 1.0)
		var r: Rect2 = get_viewport().get_final_transform() * title_l.get_global_rect()   # ra tọa độ điểm ảnh thật
		var ink := title_l.material as ShaderMaterial
		ink.set_shader_parameter("x0", r.position.x)
		ink.set_shader_parameter("x1", r.end.x)
		ink.set_shader_parameter("progress", clampf((shot_t - 3.0) / 1.6, 0.0, 1.0))
		if shot_t > 3.0 and _once("title"):
			Sound.play(get_tree(), "gong", 0.0)
			shake = 0.4

# Chuyển cảnh: chớp tối nhanh
func _flash_cut() -> void:
	fade.color.a = 0.85
	fade.create_tween().tween_property(fade, "color:a", 0.0, 0.5)

func _finish() -> void:
	if done:
		return
	done = true
	SaveData.set_setting("intro_seen", true)
	SaveData.save()
	var tw := fade.create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.6)
	tw.tween_callback(func() -> void:
		var tw2 := create_tween()
		for c in get_children():
			if c is CanvasItem and c != fade:
				(c as CanvasItem).visible = false
		tw2.tween_property(fade, "color:a", 0.0, 0.6)
		tw2.tween_callback(queue_free))
