class_name SaveData
extends RefCounted

const PATH := "user://save.json"

# Mục nào không có ở đây thì luôn mở sẵn
const UNLOCKS := {
	"lightning": {"desc": "Sống sót đến đợt 5", "stat": "best_wave", "need": 5},
	"sword": {"desc": "Hạ tổng cộng 300 kẻ địch", "stat": "total_kills", "need": 300},
	"soul": {"desc": "Hạ tổng cộng 10 quái tinh anh", "stat": "elite_kills", "need": 10},
}

# Thành tích: đạt chỉ số "stat" >= "need". "char" = nhân vật được mở khóa khi đạt.
const ACHIEVEMENTS := [
	{"id": "first_night", "name": "Đêm đầu tiên", "desc": "Chơi xong 1 trận", "stat": "runs", "need": 1, "gold": 50},
	{"id": "kills_100", "name": "Trừ tà tập sự", "desc": "Hạ tổng cộng 100 kẻ địch", "stat": "total_kills", "need": 100, "gold": 50},
	{"id": "kills_1000", "name": "Canh đêm lão luyện", "desc": "Hạ tổng cộng 1000 kẻ địch", "stat": "total_kills", "need": 1000, "char": "vo_su", "gold": 150},
	{"id": "kills_5000", "name": "Diệt quỷ ngàn đêm", "desc": "Hạ tổng cộng 5000 kẻ địch", "stat": "total_kills", "need": 5000, "gold": 400},
	{"id": "wave_5", "name": "Trụ vững", "desc": "Sống sót đến đợt 5", "stat": "best_wave", "need": 5, "char": "thay_phap", "gold": 100},
	{"id": "survive_10", "name": "Gần sáng rồi", "desc": "Sống sót 10 phút trong một trận", "stat": "best_time", "need": 600, "gold": 200},
	{"id": "win_1", "name": "Bình minh", "desc": "Thắng 1 trận", "stat": "wins", "need": 1, "char": "ba_dong", "gold": 300},
	{"id": "win_5", "name": "Thần hộ làng", "desc": "Thắng 5 trận", "stat": "wins", "need": 5, "gold": 500},
	{"id": "boss_1", "name": "Hạ Ma Chúa", "desc": "Hạ 1 boss", "stat": "boss_kills", "need": 1, "gold": 150, "char": "ong_tu"},
	{"id": "elite_25", "name": "Săn tinh anh", "desc": "Hạ tổng cộng 25 quái tinh anh", "stat": "elite_kills", "need": 25, "gold": 150, "char": "linh_canh"},
	{"id": "evolve_1", "name": "Lột xác", "desc": "Tiến hóa 1 vũ khí", "stat": "evolutions", "need": 1, "gold": 100},
	{"id": "chest_10", "name": "Kẻ săn rương", "desc": "Mở tổng cộng 10 rương báu", "stat": "chests", "need": 10, "gold": 150, "char": "thay_lang"},
	{"id": "level_30", "name": "Pháp lực dồi dào", "desc": "Đạt cấp 30 trong một trận", "stat": "best_level", "need": 30, "gold": 200},
	{"id": "win_hard", "name": "Gan dạ", "desc": "Thắng 1 trận ở độ khó Khó trở lên", "stat": "wins_hard", "need": 1, "gold": 400},
	{"id": "win_nightmare", "name": "Ác mộng tan biến", "desc": "Thắng 1 trận ở độ khó Ác mộng", "stat": "wins_nightmare", "need": 1, "gold": 800},
	{"id": "evolve_10", "name": "Bậc thầy tiến hóa", "desc": "Tiến hóa tổng cộng 10 vũ khí", "stat": "evolutions", "need": 10, "gold": 300},
	{"id": "all_chars", "name": "Cả làng cùng canh", "desc": "Thắng với 4 nhân vật khác nhau", "stat": "chars_won", "need": 4, "gold": 600},
	{"id": "map_tha_ma", "name": "Gác mộ", "desc": "Thắng ở Bãi tha ma", "stat": "win_tha_ma", "need": 1, "gold": 400},
	{"id": "map_dam_lay", "name": "Chèo qua đầm", "desc": "Thắng ở Đầm lầy sen", "stat": "win_dam_lay", "need": 1, "gold": 500},
	{"id": "all_maps", "name": "Khắp chốn", "desc": "Thắng ở cả 3 bản đồ", "stat": "maps_won", "need": 3, "gold": 600},
	{"id": "boss_water", "name": "Thuần phục Thủy quái", "desc": "Hạ Thủy quái", "stat": "k_waterboss", "need": 1, "gold": 200},
	{"id": "boss_fox", "name": "Đuổi Hồ ly", "desc": "Hạ Hồ ly chín đuôi", "stat": "k_fox", "need": 1, "gold": 200, "char": "muc_dong"},
	{"id": "boss_10", "name": "Diệt trùm", "desc": "Hạ tổng cộng 10 trùm", "stat": "boss_kills", "need": 10, "gold": 400},
	{"id": "bomber_50", "name": "Gỡ ngòi", "desc": "Hạ 50 Quỷ bộc", "stat": "k_bomber", "need": 50, "gold": 150},
	{"id": "diver_100", "name": "Vớt ma da", "desc": "Hạ 100 Ma da", "stat": "k_diver", "need": 100, "gold": 150},
	{"id": "jiangshi_100", "name": "Dán bùa", "desc": "Hạ 100 Cương thi", "stat": "k_jiangshi", "need": 100, "gold": 150},
	{"id": "events_5", "name": "Đêm nhiều chuyện lạ", "desc": "Trải qua 5 sự kiện giữa trận", "stat": "events_seen", "need": 5, "gold": 150, "char": "ngu_phu"},
	{"id": "procession_30", "name": "Cướp lộc rước ma", "desc": "Hạ 30 Ma rước đèn", "stat": "k_procession", "need": 30, "gold": 200},
	{"id": "level_50", "name": "Tu thành chính quả", "desc": "Đạt cấp 50 trong một trận", "stat": "best_level", "need": 50, "gold": 400},
	{"id": "gold_1000", "name": "Phú hộ", "desc": "Mang về tổng cộng 1000 vàng", "stat": "gold_earned", "need": 1000, "gold": 200},
]

# Độ khó chọn ở menu: nhân máu / sát thương quái và vàng nhặt được
const DIFFICULTIES := [
	{"name": "Dễ", "hp": 0.7, "dmg": 0.7, "gold": 0.8, "color": Color(0.5, 1.0, 0.6)},
	{"name": "Thường", "hp": 1.0, "dmg": 1.0, "gold": 1.0, "color": Color(1.0, 0.95, 0.85)},
	{"name": "Khó", "hp": 1.4, "dmg": 1.3, "gold": 1.5, "color": Color(1.0, 0.65, 0.3)},
	{"name": "Ác mộng", "hp": 2.0, "dmg": 1.7, "gold": 2.2, "color": Color(1.0, 0.35, 0.35)},
]
# Món chỉ xuất hiện trong trận sau khi mua "Mở khóa" ở cửa hàng
const SHOP_UNLOCKS := ["hat", "mirror", "seal"]

# Nhân vật: chỉ số cộng thêm + vũ khí khởi đầu. Không có "unlock" thì mở sẵn.
# Bảng điểm Vô tận: giữ 10 lượt cao nhất. Trả về hạng (0 = nhất) hoặc -1 nếu không lọt
static func endless_scores() -> Array:
	_ensure()
	if not data.has("endless"):
		data["endless"] = []
	return data["endless"]

static func add_endless_score(entry: Dictionary) -> int:
	var list := endless_scores()
	list.append(entry)
	list.sort_custom(func(a, b) -> bool: return int(a["score"]) > int(b["score"]))
	while list.size() > 10:
		list.pop_back()
	return list.find(entry)

const CHARACTERS := [
	{"id": "canh_dem", "name": "Người canh đêm", "color": Color(0.85, 0.9, 1.0),
		"desc": "Cân bằng, không mạnh không yếu.", "perks": "Bắt đầu với Bùa phóng", "start": ""},
	{"id": "thay_phap", "name": "Thầy pháp", "color": Color(0.55, 0.75, 1.0),
		"desc": "Giỏi phép, thân thể yếu.", "perks": "Hồi chiêu -15%  •  Máu tối đa -20  •  Có sẵn Sấm sét",
		"start": "lightning", "unlock": "wave_5"},
	{"id": "vo_su", "name": "Võ sư", "color": Color(1.0, 0.55, 0.35),
		"desc": "Trâu bò, đánh gần.", "perks": "Máu tối đa +40  •  Giảm 10% sát thương nhận  •  Chạy chậm 5%  •  Có sẵn Gươm khí",
		"start": "sword", "unlock": "kills_1000"},
	{"id": "ba_dong", "name": "Bà đồng", "color": Color(0.85, 0.5, 1.0),
		"desc": "Được thần linh phù hộ.", "perks": "May mắn +30%  •  Phạm vi +10%  •  Sát thương -10%  •  Có sẵn Đèn lồng ma",
		"start": "orbit", "unlock": "win_1"},
	{"id": "thay_lang", "name": "Thầy lang", "color": Color(0.55, 0.95, 0.6),
		"desc": "Hiểu cây cỏ, rải sen trừ tà.", "perks": "Phạm vi +15%  •  Máu tối đa -10  •  Có sẵn Hoa sen",
		"start": "lotus", "unlock": "chest_10"},
	{"id": "ong_tu", "name": "Ông từ", "color": Color(1.0, 0.85, 0.5),
		"desc": "Giữ đền lâu năm, quen tiếng chuông.", "perks": "Hồi chiêu -10%  •  Có sẵn Chuông gió",
		"start": "windbell", "unlock": "boss_1"},
	{"id": "linh_canh", "name": "Lính canh", "color": Color(0.7, 0.7, 0.75),
		"desc": "Lính canh thành, giáp dày, bắn nỏ giỏi.", "perks": "Giảm 15% sát thương nhận  •  Chạy chậm 5%  •  Có sẵn Nỏ thần",
		"start": "crossbow", "unlock": "elite_25"},
	{"id": "ngu_phu", "name": "Ngư phủ", "color": Color(0.45, 0.65, 0.75),
		"desc": "Quen sông nước, thổi tù và gọi bạn chài.", "perks": "Tốc chạy +10%  •  Nam châm +30%  •  Máu tối đa -10  •  Có sẵn Tù và",
		"start": "conch", "unlock": "events_5"},
	{"id": "muc_dong", "name": "Mục đồng", "color": Color(0.75, 0.6, 0.35),
		"desc": "Cậu bé chăn trâu lanh lợi, chơi quay giỏi nhất xóm.", "perks": "Kinh nghiệm +15%  •  May mắn +10%  •  Máu tối đa -15  •  Có sẵn Con quay",
		"start": "top", "unlock": "boss_fox"},
]

static var data: Dictionary = {}
# Thành tích vừa đạt, hud.gd lấy ra để hiện thông báo
static var pending_achievements: Array = []
# Thành tích đạt được trong trận hiện tại (màn kết thúc hiển thị)
static var run_achievements: Array = []
static var loaded: bool = false

static func _ensure() -> void:
	if loaded:
		return
	loaded = true
	data = _empty()
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				data.merge(parsed, true)
	# Thành tích đã đủ điều kiện từ bản lưu cũ thì ghi nhận luôn, không hiện thông báo
	for a: Dictionary in ACHIEVEMENTS:
		if not data["achievements"].has(a["id"]) and get_stat(a["stat"]) >= a["need"]:
			data["achievements"].append(a["id"])

static func get_stat(stat: String) -> int:
	_ensure()
	return int(data["stats"].get(stat, 0))

# Các hàm add_stat / set_max trả về danh sách id vừa được mở khóa (thường là rỗng)
static func add_stat(stat: String, amount: int = 1) -> Array:
	_ensure()
	data["stats"][stat] = get_stat(stat) + amount
	return _check_unlocks()

# Ghi kỷ lục: chỉ ghi khi giá trị mới lớn hơn
static func set_max(stat: String, value: int) -> Array:
	_ensure()
	if value > get_stat(stat):
		data["stats"][stat] = value
	return _check_unlocks()

static func is_unlocked(id: String) -> bool:
	_ensure()
	if SHOP_UNLOCKS.has(id):
		return Shop.level_of("unlock_" + id) > 0
	return not UNLOCKS.has(id) or data["unlocked"].has(id)

static func _check_unlocks() -> Array:
	var newly: Array = []
	for id: String in UNLOCKS:
		if data["unlocked"].has(id):
			continue
		var u: Dictionary = UNLOCKS[id]
		if get_stat(u["stat"]) >= u["need"]:
			data["unlocked"].append(id)
			newly.append(id)
	var got_achievement := false
	for a: Dictionary in ACHIEVEMENTS:
		if data["achievements"].has(a["id"]):
			continue
		if int(data["stats"].get(a["stat"], 0)) >= a["need"]:
			data["achievements"].append(a["id"])
			data["stats"]["gold"] = int(data["stats"].get("gold", 0)) + int(a.get("gold", 0))
			pending_achievements.append(a)
			run_achievements.append(a)
			got_achievement = true
	if not newly.is_empty() or got_achievement:
		save()   # mở khóa là việc quan trọng, ghi file ngay
	return newly

static func _empty() -> Dictionary:
	return {"stats": {}, "unlocked": [], "achievements": [], "seen": [], "settings": {}, "character": "canh_dem"}

# ---------- Thành tích ----------

static func has_achievement(id: String) -> bool:
	_ensure()
	return data["achievements"].has(id)

static func achievement_progress(a: Dictionary) -> int:
	return mini(get_stat(a["stat"]), a["need"])

# ---------- Bộ sưu tập: món đã từng nhặt ----------

static func mark_seen(id: String) -> void:
	_ensure()
	if not data["seen"].has(id):
		data["seen"].append(id)

static func is_seen(id: String) -> bool:
	_ensure()
	return data["seen"].has(id)

# ---------- Nhân vật ----------

static func get_character(id: String) -> Dictionary:
	for c: Dictionary in CHARACTERS:
		if c["id"] == id:
			return c
	return CHARACTERS[0]

static func is_character_unlocked(c: Dictionary) -> bool:
	return not c.has("unlock") or has_achievement(c["unlock"])

static func selected_character() -> Dictionary:
	_ensure()
	var c := get_character(str(data.get("character", "canh_dem")))
	return c if is_character_unlocked(c) else CHARACTERS[0]

static func select_character(id: String) -> void:
	_ensure()
	data["character"] = id
	save()

static func difficulty_index() -> int:
	return clampi(int(get_setting("difficulty", 1)), 0, DIFFICULTIES.size() - 1)

# Ghi nhận thắng với nhân vật này, cập nhật chỉ số "chars_won" cho thành tích
static func record_char_win(id: String) -> void:
	_ensure()
	if not data.has("won_chars"):
		data["won_chars"] = []
	if not data["won_chars"].has(id):
		data["won_chars"].append(id)
	set_max("chars_won", data["won_chars"].size())

# ---------- Bản đồ ----------

static func has_won_map(id: String) -> bool:
	_ensure()
	return data.get("won_maps", []).has(id)

static func record_map_win(id: String) -> void:
	_ensure()
	if not data.has("won_maps"):
		data["won_maps"] = []
	if not data["won_maps"].has(id):
		data["won_maps"].append(id)
	set_max("maps_won", data["won_maps"].size())
	set_max("win_" + id, 1)

# ---------- Cài đặt ----------

static func get_setting(key: String, default_value: Variant) -> Variant:
	_ensure()
	return data["settings"].get(key, default_value)

static func set_setting(key: String, value: Variant) -> void:
	_ensure()
	data["settings"][key] = value

static func save() -> void:
	_ensure()
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

# Hai hàm dưới dành cho menu debug
static func unlock_all() -> void:
	_ensure()
	for id: String in UNLOCKS:
		if not data["unlocked"].has(id):
			data["unlocked"].append(id)
	for a: Dictionary in ACHIEVEMENTS:
		if not data["achievements"].has(a["id"]):
			data["achievements"].append(a["id"])
	for m: Dictionary in Maps.LIST:
		record_map_win(m["id"])
	save()

static func reset() -> void:
	loaded = true
	var keep: Dictionary = data.get("settings", {})   # xóa tiến độ nhưng giữ cài đặt
	data = _empty()
	data["settings"] = keep
	save()
