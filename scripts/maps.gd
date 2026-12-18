class_name Maps
extends RefCounted

# Các bản đồ: thông số sinh địa hình, cảnh vật, màu đêm, loại quái hay gặp, trùm mở màn.
# Thắng bản trước thì mở bản sau. world_gen.apply_map() và Graphics.apply() đọc từ đây.
#   water / rock: ngưỡng noise (water thấp = nhiều hồ, rock cao = nhiều đá)
#   props: trọng số cảnh vật (thiếu loại nào thì dùng trọng số mặc định của world_gen.PROPS)
#   enemies: nhân trọng số xuất hiện theo tên quái; first_boss: trùm đầu tiên của trận
const LIST := [
	{"id": "lang", "name": "Làng ven sông",
		"desc": "Làng quê yên ả bên sông, hồ nhỏ và bãi đá rải rác. Nơi người canh đêm bắt đầu.",
		"water": 0.32, "rock": -0.45, "obstacles": 300, "props": {},
		"ground": Color(0.27, 0.35, 0.22), "fog": Color(0.12, 0.14, 0.24), "fog_density": 0.012,
		"ambient": Color(0.42, 0.48, 0.68), "bg": Color(0.03, 0.035, 0.07),
		"enemies": {}, "first_boss": "Ma Chúa", "music": "battle"},
	{"id": "tha_ma", "name": "Bãi tha ma",
		"desc": "Nghĩa địa cũ đầy mộ đất và đèn lửa ma, sương xám dày. Cương thi và Ma gương lảng vảng khắp nơi.",
		"water": 0.55, "rock": -0.32, "obstacles": 380,
		"props": {"pine": 8.0, "bamboo": 4.0, "banyan": 10.0, "rock": 14.0, "grave": 45.0, "haystack": 0.0,
			"lantern": 14.0, "shrine": 6.0, "well": 1.0},
		"ground": Color(0.25, 0.27, 0.23), "fog": Color(0.2, 0.22, 0.24), "fog_density": 0.022,
		"ambient": Color(0.45, 0.5, 0.55), "bg": Color(0.04, 0.045, 0.05),
		"enemies": {"Cương thi": 2.5, "Ma gương": 2.0, "Ma thường": 1.3, "Ma da": 0.4, "Trâu ma": 0.6},
		"first_boss": "Hồ ly chín đuôi", "music": "battle_tha_ma"},
	{"id": "dam_lay", "name": "Đầm lầy sen",
		"desc": "Đầm nước mênh mông, sen nở khắp nơi, lối đi quanh co giữa các hồ. Ma da rình dưới nước.",
		"water": 0.08, "rock": -0.75, "obstacles": 220,
		"props": {"pine": 5.0, "bamboo": 30.0, "banyan": 12.0, "rock": 6.0, "grave": 5.0, "haystack": 4.0,
			"lantern": 6.0, "shrine": 3.0, "well": 0.0},
		"ground": Color(0.21, 0.3, 0.2), "fog": Color(0.09, 0.17, 0.19), "fog_density": 0.017,
		"ambient": Color(0.38, 0.52, 0.6), "bg": Color(0.02, 0.045, 0.06),
		"enemies": {"Ma da": 3.0, "Ma trơi": 1.5, "Ma lửa": 0.6, "Trâu ma": 0.7}, "lotus": 0.35,
		"first_boss": "Thủy quái", "music": "battle_dam_lay"},
]

# Nhạc trận của bản đồ đang chơi
static func battle_track(tree: SceneTree) -> String:
	var s := tree.current_scene
	if s != null and "world" in s and s.world != null:
		return String(s.world.map.get("music", "battle"))
	return "battle"

static func get_map(id: String) -> Dictionary:
	for m: Dictionary in LIST:
		if m["id"] == id:
			return m
	return LIST[0]

static func index_of(id: String) -> int:
	for i in LIST.size():
		if LIST[i]["id"] == id:
			return i
	return 0

# Bản đầu luôn mở; bản sau mở khi đã thắng bản ngay trước nó
static func is_unlocked(id: String) -> bool:
	var i := index_of(id)
	return i == 0 or SaveData.has_won_map(LIST[i - 1]["id"])

static func selected() -> Dictionary:
	var m := get_map(str(SaveData.get_setting("map", "lang")))
	return m if is_unlocked(m["id"]) else LIST[0]
