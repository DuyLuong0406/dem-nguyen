extends SceneTree
# Bot tự chơi để cân bằng game. Chạy bằng tools/balance_bot.ps1 (dùng thư mục save riêng, không đụng save thật).
# Tham số sau "--": <map_id> <seed> [difficulty]
# Bot: né quái (lực đẩy theo khoảng cách), nhặt ngọc khi vắng quái, chọn thẻ ngẫu nhiên có trọng số, dùng kỹ năng khi hồi xong.
# In ra một dòng "BOT_RESULT {...}" khi thắng hoặc chết.

var main: Node
var map_id := "lang"
var seed_value := 1
var frames := 0
var dir := Vector3.ZERO
var bad_dirs := {}   # hướng bị kẹt (vật cản) -> số khung hình còn tránh
var last_pos := Vector3.ZERO
var stuck_turn := 0.0
var hp_log: Array = []
var last_hp := -1.0
var hits := {}   # loại quái gần nhất lúc bị mất máu -> tổng máu mất

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		map_id = args[0]
	if args.size() > 1:
		seed_value = int(args[1])
	seed(seed_value)
	var save = load("res://scripts/save_data.gd")
	for m: Dictionary in load("res://scripts/maps.gd").LIST:
		save.record_map_win(m["id"])
	save.set_setting("map", map_id)
	if args.size() > 2:
		save.set_setting("difficulty", int(args[2]))
	load("res://scripts/hud.gd").quick_restart = true
	load("res://scripts/events.gd")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main

func _physics_process(_delta: float) -> bool:
	frames += 1
	if main == null or main.player == null:
		return false
	var p = main.player
	var hud = main.hud
	if frames == 1 and OS.has_environment("BOT_OLD"):
		main.dmg_start = 0.7
		main.dmg_growth = 0.03
		main.dmg_accel = 0.004
		main.hp_growth = 0.18
		main.hp_accel = 0.02
		main.min_alive_per_min = 14.0
	if last_hp >= 0.0 and p.health < last_hp - 0.01:
		var nm := "?"
		var bd := 9.0
		for e: Node3D in get_nodes_in_group("enemy"):
			var dd := e.global_position.distance_to(p.global_position)
			if dd < bd and e.get("boss_name") != null:
				bd = dd
				nm = str(e.boss_name)
		hits[nm] = int(hits.get(nm, 0) + last_hp - p.health)
		if OS.has_environment("BOT_DEBUG"):
			var cnt := 0
			for e: Node3D in get_nodes_in_group("enemy"):
				if e.global_position.distance_to(p.global_position) < 4.0:
					cnt += 1
			print("hit t=%.1f by %s d=%.2f within4=%d dir=%s vel=%s" % [frames / 60.0, nm, bd, cnt, dir.snapped(Vector3.ONE * 0.01), p.velocity.snapped(Vector3.ONE * 0.1)])
	last_hp = p.health
	if frames % 600 == 0:
		hp_log.append(int(p.health))
		if OS.has_environment("BOT_DEBUG"):
			print("t=%.0f pos=%s dir=%s vel=%s hp=%d near=%d" % [frames / 60.0, p.global_position.snapped(Vector3.ONE * 0.1), dir.snapped(Vector3.ONE * 0.01), p.velocity.snapped(Vector3.ONE * 0.1), p.health, get_nodes_in_group("enemy").size()])
	# BOT_SAFE: bất tử 2 phút đầu để đo giữa và cuối trận (bot né kém hơn người ở đầu trận)
	if OS.has_environment("BOT_SAFE") and main.elapsed < 120.0:
		p.invuln_time = 0.2
	if p.is_dead or main.run_won:
		_report(p)
		quit()
		return false
	if frames > 60 * 60 * 16:
		_report(p)
		quit()
		return false
	# Chọn thẻ lên cấp / đóng rương
	if hud.level_up_box.visible and not hud.current_choices.is_empty():
		var c: Dictionary = hud.current_choices[randi() % hud.current_choices.size()]
		hud._on_upgrade_chosen(c["id"], c.get("rarity_mult", 1.0))
		return false
	if hud.chest_box.visible:
		hud._on_chest_closed()
		return false
	if paused:
		return false
	_steer(p)
	_use_skills(p)
	return false

func _steer(p: Node3D) -> void:
	# Thử 16 hướng, chấm điểm nguy hiểm ở 2 khoảng cách phía trước, chọn hướng an toàn nhất
	var pos := p.global_position
	var foes: Array = []
	for e: Node3D in get_nodes_in_group("enemy"):
		if is_instance_valid(e) and e.get("hp") != null and e.has_method("take_damage"):
			var ep := e.global_position
			if absf(ep.x - pos.x) < 14.0 and absf(ep.z - pos.z) < 14.0:
				foes.append([Vector2(ep.x, ep.z), 3.0 if e.is_in_group("boss") else 1.0])
	var goal := Vector2.ZERO
	var best_d := 400.0
	for g: Node3D in get_nodes_in_group("chest") + get_nodes_in_group("gem"):
		var d2 := pos.distance_squared_to(g.global_position)
		if d2 < best_d:
			best_d = d2
			goal = Vector2(g.global_position.x - pos.x, g.global_position.z - pos.z).normalized()
	var w = main.world
	var here := Vector2(pos.x, pos.z)
	# Đang bấm mà không nhúc nhích: đánh dấu hướng này là kẹt trong 0,6 giây
	if dir.length() > 0.5 and pos.distance_to(last_pos) < 0.02:
		bad_dirs[int(round(atan2(dir.z, dir.x) / TAU * 16.0 + 16.0)) % 16] = 36
	last_pos = pos
	for key in bad_dirs.keys():
		bad_dirs[key] -= 1
		if bad_dirs[key] <= 0:
			bad_dirs.erase(key)
	var best := INF
	var pick := Vector2.ZERO
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		var score := 0.0
		for k in [1.2, 2.5, 4.5]:
			var q: Vector2 = here + d * k
			if w.is_blocked_at(q.x, q.y):
				score += 50.0 / k
				continue
			for f in foes:
				var dist := maxf((f[0] as Vector2).distance_to(q), 0.4)
				score += f[1] / (dist * dist) / k
		score += q_center(here + d * 3.0)
		if bad_dirs.has(i):
			score += 5.0
		score -= d.dot(goal) * 0.05
		score -= d.dot(Vector2(dir.x, dir.z)) * 0.03
		if score < best:
			best = score
			pick = d
	dir = Vector3(pick.x, 0, pick.y)
	_press("move_left", maxf(-dir.x, 0.0))
	_press("move_right", maxf(dir.x, 0.0))
	_press("move_up", maxf(-dir.z, 0.0))
	_press("move_down", maxf(dir.z, 0.0))

# Phạt nhẹ khi đi xa trung tâm (tránh kẹt ở rìa bản đồ)
func q_center(q: Vector2) -> float:
	return q.length() * 0.002 + maxf(q.length() - 40.0, 0.0) * 0.02

func _press(action: String, strength: float) -> void:
	if strength > 0.01:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)

func _use_skills(p: Node) -> void:
	# Lướt chỉ khi bị áp sát; kỹ năng khác dùng khi có từ 3 quái trong 6 m
	var close := 0
	var near := 0
	for e: Node3D in get_nodes_in_group("enemy"):
		var d := e.global_position.distance_to(p.global_position)
		if d < 6.0:
			near += 1
			if d < 1.9:
				close += 1
	for n in p.get_children():
		if n.get("action_name") is String and n.get("cooldown_left") != null and n.has_method("_activate"):
			if n.cooldown_left > 0.0:
				continue
			var is_dash: bool = n.get_script().resource_path.ends_with("skill_dash.gd")
			if (is_dash and close > 0) or (not is_dash and near >= 3):
				n.cooldown_left = n.get_cooldown()
				n._activate()
				p.synergy.on_active_used()

func _report(p) -> void:
	var dmg := {}
	for k in p.damage_by:
		var key := str(k)
		if k is Node and is_instance_valid(k):
			key = k.get_script().resource_path.get_file().get_basename()
		dmg[key] = int(dmg.get(key, 0) + p.damage_by[k])
	var r := {
		"map": map_id, "seed": seed_value,
		"result": "win" if main.run_won else ("dead" if p.is_dead else "timeout"),
		"time": int(main.elapsed), "wave": main.wave, "level": p.level,
		"kills": p.kills, "hp": int(p.health), "max_hp": int(p.max_health) if "max_health" in p else 0,
		"hp_every_10s": hp_log, "hurt_by": hits, "damage": dmg,
	}
	print("BOT_RESULT ", JSON.stringify(r))
