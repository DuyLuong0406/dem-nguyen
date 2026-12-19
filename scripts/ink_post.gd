class_name InkPost
extends RefCounted
# Lớp hậu kỳ "tranh mực": gắn một tấm phủ kín màn hình vào camera.
#  - Nét mực: dò mép theo độ sâu, viền đen nâu đều cho mọi thứ (nhân vật, quái, vũ khí, cây) như cùng một người vẽ.
#  - Bảng màu: kéo màu về gần 12 màu riêng của game, bớt màu "máy chọn".
#  - Giấy: vân giấy dó rất nhẹ.
# UI (CanvasLayer) không bị ảnh hưởng.

static var enabled := true
static var line_width := 1.0      # F1: độ dày nét mực (px)
static var line_strength := 0.7  # F1: độ đậm nét
static var palette_amount := 0.3  # F1: kéo về bảng màu (0 = tắt)
static var paper := 0.05          # F1: vân giấy

const PALETTE := [
	Color(0.10, 0.07, 0.06),  # mực
	Color(0.23, 0.10, 0.07),  # sơn mài
	Color(0.72, 0.20, 0.12),  # son
	Color(0.88, 0.35, 0.23),  # đỏ cam
	Color(0.85, 0.64, 0.25),  # vàng đất
	Color(0.93, 0.86, 0.71),  # giấy dó
	Color(0.37, 0.65, 0.48),  # ngọc bích
	Color(0.29, 0.36, 0.20),  # rêu
	Color(0.18, 0.24, 0.42),  # chàm
	Color(0.30, 0.55, 0.60),  # lam ngọc
	Color(0.48, 0.24, 0.43),  # tím mận
	Color(0.55, 0.54, 0.51),  # tro
]

const SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 pal[12];
uniform float line_width = 1.4;
uniform float line_strength = 0.85;
uniform float palette_amount = 0.3;
uniform float paper = 0.05;
uniform vec3 ink = vec3(0.10, 0.07, 0.06);

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float lin_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).x;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

float h21(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = textureLod(screen_tex, uv, 0.0).rgb;
	// Nét mực: chênh lệch độ sâu tương đối với 4 điểm quanh
	vec2 px = line_width / VIEWPORT_SIZE;
	float d0 = lin_depth(uv, INV_PROJECTION_MATRIX);
	float dl = lin_depth(uv - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float dr = lin_depth(uv + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float du = lin_depth(uv - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float dd = lin_depth(uv + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	// chỉ vẽ ở phía vật nằm trước (điểm xung quanh xa hơn hẳn), nên nét mảnh một phía thay vì hai phía
	float far_n = max(max(dl, dr), max(du, dd));
	float rel = (far_n - d0) / max(d0, 0.001);
	float wob = 0.85 + 0.3 * h21(floor(uv * VIEWPORT_SIZE / 3.0));   // nét không đều như cọ
	float edge = smoothstep(0.04, 0.12, rel * wob) * line_strength;
	// Bảng màu: tìm màu gần nhất, kéo về đó nhưng giữ độ sáng gốc
	float best = 1e9;
	vec3 pc = c;
	for (int i = 0; i < 12; i++) {
		vec3 df = (c - pal[i]) * vec3(0.9, 1.2, 0.7);
		float dist = dot(df, df);
		if (dist < best) { best = dist; pc = pal[i]; }
	}
	float lc = dot(c, vec3(0.299, 0.587, 0.114));
	float lp = max(dot(pc, vec3(0.299, 0.587, 0.114)), 0.02);
	vec3 snapped = clamp(pc * (lc / lp), 0.0, 4.0);
	c = mix(c, snapped, palette_amount);
	// Giấy dó
	float g = h21(floor(uv * VIEWPORT_SIZE)) - 0.5;
	c *= 1.0 + g * paper;
	c = mix(c, ink, edge);
	ALBEDO = c;
}
"""

static var _mats: Array = []

static func attach(cam: Camera3D) -> void:
	if cam == null or cam.has_node("InkPost"):
		return
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	mat.shader = sh
	# vẽ trước mọi vật trong suốt (tia sét, hạt, vùng phép), nếu không tấm phủ sẽ đè mất chúng
	mat.render_priority = Material.RENDER_PRIORITY_MIN
	var arr := PackedVector3Array()
	for c: Color in PALETTE:
		arr.append(Vector3(c.r, c.g, c.b))
	mat.set_shader_parameter("pal", arr)
	var q := MeshInstance3D.new()
	q.name = "InkPost"
	var m := QuadMesh.new()
	m.size = Vector2(1, 1)
	q.mesh = m
	q.material_override = mat
	q.extra_cull_margin = 16384.0
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position = Vector3(0, 0, -0.5)
	cam.add_child(q)
	_mats.append(weakref(mat))
	apply()

static func apply() -> void:
	var live: Array = []
	for w: WeakRef in _mats:
		var mat: ShaderMaterial = w.get_ref()
		if mat == null:
			continue
		live.append(w)
		mat.set_shader_parameter("line_width", line_width)
		mat.set_shader_parameter("line_strength", line_strength if enabled else 0.0)
		mat.set_shader_parameter("palette_amount", palette_amount if enabled else 0.0)
		mat.set_shader_parameter("paper", paper if enabled else 0.0)
	_mats = live
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:   # tắt hẳn thì ẩn tấm phủ cho đỡ tốn
		for n in tree.root.find_children("InkPost", "MeshInstance3D", true, false):
			(n as MeshInstance3D).visible = enabled
