class_name Fx
extends RefCounted

const MAX_ACTIVE := 28   # trần số cụm hạt cùng lúc, tránh lag khi hàng chục quái chết một lượt

static var enabled: bool = true
static var trails: bool = true      # Đồ họa "Thấp" tắt vệt đuôi đạn (Graphics.apply)
static var hit_flashes: bool = true
static var _glow_tex: Texture2D
static var _particle_mat: StandardMaterial3D
static var _shaders: Dictionary = {}
static var _arc_meshes: Dictionary = {}
static var _hits_this_frame: int = 0
static var _hit_frame: int = -1
static var shake_enabled: bool = true
static var hitstop_on: bool = true
static var splats_on: bool = true
static var _hs_id: int = 0
static var _splats: Array = []
const MAX_SPLATS := 40

# Khựng hình: thời gian chậm lại trong giây lát (tính theo thời gian thật) cho cú đánh có trọng lượng
static func hitstop(tree: SceneTree, dur: float, scale: float = 0.05) -> void:
	if not hitstop_on or tree.paused:
		return
	_hs_id += 1
	var id := _hs_id
	Engine.time_scale = minf(Engine.time_scale, scale)
	tree.create_timer(dur, true, false, true).timeout.connect(func() -> void:
		if id == _hs_id:
			Engine.time_scale = 1.0)

# Vệt mực loang trên đất chỗ quái chết, mờ dần (giới hạn số lượng)
const SPLAT_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color;
uniform float fade = 1.0;
uniform float seed = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float r = length(p);
	float edge = 0.55 + 0.25 * n(vec2(a * 2.5 + seed, seed)) + 0.12 * n(p * 6.0 + seed);
	float blob = smoothstep(edge, edge - 0.08, r);
	float drops = smoothstep(0.12, 0.05, length(fract(p * 2.2 + seed) - 0.5)) * step(0.82, h(floor(p * 2.2 + seed))) * step(r, 0.95);
	float m = max(blob, drops);
	if (m < 0.02) discard;
	ALBEDO = color.rgb * (0.75 + 0.25 * n(p * 9.0));
	ALPHA = m * color.a * fade;
}
"""
static func splat(parent: Node, pos: Vector3, color: Color, size: float) -> void:
	if not splats_on or not enabled:
		return
	var mi: MeshInstance3D
	if not _splats.is_empty() and not is_instance_valid(_splats[0]):
		_splats.clear()   # màn cũ đã bị xóa (chơi lại)
	if _splats.size() >= MAX_SPLATS:
		mi = _splats.pop_front()
	else:
		mi = MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(2, 2)
		mi.mesh = pm
		var mat := ShaderMaterial.new()
		mat.shader = _shader("splat", SPLAT_SHADER)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
	_splats.append(mi)
	var m: ShaderMaterial = mi.material_override
	m.set_shader_parameter("color", Color(color.darkened(0.55), 0.7))
	m.set_shader_parameter("seed", randf() * 50.0)
	m.set_shader_parameter("fade", 1.0)
	mi.global_position = Vector3(pos.x, 0.03 + randf() * 0.01, pos.z)
	mi.rotation.y = randf() * TAU
	mi.scale = Vector3.ONE * size * 0.3
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * size, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(5.0)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fade", v), 1.0, 0.0, 3.0)
static var active: int = 0
static var _materials: Dictionary = {}
static var _shrink: Curve

# Cụm hạt nổ một lần. force = true để bỏ qua trần (dùng cho hiệu ứng quan trọng).
static func burst(parent: Node, pos: Vector3, color: Color, amount: int = 12, size: float = 0.25,
		speed: float = 6.0, lifetime: float = 0.5, force: bool = false) -> void:
	if not enabled or parent == null:
		return
	if active >= MAX_ACTIVE and not force:
		return

	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	p.scale_amount_curve = _get_shrink_curve()
	p.angle_min = 0.0   # tia lửa hình sao bốn cánh, xoay ngẫu nhiên
	p.angle_max = 360.0
	p.angular_velocity_min = -180.0
	p.angular_velocity_max = 180.0

	# Đốm sáng mềm (quad hướng camera, cộng sáng) thay cho khối hộp; màu riêng qua p.color
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * size * 1.7
	mesh.material = particle_material()
	p.mesh = mesh
	p.color = Color(color.r * 0.9, color.g * 0.9, color.b * 0.9)
	p.color_ramp = _fade_ramp()
	p.gravity = Vector3(0, -6, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.position = pos

	active += 1
	parent.add_child(p)
	p.emitting = true

	# Timer này dừng cùng lúc game tạm dừng, nên hạt không bị xóa giữa chừng khi mở menu
	# Giữ "tham chiếu yếu" tới hạt: nếu hạt đã bị xóa trước (vd. chơi lại), lambda không báo lỗi capture bị free
	var p_ref: WeakRef = weakref(p)
	parent.get_tree().create_timer(lifetime + 0.3, false).timeout.connect(func() -> void:
		active -= 1
		var node: Node = p_ref.get_ref()
		if node != null:
			node.queue_free())

# Vòng sóng lan ra trên mặt sàn rồi mờ dần
static func ring(parent: Node, pos: Vector3, radius: float, color: Color, duration: float = 0.45) -> void:
	if not enabled or parent == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = _shader("ring", RING_SHADER)
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("fade", 1.0)
	mat.set_shader_parameter("seed", randf() * 100.0)
	var quad := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	quad.mesh = pm
	quad.material_override = mat
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.scale = Vector3(0.2, 1.0, 0.2)
	quad.position = pos
	quad.rotation.y = randf() * TAU
	parent.add_child(quad)
	var tw := quad.create_tween().set_parallel(true)
	tw.tween_property(quad, "scale", Vector3(radius, 1.0, radius), duration) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, duration)
	tw.chain().tween_callback(quad.queue_free)

static func shake(tree: SceneTree, amount: float) -> void:
	if shake_enabled:
		tree.call_group("camera", "shake", amount)

static func _get_material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = color
		_materials[color] = m
	return _materials[color]

static func _get_shrink_curve() -> Curve:
	if _shrink == null:
		_shrink = Curve.new()
		_shrink.add_point(Vector2(0.0, 1.0))
		_shrink.add_point(Vector2(1.0, 0.0))
	return _shrink

# ---------- Trợ giúp vẽ hình cho vũ khí (giai đoạn 5e) ----------

# Vật liệu tự phát sáng, có thể trong suốt. Mỗi lần gọi tạo vật liệu mới (để tween độ mờ riêng).
static func glow_mat(color: Color, energy: float = 1.0, alpha: float = 1.0, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
	return m

# Hiện một khối hình tạm thời: phóng từ start_scale tới end_scale, mờ dần rồi tự xóa
static func pop_mesh(parent: Node, mesh: Mesh, pos: Vector3, color: Color, duration: float,
		start_scale: Vector3 = Vector3.ONE, end_scale: Vector3 = Vector3.ONE, rot_y: float = 0.0) -> MeshInstance3D:
	if not enabled or parent == null:
		return null
	var mat := glow_mat(color, 1.5, 0.9, true)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.scale = start_scale
	mi.rotation.y = rot_y
	parent.add_child(mi)
	mi.global_position = pos
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", end_scale, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)
	return mi

# ---------- Bộ hiệu ứng mới: đốm sáng mềm, vùng phép, vệt chém, sét, vệt đuôi, chớp trúng đòn ----------

const RING_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0);
uniform float fade = 1.0;
uniform float seed = 0.0;
float h(float x) { return fract(sin(x * 127.1 + seed) * 43758.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h(i), h(i + 1.0), f); }
// Sóng mực: nét bút đứt quãng, dày mỏng không đều, mép méo, kèm tia văng ra ngoài (không phải vòng tròn trơn)
void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float a = atan(c.y, c.x);
	float u = a / 6.2831853 + 0.5;
	float d = length(c);
	float wob = 0.86 + 0.08 * n1(u * 9.0) + 0.04 * n1(u * 23.0);
	float width = 0.03 + 0.07 * n1(u * 7.0 + 3.0);
	float stroke = smoothstep(width, 0.0, abs(d - wob)) * step(0.28, n1(u * 11.0 + 7.0));
	float spike_id = floor(u * 28.0);
	float sp = step(0.62, h(spike_id + 40.0));
	float along = abs(fract(u * 28.0) - 0.5);
	float spike = sp * smoothstep(0.08, 0.0, along) * step(wob, d) * smoothstep(1.0, wob, d);
	ALBEDO = color.rgb * 1.8;
	ALPHA = clamp((stroke + spike * 0.8) * fade, 0.0, 1.0);
}
"""

# Vùng phép trên mặt đất: viền sáng mềm, vành ký tự bùa xoay chậm, lòng vùng gợn nhẹ
const AREA_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0);
uniform float strength = 1.0;
uniform float spin = 0.15;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// Khoảng cách tới đa giác đều n cạnh (1 = mép)
float poly(vec2 p, float n, float rot) {
	float a = atan(p.y, p.x) + rot;
	float k = 6.2831853 / n;
	return length(p) * cos(mod(a, k) - k * 0.5) / cos(k * 0.5);
}
// Ấn bùa bát giác: mép tám cạnh nét mực, hình vuông xoay bên trong, vạch quẻ quanh vành, lòng vân mây
void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float rot = TIME * spin;
	float o = poly(c, 8.0, rot * 0.5);
	if (o > 1.02) discard;
	float a = atan(c.y, c.x) / 6.2831853 + 0.5;
	float edge = smoothstep(0.9, 0.97, o) * (1.0 - smoothstep(0.98, 1.02, o));
	float sq = poly(c, 4.0, -rot + 0.785);
	float inner = smoothstep(0.5, 0.53, sq) * (1.0 - smoothstep(0.55, 0.58, sq));
	float band = smoothstep(0.68, 0.71, o) * (1.0 - smoothstep(0.82, 0.85, o));
	float seg = fract(a * 8.0 - rot * 0.159);
	float bars = band * (step(abs(seg - 0.5), 0.3)) * step(0.45, fract((o - 0.68) * 6.6 + (hash(vec2(floor(a * 8.0 - rot * 0.159), 2.0)) > 0.5 ? 0.0 : 0.5)));
	float cloud = 0.5 + 0.5 * sin(c.x * 9.0 + sin(c.y * 7.0 + TIME) * 1.5 - TIME * 1.2);
	float fill = (0.08 + 0.07 * cloud) * (1.0 - o * 0.5);
	ALBEDO = color.rgb * 1.6;
	ALPHA = clamp((edge * 0.95 + inner * 0.6 + bars * 0.5 + fill) * strength * color.a, 0.0, 1.0);
}
"""

# Vệt chém hình cung: sáng ở đầu nhát, mờ dần về đuôi và hai mép
const SLASH_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0);
uniform float fade = 1.0;
void fragment() {
	float along = UV.x;
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float core = pow(across, 0.6) * pow(along, 1.6);
	ALBEDO = mix(color.rgb * 1.6, vec3(1.0), smoothstep(0.75, 1.0, across) * along * 0.6);
	ALPHA = clamp(core * fade * 1.4, 0.0, 1.0);
}
"""

# Nét mực (bút lông): trộn thường, không cộng sáng
const INK_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float fade = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float bristle = step(0.25, hash(vec2(floor(UV.y * 22.0), 3.0)) * across + UV.x * 0.3);
	ALBEDO = color.rgb;
	ALPHA = clamp(smoothstep(0.0, 0.35, across) * bristle * fade * color.a * smoothstep(0.0, 0.15, UV.x), 0.0, 1.0);
}
"""

static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var sh := Shader.new()
		sh.code = code
		_shaders[key] = sh
	return _shaders[key]

# Ảnh đốm sáng tròn mềm, dùng chung cho mọi hạt
static func glow_texture() -> Texture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_glow_tex = t
	return _glow_tex

# Tia sáng sao bốn cánh dài (tâm sáng nhỏ, cánh nhọn thon), thay đốm tròn cho hạt nổ và chớp trúng đòn
static var _spark_tex: Texture2D
static func spark_texture() -> Texture2D:
	if _spark_tex == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var px := (x - 31.5) / 31.5
				var py := (y - 31.5) / 31.5
				var ax := absf(px)
				var ay := absf(py)
				var arm := maxf(maxf(0.0, 1.0 - ay / maxf(0.0001, 0.16 * (1.0 - ax))) * (1.0 - ax),
					maxf(0.0, 1.0 - ax / maxf(0.0001, 0.16 * (1.0 - ay))) * (1.0 - ay))
				var diag := maxf(0.0, 1.0 - absf(ax - ay) / maxf(0.0001, 0.1 * (1.0 - (ax + ay) * 0.7))) * maxf(0.0, 1.0 - (ax + ay) * 1.1) * 0.6
				var core := maxf(0.0, 1.0 - sqrt(px * px + py * py) / 0.25)
				var v := clampf(maxf(maxf(arm, diag), core), 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, v * v))
		_spark_tex = ImageTexture.create_from_image(img)
	return _spark_tex

static func particle_material() -> StandardMaterial3D:
	if _particle_mat == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = spark_texture()
		m.no_depth_test = false
		m.disable_receive_shadows = true
		_particle_mat = m
	return _particle_mat

static var _ramp: Gradient
static func _fade_ramp() -> Gradient:
	if _ramp == null:
		_ramp = Gradient.new()
		_ramp.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
		_ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	return _ramp

# Đốm sáng tĩnh (quad hướng camera) gắn vào một nút: ánh của đạn, ngọn lửa, đèn lồng
static func glow_sprite(color: Color, size: float, energy: float = 1.6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = glow_texture()
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, color.a)
	q.material = m
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

# Vùng phép trên đất (thay đĩa phẳng): PlaneMesh bán kính 1, scale theo bán kính thật
static func area(color: Color, strength: float = 1.0, spin: float = 0.15) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = _shader("area", AREA_SHADER)
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("spin", spin)
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

# Dải hình cung (UV.x chạy dọc cung 0→1, UV.y ngang dải), dùng chung theo góc cung
static func _arc_mesh(arc_deg: int, inner: float) -> ArrayMesh:
	var key := "%d_%.2f" % [arc_deg, inner]
	if _arc_meshes.has(key):
		return _arc_meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	var half := deg_to_rad(arc_deg) * 0.5
	for i in n:
		var a0 := -half + float(i) / n * half * 2.0
		var a1 := -half + float(i + 1) / n * half * 2.0
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		var p := [Vector3(sin(a0) * inner, 0, cos(a0) * inner), Vector3(sin(a0), 0, cos(a0)),
			Vector3(sin(a1) * inner, 0, cos(a1) * inner), Vector3(sin(a1), 0, cos(a1))]
		var uv := [Vector2(u0, 0), Vector2(u0, 1), Vector2(u1, 0), Vector2(u1, 1)]
		for k in [0, 1, 2, 2, 1, 3]:
			st.set_uv(uv[k])
			st.add_vertex(p[k])
	var m := st.commit()
	_arc_meshes[key] = m
	return m

# Vệt chém cung tròn quanh pos, quay theo angle (radian quanh trục Y), mờ dần trong duration
static func slash(parent: Node, pos: Vector3, angle: float, radius: float, color: Color,
		arc_deg: int = 150, duration: float = 0.22, inner: float = 0.55, ink: bool = false) -> void:
	if not enabled or parent == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = _shader("ink" if ink else "slash", INK_SHADER if ink else SLASH_SHADER)
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("fade", 1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = _arc_mesh(arc_deg, inner)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos
	mi.rotation.y = angle
	mi.scale = Vector3.ONE * radius * 0.85
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * radius, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mi, "rotation:y", angle + 0.35, duration).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)

# Dải thẳng (nét mực, vệt roi): từ a tới b, rộng width
static func streak(parent: Node, a: Vector3, b: Vector3, width: float, color: Color, duration: float = 0.2, ink: bool = false) -> void:
	if not enabled or parent == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = _shader("ink" if ink else "slash", INK_SHADER if ink else SLASH_SHADER)
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("fade", 1.0)
	var pm := PlaneMesh.new()   # UV.x dọc theo chiều dài sau khi quay
	pm.size = Vector2(1, 1)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var d := b - a
	d.y = 0.0
	mi.global_position = (a + b) * 0.5
	mi.rotation.y = atan2(d.x, d.z) - PI / 2.0   # trục X của mặt phẳng hướng theo a→b (UV.x tăng về b)
	mi.scale = Vector3(d.length(), 1.0, width)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, duration)
	tw.tween_callback(mi.queue_free)

# Tia sét gấp khúc: lõi trắng mảnh + quầng màu, nhảy từ a tới b
static func bolt(parent: Node, a: Vector3, b: Vector3, color: Color, duration: float = 0.22, jag: float = 0.45) -> void:
	if not enabled or parent == null:
		return
	var pts: Array = [a]
	var n := maxi(4, int(a.distance_to(b) / 0.8))
	var side := (b - a).cross(Vector3.UP).normalized()
	for i in range(1, n):
		var t := float(i) / n
		pts.append(a.lerp(b, t) + side * randf_range(-jag, jag) + Vector3(0, randf_range(-jag, jag) * 0.6, 0))
	pts.append(b)
	var im := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	# Hai lớp dải phẳng hướng lên camera (camera nhìn từ trên xuống): quầng rộng mờ + lõi hẹp sáng
	for layer: Array in [[0.32, Color(color.r * 1.5, color.g * 1.5, color.b * 1.5, 0.45)], [0.09, Color(1.3, 1.3, 1.4, 1.0)]]:
		var w: float = layer[0]
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, mat)
		for i in pts.size():
			var p: Vector3 = pts[i]
			var dir: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)])
			var off := dir.cross(Vector3.UP).normalized() * w
			im.surface_set_color(layer[1])
			im.surface_add_vertex(p - off)
			im.surface_set_color(layer[1])
			im.surface_add_vertex(p + off)
		im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_callback(mi.queue_free)

# Vệt đuôi: hạt sáng mềm rơi lại sau một nút đang bay (đạn, phi tiêu...)
static func trail(node: Node3D, color: Color, size: float = 0.35, rate: int = 18) -> CPUParticles3D:
	if not enabled or not trails or node == null:
		return null
	var p := CPUParticles3D.new()
	p.amount = rate
	p.amount = rate * 2
	p.lifetime = 0.28
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.4
	p.gravity = Vector3.ZERO
	p.scale_amount_curve = _get_shrink_curve()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = particle_material()
	p.mesh = q
	p.color = Color(color.r * 1.5, color.g * 1.5, color.b * 1.5)
	p.color_ramp = _fade_ramp()
	node.add_child(p)
	p.emitting = true
	return p

# Chớp sáng nhỏ khi vũ khí trúng quái (giới hạn vài cái mỗi khung hình cho nhẹ)
static func hit(parent: Node, pos: Vector3, color: Color = Color(1.0, 0.9, 0.7)) -> void:
	if not enabled or not hit_flashes or parent == null:
		return
	var f := Engine.get_physics_frames()
	if f != _hit_frame:
		_hit_frame = f
		_hits_this_frame = 0
	if _hits_this_frame >= 4 or active >= MAX_ACTIVE:
		return
	_hits_this_frame += 1
	var mi := glow_sprite(color, 1.1, 1.3)
	((mi.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture = spark_texture()   # chớp hình sao, không phải đốm tròn
	parent.add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3.ONE * 0.4
	var mat := (mi.mesh as QuadMesh).material as StandardMaterial3D
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 1.3, 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.16)
	tw.chain().tween_callback(mi.queue_free)

# Thêm một nút (vd. vùng Fx.area) vào cảnh, giữ một lúc rồi mờ dần và xóa
static func pop_node(parent: Node, mi: MeshInstance3D, pos: Vector3, duration: float) -> void:
	if not enabled or parent == null:
		mi.free()
		return
	parent.add_child(mi)
	mi.global_position = pos
	var mat := mi.material_override as ShaderMaterial
	var tw := mi.create_tween()
	tw.tween_interval(duration * 0.4)
	if mat != null:
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("strength", v), 1.0, 0.0, duration * 0.6)
	tw.tween_callback(mi.queue_free)

# Hiện một mô hình tạm thời: phóng to từ s0 lên s1, giữ một chút rồi thu nhỏ biến mất
static func pop_model(parent: Node, mi: MeshInstance3D, pos: Vector3, duration: float, s0: float = 0.5, s1: float = 1.0) -> void:
	if mi == null or parent == null:
		return
	parent.add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3.ONE * s0
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * s1, duration * 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(duration * 0.4)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.01, duration * 0.3).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)
