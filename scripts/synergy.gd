class_name Synergy
extends Node3D

# Tộc hệ (vũ khí + kỹ năng chủ động, kiểu TFT, mốc 2/4/6) và Bộ (món bị động, mốc 2/4).
# Con của player. Chỉ số cộng thẳng vào player; hiệu ứng đặc biệt xử lý ở đây.

const TRAIT_STEPS := [2, 4, 6]
const SET_STEPS := [2, 4]

# stats: chỉ số player -> giá trị TỔNG ở mỗi bậc [bậc 1, bậc 2, bậc 3]
const TRAITS := {
	"Lửa": {"icon": "🔥", "stats": {}, "desc": ["Đánh trúng có 25% đốt quái 2 giây", "Lửa đốt mạnh gấp đôi", "Quái chết khi đang cháy thì nổ tung"]},
	"Lôi": {"icon": "⚡", "stats": {"crit_chance": [0.05, 0.1, 0.15]}, "desc": ["+5% chí mạng", "+10% chí mạng", "+15% chí mạng, chí mạng phóng sét sang 2 quái"]},
	"Bùa chú": {"icon": "📜", "stats": {"proj_speed_mult": [0.15, 0.15, 0.15], "duration_mult": [0.0, 0.2, 0.2], "amount_bonus": [0, 0, 1]}, "desc": ["Đạn bay nhanh +15%", "Hiệu lực +20%", "Mọi vũ khí +1 số lượng"]},
	"Binh khí": {"icon": "⚔", "stats": {"damage_mult": [0.08, 0.16, 0.3]}, "desc": ["Sát thương +8%", "Sát thương +16%", "Sát thương +30%"]},
	"Thần linh": {"icon": "🙏", "stats": {"damage_taken_mult": [-0.04, -0.08, -0.12]}, "desc": ["Giảm 4% sát thương nhận", "Giảm 8% sát thương nhận", "Giảm 12% sát thương nhận, hồi sinh 1 lần"]},
	"Thủy": {"icon": "💧", "stats": {}, "desc": ["Đánh trúng làm chậm quái 20%", "Làm chậm 35%", "10% đóng băng quái 1.2 giây"]},
	"Mộc": {"icon": "🌳", "stats": {}, "desc": ["Đánh trúng có 12% rễ cây trói quái 0.8 giây", "Trói 20%, quái bị trói nhận thêm 25% sát thương", "Trói 30%, rễ lan sang 2 quái gần đó"]},
	"Triệu hồi": {"icon": "🎎", "stats": {"summon_mult": [0.15, 0.3, 0.5], "summon_life": [0.0, 0.25, 0.25], "summon_bonus": [0, 0, 1]}, "desc": ["Lính triệu hồi mạnh hơn 15%", "Mạnh hơn 30%, tồn tại lâu hơn 25%", "Mạnh hơn 50%, mọi vũ khí triệu hồi thêm 1 lính"]},
	"Âm hồn": {"icon": "👻", "stats": {}, "desc": ["Quái chết có 5% hóa hồn đánh giúp", "8% hóa hồn, hồn mạnh hơn", "12% hóa hồn, hồn rất mạnh"]},
}

const SETS := {
	"Hộ thân": {"icon": "🛡", "members": ["armor", "tough", "dodge", "thorns", "effigy"], "stats": {"thorns_mult": [0.0, 1.0], "extra_invuln": [0.0, 0.5]}, "desc": ["Khiên chặn 1 đòn mỗi 15 giây", "Gai phản x2, bất tử lâu thêm 0.5 giây khi bị đánh"]},
	"Sát thủ": {"icon": "🗡", "members": ["damage", "crit", "slayer", "dog_blood", "ngai"], "stats": {"crit_mult": [0.3, 0.3]}, "desc": ["Chí mạng mạnh thêm 30%", "Chí mạng kết liễu quái thường dưới 15% máu"]},
	"Pháp sư": {"icon": "🌀", "members": ["area", "duration", "cooldown", "amount", "proj_speed"], "stats": {"active_cd_mult": [-0.1, -0.1]}, "desc": ["Kỹ năng chủ động hồi nhanh hơn 10%", "Dùng kỹ năng thì tỏa sóng sát thương"]},
	"Phú quý": {"icon": "💰", "members": ["luck", "greed", "joss", "magnet", "xp_gain"], "stats": {"gold_mult": [0.25, 0.25], "luck": [0.0, 0.3]}, "desc": ["Nhặt thêm 25% vàng", "May mắn +30%, hạ quái thỉnh thoảng rơi vàng"]},
	"Huyết mạch": {"icon": "🩸", "members": ["max_hp", "regen", "lifesteal", "soul_feast", "revive", "garlic"], "stats": {"max_health": [15.0, 15.0]}, "desc": ["+15 máu tối đa", "Dưới 30% máu thì gây thêm 30% sát thương"]},
	"Trấn thủ": {"icon": "🏯", "members": ["bia_da", "kiem_dao", "chuoi_hat", "an_tin"], "stats": {}, "desc": ["Đứng yên 1 giây thì sát thương +20%", "Đứng yên còn tỏa vòng bảo hộ đẩy lùi và đánh quái"]},
	"Phong hành": {"icon": "🌪", "members": ["speed", "wood_bell", "sandals", "kite"], "stats": {}, "desc": ["Chạy tạo gió cuốn gây sát thương quanh mình", "Hạ tinh anh thì Lướt hồi chiêu ngay, tốc chạy +10%"]},
}

# Số tinh chỉnh (menu F1)
static var burn_chance: float = 0.25
static var burn_ratio: float = 0.3        # tổng sát thương đốt = % của đòn đánh, mỗi giây
static var ghost_damage: float = 25.0
static var wind_damage: float = 8.0
static var guard_cooldown: float = 15.0

var player: Node3D
var trait_tier: Dictionary = {}   # tộc -> bậc 0..3
var set_tier: Dictionary = {}     # bộ -> bậc 0..2
var applied: Dictionary = {}      # "tộc:chỉ số" -> giá trị đang cộng
var trait_counts: Dictionary = {}
var set_counts: Dictionary = {}

var burning: Dictionary = {}      # enemy -> [giây còn lại, dps]
var _burn_tick := 0.0
var ghosts: Array = []            # {node, life}
var guard_left := 0.0
var _wind_tick := 0.0
var _chain_cd := 0.0
var _revive_given := false
var _speed_bonus := 0.0
var still_time := 0.0
var _ward_tick := 0.0
var _root_cd := 0.0

static func set_of(passive_id: String) -> String:
	for s: String in SETS:
		if SETS[s]["members"].has(passive_id):
			return s
	return ""

func tier(key: String) -> int:
	return trait_tier.get(key, set_tier.get(key, 0))

func recompute() -> void:
	trait_counts = {}
	for wid: String in ["talisman"] + player.weapons.keys():
		for tag: String in player.WEAPON_TAGS.get(wid, []):
			trait_counts[tag] = trait_counts.get(tag, 0) + 1
	set_counts = {}
	for pid: String in player.upgrade_counts:
		var s := set_of(pid)
		if s != "" and player.upgrade_counts[pid] > 0:
			set_counts[s] = set_counts.get(s, 0) + 1
	for t: String in TRAITS:
		trait_tier[t] = _tier_for(trait_counts.get(t, 0), TRAIT_STEPS)
		_apply_stats(t, TRAITS[t]["stats"], trait_tier[t])
	for s: String in SETS:
		var before: int = set_tier.get(s, 0)
		set_tier[s] = _tier_for(set_counts.get(s, 0), SET_STEPS)
		_apply_stats(s, SETS[s]["stats"], set_tier[s])
		if before == 0 and set_tier[s] > 0 and s == "Hộ thân":
			guard_left = 0.0
	# Thần linh bậc 3: hồi sinh 1 lần mỗi trận
	if trait_tier.get("Thần linh", 0) >= 3 and not _revive_given:
		_revive_given = true
		player.revives += 1
	# Phong hành bậc 2: +10% tốc chạy
	var want_speed: float = 0.1 if set_tier.get("Phong hành", 0) >= 2 else 0.0
	if want_speed != _speed_bonus:
		player.speed *= (1.0 + want_speed) / (1.0 + _speed_bonus)
		_speed_bonus = want_speed
	player.low_hp_bonus = set_tier.get("Huyết mạch", 0) >= 2

func _tier_for(n: int, steps: Array) -> int:
	var t := 0
	for i in steps.size():
		if n >= steps[i]:
			t = i + 1
	return t

func _apply_stats(group: String, stats: Dictionary, t: int) -> void:
	for stat: String in stats:
		var key := group + ":" + stat
		var want: float = 0.0 if t == 0 else float(stats[stat][t - 1])
		var had: float = applied.get(key, 0.0)
		if want == had:
			continue
		if stat == "amount_bonus" or stat == "summon_bonus":
			player.set(stat, int(player.get(stat)) + int(want) - int(had))
		elif stat == "max_health":
			player.max_health += want - had
			player.health = minf(player.health + maxf(want - had, 0.0), player.max_health)
			player.health_changed.emit(player.health, player.max_health)
		else:
			player.set(stat, player.get(stat) + want - had)
		applied[key] = want

# Dòng tóm tắt cho HUD: "🔥2 ⚡4 🛡2"
func summary() -> String:
	var parts: PackedStringArray = []
	for t: String in TRAITS:
		if trait_tier.get(t, 0) > 0:
			parts.append("%s%d" % [TRAITS[t]["icon"], trait_counts.get(t, 0)])
	for s: String in SETS:
		if set_tier.get(s, 0) > 0:
			parts.append("%s%d" % [SETS[s]["icon"], set_counts.get(s, 0)])
	return "  ".join(parts)

# Mô tả cho bảng chỉ số
func describe() -> Array:
	var lines: Array = []
	for t: String in TRAITS:
		var n: int = trait_counts.get(t, 0)
		if n == 0:
			continue
		var ti: int = trait_tier.get(t, 0)
		var txt: String = TRAITS[t]["desc"][ti - 1] if ti > 0 else "cần %d món" % TRAIT_STEPS[0]
		lines.append(["%s %s (%d)" % [TRAITS[t]["icon"], t, n], txt])
	for s: String in SETS:
		var n: int = set_counts.get(s, 0)
		if n == 0:
			continue
		var si: int = set_tier.get(s, 0)
		var txt: String = SETS[s]["desc"][si - 1] if si > 0 else "cần %d món" % SET_STEPS[0]
		lines.append(["%s Bộ %s (%d)" % [SETS[s]["icon"], s, n], txt])
	return lines

# ---------- Móc từ player / enemy ----------

func on_hit(enemy: Node, amount: float, crit: bool) -> void:
	if not is_instance_valid(enemy) or enemy.health <= 0.0:
		return
	var fire: int = trait_tier.get("Lửa", 0)
	if fire > 0 and randf() < burn_chance:
		var dps := amount * burn_ratio * (2.0 if fire >= 2 else 1.0)
		var old: Array = burning.get(enemy, [0.0, 0.0])
		burning[enemy] = [2.0, maxf(dps, old[1])]
	var water: int = trait_tier.get("Thủy", 0)
	if water > 0:
		if water >= 3 and randf() < 0.1:
			enemy.apply_slow(0.0, 1.2)
		else:
			enemy.apply_slow(0.8 if water == 1 else 0.65, 1.0 if water == 1 else 1.2)
	var wood: int = trait_tier.get("Mộc", 0)
	if wood > 0:
		if wood >= 2 and enemy.slow_time > 0.0 and enemy.slow_mult <= 0.01:
			enemy.take_damage(amount * 0.25)   # quái đang bị trói nhận thêm sát thương
			if not is_instance_valid(enemy) or enemy.health <= 0.0:
				return
		if randf() < [0.0, 0.12, 0.2, 0.3][wood]:
			enemy.apply_slow(0.0, 0.8)
			if wood >= 3 and _root_cd <= 0.0:
				_root_cd = 0.2
				var spread := 0
				for o: Node3D in get_tree().get_nodes_in_group("enemy"):
					if o != enemy and o.global_position.distance_to(enemy.global_position) < 3.5:
						o.apply_slow(0.0, 0.8)
						spread += 1
						if spread >= 2:
							break
	if crit and trait_tier.get("Lôi", 0) >= 3 and _chain_cd <= 0.0:
		_chain_cd = 0.15
		_chain(enemy, amount * 0.5)
	if crit and set_tier.get("Sát thủ", 0) >= 2 and not enemy.is_elite and not enemy.is_boss \
			and enemy.health > 0.0 and enemy.health < enemy.max_health * 0.15:
		enemy.take_damage(enemy.health, true)

func on_kill(enemy: Node) -> void:
	var pos: Vector3 = enemy.global_position
	if burning.has(enemy):
		burning.erase(enemy)
		if trait_tier.get("Lửa", 0) >= 3:
			_explode(pos)
	var soul: int = trait_tier.get("Âm hồn", 0)
	if soul > 0 and ghosts.size() < 6 and randf() < [0.0, 0.05, 0.08, 0.12][soul]:
		_spawn_ghost(pos, soul)
	if set_tier.get("Phú quý", 0) >= 2 and randf() < 0.03:
		player.add_gold(3)
	if (enemy.is_elite or enemy.is_boss) and set_tier.get("Phong hành", 0) >= 2:
		var dash = player.weapons.get("dash")
		if dash != null:
			dash.cooldown_left = 0.0

# true = khiên Hộ thân chặn đòn này
func try_guard() -> bool:
	if set_tier.get("Hộ thân", 0) >= 1 and guard_left <= 0.0:
		guard_left = guard_cooldown
		Fx.ring(get_tree().current_scene, Vector3(player.global_position.x, 0.1, player.global_position.z), 2.0, Color(0.6, 0.85, 1.0), 0.35)
		Sound.play(get_tree(), "dodge")
		return true
	return false

func on_active_used() -> void:
	if set_tier.get("Pháp sư", 0) < 2:
		return
	var p: Vector3 = player.global_position
	Fx.ring(get_tree().current_scene, Vector3(p.x, 0.08, p.z), player.area(5.0), Color(0.6, 0.5, 1.0), 0.4)
	var dmg: float = 30.0 * player.damage_mult
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(p) < player.area(5.0):
			player.deal_damage(e, dmg, "set")

func _physics_process(delta: float) -> void:
	if player == null or player.is_dead:
		return
	guard_left = maxf(guard_left - delta, 0.0)
	_root_cd = maxf(_root_cd - delta, 0.0)
	# Trấn thủ: đếm thời gian đứng yên
	if player.velocity.length() < 0.5 and player.dash_timer <= 0.0:
		still_time += delta
	else:
		still_time = 0.0
	var guard: int = set_tier.get("Trấn thủ", 0)
	player.still_bonus = guard >= 1 and still_time >= 1.0
	if guard >= 2 and still_time >= 1.0:
		_ward_tick += delta
		if _ward_tick >= 1.5:
			_ward_tick = 0.0
			var wp: Vector3 = player.global_position
			var wr: float = player.area(3.0)
			Fx.ring(get_tree().current_scene, Vector3(wp.x, 0.08, wp.z), wr, Color(1.0, 0.8, 0.4), 0.4)
			for e: Node3D in get_tree().get_nodes_in_group("enemy"):
				var off := e.global_position - wp
				off.y = 0.0
				if off.length() < wr:
					player.deal_damage(e, 15.0 * player.damage_mult, "ward")
					if is_instance_valid(e):
						e.knockback(off.normalized() * 10.0)
	_chain_cd = maxf(_chain_cd - delta, 0.0)
	# Đốt
	_burn_tick += delta
	if _burn_tick >= 0.5 and not burning.is_empty():
		for e in burning.keys():   # không ghi kiểu: quái đã bị xóa vẫn nằm trong danh sách
			if not is_instance_valid(e) or e.health <= 0.0:
				burning.erase(e)
				continue
			var b: Array = burning[e]
			b[0] -= _burn_tick
			e.take_damage(b[1] * _burn_tick)
			player.damage_by["burn"] = float(player.damage_by.get("burn", 0.0)) + b[1] * _burn_tick
			if is_instance_valid(e) and b[0] <= 0.0:
				burning.erase(e)
		_burn_tick = 0.0
	elif burning.is_empty():
		_burn_tick = 0.0
	# Gió cuốn
	if set_tier.get("Phong hành", 0) >= 1 and player.velocity.length() > 1.0:
		_wind_tick += delta
		if _wind_tick >= 0.5:
			_wind_tick = 0.0
			var p: Vector3 = player.global_position
			var r: float = player.area(2.2)
			for e: Node3D in get_tree().get_nodes_in_group("enemy"):
				if e.global_position.distance_to(p) < r:
					player.deal_damage(e, wind_damage * player.damage_mult, "wind")
			Fx.ring(get_tree().current_scene, Vector3(p.x, 0.08, p.z), r, Color(0.75, 1.0, 0.85), 0.25)
	# Hồn ma đồng minh
	for i in range(ghosts.size() - 1, -1, -1):
		var g: Dictionary = ghosts[i]
		var node: MeshInstance3D = g["node"]
		g["life"] -= delta
		var target = g.get("target")
		if not is_instance_valid(target) or target.health <= 0.0:
			target = _nearest(node.global_position, 10.0)
			g["target"] = target
		if target != null:
			var to: Vector3 = target.global_position + Vector3(0, 0.6, 0) - node.global_position
			node.global_position += to.normalized() * minf(9.0 * delta, to.length())
			if to.length() < 0.6:
				player.deal_damage(target, g["dmg"], "ghost")
				Fx.burst(get_tree().current_scene, node.global_position, Color(0.7, 0.9, 1.0), 6, 0.15, 4.0, 0.3)
				g["life"] = 0.0
		if g["life"] <= 0.0:
			node.queue_free()
			ghosts.remove_at(i)

func _nearest(from: Vector3, max_d: float) -> Node3D:
	var best: Node3D = null
	var bd := max_d
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var d := e.global_position.distance_to(from)
		if d < bd:
			bd = d
			best = e
	return best

func _spawn_ghost(pos: Vector3, soul: int) -> void:
	var s := SphereMesh.new()
	s.radius = 0.22
	s.height = 0.44
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = Fx.glow_mat(Color(0.7, 0.9, 1.0), 1.5, 0.8, true)
	mi.top_level = true
	add_child(mi)
	mi.global_position = pos + Vector3(0, 0.8, 0)
	var dmg: float = ghost_damage * [0.0, 1.0, 1.5, 2.0][soul] * player.damage_mult
	ghosts.append({"node": mi, "life": 6.0, "dmg": dmg})

func _chain(from: Node, dmg: float) -> void:
	var p: Vector3 = from.global_position
	var hit := 0
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if e == from or e.global_position.distance_to(p) > 5.0:
			continue
		player.deal_damage(e, dmg, "chain")
		Fx.burst(get_tree().current_scene, e.global_position + Vector3(0, 0.6, 0), Color(0.6, 0.8, 1.0), 4, 0.12, 3.0, 0.25)
		hit += 1
		if hit >= 2:
			break

func _explode(pos: Vector3) -> void:
	var r: float = player.area(2.5)
	Fx.ring(get_tree().current_scene, Vector3(pos.x, 0.08, pos.z), r, Color(1.0, 0.45, 0.15), 0.3)
	var dmg: float = 20.0 * player.damage_mult
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(pos) < r:
			player.deal_damage(e, dmg, "burn")
