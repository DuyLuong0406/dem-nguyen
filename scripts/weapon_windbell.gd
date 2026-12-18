extends Node3D

# Chuông gió: mỗi tiếng chuông gọi hồn đánh vào vài quái ngẫu nhiên quanh bạn.

var player: Node3D
var weapon_name := "Chuông gió"
var level := 1
var max_level := 6

var damage := 26.0
var targets := 3
var reach := 8.0
var interval := 1.8
var evolved := false

var timer := 0.0
var bell: MeshInstance3D   # chuông gió treo lơ lửng cạnh người

func _ready() -> void:
	bell = Models.make(Models.evo("bell", evolved), 1.0, Color.WHITE, 0.15)
	if bell != null:
		bell.position = Vector3(0.75, 1.3, 0.2)
		add_child(bell)

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		_ring()

func _ring() -> void:
	var p: Vector3 = player.global_position
	var r: float = player.area(reach)
	var near: Array = []
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(p) < r:
			near.append(e)
	if near.is_empty():
		return
	near.shuffle()
	var dmg: float = damage * player.damage_mult
	var scene := get_tree().current_scene
	var n: int = targets + int(player.amount_bonus)
	for i in mini(n, near.size()):
		var e: Node3D = near[i]
		var at := e.global_position + Vector3(0, 0.8, 0)
		Fx.burst(scene, at, Color(0.6, 0.95, 0.9), 5, 0.14, 3.0, 0.3)
		player.deal_damage(e, dmg, self)
	Fx.ring(scene, Vector3(p.x, 0.1, p.z), 1.2, Color(0.6, 0.95, 0.9), 0.25)
	if bell != null:   # chuông lắc qua lắc lại
		var tw := bell.create_tween()
		tw.tween_property(bell, "rotation:z", 0.5, 0.08)
		tw.tween_property(bell, "rotation:z", -0.4, 0.12)
		tw.tween_property(bell, "rotation:z", 0.0, 0.15)
	Sound.play(get_tree(), "windbell", 0.1)

# Tiến hóa: Chuông Gọi Hồn
func evolve() -> void:
	evolved = true
	weapon_name = "Chuông Gọi Hồn"
	if bell != null:
		bell.mesh = Models.mesh(Models.evo("bell", true))
	targets += 4
	damage *= 1.6

func upgrade() -> void:
	level += 1
	if level == max_level:
		targets += 2
		damage *= 1.5
		return
	match level:
		2: targets += 1
		3: damage *= 1.3
		4: interval *= 0.85
		5: targets += 1

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Đánh thêm 1 quái"
		3: return "Sát thương +30%"
		4: return "Rung nhanh hơn 15%"
		5: return "Đánh thêm 1 quái"
	return "TỐI ĐA: đánh thêm 2 quái, sát thương +50%"

func get_stats() -> Array:
	return [
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
		["Số quái mỗi tiếng", str(targets + int(player.amount_bonus))],
		["Hồi chiêu", "%.2f giây" % player.cd(interval)],
	]
