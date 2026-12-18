extends Node3D

# Chuông gió: mỗi tiếng chuông phóng một luồng hồn nảy chuỗi từ quái này sang quái kế bên, mỗi lần nảy yếu đi 10%.

var player: Node3D
var weapon_name := "Chuông gió"
var level := 1
var max_level := 6

var damage := 26.0
var targets := 3
var reach := 8.0
var hop := 4.0           # tầm nảy sang quái kế tiếp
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
	var first: Node3D = player._find_nearest_enemy()
	if first == null or first.global_position.distance_to(p) > player.area(reach):
		return
	var dmg: float = damage * player.damage_mult
	var scene := get_tree().current_scene
	var col := Color(0.6, 0.95, 0.9) if not evolved else Color(0.75, 0.6, 1.0)
	var chains: int = 1 + (1 if evolved else 0)
	for c in chains:
		var hit := {}
		var cur: Node3D = first
		var from := p + Vector3(0, 1.3, 0)
		for j in targets + int(player.amount_bonus):
			if cur == null:
				break
			hit[cur] = true
			var at := cur.global_position + Vector3(0, 0.8, 0)
			Fx.bolt(scene, from, at, col, 0.2, 0.25)
			player.deal_damage(cur, dmg * pow(0.9, j), self)
			from = at
			var nxt: Node3D = null
			var best: float = player.area(hop)
			for e: Node3D in get_tree().get_nodes_in_group("enemy"):
				if hit.has(e) or not is_instance_valid(cur):
					continue
				var d := e.global_position.distance_to(cur.global_position)
				if d < best:
					best = d
					nxt = e
			cur = nxt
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
	targets += 3   # và thêm luồng hồn thứ hai
	damage *= 1.4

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
		2: return "Nảy thêm 1 quái"
		3: return "Sát thương +30%"
		4: return "Rung nhanh hơn 15%"
		5: return "Nảy thêm 1 quái"
	return "TỐI ĐA: nảy thêm 2 quái, sát thương +50%"

func get_stats() -> Array:
	return [
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
		["Số lần nảy", str(targets + int(player.amount_bonus))],
		["Hồi chiêu", "%.2f giây" % player.cd(interval)],
	]
