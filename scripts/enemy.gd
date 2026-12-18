extends CharacterBody3D

const ELITE_COLOR := Color(0.85, 0.15, 0.15)
# Tinh anh trâu gấp mấy lần quái thường (static: dùng chung mọi quái, menu F1 chỉnh được)
static var elite_hp_mult: float = 5.0
# Tỉ lệ tinh anh rớt rương khi chết (menu F1 chỉnh được)
static var chest_drop_chance: float = 0.3
const CHEST := preload("res://scripts/chest.gd")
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
var squash: float = 0.0    # 1 = vừa trúng đòn: bẹp xuống rồi nảy lại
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
uniform float rim_strength = 0.3;
void vertex() {
	// quái bay thì lơ lửng nhấp nhô, mỗi con lệch nhịp theo vị trí
	VERTEX.y += sin(TIME * 3.0 + NODE_POSITION_WORLD.x * 1.7 + NODE_POSITION_WORLD.z) * bob;
}
void fragment() {
	ALBEDO = tint.rgb * COLOR.rgb;   // màu mô hình (vertex color) nhân màu loại quái
	ROUGHNESS = 0.75;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = glow_color.rgb * glow + tint.rgb * rim * rim_strength;
}
"""

# Mô hình quái dựng bằng Blender (assets/blender/build_enemies.py), nạp một lần rồi dùng chung
const MODEL_OF := {"Ma thường": "ghost", "Ma trơi": "wisp", "Trâu ma": "buffalo", "Ma Chúa": "boss"}
static var _models := {}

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

	if elite:
		max_health *= elite_hp_mult
		contact_damage *= 1.3
		xp *= 5.0
		size_mult *= 1.7
		tint = base_color.lerp(ELITE_COLOR, 0.75)

	xp_value = maxi(1, roundi(xp))

func _ready() -> void:
	add_to_group("enemy")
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
	if is_boss and _boss_process(delta, dir):
		return
	var move_dir := dir.normalized()
	if steer_time > 0.0:
		steer_time -= delta
		move_dir = steer_dir
	if slow_time > 0.0:
		slow_time -= delta
	_update_separation()
	if move_dir.length_squared() > 0.01:   # quay mặt về hướng đi
		mesh.rotation.y = lerp_angle(mesh.rotation.y, atan2(move_dir.x, move_dir.z), minf(delta * 8.0, 1.0))
	velocity = move_dir * speed * (slow_mult if slow_time > 0.0 else 1.0) + knock + sep * speed * sep_strength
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
	mesh.position.y = mesh_lift - (1.0 - appear) * 0.6

# Làn khói nhỏ khi quái vừa hiện ra (gọi trễ 1 khung để vị trí đã được đặt)
func _spawn_puff() -> void:
	if is_inside_tree() and Fx.active < 15:
		Fx.burst(get_tree().current_scene, global_position + Vector3(0, 0.3, 0), Color(0.55, 0.5, 0.65), 5, 0.22 * size_mult, 2.5, 0.45)

func die() -> void:
	if is_queued_for_deletion():
		return
	Sound.play(get_tree(), "boss_die" if is_boss else "kill")
	if is_boss:
		Sound.music(get_tree(), "battle")
	if player != null:
		player.add_kill(is_elite or is_boss)
		player.synergy.on_kill(self)
	if is_boss:
		SaveData.add_stat("boss_kills")
		Fx.shake(get_tree(), 0.6)
		get_tree().call_group("hud", "announce", "ĐÃ HẠ %s!" % boss_name, Color(1.0, 0.82, 0.4))
		var s := get_tree().current_scene
		Fx.ring(s, Vector3(global_position.x, 0.05, global_position.z), 7.0, tint, 0.6)

	var scene := get_tree().current_scene
	var center := global_position + Vector3(0, 0.5 * size_mult, 0)
	Fx.burst(scene, center, tint, 24 if is_elite else 10, 0.28 * size_mult, 8.0 if is_elite else 6.0, 0.6)
	if is_elite:
		Fx.ring(scene, Vector3(global_position.x, 0.05, global_position.z), 3.5, tint, 0.4)
		Fx.shake(get_tree(), 0.2)

	# Quá nhiều ngọc trên đất thì dồn kinh nghiệm vào một viên có sẵn (giống Vampire Survivors), đỡ lag
	if get_tree().get_node_count_in_group("gem") >= max_gems:
		var gems := get_tree().get_nodes_in_group("gem")
		var g: Node3D = gems[randi() % gems.size()]
		g.value += xp_value
		g.scale = Vector3.ONE * 1.8
	else:
		var gem := gem_scene.instantiate()
		gem.value = xp_value
		get_parent().add_child(gem)
		gem.global_position = Vector3(global_position.x, 0.3, global_position.z)

	var gold_roll := randf()
	if is_boss:
		if gold_roll < gold_chance_boss:
			PICKUP.drop(get_parent(), global_position, "gold", 30)
	elif is_elite:
		if gold_roll < gold_chance_elite:
			PICKUP.drop(get_parent(), global_position, "gold", 5)
	elif gold_roll < gold_chance_normal:
		PICKUP.drop(get_parent(), global_position, "gold", 1)

	if is_boss or (is_elite and randf() < chest_drop_chance):
		_drop_chest()
	queue_free()

func _drop_chest() -> void:
	var chest: Node3D = CHEST.new()
	get_parent().add_child(chest)
	chest.global_position = Vector3(global_position.x + 0.8, 0.0, global_position.z)
