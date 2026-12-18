extends Node
# Sự kiện giữa trận (main.gd tạo một nút này): Mưa đêm, Nguyệt thực, Đoàn rước ma.
# Mỗi 2-3 phút một sự kiện ngẫu nhiên, không ra lúc đang đánh trùm. Tunable trong F1.

static var enabled: bool = true
static var first_at: float = 130.0     # giây: sự kiện đầu tiên
static var gap_min: float = 110.0
static var gap_max: float = 170.0
static var rain_time: float = 35.0
static var eclipse_time: float = 30.0
static var procession_size: int = 14

const EVENTS := ["rain", "eclipse", "procession"]

var main: Node
var next_at: float = 0.0
var active: String = ""
var left: float = 0.0
var last: String = ""
var rain: GPUParticles3D
var saved_env := {}

func _ready() -> void:
	main = get_parent()
	next_at = first_at
	ENEMY.global_speed_mult = 1.0   # biến static còn giữ từ trận trước
	ENEMY.global_xp_mult = 1.0

func _process(delta: float) -> void:
	if main == null or main.player == null or get_tree().paused:
		return
	if active != "":
		left -= delta
		if rain != null:
			rain.global_position = main.player.global_position + Vector3(0, 12.0, 0)
		if left <= 0.0:
			_end()
		return
	if not enabled or main.player.is_dead or main.elapsed < next_at:
		return
	if main.elapsed > main.win_minutes * 60.0 - 20.0:
		return
	if get_tree().get_node_count_in_group("boss") > 0:
		next_at = main.elapsed + 20.0   # đang đánh trùm: hoãn lại
		return
	var pool := EVENTS.duplicate()
	pool.erase(last)
	start(pool[randi() % pool.size()])

func start(id: String) -> void:
	if active != "":
		_end()
	active = id
	last = id
	SaveData.add_stat("events_seen")
	next_at = main.elapsed + randf_range(gap_min, gap_max)
	match id:
		"rain":
			left = rain_time
			_start_rain()
			main.hud.announce("MƯA ĐÊM! Quái chậm lại, sương dày hơn", Color(0.6, 0.8, 1.0))
		"eclipse":
			left = eclipse_time
			_start_eclipse()
			main.hud.announce("NGUYỆT THỰC! Quái ra dồn dập, kinh nghiệm x2", Color(1.0, 0.4, 0.35))
			Sound.play(get_tree(), "boss_roar")
		"procession":
			left = 1.0
			_start_procession()
			main.hud.announce("ĐOÀN RƯỚC MA ĐI QUA! Hạ chúng để nhặt vàng", Color(1.0, 0.8, 0.4))
			Sound.play(get_tree(), "chest")

func _env() -> Environment:
	var we: WorldEnvironment = main.get_node_or_null("NightEnv")
	return we.environment if we != null else null

func _save_env() -> void:
	var env := _env()
	if env == null:
		return
	saved_env = {"ambient": env.ambient_light_color, "energy": env.ambient_light_energy,
		"fog": env.fog_light_color, "density": env.fog_density}

func _restore_env() -> void:
	var env := _env()
	if env == null or saved_env.is_empty():
		return
	var tw := create_tween().set_parallel()
	tw.tween_property(env, "ambient_light_color", saved_env["ambient"], 2.0)
	tw.tween_property(env, "ambient_light_energy", saved_env["energy"], 2.0)
	tw.tween_property(env, "fog_light_color", saved_env["fog"], 2.0)
	tw.tween_property(env, "fog_density", saved_env["density"], 2.0)
	saved_env = {}

func _start_rain() -> void:
	ENEMY.global_speed_mult = 0.8
	_save_env()
	var env := _env()
	if env != null:
		var tw := create_tween().set_parallel()
		tw.tween_property(env, "ambient_light_energy", env.ambient_light_energy * 0.8, 2.0)
		tw.tween_property(env, "fog_density", env.fog_density * 1.8, 2.0)
		tw.tween_property(env, "fog_light_color", Color(0.15, 0.18, 0.24), 2.0)
	rain = GPUParticles3D.new()
	rain.amount = 900 if _quality() >= 1 else 300
	rain.lifetime = 0.6
	rain.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 30, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(26, 0.5, 22)
	pm.direction = Vector3(0.15, -1, 0.05)
	pm.spread = 2.0
	pm.initial_velocity_min = 24.0
	pm.initial_velocity_max = 30.0
	pm.gravity = Vector3.ZERO
	rain.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.9)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.albedo_color = Color(0.7, 0.8, 1.0, 0.35)
	q.material = m
	rain.draw_pass_1 = q
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(rain)
	rain.global_position = main.player.global_position + Vector3(0, 12.0, 0)

static func _quality() -> int:
	return int(SaveData.get_setting("quality", 1))

func _start_eclipse() -> void:
	ENEMY.global_xp_mult = 2.0
	main.spawn_rate_mult = 0.6
	main._update_spawn_interval()
	_save_env()
	var env := _env()
	if env != null:
		var tw := create_tween().set_parallel()
		tw.tween_property(env, "ambient_light_color", Color(0.6, 0.4, 0.48), 2.0)
		tw.tween_property(env, "fog_light_color", Color(0.26, 0.06, 0.09), 2.0)
	Fx.shake(get_tree(), 0.3)

func _start_procession() -> void:
	# Một hàng ma rước đèn đi ngang qua trước mặt người chơi, không đuổi theo
	var p: Vector3 = main.player.global_position
	var a := randf() * TAU
	var across := Vector3(cos(a), 0, sin(a))          # hướng đoàn đi
	var side := Vector3(-across.z, 0, across.x)
	var start_pos := p - across * 22.0 + side * randf_range(-5.0, 5.0)
	for i in procession_size:
		var pos := start_pos - across * i * 1.6
		var e: Node3D = main.spawn_minion("Ma rước đèn", pos)
		if e != null:
			e.ai_dir = across
	Fx.ring(main, Vector3(p.x, 0.06, p.z), 4.0, Color(1.0, 0.8, 0.4), 0.6)

func _end() -> void:
	match active:
		"rain":
			ENEMY.global_speed_mult = 1.0
			if is_instance_valid(rain):
				rain.emitting = false
				get_tree().create_timer(1.0).timeout.connect(rain.queue_free)
			rain = null
			_restore_env()
		"eclipse":
			ENEMY.global_xp_mult = 1.0
			main.spawn_rate_mult = 1.0
			main._update_spawn_interval()
			_restore_env()
	active = ""

const ENEMY := preload("res://scripts/enemy.gd")
