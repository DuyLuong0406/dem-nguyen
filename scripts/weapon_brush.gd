extends Node3D

# Bút lông thần: vẽ vòng ấn mực lên chỗ quái đông nhất gần đó; quái trong vòng mất máu và bị đóng dấu,
# mọi vũ khí đánh quái bị dấu mạnh hơn (+25%, tiến hóa +40%) trong vài giây.

var player: Node3D
var weapon_name := "Bút lông thần"
var level := 1
var max_level := 6

var damage := 20.0
var strokes := 1
var length := 7.0
var width := 0.9
var mark_mult := 1.25
var mark_time := 4.0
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
	var r: float = player.area(length) * 0.3   # bán kính vòng ấn
	# chọn chỗ đông quái nhất trong tầm: thử vài quái, đếm hàng xóm
	var best: Vector3 = p + player.last_move_dir * 3.0
	var best_n := -1
	var cands: Array = []
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(p) < 10.0:
			cands.append(e)
	cands.shuffle()
	for c: Node3D in cands.slice(0, 8):
		var cnt := 0
		for e: Node3D in cands:
			if e.global_position.distance_to(c.global_position) < r:
				cnt += 1
		if cnt > best_n:
			best_n = cnt
			best = c.global_position
	best += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * i * 1.5
	best.y = 0.08
	var scene := get_tree().current_scene
	var ink := Color(0.03, 0.02, 0.05, 0.9) if not evolved else Color(1.0, 0.85, 0.3)
	# nét cọ vẽ vòng ấn: 8 đoạn quanh tâm + 1 nét chéo giữa như chữ triện
	for k in 8:
		var a0 := best + Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0)) * r
		var a1 := best + Vector3(cos(TAU * (k + 1) / 8.0), 0, sin(TAU * (k + 1) / 8.0)) * r
		Fx.streak(scene, a0, a1, player.area(width) * 0.6, ink, 0.9, not evolved)
	Fx.streak(scene, best + Vector3(-r * 0.6, 0, -r * 0.4), best + Vector3(r * 0.6, 0, r * 0.4), player.area(width) * 0.5, ink, 0.9, not evolved)
	var brush_mi: MeshInstance3D = Models.make(Models.evo("brush", evolved), 1.5, Color.WHITE, 0.2)
	if brush_mi != null:   # cây bút hiện trên vòng ấn rồi biến mất
		scene.add_child(brush_mi)
		brush_mi.global_position = best + Vector3(r, 0.7, 0)
		brush_mi.rotation = Vector3(-0.6, 0, 0)
		var tw := brush_mi.create_tween()
		tw.tween_property(brush_mi, "global_position", best + Vector3(-r, 0.7, 0), 0.3)
		tw.tween_property(brush_mi, "scale", Vector3.ONE * 0.01, 0.1)
		tw.tween_callback(brush_mi.queue_free)
	var dmg: float = damage * player.damage_mult
	var until := Time.get_ticks_msec() + int(player.dur(mark_time) * 1000.0)
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off := e.global_position - best
		off.y = 0.0
		if off.length() < r + 0.4 * e.size_mult:
			e.set_meta("ink_mark", [until, mark_mult])
			player.deal_damage(e, dmg, self)

# Tiến hóa: Bút Thần Trạng Nguyên
func evolve() -> void:
	evolved = true
	weapon_name = "Bút Thần Trạng Nguyên"
	strokes += 1
	mark_mult = 1.4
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
		3: return "Vòng ấn rộng thêm 25%"
		4: return "Vẽ thêm 1 vòng ấn"
		5: return "Vẽ nhanh hơn 15%"
	return "TỐI ĐA: thêm 1 vòng ấn, sát thương +60%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi vòng", "%.1f" % (damage * player.damage_mult)],
		["Số vòng ấn", str(strokes + int(player.amount_bonus))],
		["Bán kính vòng", "%.1f m" % (player.area(length) * 0.3)],
		["Quái bị dấu nhận thêm", "+%d%% sát thương" % roundi((mark_mult - 1.0) * 100.0)],
	]
