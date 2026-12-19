extends CharacterBody3D

const ELITE_COLOR := Color(0.85, 0.15, 0.15)
# Tinh anh trâu gấp mấy lần quái thường (static: dùng chung mọi quái, menu F1 chỉnh được)
static var elite_hp_mult: float = 5.0
# Tỉ lệ tinh anh rớt rương khi chết (menu F1 chỉnh được)
static var chest_drop_chance: float = 0.15
const CHEST := preload("res://scripts/chest.gd")
const SHOT := preload("res://scripts/enemy_shot.gd")
const PICKUP := preload("res://scripts/pickup.gd")
# Tỉ lệ rớt vàng và số vàng mỗi lần rớt (menu F1 chỉnh tỉ lệ)
static var gold_chance_normal: float = 0.02
static var gold_chance_elite: float = 0.3
static var gold_chance_boss: float = 0.7

@export var speed: float = 3.0
@export var max_health: float = 30.0
@export var xp_value: int = 1
@export var contact_damage: float = 5.0
@export var contact_range: float = 1.3
@export var gem_scene: PackedScene

var health: float
var player: Node3D
var size_mult: float = 1.0
var tint := Color(0.75, 0.7, 0.85)
var is_elite: bool = false
var flash_time: float = 0.0
static var soul_chance := 0.35   # F1: tỉ lệ hồn bay lên khi quái chết
var squash: float = 0.0    # 1 = vừa trúng đòn: bẹp xuống rồi nảy lại
static var weave: float = 0.45          # độ lượn khi đi (F1), 0 = lao thẳng
var _weave_t: float = randf() * TAU
var _weave_freq: float = randf_range(1.2, 2.6)
var _flank: float = randf_range(-0.35, 0.35)   # mỗi con hơi lệch sang một bên để vây quanh
var appear_depth: float = 0.6   # trồi từ sâu bao nhiêu (quái chui từ đất sâu hơn)
var appear: float = 0.0    # 0 -> 1: trồi lên từ mặt đất lúc mới hiện ra
var mesh_lift: float = 0.0
var knock := Vector3.ZERO

# ---- Tách đàn: lưới không gian dùng chung, dựng lại 1 lần mỗi khung vật lý ----
const SEP_CELL := 1.6
static var sep_strength: float = 2.5   # F1 chỉnh được
static var max_gems: int = 250
static var far_lod: bool = true         # F1: tắt/bật tối ưu quái ở xa
static var far_dist: float = 24.0          # F1 chỉnh được: trần số ngọc kinh nghiệm trên đất
static var _grid: Dictionary = {}
static var _grid_frame: int = -1
var sep := Vector3.ZERO
var radius_sep: float = 0.6

static func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / SEP_CELL), floori(p.z / SEP_CELL))

func _update_separation() -> void:
	var frame := Engine.get_physics_frames()
	if _grid_frame != frame:
		_grid_frame = frame
		_grid.clear()
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			var c := _cell(e.global_position)
			if _grid.has(c):
				_grid[c].append(e)
			else:
				_grid[c] = [e]
	# Mỗi quái chỉ tính lại lực tách 1 lần mỗi 3 khung để đỡ tốn
	if (frame + get_instance_id()) % 3 != 0:
		return
	sep = Vector3.ZERO
	var me := global_position
	var c0 := _cell(me)
	var checked := 0
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var list: Array = _grid.get(c0 + Vector2i(dx, dz), [])
			for o: Node3D in list:
				if o == self:
					continue
				var off := me - o.global_position
				off.y = 0.0
				var min_d: float = radius_sep + o.radius_sep
				var d2 := off.length_squared()
				if d2 < min_d * min_d:
					if d2 < 0.0001:
						off = Vector3(randf() - 0.5, 0, randf() - 0.5)
						d2 = off.length_squared()
					var d := sqrt(d2)
					sep += off / d * (min_d - d) / min_d
				checked += 1
				if checked >= 10:
					return
# Vật liệu dùng chung cho mọi quái (màu riêng từng con qua instance uniform) để GPU gộp lệnh vẽ
static var _shared_mat: ShaderMaterial
const ENEMY_SHADER := """
shader_type spatial;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform vec4 glow_color : source_color = vec4(1.0);
instance uniform float glow = 0.0;
instance uniform float bob = 0.0;
instance uniform float walk = 0.0;
uniform float rim_strength = 0.3;
void vertex() {
	float ph = NODE_POSITION_WORLD.x * 1.7 + NODE_POSITION_WORLD.z;
	// quái bay thì lơ lửng nhấp nhô và đung đưa, mỗi con lệch nhịp theo vị trí
	VERTEX.y += sin(TIME * 3.0 + ph) * bob;
	VERTEX.x += sin(TIME * 2.1 + ph) * VERTEX.y * bob * 0.5;
	// quái đi bộ: nhún từng bước + lắc người theo nhịp chân
	float st = sin(TIME * 9.0 + ph);
	VERTEX.y += abs(st) * 0.08 * walk;
	VERTEX.x += st * VERTEX.y * 0.07 * walk;
}
void fragment() {
	ALBEDO = tint.rgb * COLOR.rgb;   // màu mô hình (vertex color) nhân màu loại quái
	ROUGHNESS = 0.75;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = glow_color.rgb * glow + tint.rgb * rim * rim_strength;
}
"""

# Mô hình quái dựng bằng Blender (assets/blender/build_enemies.py), nạp một lần rồi dùng chung
const MODEL_OF := {"Ma thường": "ghost", "Ma trơi": "wisp", "Trâu ma": "buffalo", "Ma Chúa": "boss",
	"Ma da": "drowned", "Ma lửa": "fireghost", "Cương thi": "jiangshi", "Quỷ bộc": "bomber", "Ma gương": "mirror",
	"Ma gương con": "mirror", "Ma rước đèn": "ghost", "Thủy quái": "waterboss", "Hồ ly chín đuôi": "fox", "Hồ ly ảo ảnh": "fox"}
static var _models := {}
const STAT_OF := {"Quỷ bộc": "k_bomber", "Ma da": "k_diver", "Cương thi": "k_jiangshi",
	"Thủy quái": "k_waterboss", "Hồ ly chín đuôi": "k_fox", "Ma rước đèn": "k_procession"}

static func model_mesh(type_name: String) -> Mesh:
	var kind: String = MODEL_OF.get(type_name, "")
	if kind == "":
		return null
	if not _models.has(kind):
		var m: Mesh = null
		var path := "res://assets/models/enemies/%s.glb" % kind
		if ResourceLoader.exists(path):
			var n: Node = (load(path) as PackedScene).instantiate()
			var mis := n.find_children("*", "MeshInstance3D", true, false)
			if not mis.is_empty():
				m = (mis[0] as MeshInstance3D).mesh
			n.free()
		_models[kind] = m
	return _models[kind]

const OUTLINE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_front;
// Khai báo đủ và đúng thứ tự instance uniform như ENEMY_SHADER: lệch chỉ số thì Godot báo cảnh báo mỗi lần quái sinh ra (rất giật)
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform vec4 glow_color : source_color = vec4(1.0);
instance uniform float glow = 0.0;
instance uniform float bob = 0.0;
instance uniform float walk = 0.0;
uniform float width = 0.045;
void vertex() {
	VERTEX += NORMAL * width;
	float ph = NODE_POSITION_WORLD.x * 1.7 + NODE_POSITION_WORLD.z;
	VERTEX.y += sin(TIME * 3.0 + ph) * bob;
	VERTEX.x += sin(TIME * 2.1 + ph) * VERTEX.y * bob * 0.5;
	float st = sin(TIME * 9.0 + ph);
	VERTEX.y += abs(st) * 0.08 * walk;
	VERTEX.x += st * VERTEX.y * 0.07 * walk;
}
void fragment() {
	ALBEDO = vec3(0.02, 0.01, 0.03);
}
"""
static var _outline_mat: ShaderMaterial

# Viền tối (vỏ lộn ngược) cho quái nổi trên nền đất tối (Cài đặt > Dễ nhìn)
static func set_outline(on: bool) -> void:
	if on and _outline_mat == null:
		var sh := Shader.new()
		sh.code = OUTLINE_SHADER
		_outline_mat = ShaderMaterial.new()
		_outline_mat.shader = sh
	shared_material().next_pass = _outline_mat if on else null

static func shared_material() -> ShaderMaterial:
	if _shared_mat == null:
		var sh := Shader.new()
		sh.code = ENEMY_SHADER
		_shared_mat = ShaderMaterial.new()
		_shared_mat.shader = sh
	return _shared_mat

# Tinh anh: luôn phát sáng vàng cam + vòng ấn đỏ dưới chân cho dễ nhận ra
const ELITE_GLOW := Color(1.0, 0.55, 0.15)
static var elite_glow: float = 0.3
var base_glow: float = 0.0
static var _elite_ring_mesh: TorusMesh
static var _elite_ring_mat: StandardMaterial3D

func _add_elite_ring() -> void:
	if _elite_ring_mesh == null:
		_elite_ring_mesh = TorusMesh.new()
		_elite_ring_mesh.inner_radius = 0.62
		_elite_ring_mesh.outer_radius = 0.75
		_elite_ring_mesh.rings = 16
		_elite_ring_mesh.ring_segments = 4
		_elite_ring_mat = Fx.glow_mat(Color(1.0, 0.3, 0.15), 2.5, 0.85, true)
	var ring := MeshInstance3D.new()
	ring.mesh = _elite_ring_mesh
	ring.material_override = _elite_ring_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3(size_mult, 1.0, size_mult)
	ring.position.y = 0.18 - 0.5   # sát mặt đất (thân quái cao 0.5 so với gốc)
	add_child(ring)

func _glow(energy: float, color: Color = Color.WHITE) -> void:
	if base_glow > 0.0 and energy < base_glow:
		energy = base_glow
		color = ELITE_GLOW
	mesh.set_instance_shader_parameter("glow", energy)
	mesh.set_instance_shader_parameter("glow_color", color)
var floats: bool = true
# ---- Kiểu hành vi riêng (type["ai"]): ranged, hopper, bomber, splitter, diver, boss_water, boss_fox ----
var ai: String = ""
var ai_state: int = 0
var ai_timer: float = 0.0
var ai_count: int = 0      # boss: đếm số chiêu đã dùng để luân phiên
var dive_depth: float = 0.0
var lifetime: float = -1.0 # > 0: tự tan biến sau bấy nhiêu giây (ảo ảnh của Hồ ly)
var split_left: int = 0    # Ma gương: còn tách được mấy lần
var fuse_ring: MeshInstance3D
# Tunable chung (F1)
static var shot_cd: float = 2.6          # Ma lửa: giây giữa hai lần bắn
static var shot_dmg: float = 1.3         # đạn quái = sát thương chạm × hệ số này
static var bomb_radius: float = 2.8
static var bomb_dmg: float = 2.5         # nổ = sát thương chạm × hệ số này
static var split_count: int = 2
static var boss_attack_cd: float = 4.0   # Thủy quái / Hồ ly: giây giữa hai chiêu
# Sự kiện (events.gd): Mưa đêm làm quái chậm, Nguyệt thực nhân kinh nghiệm
static var global_speed_mult: float = 1.0
static var global_xp_mult: float = 1.0
var gold_drop: float = 0.0   # tỉ lệ chắc chắn rớt vàng thêm (Ma rước đèn)
var steer_dir := Vector3.ZERO
var steer_time: float = 0.0

# ---- Boss: đuổi theo, thỉnh thoảng dừng lại báo trước rồi lao thẳng tới ----
enum BossState { CHASE, WINDUP, CHARGE }
const CHARGE_COOLDOWN := 4.5
const WINDUP_TIME := 1.0
const CHARGE_TIME := 0.7
const CHARGE_SPEED := 17.0
var is_boss: bool = false
var boss_name: String = ""
var boss_state: BossState = BossState.CHASE
var boss_timer: float = CHARGE_COOLDOWN
var charge_dir := Vector3.ZERO
var warn_line: MeshInstance3D

@onready var mesh: MeshInstance3D = $MeshInstance3D
@onready var shape: CollisionShape3D = $CollisionShape3D

# main.gd gọi hàm này TRƯỚC khi add_child
func setup(type: Dictionary, hp_mult: float, dmg_mult: float, xp_mult: float, elite: bool) -> void:
	var base_color: Color = type["color"]
	var xp: float = type["xp"] * xp_mult

	speed = type["speed"]
	max_health = type["hp"] * hp_mult
	contact_damage = type["damage"] * dmg_mult
	size_mult = type["scale"]
	radius_sep = 0.6 * size_mult
	tint = base_color
	is_elite = elite
	floats = type.get("floats", true)
	is_boss = type.get("boss", false)
	boss_name = type["name"]
	ai = type.get("ai", "")
	lifetime = type.get("lifetime", -1.0)
	split_left = type.get("splits", 0)
	gold_drop = type.get("gold_drop", 0.0)
	ai_timer = randf_range(0.5, 1.5)

	if elite:
		max_health *= elite_hp_mult
		contact_damage *= 1.3
		xp *= 5.0
		size_mult *= 1.7
		tint = base_color.lerp(ELITE_COLOR, 0.75)

	xp_value = maxi(1, roundi(xp))

func _ready() -> void:
	add_to_group("enemy")
	if is_boss:
		add_to_group("boss")
	_spawn_puff.call_deferred()
	health = max_health
	player = get_tree().get_first_node_in_group("player")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING   # nhìn từ trên xuống: không cần tính sàn, đỡ tốn
	max_slides = 2

	var lift := 0.5 * (size_mult - 1.0)
	mesh.scale = Vector3.ONE * 0.01
	mesh.position.y = lift
	mesh_lift = lift
	shape.scale = Vector3.ONE * size_mult
	shape.position.y = lift
	contact_range *= size_mult

	var model := model_mesh(boss_name)
	if model != null:
		mesh.mesh = model
	mesh.material_override = shared_material()
	mesh.set_instance_shader_parameter("tint", tint)
	if floats and model != null:
		mesh.set_instance_shader_parameter("bob", 0.08)
	elif model != null and anim_on:
		mesh.set_instance_shader_parameter("walk", 1.0 / maxf(size_mult, 1.0))
	if is_elite:
		base_glow = elite_glow
		_add_elite_ring()
	_glow(0.0)
	# Không va chạm vật lý với quái khác (rất tốn khi đông), thay bằng lực tách nhau rẻ hơn bên dưới
	collision_mask = 4 | (0 if floats else 2)

func _physics_process(delta: float) -> void:
	if squash > 0.0 or appear < 1.0:
		_animate_body(delta)
	if flash_time > 0.0:
		flash_time = maxf(flash_time - delta, 0.0)
		mesh.set_instance_shader_parameter("glow", maxf(flash_time / 0.12 * 1.5, base_glow))
	if player == null:
		return
	var dir := player.global_position - global_position
	dir.y = 0.0
	if lifetime > 0.0:
		lifetime -= delta
		if lifetime <= 0.0:
			Fx.burst(get_tree().current_scene, global_position + Vector3(0, 0.6, 0), tint, 10, 0.2, 4.0, 0.4)
			queue_free()
			return
	if ai != "" and _ai_process(delta, dir):
		return
	if is_boss and ai == "" and _boss_process(delta, dir):
		return
	var move_dir := dir.normalized()
	# Đi lượn lắc lư chứ không lao thẳng hàng: mỗi con một nhịp, xa thì lượn rộng, gần thì lao thẳng vào
	if weave > 0.0 and not is_boss:
		var side := Vector3(-move_dir.z, 0.0, move_dir.x)
		var far := clampf((dir.length() - 2.0) / 8.0, 0.0, 1.0)
		_weave_t += delta * _weave_freq
		move_dir = (move_dir + side * (sin(_weave_t) * weave + _flank) * far).normalized()
	if steer_time > 0.0:
		steer_time -= delta
		move_dir = steer_dir
	if slow_time > 0.0:
		slow_time -= delta
	_update_separation()
	if move_dir.length_squared() > 0.01:   # quay mặt về hướng đi
		mesh.rotation.y = lerp_angle(mesh.rotation.y, atan2(move_dir.x, move_dir.z), minf(delta * 8.0, 1.0))
	velocity = move_dir * speed * global_speed_mult * (slow_mult if slow_time > 0.0 else 1.0) + knock + sep * speed * sep_strength
	if anim_on:   # sát người chơi thì chồm tới như vồ
		var lunge := 0.4 if dir.length_squared() < contact_range * contact_range * 2.5 else 0.0
		mesh.rotation.x = lerpf(mesh.rotation.x, lunge, minf(delta * 10.0, 1.0))
	knock = knock.move_toward(Vector3.ZERO, 45.0 * delta)
	# Quái ở xa ngoài màn hình: chỉ dời vị trí, bỏ va chạm địa hình (rất tốn khi đông)
	if far_lod and dir.length_squared() > far_dist * far_dist:
		global_position += velocity * delta
		return
	move_and_slide()
	if steer_time <= 0.0:
		_check_blocked(dir)
	if dir.length() < contact_range:
		player.take_damage(contact_damage, self)

# Trả về true nếu boss đang tự di chuyển (gồng / lao), khi đó bỏ qua đuổi thường
func _boss_process(delta: float, dir: Vector3) -> bool:
	boss_timer -= delta
	match boss_state:
		BossState.CHASE:
			if boss_timer <= 0.0 and dir.length() < 14.0:
				boss_state = BossState.WINDUP
				boss_timer = WINDUP_TIME
				charge_dir = dir.normalized()
				_show_warn_line()
			return false
		BossState.WINDUP:
			# Đứng yên, rung nhẹ, vạch đỏ dưới đất báo hướng sắp lao
			velocity = Vector3.ZERO
			mesh.position.x = randf_range(-0.08, 0.08)
			_glow(0.6 + 0.6 * sin(boss_timer * 30.0), Color(1.0, 0.2, 0.2))
			if boss_timer <= 0.0:
				boss_state = BossState.CHARGE
				boss_timer = CHARGE_TIME
				mesh.position.x = 0.0
				if is_instance_valid(warn_line):
					warn_line.queue_free()
		BossState.CHARGE:
			velocity = charge_dir * CHARGE_SPEED
			move_and_slide()
			if Engine.get_physics_frames() % 3 == 0:
				Fx.burst(get_tree().current_scene, global_position, tint * 0.5, 3, 0.25, 3.0, 0.4)
			if boss_timer <= 0.0:
				boss_state = BossState.CHASE
				boss_timer = CHARGE_COOLDOWN
				_glow(0.0)
	if dir.length() < contact_range:
		player.take_damage(contact_damage * (1.5 if boss_state == BossState.CHARGE else 1.0), self)
	return true

func _show_warn_line() -> void:
	var length := CHARGE_SPEED * CHARGE_TIME
	var box := BoxMesh.new()
	box.size = Vector3(1.6 * size_mult * 0.5, 0.05, length)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.15, 0.1, 0.45)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.material = m
	warn_line = MeshInstance3D.new()
	warn_line.mesh = box
	add_child(warn_line)
	warn_line.top_level = true   # không bị lệch theo thân boss khi rung
	warn_line.global_position = Vector3(global_position.x, 0.06, global_position.z) + charge_dir * length * 0.5
	warn_line.look_at(warn_line.global_position + charge_dir, Vector3.UP)

# Nếu đang đâm thẳng vào địa hình thì đi men theo cạnh một lúc
func _check_blocked(dir: Vector3) -> void:
	var want := dir.normalized()
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		if not (col.get_collider() is StaticBody3D):
			continue
		var n := col.get_normal()
		n.y = 0.0
		n = n.normalized()
		if n.dot(want) > -0.6:
			continue   # chỉ chạm xiên, move_and_slide tự trượt được
		var tangent := Vector3(-n.z, 0.0, n.x)
		var side := tangent.dot(want)
		if absf(side) < 0.1:
			side = 1.0 if get_instance_id() % 2 == 0 else -1.0
		steer_dir = tangent * signf(side)
		steer_time = 0.4
		return

# Đẩy lùi: vận tốc đẩy giảm dần theo thời gian, quái to bị đẩy ít hơn
# Bùa phong ấn: chạy chậm lại (mult = phần tốc độ còn lại), boss chỉ bị chậm một nửa
var slow_time: float = 0.0
var slow_mult: float = 1.0
func apply_slow(mult: float, time: float) -> void:
	slow_mult = lerpf(1.0, mult, 0.5) if is_boss else mult
	slow_time = maxf(slow_time, time)
	flash_time = 0.12

func knockback(v: Vector3) -> void:
	knock = v / size_mult * (0.2 if is_boss else 1.0)

func take_damage(amount: float, crit: bool = false) -> void:
	if health <= 0.0:
		return   # đã chết rồi (nhiều nguồn sát thương trúng cùng một khung hình)
	var scene := get_tree().current_scene
	if player != null:
		player.record_damage_dealt(minf(amount, health))
	DamageNumber.spawn(
		scene,
		global_position + Vector3(randf_range(-0.3, 0.3), 1.0 * size_mult + 0.5, randf_range(-0.3, 0.3)),
		amount,
		Color(1.0, 0.45, 0.1) if crit else Color(1.0, 0.95, 0.6),
		1.9 if crit else 1.0
	)
	Sound.play(get_tree(), "crit" if crit else "hit")
	health -= amount
	if health <= 0.0:
		die()
	else:
		flash_time = 0.12
		squash = 1.0
		mesh.set_instance_shader_parameter("glow", 1.5)
		Fx.burst(scene, global_position + Vector3(0, 0.5 * size_mult, 0), Color(1.0, 0.8, 0.5), 3, 0.1, 4.0, 0.2)   # tia lửa nhỏ khi trúng đòn

# Trồi lên (scale nảy kiểu "back") và bẹp-nảy khi trúng đòn, tính tay cho rẻ hơn Tween khi có hàng trăm quái
func _animate_body(delta: float) -> void:
	appear = minf(appear + delta * 3.0, 1.0)
	squash = maxf(squash - delta * 7.0, 0.0)
	var t := appear - 1.0
	var a := 1.0 + 2.70158 * t * t * t + 1.70158 * t * t
	var k := sin(squash * PI) * 0.28
	mesh.scale = Vector3(1.0 + k, 1.0 - k, 1.0 + k) * size_mult * maxf(a, 0.01)
	mesh.position.y = mesh_lift - (1.0 - appear) * appear_depth - dive_depth

# Làn khói nhỏ khi quái vừa hiện ra (gọi trễ 1 khung để vị trí đã được đặt)
static var spawn_fx_on: bool = true   # hiệu ứng xuất hiện riêng từng loại khi quái ra trong màn hình (F1)

func _spawn_puff() -> void:
	if not is_inside_tree():
		return
	var root := get_tree().current_scene
	var pos := global_position
	var cam := get_viewport().get_camera_3d()
	var on_screen := cam != null and not cam.is_position_behind(pos) and get_viewport().get_visible_rect().grow(40).has_point(cam.unproject_position(pos))
	if not spawn_fx_on or not on_screen or Fx.active > 40:
		if Fx.active < 15:
			Fx.burst(root, pos + Vector3(0, 0.3, 0), Color(0.55, 0.5, 0.65), 5, 0.22 * size_mult, 2.5, 0.45)
		return
	var sz := size_mult
	# Quái chui từ đất thì trồi sâu hơn, quái bay thì chỉ phóng to
	var kind: String = MODEL_OF.get(boss_name, "ghost")
	var from_ground := kind in ["ghost", "jiangshi", "drowned", "buffalo"]
	appear_depth = 1.4 * sz if from_ground else 0.0
	appear = 0.0
	match kind:
		"ghost":   # khói tím bốc lên
			Fx.burst(root, pos + Vector3(0, 0.2, 0), Color(0.6, 0.55, 0.8), 10, 0.3 * sz, 2.0, 0.6)
			Fx.ring(root, pos + Vector3(0, 0.05, 0), 0.9 * sz, Color(0.5, 0.45, 0.7, 0.7), 0.4)
		"wisp":    # lóe xanh
			Fx.burst(root, pos + Vector3(0, 0.6, 0), Color(0.3, 1.0, 0.85), 12, 0.15, 4.5, 0.4)
		"buffalo": # bụi đất tung
			Fx.burst(root, pos + Vector3(0, 0.15, 0), Color(0.55, 0.45, 0.32), 16, 0.35 * sz, 3.5, 0.6)
			Fx.ring(root, pos + Vector3(0, 0.05, 0), 1.6 * sz, Color(0.6, 0.5, 0.35, 0.8), 0.5)
		"fireghost": # bùng lửa
			Fx.burst(root, pos + Vector3(0, 0.5, 0), Color(1.0, 0.5, 0.15), 16, 0.22, 4.0, 0.45)
		"drowned": # bắn nước
			Fx.burst(root, pos + Vector3(0, 0.2, 0), Color(0.45, 0.7, 1.0), 16, 0.18, 4.5, 0.5)
			Fx.ring(root, pos + Vector3(0, 0.05, 0), 1.1, Color(0.5, 0.8, 1.0, 0.8), 0.45)
		"jiangshi": # đất mộ văng
			Fx.burst(root, pos + Vector3(0, 0.2, 0), Color(0.35, 0.28, 0.2), 14, 0.2, 4.0, 0.55)
		"bomber":  # khói đỏ
			Fx.burst(root, pos + Vector3(0, 0.4, 0), Color(0.9, 0.25, 0.15), 12, 0.28, 2.5, 0.55)
		"mirror":  # lấp lánh
			Fx.burst(root, pos + Vector3(0, 0.8, 0), Color(0.85, 0.95, 1.0), 14, 0.1, 3.5, 0.5)
		"fox":
			Fx.burst(root, pos + Vector3(0, 0.6, 0), Color(1.0, 0.6, 0.3), 14, 0.2, 3.5, 0.5)
		_:
			Fx.burst(root, pos + Vector3(0, 0.3, 0), Color(0.55, 0.5, 0.65), 8, 0.25 * sz, 2.5, 0.5)

func die() -> void:
	if is_queued_for_deletion():
		return
	if ai == "bomber":
		_explode_later(global_position, 0.45)
	if split_left > 0:
		_split()
	Sound.play(get_tree(), "boss_die" if is_boss else "kill")
	if is_boss:
		var cur := get_tree().current_scene
		Sound.music(get_tree(), "endless" if cur != null and cur.get("endless") else Maps.battle_track(get_tree()))
	if player != null:
		player.add_kill(is_elite or is_boss)
		player.synergy.on_kill(self)
	if STAT_OF.has(boss_name):   # đếm riêng vài loại cho thành tích
		SaveData.add_stat(STAT_OF[boss_name])
	if is_boss:
		SaveData.add_stat("boss_kills")
		Fx.shake(get_tree(), 0.6)
		get_tree().call_group("hud", "announce", "ĐÃ HẠ %s!" % boss_name, Color(1.0, 0.82, 0.4))
		var s := get_tree().current_scene
		Fx.ring(s, Vector3(global_position.x, 0.05, global_position.z), 7.0, tint, 0.6)

	var scene := get_tree().current_scene
	var center := global_position + Vector3(0, 0.5 * size_mult, 0)
	Fx.burst(scene, center, tint, 24 if is_elite else 10, 0.28 * size_mult, 8.0 if is_elite else 6.0, 0.6)
	Fx.splat(scene, global_position, tint, (0.7 + randf() * 0.4) * size_mult * (1.6 if is_elite or is_boss else 1.0))
	if Fx.enabled and randf() < soul_chance:   # hồn ma nhạt bay lên rồi tan
		var soul := Fx.glow_sprite(Color(0.7, 0.95, 1.0), 0.55 * size_mult, 1.2)
		scene.add_child(soul)
		soul.global_position = global_position + Vector3(0, 0.8, 0)
		var stw := soul.create_tween().set_parallel()
		stw.tween_property(soul, "global_position", soul.global_position + Vector3(randf_range(-0.6, 0.6), 2.6, randf_range(-0.6, 0.6)), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		stw.tween_property(soul, "scale", Vector3(0.4, 1.6, 0.4), 0.9)
		stw.chain().tween_callback(soul.queue_free)
	if is_boss:
		Fx.hitstop(get_tree(), 0.35, 0.08)
	elif is_elite:
		Fx.hitstop(get_tree(), 0.07)
	if is_elite:
		Fx.ring(scene, Vector3(global_position.x, 0.05, global_position.z), 3.5, tint, 0.4)
		Fx.shake(get_tree(), 0.2)

	# Quá nhiều ngọc trên đất thì dồn kinh nghiệm vào một viên có sẵn (giống Vampire Survivors), đỡ lag
	if get_tree().get_node_count_in_group("gem") >= max_gems:
		var gems := get_tree().get_nodes_in_group("gem")
		var g: Node3D = gems[randi() % gems.size()]
		g.value += roundi(xp_value * global_xp_mult)
		g.scale = Vector3.ONE * 1.8
	else:
		var gem := gem_scene.instantiate()
		gem.value = roundi(xp_value * global_xp_mult)
		get_parent().add_child(gem)
		gem.global_position = Vector3(global_position.x, 0.3, global_position.z)
		gem.toss()

	var gold_roll := randf()
	if is_boss:
		if gold_roll < gold_chance_boss:
			PICKUP.drop(get_parent(), global_position, "gold", 30)
	elif is_elite:
		if gold_roll < gold_chance_elite:
			PICKUP.drop(get_parent(), global_position, "gold", 5)
	elif gold_roll < gold_chance_normal:
		PICKUP.drop(get_parent(), global_position, "gold", 1)
	if gold_drop > 0.0 and randf() < gold_drop:
		PICKUP.drop(get_parent(), global_position + Vector3(0.4, 0, 0), "gold", 3)

	if randf() < (0.06 if is_elite else 0.0025) * (1.0 + player.luck if player != null else 1.0):
		PICKUP.drop(get_parent(), global_position, "magnet", 0)
	if is_boss or (is_elite and randf() < chest_drop_chance):
		_drop_chest()
	_corpse()
	queue_free()

# Hoạt ảnh chết: bản sao mô hình ngã ra sau, xẹp xuống, chìm và mờ dần (giới hạn số lượng cho nhẹ)
static var anim_on: bool = true
static var _corpses: int = 0
const MAX_CORPSES := 24
func _corpse() -> void:
	if not anim_on or _corpses >= MAX_CORPSES or mesh.mesh == null or not mesh.visible:
		return
	var c := MeshInstance3D.new()
	c.mesh = mesh.mesh
	c.material_override = Models.mat(tint)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(c)
	c.global_transform = mesh.global_transform
	_corpses += 1
	var fall := c.rotation + Vector3(-1.3, 0.0, randf_range(-0.5, 0.5))
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "rotation", fall, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(c, "scale", c.scale * Vector3(1.2, 0.3, 1.2), 0.45).set_delay(0.1)
	tw.tween_property(c, "position:y", c.position.y - 0.4 * size_mult, 0.45).set_delay(0.15)
	tw.tween_property(c, "transparency", 1.0, 0.3).set_delay(0.2)
	tw.chain().tween_callback(func() -> void:
		_corpses -= 1
		c.queue_free())

func _drop_chest() -> void:
	var chest: Node3D = CHEST.new()
	chest.golden = is_boss or randf() < CHEST.golden_chance
	get_parent().add_child(chest)
	chest.global_position = Vector3(global_position.x + 0.8, 0.0, global_position.z)

# ================= Hành vi riêng từng loại quái =================

# Di chuyển bình thường theo hướng v (đã gồm tốc độ), có tách đàn + đẩy lùi + làm chậm
func _move(v: Vector3, delta: float, face: Vector3 = Vector3.ZERO) -> void:
	if slow_time > 0.0:
		slow_time -= delta
		v *= slow_mult
	v *= global_speed_mult
	_update_separation()
	var f := face if face != Vector3.ZERO else v
	if f.length_squared() > 0.01:
		mesh.rotation.y = lerp_angle(mesh.rotation.y, atan2(f.x, f.z), minf(delta * 8.0, 1.0))
	velocity = v + knock + sep * speed * sep_strength
	knock = knock.move_toward(Vector3.ZERO, 45.0 * delta)
	move_and_slide()

func _touch(dir: Vector3, mult: float = 1.0) -> void:
	if dir.length() < contact_range:
		player.take_damage(contact_damage * mult, self)

func _set_glow(e: float, c: Color) -> void:
	if flash_time <= 0.0:
		_glow(e, c)

func _scene() -> Node:
	return get_tree().current_scene

# Trả về true khi hành vi riêng đã tự lo di chuyển trong khung này
func _ai_process(delta: float, dir: Vector3) -> bool:
	ai_timer -= delta
	var dist := dir.length()
	var to := dir / maxf(dist, 0.001)
	match ai:
		"ranged": _ai_ranged(delta, dist, to)
		"hopper": _ai_hopper(delta, dist, to)
		"bomber": _ai_bomber(delta, dist, to, dir)
		"diver": _ai_diver(delta, dist, to, dir)
		"boss_water": _ai_boss_water(delta, dist, to, dir)
		"boss_fox": _ai_boss_fox(delta, dist, to, dir)
		"march":   # Ma rước đèn: đi thẳng một mạch, không đuổi theo
			_move(ai_dir * speed, delta)
			_touch(dir)
		_: return false
	return true

# Ma lửa: giữ khoảng cách 6-10m, đi vòng, gồng sáng rồi bắn cầu lửa
func _ai_ranged(delta: float, dist: float, to: Vector3) -> void:
	var side := Vector3(-to.z, 0, to.x) * (1.0 if get_instance_id() % 2 == 0 else -1.0)
	var v := side * speed * 0.5
	if dist > 10.0:
		v = to * speed
	elif dist < 6.0:
		v = -to * speed * 0.8
	if ai_state == 1:   # đang gồng
		v = Vector3.ZERO
		_set_glow(0.5 + 1.0 * (1.0 - ai_timer / 0.45), Color(1.0, 0.5, 0.1))
		if ai_timer <= 0.0:
			ai_state = 0
			ai_timer = shot_cd * randf_range(0.85, 1.15)
			_glow(0.0)
			SHOT.fire(_scene(), global_position, to * 7.5, contact_damage * shot_dmg, Color(1.0, 0.45, 0.1))
			Sound.play(get_tree(), "enemy_shot")
	elif ai_timer <= 0.0 and dist < 14.0:
		ai_state = 1
		ai_timer = 0.45
	_move(v, delta, to)
	_touch(to * dist)

# Cương thi: đứng im rồi nhảy cóc một cú thật nhanh về phía người chơi
func _ai_hopper(delta: float, dist: float, to: Vector3) -> void:
	if ai_state == 0:
		_move(Vector3.ZERO, delta, to)
		if ai_timer <= 0.0:
			ai_state = 1
			ai_timer = 0.38
			ai_dir = to
	else:
		var t := 1.0 - ai_timer / 0.38
		if squash <= 0.0 and appear >= 1.0:
			mesh.position.y = mesh_lift + sin(clampf(t, 0.0, 1.0) * PI) * 0.9
		_move(ai_dir * speed * 4.2, delta, ai_dir)
		if ai_timer <= 0.0:
			ai_state = 0
			ai_timer = randf_range(0.7, 1.0)
			mesh.position.y = mesh_lift
			squash = 0.6
			if dist < 12.0:
				Fx.burst(_scene(), global_position, Color(0.5, 0.45, 0.4), 4, 0.15, 2.0, 0.3)
	_touch(to * dist)
var ai_dir := Vector3.ZERO

# Quỷ bộc: chạy tới, sát người chơi thì châm ngòi (vòng đỏ báo trước) rồi nổ. Bị giết cũng nổ.
func _ai_bomber(delta: float, dist: float, to: Vector3, dir: Vector3) -> void:
	if ai_state == 0:
		_move(to * speed, delta)
		if dist < 2.0:
			ai_state = 1
			ai_timer = 0.8
			fuse_ring = _warn_disc(bomb_radius * size_mult)
			Sound.play(get_tree(), "fuse")
	else:
		_move(Vector3.ZERO, delta, to)
		var blink := 0.5 + 0.5 * sin(ai_timer * 40.0)
		_set_glow(0.6 + blink * 1.4, Color(1.0, 0.25, 0.1))
		if ai_timer <= 0.0:
			split_left = 0
			die()
			return
	_touch(dir, 0.5)

# Vòng đỏ trên đất báo trước vùng nổ / vùng đòn
func _warn_disc(r: float) -> MeshInstance3D:
	var a := Fx.area(Color(1.0, 0.2, 0.1), 1.4, 0.6)
	add_child(a)
	a.top_level = true
	a.global_position = Vector3(global_position.x, 0.07, global_position.z)
	a.scale = Vector3(r, 1.0, r)
	return a

func _explode_later(pos: Vector3, delay: float) -> void:
	var scene := _scene()
	var r := bomb_radius * size_mult
	var dmg := contact_damage * bomb_dmg
	var disc := Fx.area(Color(1.0, 0.25, 0.1), 1.6, 0.8)
	scene.add_child(disc)
	disc.global_position = Vector3(pos.x, 0.07, pos.z)
	disc.scale = Vector3(r, 1.0, r)
	var tree := get_tree()
	tree.create_timer(delay, false).timeout.connect(func():
		if is_instance_valid(disc):
			disc.queue_free()
		Fx.burst(scene, pos + Vector3(0, 0.6, 0), Color(1.0, 0.55, 0.15), 26, 0.35, 9.0, 0.5)
		Fx.ring(scene, Vector3(pos.x, 0.06, pos.z), r, Color(1.0, 0.4, 0.1), 0.35)
		Fx.shake(tree, 0.2)
		Sound.play(tree, "explode")
		var p := tree.get_first_node_in_group("player")
		if p != null:
			var off: Vector3 = p.global_position - pos
			off.y = 0.0
			if off.length() < r:
				p.take_damage(dmg, null)
	)

# Ma gương: chết thì vỡ thành vài con nhỏ hơn
func _split() -> void:
	var main := _scene()
	if not main.has_method("spawn_minion"):
		return
	for i in split_count:
		var a := randf() * TAU
		var pos := global_position + Vector3(cos(a), 0, sin(a)) * 0.8
		main.spawn_minion("Ma gương con", pos, max_health * 0.3, is_elite)
	Fx.burst(main, global_position + Vector3(0, 0.6, 0), Color(0.75, 0.9, 1.0), 14, 0.15, 6.0, 0.35)
	Sound.play(get_tree(), "glass")

# Ma da: lặn (chìm xuống đất / nước, không gây sát thương, lướt nhanh) -> trồi lên sát người chơi -> vồ -> lảng vảng -> lặn lại
func _ai_diver(delta: float, dist: float, to: Vector3, dir: Vector3) -> void:
	match ai_state:
		0:   # lặn
			dive_depth = move_toward(dive_depth, 1.1, delta * 3.0)
			_move(to * speed * 1.6, delta)
			if Engine.get_physics_frames() % 12 == get_instance_id() % 12 and dist < 22.0:
				Fx.ring(_scene(), Vector3(global_position.x, 0.12, global_position.z), 0.7, Color(0.5, 0.8, 0.8), 0.5)
			if dist < 3.6 and ai_timer <= 0.0:
				ai_state = 1
				ai_timer = 0.35
				Sound.play(get_tree(), "splash")
				Fx.burst(_scene(), global_position, Color(0.55, 0.85, 0.9), 10, 0.15, 5.0, 0.4)
		1:   # trồi lên
			dive_depth = move_toward(dive_depth, 0.0, delta * 3.5)
			_move(Vector3.ZERO, delta, to)
			if ai_timer <= 0.0:
				ai_state = 2
				ai_timer = 0.32
				ai_dir = to
		2:   # vồ
			_move(ai_dir * 11.0, delta, ai_dir)
			_touch(dir, 1.4)
			if ai_timer <= 0.0:
				ai_state = 3
				ai_timer = 2.2
		3:   # lảng vảng trên bờ
			_move(to * speed * 0.8, delta)
			_touch(dir)
			if ai_timer <= 0.0:
				ai_state = 0
				ai_timer = 1.0
	if squash <= 0.0 and appear >= 1.0:
		mesh.position.y = mesh_lift - dive_depth

# ---------- Trùm mới ----------

func _boss_contact(dir: Vector3) -> void:
	_touch(dir)

# Thủy quái: bò chậm, luân phiên: phun nước theo vạch báo trước / gọi bầy Ma da / vòng sóng tỏa ra
func _ai_boss_water(delta: float, _dist: float, to: Vector3, dir: Vector3) -> void:
	match ai_state:
		0:
			_move(to * speed, delta)
			if ai_timer <= 0.0:
				ai_count += 1
				match ai_count % 3:
					1:
						ai_state = 1
						ai_timer = 1.0
						ai_dir = to
						charge_dir = to
						_show_warn_line_len(18.0, 2.2)
						Sound.play(get_tree(), "boss_roar")
					2:
						ai_state = 3
						ai_timer = 0.8
						Sound.play(get_tree(), "boss_roar")
					0:
						ai_state = 4
						ai_timer = 0.9
						fuse_ring = _warn_disc(7.0)
		1:   # gồng phun
			_move(Vector3.ZERO, delta, ai_dir)
			_set_glow(0.6 + 0.6 * sin(ai_timer * 30.0), Color(0.3, 0.7, 1.0))
			if ai_timer <= 0.0:
				if is_instance_valid(warn_line):
					warn_line.queue_free()
				ai_state = 2
				ai_timer = 0.7
		2:   # phun: chuỗi đạn nước dọc vạch
			_move(Vector3.ZERO, delta, ai_dir)
			if Engine.get_physics_frames() % 3 == 0:
				var spread := ai_dir.rotated(Vector3.UP, randf_range(-0.08, 0.08))
				SHOT.fire(_scene(), global_position + ai_dir * 1.5, spread * 15.0, contact_damage * 0.6, Color(0.4, 0.75, 1.0), 1.1, 1.4)
			if ai_timer <= 0.0:
				_end_boss_attack()
		3:   # gọi Ma da từ dưới đất quanh người chơi
			_move(Vector3.ZERO, delta, to)
			_set_glow(0.8, Color(0.3, 0.7, 1.0))
			if ai_timer <= 0.0:
				var main := _scene()
				if main.has_method("spawn_minion"):
					for i in 4:
						var a := i / 4.0 * TAU + randf() * 0.5
						main.spawn_minion("Ma da", player.global_position + Vector3(cos(a), 0, sin(a)) * 7.0)
				_end_boss_attack()
		4:   # vòng sóng: đứng gồng, rồi bắn 16 giọt nước tỏa tròn
			_move(Vector3.ZERO, delta, to)
			_set_glow(0.6 + 0.6 * sin(ai_timer * 25.0), Color(0.3, 0.7, 1.0))
			if ai_timer <= 0.0:
				if is_instance_valid(fuse_ring):
					fuse_ring.queue_free()
				for i in 16:
					var d := Vector3.FORWARD.rotated(Vector3.UP, i / 16.0 * TAU)
					SHOT.fire(_scene(), global_position, d * 8.0, contact_damage * 0.7, Color(0.4, 0.75, 1.0), 1.0, 2.5)
				Fx.ring(_scene(), Vector3(global_position.x, 0.08, global_position.z), 7.0, Color(0.4, 0.8, 1.0), 0.5)
				Sound.play(get_tree(), "splash")
				_end_boss_attack()
	_boss_contact(dir)

func _end_boss_attack() -> void:
	ai_state = 0
	ai_timer = boss_attack_cd * randf_range(0.8, 1.2)
	_glow(0.0)

func _show_warn_line_len(length: float, width: float) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(width, 0.05, length)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.6, 1.0, 0.4)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.material = m
	warn_line = MeshInstance3D.new()
	warn_line.mesh = box
	add_child(warn_line)
	warn_line.top_level = true
	warn_line.global_position = Vector3(global_position.x, 0.06, global_position.z) + charge_dir * length * 0.5
	warn_line.look_at(warn_line.global_position + charge_dir, Vector3.UP)

# Hồ ly chín đuôi: chạy nhanh, luân phiên: quạt 9 lửa đuôi / lướt ngang rồi bắn / gọi 2 ảo ảnh
func _ai_boss_fox(delta: float, dist: float, to: Vector3, dir: Vector3) -> void:
	match ai_state:
		0:
			var side := Vector3(-to.z, 0, to.x)
			_move((to * (1.0 if dist > 6.0 else -0.3) + side * 0.4) * speed, delta, to)
			if ai_timer <= 0.0:
				ai_count += 1
				match ai_count % 3:
					1:
						ai_state = 1
						ai_timer = 0.7
						Sound.play(get_tree(), "boss_roar")
					2:
						ai_state = 2
						ai_timer = 0.25
						ai_dir = Vector3(-to.z, 0, to.x) * (1.0 if randf() < 0.5 else -1.0)
						Sound.play(get_tree(), "dash")
					0:
						ai_state = 3
						ai_timer = 0.8
		1:   # gồng rồi quạt 9 lửa
			_move(Vector3.ZERO, delta, to)
			_set_glow(0.6 + 0.8 * sin(ai_timer * 30.0), Color(1.0, 0.4, 0.2))
			if ai_timer <= 0.0:
				_fox_fan(to, 9, 1.8)
				_end_boss_attack()
		2:   # lướt ngang, để lại vệt lửa
			_move(ai_dir * 20.0, delta, to)
			if Engine.get_physics_frames() % 2 == 0:
				Fx.burst(_scene(), global_position + Vector3(0, 0.5, 0), Color(1.0, 0.5, 0.2), 3, 0.2, 2.0, 0.3)
			if ai_timer <= 0.0:
				_fox_fan(to, 5, 0.9)
				_end_boss_attack()
		3:   # gọi ảo ảnh
			_move(Vector3.ZERO, delta, to)
			_set_glow(1.0, Color(1.0, 0.6, 0.9))
			if ai_timer <= 0.0:
				var main := _scene()
				if main.has_method("spawn_minion"):
					for sx in [-1.0, 1.0]:
						main.spawn_minion("Hồ ly ảo ảnh", global_position + Vector3(-to.z, 0, to.x) * 3.0 * sx, max_health * 0.04)
				Fx.burst(main, global_position + Vector3(0, 1.0, 0), Color(1.0, 0.6, 0.9), 20, 0.25, 6.0, 0.5)
				_end_boss_attack()
	_boss_contact(dir)

func _fox_fan(to: Vector3, n: int, arc: float) -> void:
	for i in n:
		var a := -arc * 0.5 + arc * i / maxf(n - 1, 1)
		SHOT.fire(_scene(), global_position, to.rotated(Vector3.UP, a) * 9.0, contact_damage * 0.7, Color(1.0, 0.45, 0.25), 1.0, 3.0)
	Sound.play(get_tree(), "enemy_shot")
