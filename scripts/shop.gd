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
	return level_of(item["id"]) < item["max"] and gold() >= price(item)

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
