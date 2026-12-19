extends SubViewportContainer

# Cảnh đêm 3D phía sau menu chính: người canh đêm cầm đèn lồng đứng dưới trăng,
# ma trơi lơ lửng phía xa, mái đình và bụi tre. Thế giới 3D riêng, chỉ vẽ khi menu hiện.

var vp: SubViewport
var hero: Node3D
var wisps: Array = []   # {node, base, phase}
var lantern_light: OmniLight3D
var cam: Camera3D
var t := 0.0
var cinematic := false      # phim mở đầu tự điều khiển camera và nhân vật
var lantern_power := 1.0    # độ sáng đèn lồng (phim mở đầu chỉnh)
var world: Node3D
var focus := false          # true: trang chọn nhân vật, đẩy nhân vật sang trái và xoay chậm
var _look_x := 1.2
var focus_frac := 0.25      # trang chọn nhân vật: nhân vật nằm ở đâu theo bề ngang màn hình (giữa khoảng trống ngoài trang giấy)
var _look_goal := 5.2
var _mats := {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	var w := Node3D.new()
	vp.add_child(w)
	world = w
	_build(w)

func _mat(color: Color, emit: float = 0.0, rough: float = 0.85) -> StandardMaterial3D:
	var key := "%s_%s" % [color.to_html(), emit]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	_mats[key] = m
	return m

func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

func _build(w: Node3D) -> void:
	# Môi trường: trời đêm xanh tím, sương mù, hắt sáng (glow)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.05, 0.11)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.4, 0.6)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5   # glow nhẹ: bớt kiểu "phát sáng mặc định"
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.14, 0.25)
	env.fog_density = 0.035
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)

	var moon_light := DirectionalLight3D.new()
	moon_light.light_color = Color(0.65, 0.72, 1.0)
	moon_light.light_energy = 0.45
	moon_light.shadow_enabled = true
	moon_light.rotation = Vector3(deg_to_rad(-35), deg_to_rad(-140), 0)
	w.add_child(moon_light)

	cam = Camera3D.new()
	cam.fov = 45
	cam.position = Vector3(0.2, 1.9, 8.5)
	w.add_child(cam)
	cam.look_at(Vector3(1.2, 1.6, 0))
	InkPost.attach(cam)

	# Mặt đất và lối đi
	var ground := PlaneMesh.new()
	ground.size = Vector2(120, 120)
	_mesh(w, ground, _mat(Color(0.05, 0.08, 0.05), 0.0, 1.0), Vector3.ZERO)
	var path := PlaneMesh.new()
	path.size = Vector2(2.2, 40)
	_mesh(w, path, _mat(Color(0.2, 0.17, 0.13)), Vector3(1.6, 0.01, -14), Vector3(0, 0.15, 0))

	# Trăng to, sáng, hơi lệch phải
	var moon := SphereMesh.new()
	moon.radius = 3.2
	moon.height = 6.4
	_mesh(w, moon, _mat(Color(1.0, 0.95, 0.8), 3.0), Vector3(9, 13, -45))

	_build_dinh(w, Vector3(6.5, 0, -14))
	for p: Vector3 in [Vector3(-3.5, 0, -4), Vector3(-6, 0, -9), Vector3(4.8, 0, -3.5), Vector3(-1.5, 0, -16), Vector3(11, 0, -10)]:
		_build_bamboo(w, p)

	_leaves(w)

	# Người canh đêm (mô hình theo nhân vật đang chọn)
	hero = Node3D.new()
	hero.position = Vector3(2.3, 0, 1.0)
	hero.rotation.y = deg_to_rad(-18)
	w.add_child(hero)
	set_character(SaveData.selected_character()["id"])
	lantern_light = OmniLight3D.new()
	lantern_light.light_color = Color(1.0, 0.6, 0.3)
	lantern_light.light_energy = 2.2
	lantern_light.omni_range = 6.0
	lantern_light.position = Vector3(0.45, 0.9, -0.2)
	hero.add_child(lantern_light)

	# Ma trơi xanh lơ lửng phía xa
	var wisp_path := "res://assets/models/enemies/wisp.glb"
	var wisp_mesh: Mesh = null
	if ResourceLoader.exists(wisp_path):
		var n: Node = (load(wisp_path) as PackedScene).instantiate()
		var mis := n.find_children("*", "MeshInstance3D", true, false)
		if not mis.is_empty():
			wisp_mesh = (mis[0] as MeshInstance3D).mesh
		n.free()
	var wm := StandardMaterial3D.new()
	wm.vertex_color_use_as_albedo = true
	wm.emission_enabled = true
	wm.emission = Color(0.3, 1.0, 0.8)
	wm.emission_energy_multiplier = 1.6
	for p: Vector3 in [Vector3(-1.0, 1.8, -7), Vector3(3.6, 2.1, -9), Vector3(-4.5, 2.4, -13)]:
		var node := Node3D.new()
		node.position = p
		w.add_child(node)
		if wisp_mesh != null:
			_mesh(node, wisp_mesh, wm, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.7)
		var l := OmniLight3D.new()
		l.light_color = Color(0.3, 1.0, 0.8)
		l.light_energy = 0.8
		l.omni_range = 3.5
		node.add_child(l)
		wisps.append({"node": node, "base": p, "phase": randf() * TAU})

func set_character(cid: String) -> void:
	for c in hero.get_children():
		if c is not OmniLight3D:
			c.queue_free()
	var path := "res://assets/models/characters/%s.glb" % cid
	if ResourceLoader.exists(path):
		hero.add_child((load(path) as PackedScene).instantiate())

# Mái đình: thân gỗ, mái ngói đỏ sẫm hai tầng, đầu đao cong vút
func _build_dinh(w: Node3D, at: Vector3) -> void:
	var d := Node3D.new()
	d.position = at
	d.rotation.y = deg_to_rad(-20)
	w.add_child(d)
	var wood := _mat(Color(0.28, 0.14, 0.08))
	var roof := _mat(Color(0.35, 0.1, 0.07))
	var stone := BoxMesh.new()
	stone.size = Vector3(9, 0.5, 5)
	_mesh(d, stone, _mat(Color(0.3, 0.28, 0.27)), Vector3(0, 0.25, 0))
	var pillar := CylinderMesh.new()
	pillar.top_radius = 0.15
	pillar.bottom_radius = 0.15
	pillar.height = 2.6
	for x in [-3.6, -1.2, 1.2, 3.6]:
		for z in [-1.8, 1.8]:
			_mesh(d, pillar, wood, Vector3(x, 1.8, z))
	var wall := BoxMesh.new()
	wall.size = Vector3(7.4, 2.4, 0.2)
	_mesh(d, wall, _mat(Color(0.22, 0.12, 0.08)), Vector3(0, 1.7, -1.6))
	var door := BoxMesh.new()
	door.size = Vector3(1.6, 1.8, 0.1)
	_mesh(d, door, _mat(Color(1.0, 0.6, 0.25), 1.2), Vector3(0, 1.4, -1.45))   # cửa đình hắt ánh đèn
	for tier in 2:
		var prism := PrismMesh.new()
		var s := 1.0 - tier * 0.35
		prism.size = Vector3(6.0 * s, 1.4 * s, 10.0 * s)
		_mesh(d, prism, roof, Vector3(0, 3.8 + tier * 1.2, 0), Vector3(0, PI / 2, 0))
	var horn := CylinderMesh.new()   # đầu đao
	horn.top_radius = 0.0
	horn.bottom_radius = 0.2
	horn.height = 1.2
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_mesh(d, horn, roof, Vector3(sx * 5.0, 3.6, sz * 2.9), Vector3(sz * 0.5, 0, -sx * 0.9))
	var ridge := BoxMesh.new()
	ridge.size = Vector3(7.2, 0.18, 0.25)
	_mesh(d, ridge, _mat(Color(0.5, 0.4, 0.3)), Vector3(0, 5.75, 0))
	var pearl := SphereMesh.new()   # lưỡng long chầu nguyệt (giản lược)
	pearl.radius = 0.25
	pearl.height = 0.5
	_mesh(d, pearl, _mat(Color(1.0, 0.8, 0.3), 1.5), Vector3(0, 6.05, 0))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.55, 0.25)
	lamp.light_energy = 2.0
	lamp.omni_range = 7.0
	lamp.position = Vector3(0, 1.6, 0.2)
	d.add_child(lamp)

# Bụi tre: vài thân cao mảnh, đốt tre, lá nhọn ở ngọn
func _build_bamboo(w: Node3D, at: Vector3) -> void:
	var stem := _mat(Color(0.35, 0.5, 0.25))
	var leaf := _mat(Color(0.15, 0.32, 0.18))
	for i in 6:
		var h := randf_range(4.5, 7.5)
		var pos := at + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
		var lean := Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12))
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.05
		cyl.bottom_radius = 0.08
		cyl.height = h
		cyl.radial_segments = 6
		var s := _mesh(w, cyl, stem, pos + Vector3(0, h / 2.0, 0), lean)
		for k in 3:
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = randf_range(0.5, 0.8)
			cone.height = randf_range(0.9, 1.4)
			cone.radial_segments = 5
			_mesh(s, cone, leaf, Vector3(randf_range(-0.3, 0.3), h / 2.0 - k * 0.8, randf_range(-0.3, 0.3)),
				Vector3(randf_range(-0.4, 0.4), randf() * TAU, randf_range(-0.4, 0.4)))

# Lá tre rơi lả tả theo gió và sương mỏng là là mặt đất: cảnh menu không đứng yên
func _leaves(w: Node3D) -> void:
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector3(1.5, 7.0, -4.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(10, 0.5, 8)
	p.direction = Vector3(1, -0.3, 0.2)
	p.spread = 25.0
	p.gravity = Vector3(0.6, -0.55, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.9
	p.angular_velocity_min = -160.0
	p.angular_velocity_max = 160.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.09, 0.03)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.62, 0.3)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	leaf.material = m
	p.mesh = leaf
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.8, 0.75, 0.4))
	ramp.set_color(1, Color(0.4, 0.55, 0.25))
	p.color_ramp = ramp
	w.add_child(p)
	var mist := CPUParticles3D.new()   # sương là là: vài mảng mờ trôi chậm
	mist.amount = 14
	mist.lifetime = 14.0
	mist.preprocess = 14.0
	mist.position = Vector3(0, 0.25, -6)
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(14, 0.1, 8)
	mist.direction = Vector3(1, 0, 0)
	mist.spread = 10.0
	mist.gravity = Vector3.ZERO
	mist.initial_velocity_min = 0.15
	mist.initial_velocity_max = 0.35
	var q := QuadMesh.new()
	q.size = Vector2(5, 1.6)
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mm.vertex_color_use_as_albedo = true
	mm.albedo_texture = Fx.glow_texture()   # đốm mềm: mảng sương không có cạnh
	q.material = mm
	mist.mesh = q
	var fade := Gradient.new()
	fade.set_color(0, Color(0.55, 0.6, 0.8, 0.0))
	fade.add_point(0.5, Color(0.55, 0.6, 0.8, 0.12))
	fade.set_color(fade.get_point_count() - 1, Color(0.55, 0.6, 0.8, 0.0))
	mist.color_ramp = fade
	w.add_child(mist)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	t += delta
	for wd: Dictionary in wisps:
		var n: Node3D = wd["node"]
		n.position = wd["base"] + Vector3(sin(t * 0.5 + wd["phase"]) * 0.6, sin(t * 1.6 + wd["phase"]) * 0.25, 0)
	lantern_light.light_energy = (2.0 + 0.35 * sin(t * 9.0) + 0.2 * sin(t * 23.0)) * lantern_power
	hero.scale.y = 1.0 + 0.012 * sin(t * 2.0)   # thở nhẹ
	hero.rotation.z = sin(t * 0.9) * 0.015      # đứng lắc lư nhẹ, không như tượng
	if cinematic:
		return
	cam.position.x = 0.2 + sin(t * 0.15) * 0.25  # camera trôi chậm
	if focus:   # chỉnh hướng nhìn cho tới khi nhân vật đứng đúng giữa khoảng trống, màn hình rộng hẹp gì cũng không bị trang che
		var vw := cam.get_viewport().get_visible_rect().size.x
		var sx := cam.unproject_position(hero.global_position + Vector3(0, 1.0, 0)).x
		_look_goal = clampf(_look_goal + (sx / vw - focus_frac) * delta * 12.0, 1.2, 14.0)
	_look_x = lerpf(_look_x, _look_goal if focus else 1.2, minf(delta * 4.0, 1.0))
	cam.look_at(Vector3(_look_x, 1.6, 0))
	if focus:
		hero.rotation.y += delta * 0.6
	else:
		hero.rotation.y = lerp_angle(hero.rotation.y, deg_to_rad(-18), minf(delta * 3.0, 1.0))
