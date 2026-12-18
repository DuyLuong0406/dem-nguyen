extends Node3D

# Gậy trúc: đâm liên hoàn 3 nhát thẳng về phía quái gần nhất, mỗi nhát dài hơn, nhát cuối làm choáng.

var player: Node3D
var weapon_name := "Gậy trúc"
var level := 1
var max_level := 5

var damage := 28.0
var radius := 3.0
var interval := 2.0
var push := 10.0
var evolved := false

var timer := 0.0
var combo := 0       # số nhát còn lại
var combo_t := 0.0
var dir := Vector3.FORWARD
var stun := 0.6
var spears := 1
var stick: MeshInstance3D

func _ready() -> void:
	stick = Models.make(Models.evo("staff", evolved), 1.0, Color.WHITE, 0.1)
	stick.top_level = true
	stick.visible = false
	add_child(stick)

func _physics_process(delta: float) -> void:
	timer += delta
	if combo > 0:
		combo_t -= delta
		if combo_t <= 0.0:
			combo_t = 0.13
			_thrust(3 - combo)
			combo -= 1
	elif timer >= player.cd(interval):
		var t: Node3D = player._find_nearest_enemy()
		if t == null or t.global_position.distance_to(player.global_position) > player.area(radius) * 2.0:
			return
		timer = 0.0
		dir = t.global_position - player.global_position
		dir.y = 0.0
		dir = dir.normalized()
		combo = 3
		combo_t = 0.0

func _thrust(i: int) -> void:
	var p: Vector3 = player.global_position
	var l: float = player.area(radius) * (1.3 + i * 0.35)
	var dmg: float = damage * player.damage_mult * (1.0 + i * 0.25)
	var col := Color(0.55, 0.95, 0.35) if not evolved else Color(1.0, 0.85, 0.35)
	var n: int = spears + int(player.amount_bonus) + (1 if evolved else 0)
	for k in n:
		var d := dir.rotated(Vector3.UP, (k - (n - 1) * 0.5) * 0.35)
		var a0 := Vector3(p.x, 0.6, p.z)
		Fx.streak(get_tree().current_scene, a0, a0 + d * l, 0.35, col, 0.15)
		stick.visible = true
		stick.global_position = a0 + d * l * 0.5 + Vector3(0, 0.3, 0)
		stick.global_rotation = Vector3(0, atan2(-d.x, -d.z), 0)
		stick.scale = Vector3(1.3, 1.3, l / 2.4)
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			var off := e.global_position - p
			off.y = 0.0
			var along := off.dot(d)
			if along < 0.0 or along > l:
				continue
			if (off - d * along).length() < 0.55 + 0.4 * e.size_mult:
				player.deal_damage(e, dmg, self)
				if is_instance_valid(e):
					e.knockback(d * push * 0.4)
					if i == 2 and e.has_method("apply_slow"):
						e.apply_slow(0.0, player.dur(stun))
	if i == 2:
		var tw := stick.create_tween()
		tw.tween_interval(0.12)
		tw.tween_callback(func() -> void: stick.visible = false)
	Sound.play(get_tree(), "staff", 0.1)

# Tiến hóa: Gậy Tre Thánh Gióng
func evolve() -> void:
	evolved = true
	weapon_name = "Gậy Tre Thánh Gióng"
	if stick != null:
		stick.mesh = Models.mesh(Models.evo("staff", true))
	damage *= 2.0
	radius *= 1.3
	push *= 1.5

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 1.8
		interval *= 0.8
		spears += 1
		return
	match level:
		2: damage *= 1.5
		3: radius *= 1.2
		4: interval *= 0.85

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Sát thương +50%"
		3: return "Đâm xa thêm 20%"
		4: return "Đâm nhanh hơn 15%"
	return "TỐI ĐA: sát thương +80%, đâm nhanh hơn 20%, thêm 1 mũi"

func get_stats() -> Array:
	return [
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
		["Tầm đâm", "%.1f m" % (player.area(radius) * 2.0)],
		["Hồi chiêu", "%.2f giây" % player.cd(interval)],
	]
