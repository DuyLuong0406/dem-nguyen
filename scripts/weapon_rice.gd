extends Node3D

# Gạo muối: vãi gạo muối thành từng nhúm trên đường quái đi tới; quái giẫm phải thì nhúm muối nổ lách tách quanh đó.

var player: Node3D
var weapon_name := "Gạo muối"
var level := 1
var max_level := 5

var damage := 15.0
var radius := 4.2
var arc := 70.0          # độ
var interval := 1.7
var evolved := false

var timer := 0.0
var mines: Array = []   # {node, pos, left}
var mine_life := 8.0
var blast := 1.6
const MAX_MINES := 40

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		var n: int = 3 + int(player.amount_bonus) * 2 + (3 if evolved else 0)
		var target: Node3D = player._find_nearest_enemy()
		var base: Vector3 = player.last_move_dir
		if target != null:
			base = target.global_position - player.global_position
			base.y = 0.0
			base = base.normalized()
		var half := deg_to_rad(arc) * 0.5
		for i in n:
			_drop(base.rotated(Vector3.UP, randf_range(-half, half)) * randf_range(1.5, player.area(radius)))
		Sound.play(get_tree(), "lime", 0.1)
	var dmg: float = damage * player.damage_mult
	var br: float = player.area(blast)
	for i in range(mines.size() - 1, -1, -1):
		var m: Dictionary = mines[i]
		m["left"] -= delta
		var trig: bool = m["left"] <= 0.0
		if not trig:
			for e: Node3D in get_tree().get_nodes_in_group("enemy"):
				var off: Vector3 = e.global_position - m["pos"]
				off.y = 0.0
				if off.length() < 0.5 * e.size_mult + 0.3:
					trig = true
					break
		if not trig:
			continue
		if m["left"] > 0.0:   # nổ: lách tách muối trắng, trúng mọi quái quanh nhúm
			var scene := get_tree().current_scene
			var col := Color(1.0, 0.95, 0.8) if not evolved else Color(1.0, 0.85, 0.4)
			Fx.burst(scene, m["pos"] + Vector3(0, 0.3, 0), col, 10, 0.1, 5.0, 0.35)
			Fx.ring(scene, m["pos"] + Vector3(0, 0.1, 0), br, col, 0.25)
			for e: Node3D in get_tree().get_nodes_in_group("enemy"):
				var off: Vector3 = e.global_position - m["pos"]
				off.y = 0.0
				if off.length() < br + 0.3 * e.size_mult:
					player.deal_damage(e, dmg, self)
					if evolved and is_instance_valid(e) and e.has_method("apply_slow"):
						e.apply_slow(0.6, 1.2)
		(m["node"] as Node).queue_free()
		mines.remove_at(i)

func _drop(offset: Vector3) -> void:
	if mines.size() >= MAX_MINES:
		var old: Dictionary = mines.pop_front()
		(old["node"] as Node).queue_free()
	var pos: Vector3 = player.global_position + offset
	pos.y = 0.0
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.12
	sm.radial_segments = 6
	sm.rings = 2
	mi.mesh = sm
	mi.material_override = Fx.glow_mat(Color(1.0, 0.95, 0.85) if not evolved else Color(1.0, 0.85, 0.4), 0.6)
	get_tree().current_scene.add_child(mi)
	mi.global_position = player.global_position + Vector3(0, 0.8, 0)
	var tw := mi.create_tween()   # hạt bay vồng lên rồi rơi xuống chỗ đặt
	tw.tween_property(mi, "global_position", pos + Vector3(0, 0.08, 0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	mines.append({"node": mi, "pos": pos, "left": player.dur(mine_life)})

# Tiến hóa: Gạo Nếp Thần (cặp Ống tiền tre)
func evolve() -> void:
	evolved = true
	weapon_name = "Gạo Nếp Thần"
	arc = 150.0
	damage *= 1.8

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 1.6
		arc += 30.0
		return
	match level:
		2: damage *= 1.3
		3: radius += 1.0
		4: interval *= 0.85

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Sát thương +30%"
		3: return "Vãi xa thêm 1m"
		4: return "Vãi nhanh hơn 15%"
	return "TỐI ĐA: sát thương +60%, vãi rộng thêm 30 độ"

func get_stats() -> Array:
	return [
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
		["Tầm vãi", "%.1f m" % player.area(radius)],
		["Nhúm muối mỗi lần", str(3 + int(player.amount_bonus) * 2 + (3 if evolved else 0))],
		["Hồi chiêu", "%.2f giây" % player.cd(interval)],
	]
