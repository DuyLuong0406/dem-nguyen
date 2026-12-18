extends Node3D

# Đàn bầu: gảy một sóng âm uốn lượn bay về phía quái gần nhất, xuyên qua quái;
# chỗ nào sóng đi qua trúng quái thì nửa giây sau ngân lại một tiếng vang, đánh quái quanh đó lần nữa.

var player: Node3D
var weapon_name := "Đàn bầu"
var level := 1
var max_level := 6

var damage := 14.0
var count := 1
var length := 9.0
var echo := 0.5          # tiếng vang = sát thương × hệ số này
var echo_r := 1.3
var interval := 1.5
var evolved := false

var timer := 0.0
var waves: Array = []    # {node, dir, side, dist, hits}
var echoes: Array = []   # {pos, t}
const SPEED := 11.0

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		var t: Node3D = player._find_nearest_enemy()
		if t != null and t.global_position.distance_to(player.global_position) < player.area(length) + 2.0:
			timer = 0.0
			_pluck(t)
	var dmg: float = damage * player.damage_mult
	for i in range(waves.size() - 1, -1, -1):
		var w: Dictionary = waves[i]
		w["dist"] += SPEED * player.proj_speed_mult * delta
		var d: float = w["dist"]
		var node: Node3D = w["node"]
		node.global_position = w["from"] + w["dir"] * d + w["side"] * sin(d * 1.6) * 0.9
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			if w["hits"].has(e):
				continue
			var off: Vector3 = e.global_position - node.global_position
			off.y = 0.0
			if off.length() < 0.7 * e.size_mult:
				w["hits"][e] = true
				player.deal_damage(e, dmg, self)
				echoes.append({"pos": Vector3(node.global_position.x, 0.1, node.global_position.z), "t": 0.5})
		if d > player.area(length):
			node.queue_free()
			waves.remove_at(i)
	for i in range(echoes.size() - 1, -1, -1):
		var ec: Dictionary = echoes[i]
		ec["t"] -= delta
		if ec["t"] > 0.0:
			continue
		var r: float = player.area(echo_r)
		Sound.play(get_tree(), "danbau_echo", 0.2)
		Fx.ring(get_tree().current_scene, ec["pos"], r, Color(0.7, 0.85, 1.0) if not evolved else Color(1.0, 0.8, 0.45), 0.3)
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			var off: Vector3 = e.global_position - ec["pos"]
			off.y = 0.0
			if off.length() < r + 0.3 * e.size_mult:
				player.deal_damage(e, dmg * echo, self)
		echoes.remove_at(i)

func _pluck(t: Node3D) -> void:
	var p: Vector3 = player.global_position
	var dir := t.global_position - p
	dir.y = 0.0
	dir = dir.normalized()
	var n: int = count + int(player.amount_bonus)
	for k in n:
		var d := dir.rotated(Vector3.UP, (k - (n - 1) * 0.5) * 0.4)
		var node := Fx.glow_sprite(Color(0.6, 0.85, 1.0) if not evolved else Color(1.0, 0.8, 0.4), 0.8, 2.0)
		get_tree().current_scene.add_child(node)
		node.global_position = p + Vector3(0, 0.8, 0)
		Fx.trail(node, Color(0.6, 0.85, 1.0) if not evolved else Color(1.0, 0.8, 0.4), 0.22, 22)
		waves.append({"node": node, "from": p + Vector3(0, 0.8, 0), "dir": d, "side": Vector3(-d.z, 0, d.x) * (1.0 if k % 2 == 0 else -1.0), "dist": 0.0, "hits": {}})
	Sound.play(get_tree(), "danbau", 0.08)

# Tiến hóa: Đàn Bầu Ngân Vạn Dặm
func evolve() -> void:
	evolved = true
	weapon_name = "Đàn Bầu Ngân Vạn Dặm"
	count += 2
	echo = 1.0
	echo_r *= 1.4

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 1.6
		echo += 0.25
		return
	match level:
		2: damage *= 1.3
		3: count += 1
		4: echo_r *= 1.25
		5: interval *= 0.85

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Sát thương +30%"
		3: return "Gảy thêm 1 sóng"
		4: return "Tiếng vang rộng thêm 25%"
		5: return "Gảy nhanh hơn 15%"
	return "TỐI ĐA: sát thương +60%, tiếng vang mạnh thêm"

func get_stats() -> Array:
	return [
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
		["Tiếng vang", "%d%% sát thương" % roundi(echo * 100.0)],
		["Số sóng", str(count + int(player.amount_bonus))],
		["Hồi chiêu", "%.2f giây" % player.cd(interval)],
	]
