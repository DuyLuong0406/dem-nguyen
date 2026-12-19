class_name Shop
extends RefCounted

# Cửa hàng nâng cấp vĩnh viễn (kiểu Power Up của Vampire Survivors).
# Cấp đã mua lưu trong SaveData.data["shop"]; đầu mỗi trận apply_to(player) cộng chỉ số.
# Giá = giá gốc × (cấp sắp mua) × (1 + 10% × tổng số cấp đã mua mọi món).

const ITEMS := [
	{"id": "unlock_hat", "name": "Mở khóa: Nón lá", "desc": "Nón lá xuất hiện khi lên cấp", "max": 1, "cost": 150},
	{"id": "unlock_mirror", "name": "Mở khóa: Gương bát quái", "desc": "Gương bát quái xuất hiện khi lên cấp", "max": 1, "cost": 200},
	{"id": "unlock_seal", "name": "Mở khóa: Bùa phong ấn", "desc": "Kỹ năng [F] xuất hiện khi lên cấp", "max": 1, "cost": 180},
	{"id": "might", "name": "Sức mạnh", "desc": "+5% sát thương mỗi cấp", "max": 5, "cost": 60},
	{"id": "armor", "name": "Giáp", "desc": "Giảm 4% sát thương nhận mỗi cấp", "max": 3, "cost": 80},
	{"id": "max_hp", "name": "Máu tối đa", "desc": "+10% máu tối đa mỗi cấp", "max": 3, "cost": 60},
	{"id": "recovery", "name": "Hồi phục", "desc": "Hồi 0.2 máu mỗi giây mỗi cấp", "max": 5, "cost": 70},
	{"id": "cooldown", "name": "Tĩnh tâm", "desc": "Kỹ năng hồi chiêu nhanh hơn 2.5% mỗi cấp", "max": 2, "cost": 120},
	{"id": "move_speed", "name": "Tốc độ", "desc": "+5% tốc độ chạy mỗi cấp", "max": 2, "cost": 80},
	{"id": "magnet", "name": "Nam châm", "desc": "+20% tầm hút mỗi cấp", "max": 2, "cost": 50},
	{"id": "growth", "name": "Học nhanh", "desc": "+3% kinh nghiệm mỗi cấp", "max": 5, "cost": 90},
	{"id": "greed", "name": "Tham lam", "desc": "+10% vàng nhặt được mỗi cấp", "max": 5, "cost": 50},
	{"id": "area", "name": "Phạm vi", "desc": "+5% phạm vi mọi vũ khí mỗi cấp", "max": 2, "cost": 100},
	{"id": "amount", "name": "Số lượng", "desc": "+1 đạn / đèn / tia / nhát cho mọi vũ khí", "max": 1, "cost": 500},
	{"id": "duration", "name": "Hiệu lực", "desc": "+10% thời gian tác dụng mỗi cấp", "max": 2, "cost": 90},
	{"id": "proj_speed", "name": "Tốc độ đạn", "desc": "+10% tốc độ đạn mỗi cấp", "max": 2, "cost": 70},
	{"id": "luck", "name": "May mắn", "desc": "+10% may mắn mỗi cấp", "max": 3, "cost": 120},
	{"id": "reroll", "name": "Đổi lựa chọn", "desc": "+1 lượt đổi lựa chọn mỗi trận", "max": 5, "cost": 60},
	{"id": "skip", "name": "Bỏ qua", "desc": "+1 lượt bỏ qua mỗi trận", "max": 5, "cost": 40},
	{"id": "banish", "name": "Loại món", "desc": "+1 lượt loại món mỗi trận", "max": 5, "cost": 80},
	{"id": "revival", "name": "Hồi sinh", "desc": "Hồi sinh thêm 1 lần mỗi trận", "max": 1, "cost": 300},
	{"id": "weapon_slot", "name": "Ô vũ khí", "desc": "+1 ô vũ khí / kỹ năng chủ động", "max": 5, "cost": 200},
	{"id": "passive_slot", "name": "Ô bị động", "desc": "+1 ô vật phẩm bị động", "max": 5, "cost": 150},
]

static var price_mult: float = 1.0   # menu F1 chỉnh được
static var tree_cost: float = 1.0    # hệ số giá cây bùa (F1)

# ---------- Cây bùa: mỗi nhân vật 3 nhánh × 3 bậc, phải mở bậc trước mới mua được bậc sau ----------
# [tên nhánh, chỉ số, [giá trị bậc 1, 2, 3]]
const TREES := {
	"canh_dem": [["Lồng đèn", "dmg", [0.05, 0.08, 0.12]], ["Canh gác", "hp", [0.08, 0.12, 0.2]], ["Bước đêm", "speed", [0.04, 0.06, 0.1]]],
	"thay_phap": [["Phép thuật", "cd", [0.04, 0.06, 0.1]], ["Linh lực", "area", [0.05, 0.08, 0.12]], ["Phù chú", "dur", [0.08, 0.12, 0.2]]],
	"vo_su": [["Quyền cước", "dmg", [0.05, 0.08, 0.12]], ["Thiết bố sam", "armor", [0.04, 0.06, 0.1]], ["Khí công", "regen", [0.3, 0.5, 0.8]]],
	"ba_dong": [["Đồng thiếp", "luck", [0.1, 0.15, 0.25]], ["Gọi hồn", "summon", [0.08, 0.12, 0.2]], ["Lên đồng", "crit", [0.03, 0.05, 0.08]]],
	"thay_lang": [["Bốc thuốc", "regen", [0.3, 0.5, 0.8]], ["Châm cứu", "crit", [0.03, 0.05, 0.08]], ["Thảo dược", "area", [0.05, 0.08, 0.12]]],
	"ong_tu": [["Chuông mõ", "cd", [0.04, 0.06, 0.1]], ["Nhang khói", "summon", [0.08, 0.12, 0.2]], ["Đình làng", "armor", [0.04, 0.06, 0.1]]],
	"linh_canh": [["Nỏ thần", "proj", [0.1, 0.15, 0.25]], ["Khiên mây", "armor", [0.04, 0.06, 0.1]], ["Bắn tỉa", "crit", [0.03, 0.05, 0.08]]],
	"ngu_phu": [["Sóng nước", "speed", [0.04, 0.06, 0.1]], ["Quăng lưới", "magnet", [0.15, 0.2, 0.3]], ["Lặn sóng", "dash", [0.06, 0.08, 0.12]]],
	"muc_dong": [["Học trò", "xp", [0.05, 0.08, 0.12]], ["Chăn trâu", "speed", [0.04, 0.06, 0.1]], ["Thổi sáo", "luck", [0.1, 0.15, 0.25]]],
}
const TREE_COSTS := [80, 160, 300]
const STAT_TEXT := {
	"dmg": "+%d%% sát thương", "hp": "+%d%% máu tối đa", "speed": "+%d%% tốc độ chạy", "cd": "Hồi chiêu nhanh hơn %d%%",
	"area": "+%d%% phạm vi", "dur": "+%d%% thời gian tác dụng", "armor": "Giảm %d%% sát thương nhận",
	"luck": "+%d%% may mắn", "summon": "+%d%% sức mạnh lính triệu hồi", "crit": "+%d%% tỉ lệ chí mạng",
	"proj": "+%d%% tốc độ đạn", "magnet": "+%d%% tầm hút", "dash": "Lướt hồi nhanh hơn %d%%", "xp": "+%d%% kinh nghiệm",
}
const STAT_ICON_ID := {"dmg": "might", "hp": "max_hp", "speed": "move_speed", "cd": "cooldown", "area": "area", "dur": "duration",
	"armor": "armor", "regen": "recovery", "luck": "luck", "summon": "paper", "crit": "crit", "proj": "proj_speed", "magnet": "magnet",
	"dash": "dash", "xp": "growth"}
const STAT_ICON := {
	"dmg": "💪", "hp": "❤", "speed": "👟", "cd": "🧘", "area": "🌀", "dur": "🕯", "armor": "🥋", "regen": "💚",
	"luck": "🍀", "summon": "🎎", "crit": "🎯", "proj": "🪶", "magnet": "🧲", "dash": "💨", "xp": "📖",
}
const ROMAN := ["I", "II", "III"]

static func tree_item(id: String) -> Dictionary:
	# id dạng t|<nhân vật>|<nhánh>|<bậc>
	var p := id.split("|")
	if p.size() != 4 or not TREES.has(p[1]):
		return {}
	var br: Array = TREES[p[1]][int(p[2])]
	var tier := int(p[3])
	var v: float = br[2][tier]
	var desc: String = ("Hồi %.1f máu mỗi giây" % v) if br[1] == "regen" else (STAT_TEXT[br[1]] % roundi(v * 100.0))
	return {"id": id, "name": "%s %s" % [br[0], ROMAN[tier]], "desc": desc, "max": 1,
		"cost": roundi(TREE_COSTS[tier] * tree_cost), "icon": STAT_ICON.get(br[1], "✦"), "icon_id": STAT_ICON_ID.get(br[1], ""),
		"req": ("t|%s|%s|%d" % [p[1], p[2], tier - 1]) if tier > 0 else "", "stat": br[1], "value": v}

# Các ô cây bùa xếp theo hàng bậc, cột nhánh (lưới 3 cột)
static func tree_ids(char_id: String) -> Array:
	var out := []
	if TREES.has(char_id):
		for tier in 3:
			for b in 3:
				out.append("t|%s|%d|%d" % [char_id, b, tier])
	return out

static func find(id: String) -> Dictionary:
	if id.begins_with("t|"):
		return tree_item(id)
	for it: Dictionary in ITEMS:
		if it["id"] == id:
			return it
	return {}

static func req_met(it: Dictionary) -> bool:
	return it.get("req", "") == "" or level_of(it["req"]) > 0

static func _levels() -> Dictionary:
	SaveData._ensure()
	if not SaveData.data.has("shop"):
		SaveData.data["shop"] = {}
	return SaveData.data["shop"]

static func level_of(id: String) -> int:
	return int(_levels().get(id, 0))

static func total_bought() -> int:
	var n := 0
	for id: String in _levels():
		n += int(_levels()[id])
	return n

static func price(item: Dictionary) -> int:
	var next_level := level_of(item["id"]) + 1
	return roundi(item["cost"] * next_level * (1.0 + 0.1 * total_bought()) * price_mult)

static func gold() -> int:
	return SaveData.get_stat("gold")

static func can_buy(item: Dictionary) -> bool:
	return req_met(item) and level_of(item["id"]) < item["max"] and gold() >= price(item)

static func buy(item: Dictionary) -> bool:
	if not can_buy(item):
		return false
	var cost := price(item)
	SaveData.add_stat("gold", -cost)
	SaveData.add_stat("gold_spent", cost)
	_levels()[item["id"]] = level_of(item["id"]) + 1
	SaveData.save()
	return true

# Trả lại toàn bộ vàng đã tiêu, đưa mọi món về cấp 0
static func refund_all() -> void:
	var spent := SaveData.get_stat("gold_spent")
	SaveData.add_stat("gold", spent)
	SaveData.add_stat("gold_spent", -spent)
	SaveData.data["shop"] = {}
	SaveData.save()

static func apply_to(p: Node) -> void:
	p.damage_mult *= 1.0 + 0.05 * level_of("might")
	p.damage_taken_mult *= pow(0.96, level_of("armor"))
	p.max_health *= 1.0 + 0.1 * level_of("max_hp")
	p.health = p.max_health
	p.regen += 0.2 * level_of("recovery")
	p.cooldown_mult *= 1.0 - 0.025 * level_of("cooldown")
	p.speed *= 1.0 + 0.05 * level_of("move_speed")
	p.pickup_range *= 1.0 + 0.2 * level_of("magnet")
	p.xp_gain_mult += 0.03 * level_of("growth")
	p.gold_mult += 0.1 * level_of("greed")
	p.revives += level_of("revival")
	p.area_mult += 0.05 * level_of("area")
	p.amount_bonus += level_of("amount")
	p.duration_mult += 0.1 * level_of("duration")
	p.proj_speed_mult += 0.1 * level_of("proj_speed")
	p.luck += 0.1 * level_of("luck")
	p.rerolls += level_of("reroll")
	p.skips += level_of("skip")
	p.banishes += level_of("banish")
	p.weapon_slots = mini(p.weapon_slots + level_of("weapon_slot"), p.MAX_SLOTS)
	p.passive_slots = mini(p.passive_slots + level_of("passive_slot"), p.MAX_SLOTS)
	# Cây bùa của nhân vật đang chọn
	for id: String in tree_ids(SaveData.selected_character()["id"]):
		if level_of(id) > 0:
			var it := tree_item(id)
			_apply_stat(p, it["stat"], it["value"])

static func _apply_stat(p: Node, stat: String, v: float) -> void:
	match stat:
		"dmg": p.damage_mult *= 1.0 + v
		"hp":
			p.max_health *= 1.0 + v
			p.health = p.max_health
		"speed": p.speed *= 1.0 + v
		"cd": p.cooldown_mult *= 1.0 - v
		"area": p.area_mult += v
		"dur": p.duration_mult += v
		"armor": p.damage_taken_mult *= 1.0 - v
		"regen": p.regen += v
		"luck": p.luck += v
		"summon": p.summon_mult += v
		"crit": p.crit_chance += v
		"proj": p.proj_speed_mult += v
		"magnet": p.pickup_range *= 1.0 + v
		"dash": p.dash_cd_mult *= 1.0 - v
		"xp": p.xp_gain_mult += v
