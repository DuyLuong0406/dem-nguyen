class_name Graphics
extends RefCounted

# Đồ họa đêm trăng: môi trường, ánh trăng, sương, phát sáng, đèn lồng trên người chơi, đom đóm, vân cỏ.
# quality: 0 Thấp (tắt hết thứ tốn máy), 1 Vừa, 2 Cao.

const NAMES := ["Thấp", "Vừa", "Cao"]

static func apply(tree: SceneTree, quality: int) -> void:
	var scene := tree.current_scene
	if scene == null:
		return
	var we: WorldEnvironment = scene.get_node_or_null("NightEnv")
	if we == null:
		we = WorldEnvironment.new()
		we.name = "NightEnv"
		we.environment = Environment.new()
		scene.add_child(we)
	var env := we.environment
	var map: Dictionary = {}   # màu đêm riêng của bản đồ đang chơi
	var w = scene.get("world")
	if w != null and "map" in w:
		map = w.map
	env.background_mode = Environment.BG_COLOR
	env.background_color = map.get("bg", Color(0.03, 0.035, 0.07))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = map.get("ambient", Color(0.42, 0.48, 0.68))
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	env.glow_enabled = quality >= 1
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = quality >= 1
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = map.get("fog", Color(0.12, 0.14, 0.24))
	env.fog_density = map.get("fog_density", 0.012)
	env.fog_sky_affect = 0.0
	env.ssao_enabled = quality >= 2
	env.ssr_enabled = quality >= 1   # mặt hồ phản chiếu cây cối, đèn lồng, nhân vật
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.2
	env.ssr_fade_out = 2.0
	env.ssao_intensity = 1.2

	for light: Node in scene.find_children("*", "DirectionalLight3D", true, false):
		var dl := light as DirectionalLight3D
		dl.light_color = Color(0.72, 0.8, 1.0)   # ánh trăng
		dl.light_energy = 0.85

	var player: Node3D = tree.get_first_node_in_group("player")
	if player != null:
		_player_lantern(player, quality)
		_fireflies(player, quality)
	_ground(scene, quality)

# Đèn lồng ấm trên tay người canh đêm
static func _player_lantern(player: Node3D, quality: int) -> void:
	var l: OmniLight3D = player.get_node_or_null("Lantern")
	if quality == 0:
		if l != null:
			l.queue_free()
		return
	if l == null:
		l = OmniLight3D.new()
		l.name = "Lantern"
		player.add_child(l)
	l.position = Vector3(0, 1.4, 0)
	l.light_color = Color(1.0, 0.72, 0.4)
	l.light_energy = 1.0
	l.omni_range = 9.0
	l.omni_attenuation = 1.3
	l.shadow_enabled = false

static func _fireflies(player: Node3D, quality: int) -> void:
	var p: GPUParticles3D = player.get_node_or_null("Fireflies")
	if quality == 0:
		if p != null:
			p.queue_free()
		return
	if p == null:
		p = GPUParticles3D.new()
		p.name = "Fireflies"
		player.add_child(p)
	p.amount = 24 if quality == 1 else 48
	p.lifetime = 6.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 8, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(16, 1.2, 12)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.5
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0))
	fade.add_point(Vector2(0.2, 1))
	fade.add_point(Vector2(0.8, 1))
	fade.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = fade
	pm.scale_curve = ct
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(0.85, 1.0, 0.5)
	m.emission_enabled = true
	m.emission = Color(0.8, 1.0, 0.4)
	m.emission_energy_multiplier = 3.0
	q.material = m
	p.draw_pass_1 = q
	p.position = Vector3(0, 1.0, 0)

# Vân cỏ cho mặt đất (một texture nhiễu dùng chung)
static func _ground(scene: Node, quality: int) -> void:
	var world := scene.get_node_or_null("World")
	if world == null:
		for c: Node in scene.get_children():
			if c.has_method("is_walkable"):
				world = c
	if world == null or not world.has_method("ground_material"):
		return
	var m: StandardMaterial3D = world.ground_material()
	if quality == 0:
		m.albedo_texture = null
		return
	if m.albedo_texture == null:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.05
		noise.fractal_octaves = 3
		var grad := Gradient.new()
		grad.set_color(0, Color(0.72, 0.85, 0.62))
		grad.set_color(1, Color(1.15, 1.2, 0.95))
		var nt := NoiseTexture2D.new()
		nt.width = 256
		nt.height = 256
		nt.seamless = true
		nt.noise = noise
		nt.color_ramp = grad
		m.albedo_texture = nt
		m.uv1_scale = Vector3(40, 40, 1)
		m.roughness = 0.95
