extends Node3D

# Bút lông thần: vẽ một nét mực dài xuyên qua chỗ quái gần nhất, trúng mọi quái trên nét.

var player: Node3D
var weapon_name := "Bút lông thần"
var level := 1
var max_level := 6

var damage := 26.0
var strokes := 1
var length := 7.0
var width := 0.9
var interval := 1.6
var evolved := false

var timer := 0.0

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		var n: int = strokes + int(player.amount_bonus)
		Sound.play(get_tree(), "brush", 0.1)
		for i in n:
			_stroke(i)

func _stroke(i: int) -> void:
	var p: Vector3 = player.global_position
	var target: Node3D = player._find_nearest_enemy()
	var dir: Vector3 = player.last_move_dir
	if target != null:
		dir = target.global_position - p
		dir.y = 0.0
		dir = dir.normalized()
	dir = dir.rotated(Vector3.UP, i * TAU / maxf(strokes + int(player.amount_bonus), 1))
	var l: float = player.area(length)
	var w: float = player.area(width)
	var center := p + dir * l * 0.5
	var a0 := Vector3(p.x, 0.08, p.z)
	var brush_mi: MeshInstance3D = Models.make("brush", 1.5, Color(1.0, 0.9, 0.6) if evolved else Color.WHITE, 0.2)
	if brush_mi != null:   # cây bút lướt theo nét mực
		get_tree().current_scene.add_child(brush_mi)
		brush_mi.global_position = a0 + Vector3(0, 0.6, 0)
		brush_mi.rotation = Vector3(-0.6, atan2(-dir.x, -dir.z), 0)
		var tw := brush_mi.create_tween()
		tw.tween_property(brush_mi, "global_position", a0 + dir * l + Vector3(0, 0.6, 0), 0.25)
		tw.tween_property(brush_mi, "scale", Vector3.ONE * 0.01, 0.1)
		tw.tween_callback(brush_mi.queue_free)
	Fx.streak(get_tree().current_scene, a0, a0 + dir * l, w * 1.3, Color(0.03, 0.02, 0.05, 0.9) if not evolved else Color(1.0, 0.85, 0.3), 0.6, not evolved)
	var dmg: float = damage * player.damage_mult
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off := e.global_position - p
		off.y = 0.0
		var along := off.dot(dir)
		if along < 0.0 or along > l:
			continue
		if (off - dir * along).length() < w * 0.5 + 0.4 * e.size_mult:
			player.deal_damage(e, dmg, self)

# Tiến hóa: Bút Thần Trạng Nguyên
func evolve() -> void:
	evolved = true
	weapon_name = "Bút Thần Trạng Nguyên"
	strokes += 3
	damage *= 1.5

func upgrade() -> void:
	level += 1
	if level == max_level:
		strokes += 1
		damage *= 1.6
		return
	match level:
		2: damage *= 1.3
		3: length *= 1.25
		4: strokes += 1
		5: interval *= 0.85

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Sát thương +30%"
		3: return "Nét mực dài thêm 25%"
		4: return "Vẽ thêm 1 nét"
		5: return "Vẽ nhanh hơn 15%"
	return "TỐI ĐA: thêm 1 nét, sát thương +60%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi nét", "%.1f" % (damage * player.damage_mult)],
		["Số nét", str(strokes + int(player.amount_bonus))],
		["Độ dài", "%.1f m" % player.area(length)],
	]
