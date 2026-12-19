extends CharacterBody3D

signal xp_changed(current: int, needed: int, level: int)
signal health_changed(current: float, maximum: float)
signal leveled_up
signal died
signal abilities_changed
signal gold_changed(amount: int)

const GENERIC_UPGRADES := [
	{"id": "damage", "name": "Sát thương +25%", "desc": "Tăng sát thương của mọi vũ khí", "max": 8},
	{"id": "speed", "name": "Tốc độ +10%", "desc": "Chạy nhanh hơn", "max": 5},
	{"id": "max_hp", "name": "Máu tối đa +20", "desc": "Đồng thời hồi 20 máu", "max": 6},
	{"id": "heal", "name": "Hồi máu", "desc": "Hồi 20 máu ngay lập tức", "slot": false},
	{"id": "magnet", "name": "Nam châm +40%", "desc": "Hút kinh nghiệm từ xa hơn", "max": 5},
	{"id": "amount", "name": "Bùa nhân bản", "desc": "Số lượng +1: thêm đạn, đèn lồng, tia sét, phi tiêu, nhát chém, vòng vôi", "max": 3},
	{"id": "armor", "name": "Giáp vải", "desc": "Giảm 6% sát thương nhận vào (tổng giảm tối đa 50%)", "max": 5},
	{"id": "regen", "name": "Hồi phục", "desc": "Hồi 0.2 máu mỗi giây", "max": 4},
	{"id": "crit", "name": "Mắt tinh", "desc": "+8% tỉ lệ chí mạng (chí mạng gấp đôi sát thương)", "max": 8},
	{"id": "soul_feast", "name": "Ăn hồn", "desc": "Cứ 30 lần hạ quái thì hồi 3 máu", "max": 3},
	{"id": "lifesteal", "name": "Hút máu", "desc": "Hồi máu bằng 0.2% sát thương gây ra (tổng tối đa 0.6%)", "max": 3},
	{"id": "xp_gain", "name": "Học nhanh", "desc": "Nhận thêm 15% kinh nghiệm", "max": 6},
	{"id": "area", "name": "Hương trầm", "desc": "Phạm vi +10%: đạn, vòng lửa, đèn lồng, nhát chém, sét, trống, vôi, chuông to hơn", "max": 5},
	{"id": "duration", "name": "Nến thờ", "desc": "Hiệu lực +12%: khiên, vòng vôi, phi tiêu, bùa phóng tồn tại lâu hơn", "max": 5},
	{"id": "proj_speed", "name": "Lông gà trống", "desc": "Tốc độ đạn +12%: bùa phóng, phi tiêu bay nhanh hơn, đèn lồng xoay nhanh hơn", "max": 5},
	{"id": "luck", "name": "Đồng xu may", "desc": "May mắn +10%: dễ có lựa chọn thứ 4, rương nhiều món hơn", "max": 5},
	{"id": "cooldown", "name": "Tĩnh tâm", "desc": "Hồi chiêu -5% cho mọi vũ khí và kỹ năng (tổng tối đa -30%)", "max": 4},
	{"id": "revive", "name": "Bùa hộ mệnh", "desc": "Hồi sinh một lần với 50% máu", "max": 1},
	{"id": "greed", "name": "Túi gấm", "desc": "Nhặt thêm 15% vàng", "max": 5},
	{"id": "slayer", "name": "Kiếm trừ tà", "desc": "+20% sát thương lên tinh anh và boss", "max": 5},
	{"id": "thorns", "name": "Gai mây", "desc": "Quái chạm vào bạn bị phản 12 sát thương mỗi cấp", "max": 5},
	{"id": "dodge", "name": "Áo tơi", "desc": "+4% tỉ lệ né hoàn toàn một đòn", "max": 4},
	{"id": "sandals", "name": "Dép mo", "desc": "Lướt hồi chiêu nhanh hơn 6%, tốc chạy +4%", "max": 4},
	{"id": "kite", "name": "Diều sáo", "desc": "Tầm hút kinh nghiệm +15%, tốc chạy +4%", "max": 4},
	{"id": "bia_da", "name": "Bia đá", "desc": "Giảm 3% sát thương nhận vào", "max": 4},
	{"id": "kiem_dao", "name": "Kiếm gỗ đào", "desc": "Sát thương +8%", "max": 4},
	{"id": "chuoi_hat", "name": "Chuỗi hạt", "desc": "Phạm vi +6%", "max": 4},
	{"id": "an_tin", "name": "Ấn tín", "desc": "Hiệu lực +8%: hiệu ứng tồn tại lâu hơn", "max": 4},
	{"id": "tough", "name": "Da đồng", "desc": "Sau khi bị đánh, bất tử lâu hơn 0.1 giây", "max": 4},
	{"id": "ong_tien", "name": "Ống tiền tre", "desc": "Nhặt thêm 10% vàng, may mắn +5%", "max": 4},
	{"id": "khan_ran", "name": "Khăn rằn", "desc": "Tốc chạy +5%, né đòn +2%", "max": 4},
	{"id": "nghe", "name": "Củ nghệ", "desc": "Hồi 0.1 máu mỗi giây, máu tối đa +8", "max": 4},
	{"id": "sung_trau", "name": "Sừng trâu", "desc": "Sát thương +6%, giảm 2% sát thương nhận", "max": 4},
	{"id": "hat_sen", "name": "Hạt sen", "desc": "Hồi chiêu -3% (tính vào trần -30%), kinh nghiệm +5%", "max": 4},
	{"id": "bua_sai", "name": "Bùa sai khiến", "desc": "Lính triệu hồi mạnh hơn 12%, tồn tại lâu hơn 10%", "max": 4},
	{"id": "nhang_th", "name": "Nhang triệu hồi", "desc": "Cấp 2 và cấp 4: thêm 1 lính cho mọi vũ khí triệu hồi; lính mạnh hơn 5%", "max": 4},
	{"id": "vong_bac", "name": "Vòng bạc", "desc": "+10% sát thương lên tinh anh và trùm, giảm 2% sát thương nhận", "max": 4},
	# Vật phẩm đánh đổi (5e): không chiếm ô, mỗi món lấy 1 lần, có cái giá. Xuất hiện từ cấp 5.
	{"id": "dog_blood", "name": "Máu chó mực", "desc": "Được: +30% sát thương lên tinh anh, boss  •  Mất: -15% máu tối đa", "max": 1, "slot": false, "tradeoff": true},
	{"id": "effigy", "name": "Hình nhân thế mạng", "desc": "Được: +25% kinh nghiệm  •  Mất: +15% Lời nguyền (quái mạnh hơn)", "max": 1, "slot": false, "tradeoff": true},
	{"id": "ngai", "name": "Bùa ngải", "desc": "Được: +1% hút máu (vượt giới hạn)  •  Mất: Hồi phục về 0 vĩnh viễn, quái khỏe hơn 25%", "max": 1, "slot": false, "tradeoff": true},
	{"id": "garlic", "name": "Tỏi treo cửa", "desc": "Được: giảm 20% sát thương nhận  •  Mất: -10% tốc chạy", "max": 1, "slot": false, "tradeoff": true},
	{"id": "wood_bell", "name": "Mõ gỗ", "desc": "Được: -12% hồi chiêu  •  Mất: -10% sát thương", "max": 1, "slot": false, "tradeoff": true},
	{"id": "joss", "name": "Vàng mã", "desc": "Được: +30% nam châm, +20% may mắn  •  Mất: -20% máu tối đa", "max": 1, "slot": false, "tradeoff": true},
]

# Biểu tượng (tạm dùng emoji) cho HUD, thẻ lên cấp, bộ sưu tập. Id lạ thì dùng ICON_DEFAULT.
const ICONS := {
	"talisman": "📜", "orbit": "🏮", "aura": "🔥", "lightning": "⚡", "sword": "🗡", "drum": "🥁",
	"dart": "🎋", "lime": "🧂", "hat": "👒", "mirror": "🪞",
	"firecracker": "🧨", "whip": "🌿", "stamp": "🔨", "holywater": "💧", "clone": "👤",
	"dash": "💨", "nova": "🔔", "shield": "🛡", "soul": "👻", "seal": "🧿",
	"damage": "💪", "speed": "👟", "max_hp": "❤", "heal": "💊", "magnet": "🧲", "amount": "📑",
	"armor": "🥋", "regen": "💚", "crit": "🎯", "lifesteal": "🩸", "soul_feast": "👻", "xp_gain": "📖", "area": "🌀",
	"duration": "🕯", "proj_speed": "🪶", "luck": "🪙", "cooldown": "🧘", "revive": "🧧", "greed": "👛",
	"sandals": "🩴", "bia_da": "🪨", "kiem_dao": "🍑", "chuoi_hat": "📿", "an_tin": "🧧",
	"brush": "🖌", "dragon": "🐉", "staff": "🎍", "sickle": "🌾", "dragonform": "🐲", "trap": "🪤", "kite": "🪁", "crossbow": "🏹", "fan": "🪭", "lotus": "🪷", "windbell": "🎐", "candle": "🕯", "urn": "⚱",
	"slayer": "⚔", "tough": "🗿", "thorns": "🌵", "dodge": "🧥", "gold_bag": "💰",
	"rice": "🍚", "conch": "🐚", "top": "🪀", "spike": "🎋", "gong": "🪘", "incense": "🧧",
	"danbau": "🪕", "net": "🕸", "flail": "⛓", "paper": "🎎", "stonedog": "🐕", "crows": "🐦", "earthgod": "🧓", "ghostarmy": "🗡", "bua_sai": "📜", "nhang_th": "🪔",
	"ong_tien": "🎍", "khan_ran": "🧣", "nghe": "🫚", "sung_trau": "🐃", "hat_sen": "🌰", "vong_bac": "💍",
	"dog_blood": "🐕", "effigy": "🎎", "ngai": "🌿", "garlic": "🧄", "wood_bell": "🪵", "joss": "💴",
}
const ICON_DEFAULT := "✨"

# "new_orbit", "upgrade_orbit", "evo_orbit" đều trả về biểu tượng của "orbit"
static func icon(id: String) -> String:
	for prefix in ["new_", "upgrade_", "evo_"]:
		if id.begins_with(prefix):
			id = id.trim_prefix(prefix)
	return ICONS.get(id, ICON_DEFAULT)

# Nhãn vũ khí và thưởng bộ (5e): có 2 / 3 / 4 vũ khí cùng nhãn thì nhận thưởng tăng dần
const WEAPON_TAGS := {
	"talisman": ["Bùa chú"],
	"orbit": ["Lửa", "Âm hồn"],
	"aura": ["Lửa"],
	"lightning": ["Lôi"],
	"drum": ["Lôi", "Thần linh"],
	"sword": ["Binh khí"],
	"dart": ["Binh khí", "Bùa chú"],
	"lime": ["Bùa chú", "Thủy"],
	"hat": ["Binh khí", "Thủy"],
	"mirror": ["Lửa", "Lôi"],
	"firecracker": ["Lửa", "Binh khí"],
	"whip": ["Binh khí", "Mộc"],
	"stamp": ["Thần linh", "Bùa chú"],
	"crossbow": ["Binh khí", "Thần linh"],
	"fan": ["Thủy", "Thần linh"],
	"lotus": ["Thủy", "Mộc"],
	"brush": ["Bùa chú", "Mộc"],
	"dragon": ["Lửa", "Thủy", "Triệu hồi"],
	"paper": ["Triệu hồi", "Bùa chú"],
	"stonedog": ["Triệu hồi", "Thần linh"],
	"crows": ["Triệu hồi", "Âm hồn"],
	"danbau": ["Âm hồn", "Mộc"],
	"net": ["Thủy", "Binh khí"],
	"flail": ["Binh khí", "Lôi"],
	"earthgod": ["Triệu hồi", "Thần linh"],
	"ghostarmy": ["Triệu hồi", "Âm hồn"],
	"staff": ["Mộc", "Binh khí"],
	"sickle": ["Binh khí", "Mộc"],
	"dragonform": ["Lửa", "Thủy"],
	"trap": ["Mộc", "Binh khí"],
	"windbell": ["Âm hồn", "Thần linh"],
	"candle": ["Âm hồn", "Lửa"],
	"urn": ["Âm hồn", "Bùa chú"],
	"rice": ["Bùa chú", "Thần linh"],
	"conch": ["Lôi", "Thủy"],
	"top": ["Binh khí", "Mộc"],
	"spike": ["Mộc", "Binh khí"],
	"gong": ["Lôi", "Thần linh"],
	"incense": ["Âm hồn", "Thần linh"],
	# Kỹ năng chủ động cũng có tộc
	"dash": ["Lửa"],
	"nova": ["Thần linh", "Lôi"],
	"shield": ["Thần linh"],
	"seal": ["Bùa chú", "Thủy"],
	"soul": ["Âm hồn"],
	"holywater": ["Thủy", "Thần linh"],
	"clone": ["Âm hồn", "Lôi"],
}
const MAX_LIFESTEAL := 0.006
const MIN_DMG_TAKEN := 0.5   # giáp/giảm sát thương cộng lại tối đa 50%
const MIN_CD_MULT := 0.7   # tổng giảm hồi chiêu tối đa 30% (gồm cả bộ Pháp sư, Dép mo)

# Độ hiếm của lá bị động (5e): [tên, màu, cấp tối thiểu, tăng mỗi cấp, trần, hệ số giá trị]
const RARITIES := [
	["Huyền thoại", Color(1.0, 0.8, 0.25), 15, 0.003, 0.08, 4.0],
	["Quý", Color(0.75, 0.45, 1.0), 8, 0.015, 0.25, 3.0],
	["Hiếm", Color(0.35, 0.65, 1.0), 3, 0.04, 0.5, 2.0],
]

# Tiến hóa (giai đoạn 5c): vũ khí cấp tối đa + đang có món bị động cặp đôi, rồi mở rương.
# "talisman" là Bùa phóng (vũ khí có sẵn, không có cấp): cần Bùa nhân bản cấp tối đa.
const EVOLUTIONS := {
	"talisman": {"passive": "amount", "name": "Thiên Bùa Vạn Tiễn", "desc": "Bắn nhanh gấp rưỡi, thêm 2 viên, sát thương x1.5"},
	"orbit": {"passive": "duration", "name": "Hồn Đăng", "desc": "Thêm 2 đèn, sát thương x2, quỹ đạo rộng hơn"},
	"aura": {"passive": "regen", "name": "Hỏa Ngục Thiêng", "desc": "Sát thương x2, vòng lửa rộng thêm 40%"},
	"lightning": {"passive": "area", "name": "Lôi Thần", "desc": "Thêm 3 tia sét, sát thương x1.2, đánh nhanh hơn"},
	"sword": {"passive": "crit", "name": "Thần Kiếm", "desc": "Chém hai phía, sát thương x1.3, tầm chém +30%"},
	"drum": {"passive": "armor", "name": "Trống Sấm Đông Sơn", "desc": "Sát thương x2, đẩy mạnh hơn, đánh nhanh hơn"},
	"dart": {"passive": "proj_speed", "name": "Mưa Tên Tre", "desc": "Thêm 3 phi tiêu, xuyên thêm 5 quái, sát thương x2.5"},
	"hat": {"passive": "speed", "name": "Nón Thần Gió", "desc": "Thêm 2 nón, sát thương x1.8, bay xa thêm 3m"},
	"firecracker": {"passive": "cooldown", "name": "Pháo Đại Tết", "desc": "Thêm 3 quả pháo, nổ rộng hơn 30%"},
	"whip": {"passive": "lifesteal", "name": "Roi Rồng Mây", "desc": "Sát thương x3, roi dài thêm 30%, mỗi lần trúng hồi 0.2 máu"},
	"stamp": {"passive": "max_hp", "name": "Ấn Ngọc Hoàng", "desc": "Thêm 2 ấn, sát thương x2, choáng lâu 1.5 giây"},
	"holywater": {"passive": "tough", "name": "Mưa Cam Lộ", "desc": "Vùng mưa rộng hơn 30%, sát thương x1.5, đứng trong mưa được hồi máu"},
	"clone": {"passive": "dodge", "name": "Bách Quỷ Hộ Thân", "desc": "Thêm 1 phân thân, tồn tại lâu thêm 4 giây, sát thương x1.5"},
	"mirror": {"passive": "luck", "name": "Bát Quái Chiếu Yêu", "desc": "Thêm 2 tia, sát thương x2, tia dài thêm 2m"},
	"lime": {"passive": "slayer", "name": "Vôi Trừ Tà", "desc": "Thêm 2 vòng vôi, sát thương x1.3, rộng và lâu hơn"},
	"brush": {"passive": "chuoi_hat", "name": "Bút Thần Trạng Nguyên", "desc": "Mực vàng: thêm 1 vòng ấn, quái bị dấu nhận +40% sát thương, sát thương x1.5"},
	"dragon": {"passive": "an_tin", "name": "Rồng Thiêng Thăng Long", "desc": "Rồng dài thêm 6 đốt, sát thương x1.6"},
	"staff": {"passive": "bia_da", "name": "Gậy Tre Thánh Gióng", "desc": "Sát thương x2, đâm xa hơn 30%, mỗi nhát đâm thêm 1 mũi"},
	"sickle": {"passive": "kiem_dao", "name": "Liềm Trăng Khuyết", "desc": "Thêm 2 liềm, sát thương x1.8, xoắn xa hơn"},
	"crossbow": {"passive": "damage", "name": "Nỏ Thần Kim Quy", "desc": "Thêm 3 mũi tên tỏa quạt, sát thương x1.5"},
	"fan": {"passive": "magnet", "name": "Quạt Tiên", "desc": "Gió thổi khắp xung quanh, sát thương x2, đẩy mạnh hơn"},
	"lotus": {"passive": "xp_gain", "name": "Sen Ngàn Cánh", "desc": "Thêm 1 hoa, mỗi lần nở 14 cánh, hồi máu gấp đôi, sát thương x1.5"},
	"windbell": {"passive": "thorns", "name": "Chuông Gọi Hồn", "desc": "Hai luồng hồn cùng lúc, nảy thêm 3 quái, sát thương x1.4"},
	"candle": {"passive": "greed", "name": "Nến Vạn Hồn", "desc": "Thêm 3 đốm lửa ma, sát thương x1.5"},
	"rice": {"passive": "ong_tien", "name": "Gạo Nếp Thần", "desc": "Vãi thêm 3 nhúm, nổ làm chậm quái, sát thương x1.8"},
	"conch": {"passive": "sung_trau", "name": "Tù Và Gọi Gió", "desc": "Thổi cùng lúc 3 hướng, sát thương x1.6, xa thêm 3m"},
	"paper": {"passive": "bua_sai", "name": "Thiên Binh Giấy", "desc": "Thêm 2 hình nhân cầm giáo vàng, sát thương x1.8"},
	"stonedog": {"passive": "nhang_th", "name": "Nghê Đá Thần", "desc": "Cắn lan ra xung quanh, choáng lâu hơn, thêm 1 con"},
	"danbau": {"passive": "proj_speed", "name": "Đàn Bầu Ngân Vạn Dặm", "desc": "Gảy thêm 2 sóng, tiếng vang mạnh bằng đòn chính và rộng hơn"},
	"net": {"passive": "area", "name": "Lưới Trời Lồng Lộng", "desc": "Thêm 1 lưới, lưới rộng hơn, siết xong quái còn choáng, sát thương x1.8"},
	"flail": {"passive": "sandals", "name": "Chùy Sấm Đồng Cổ", "desc": "Thêm 1 quả chùy, chùy to hơn, xích dài hơn, sát thương x1.8"},
	"crows": {"passive": "crit", "name": "Quạ Lửa", "desc": "Thêm 2 quạ lửa, mổ làm quái cháy, sát thương x2"},
	"earthgod": {"passive": "armor", "name": "Thổ Địa Hộ Làng", "desc": "Sát thương x2, dậm rộng thêm 2m, ở lại thêm 4 giây"},
	"ghostarmy": {"passive": "duration", "name": "Âm Binh Thiên Lôi", "desc": "Thêm 3 âm binh, càn xa hơn, sát thương x2"},
	"top": {"passive": "khan_ran", "name": "Con Quay Gió Lốc", "desc": "Thêm 2 con quay to hơn, sát thương x1.7"},
	"spike": {"passive": "nghe", "name": "Trận Chông Bát Quái", "desc": "Chông mọc 4 hướng, dài thêm 3 cọc, sát thương x1.5"},
	"gong": {"passive": "hat_sen", "name": "Chiêng Thần Đông Sơn", "desc": "Sát thương x2, rộng thêm 3m, đẩy bật quái"},
	"incense": {"passive": "vong_bac", "name": "Hương Trầm Ngũ Phúc", "desc": "Khói rộng thêm 2m, sát thương x2, hồi máu gấp đôi"},
	"urn": {"passive": "revive", "name": "Hũ Thất Tinh", "desc": "Mỗi lần mở hũ thêm 1 vòng hồn, sát thương x2"},
}

# Gồm cả vũ khí (kind = "weapon") và kỹ năng chủ động (kind = "active").
# Mục nào có trong SaveData.UNLOCKS thì bị khóa cho tới khi đạt điều kiện.
const WEAPONS := {
	"orbit": {
		"name": "Đèn lồng ma", "kind": "weapon",
		"desc": "Đèn lồng xoay quanh bạn, đốt kẻ địch chạm vào",
		"script": preload("res://scripts/weapon_orbit.gd"),
	},
	"aura": {
		"name": "Lửa thiêng", "kind": "weapon",
		"desc": "Vòng lửa dưới chân, đốt mọi kẻ địch đến gần",
		"script": preload("res://scripts/weapon_aura.gd"),
	},
	"lightning": {
		"name": "Sấm sét", "kind": "weapon",
		"desc": "Gọi sét đánh xuống kẻ địch ngẫu nhiên quanh bạn",
		"script": preload("res://scripts/weapon_lightning.gd"),
	},
	"sword": {
		"name": "Gươm khí", "kind": "weapon",
		"desc": "Chém một nhát hình quạt vào kẻ địch gần nhất",
		"script": preload("res://scripts/weapon_sword.gd"),
	},
	"drum": {
		"name": "Trống đồng", "kind": "weapon",
		"desc": "Đánh trống theo nhịp, sóng âm gây sát thương và đẩy lùi quái xung quanh",
		"script": preload("res://scripts/weapon_drum.gd"),
	},
	"dart": {
		"name": "Phi tiêu tre", "kind": "weapon",
		"desc": "Ném phi tiêu theo hướng đang chạy, xuyên qua nhiều quái",
		"script": preload("res://scripts/weapon_dart.gd"),
	},
	"lime": {
		"name": "Rắc vôi", "kind": "weapon",
		"desc": "Rắc vòng vôi dưới chân quái, ma bước vào bị đốt liên tục",
		"script": preload("res://scripts/weapon_lime.gd"),
	},
	"dash": {
		"name": "Lướt", "kind": "active",
		"desc": "[Space] Lướt nhanh theo hướng đang đi, bất tử khi lướt",
		"script": preload("res://scripts/skill_dash.gd"),
	},
	"nova": {
		"name": "Chuông thiêng", "kind": "active",
		"desc": "[Q] Rung chuông: gây sát thương và đẩy lùi kẻ địch xung quanh",
		"script": preload("res://scripts/skill_nova.gd"),
	},
	"shield": {
		"name": "Khiên thiêng", "kind": "active",
		"desc": "[E] Miễn nhiễm sát thương trong vài giây",
		"script": preload("res://scripts/skill_shield.gd"),
	},
	"hat": {
		"name": "Nón lá", "kind": "weapon",
		"desc": "Ném nón lá xoay vào quái gần nhất, nón bay về tay, trúng cả lượt đi lẫn về",
		"script": preload("res://scripts/weapon_hat.gd"),
	},
	"mirror": {
		"name": "Gương bát quái", "kind": "weapon",
		"desc": "Tia sáng từ gương quét vòng quanh bạn, đốt quái nằm trên tia",
		"script": preload("res://scripts/weapon_mirror.gd"),
	},
	"firecracker": {
		"name": "Pháo tre", "kind": "weapon",
		"desc": "Ném pháo vào quái gần đó, pháo nổ lan và đẩy lùi quái",
		"script": preload("res://scripts/weapon_firecracker.gd"),
	},
	"whip": {
		"name": "Roi mây", "kind": "weapon",
		"desc": "Quất roi dài sang ngang, trúng mọi quái trên đường roi",
		"script": preload("res://scripts/weapon_whip.gd"),
	},
	"stamp": {
		"name": "Ấn đồng", "kind": "weapon",
		"desc": "Ấn đồng rơi từ trời xuống chỗ đông quái nhất, đập choáng quái",
		"script": preload("res://scripts/weapon_stamp.gd"),
	},
	"crossbow": {
		"name": "Nỏ thần", "kind": "weapon",
		"desc": "Bắn tên nặng vào quái gần nhất, tên xuyên qua mọi quái trên đường bay",
		"script": preload("res://scripts/weapon_crossbow.gd"),
	},
	"fan": {
		"name": "Quạt ba tiêu", "kind": "weapon",
		"desc": "Quạt luồng gió về hướng đang đi, đẩy lùi và làm chậm quái",
		"script": preload("res://scripts/weapon_fan.gd"),
	},
	"lotus": {
		"name": "Hoa sen", "kind": "weapon",
		"desc": "Thả nụ sen giữa đám quái, sen nở phóng cánh tỏa mọi hướng; đứng gần hoa được hồi máu",
		"script": preload("res://scripts/weapon_lotus.gd"),
	},
	"windbell": {
		"name": "Chuông gió", "kind": "weapon",
		"desc": "Tiếng chuông phóng luồng hồn nảy chuỗi từ quái này sang quái kế bên",
		"script": preload("res://scripts/weapon_windbell.gd"),
	},
	"candle": {
		"name": "Nến hồn", "kind": "weapon",
		"desc": "Thả đốm lửa ma tự bay đuổi theo quái, chạm là nổ",
		"script": preload("res://scripts/weapon_candle.gd"),
	},
	"urn": {
		"name": "Hũ hồn", "kind": "weapon",
		"desc": "Mở hũ thả vòng hồn lan rộng ra xung quanh, trúng mọi quái nó đi qua",
		"script": preload("res://scripts/weapon_urn.gd"),
	},
	"brush": {
		"name": "Bút lông thần", "kind": "weapon",
		"desc": "Vẽ vòng ấn mực lên chỗ quái đông, quái bị đóng dấu nhận thêm 25% sát thương từ mọi vũ khí",
		"script": preload("res://scripts/weapon_brush.gd"),
	},
	"dragon": {
		"name": "Rồng giấy", "kind": "weapon",
		"desc": "Rồng giấy nhiều đốt bay uốn lượn quanh bạn, đốt nào chạm quái cũng gây sát thương",
		"script": preload("res://scripts/weapon_dragon.gd"),
	},
	"staff": {
		"name": "Gậy trúc", "kind": "weapon",
		"desc": "Đâm liên hoàn 3 nhát thẳng về quái gần nhất, nhát sau xa hơn, nhát cuối làm choáng",
		"script": preload("res://scripts/weapon_staff.gd"),
	},
	"sickle": {
		"name": "Lưỡi liềm", "kind": "weapon",
		"desc": "Tung 3 lưỡi liềm xoắn ốc tỏa ra từ người, quái trúng bị chảy máu",
		"script": preload("res://scripts/weapon_sickle.gd"),
	},
	"dragonform": {
		"name": "Hóa rồng", "kind": "active",
		"desc": "[Z] Vài giây chạy nhanh, đánh mạnh, quái lại gần bị lửa rồng đốt",
		"script": preload("res://scripts/skill_dragonform.gd"),
	},
	"trap": {
		"name": "Bẫy tre", "kind": "active",
		"desc": "[G] Đặt bẫy quanh chỗ đứng, quái giẫm vào bị trói và mất máu",
		"script": preload("res://scripts/skill_trap.gd"),
	},
	"holywater": {
		"name": "Nước phép", "kind": "active",
		"desc": "[C] Mưa nước phép quanh chỗ đứng, đốt quái liên tục",
		"script": preload("res://scripts/skill_holywater.gd"),
	},
	"clone": {
		"name": "Phân thân", "kind": "active",
		"desc": "[V] Gọi bóng ma đồng minh bắn tia vào quái gần nhất",
		"script": preload("res://scripts/skill_clone.gd"),
	},
	"seal": {
		"name": "Bùa phong ấn", "kind": "active",
		"desc": "[F] Làm chậm 60% mọi quái xung quanh trong vài giây",
		"script": preload("res://scripts/skill_seal.gd"),
	},
	"rice": {
		"name": "Gạo muối", "kind": "weapon",
		"desc": "Vãi gạo muối thành nhúm trên đường quái tới, quái giẫm phải thì nổ lách tách",
		"script": preload("res://scripts/weapon_rice.gd"),
	},
	"conch": {
		"name": "Tù và", "kind": "weapon",
		"desc": "Thổi tù và, sóng âm hình nón lan xa về phía trước, đánh và đẩy bật quái",
		"script": preload("res://scripts/weapon_conch.gd"),
	},
	"paper": {
		"name": "Hình nhân giấy", "kind": "weapon",
		"desc": "[Triệu hồi] Gọi hình nhân giấy dán bùa chạy theo đánh quái gần nhất",
		"script": preload("res://scripts/weapon_paper.gd"),
	},
	"stonedog": {
		"name": "Chó đá giữ cổng", "kind": "weapon",
		"desc": "[Triệu hồi] Chó đá lao vào cắn, mỗi cú cắn làm quái choáng",
		"script": preload("res://scripts/weapon_stonedog.gd"),
	},
	"danbau": {
		"name": "Đàn bầu", "kind": "weapon",
		"desc": "Gảy sóng âm uốn lượn xuyên qua quái, chỗ trúng nửa giây sau ngân lại tiếng vang",
		"script": preload("res://scripts/weapon_danbau.gd"),
	},
	"net": {
		"name": "Lưới cá", "kind": "weapon",
		"desc": "Quăng lưới chụp chỗ quái đông, giữ chân và kéo dồn quái vào giữa rồi siết lại",
		"script": preload("res://scripts/weapon_net.gd"),
	},
	"flail": {
		"name": "Chùy xích", "kind": "weapon",
		"desc": "Chùy gai buộc xích văng quanh người theo quán tính, chạy càng nhanh càng văng xa, đánh càng đau",
		"script": preload("res://scripts/weapon_flail.gd"),
	},
	"crows": {
		"name": "Bầy quạ đen", "kind": "weapon",
		"desc": "[Triệu hồi] Bầy quạ lượn quanh bạn rồi bổ nhào mổ quái",
		"script": preload("res://scripts/weapon_crows.gd"),
	},
	"earthgod": {
		"name": "Gọi Thần Đất", "kind": "active",
		"desc": "[T] [Triệu hồi] Ông Địa hiện ra vài giây, dậm đất làm choáng quái xung quanh",
		"script": preload("res://scripts/skill_earthgod.gd"),
	},
	"ghostarmy": {
		"name": "Âm binh", "kind": "active",
		"desc": "[Y] [Triệu hồi] Một hàng âm binh cầm giáo càn quét theo hướng bạn chạy",
		"script": preload("res://scripts/skill_ghostarmy.gd"),
	},
	"top": {
		"name": "Con quay", "kind": "weapon",
		"desc": "Thả con quay gỗ xoáy trên đất, tự lao từ quái này sang quái khác",
		"script": preload("res://scripts/weapon_top.gd"),
	},
	"spike": {
		"name": "Chông tre", "kind": "weapon",
		"desc": "Chông tre trồi lên thành hàng tới chỗ quái, đâm và giữ chân quái",
		"script": preload("res://scripts/weapon_spike.gd"),
	},
	"gong": {
		"name": "Chiêng đồng", "kind": "active",
		"desc": "[X] Đánh chiêng: quái quanh bạn đứng sững vài giây và mất máu",
		"script": preload("res://scripts/skill_gong.gd"),
	},
	"incense": {
		"name": "Nén hương", "kind": "active",
		"desc": "[B] Cắm nén hương: khói hồi máu cho bạn, làm chậm và đốt quái trong vòng",
		"script": preload("res://scripts/skill_incense.gd"),
	},
	"soul": {
		"name": "Thu hồn", "kind": "active",
		"desc": "[R] Hút toàn bộ kinh nghiệm trên bản đồ về phía bạn",
		"script": preload("res://scripts/skill_soul.gd"),
	},
}

@export var speed: float = 6.0
@export var damage: float = 12.0
@export var attack_range: float = 15.0
@export var max_health: float = 120.0
@export var pickup_range: float = 5.0
@export var projectile_scene: PackedScene

var health: float
var xp: int = 0
var level: int = 1
var xp_to_next: int = 6
static var xp_base: float = 6.0     # kinh nghiệm cần cho cấp 2
static var xp_step: float = 4.0     # mỗi cấp cần thêm bấy nhiêu
static var xp_accel: float = 2.5    # từ cấp 10: cộng thêm × (cấp - 10)², cấp cao lên chậm hẳn
static var xp_accel_from: int = 10
var projectile_count: int = 1
var damage_mult: float = 1.0
var invuln_time: float = 0.0
var is_dead: bool = false
var kills: int = 0
var gold: int = 0              # vàng nhặt trong trận này, hết trận cộng vào ví
var gold_mult: float = 1.0
var slayer_mult: float = 1.0       # nhân sát thương lên tinh anh / boss
var extra_invuln: float = 0.0      # cộng vào thời gian bất tử sau khi trúng đòn
# Ô trang bị: vũ khí + kỹ năng chủ động dùng chung ô vũ khí (Bùa phóng chiếm sẵn 1 ô).
# Món bị động là nâng cấp chung có "slot" (mặc định true). Cửa hàng mở thêm ô, tối đa 10.
const MAX_SLOTS := 10
var weapon_slots: int = 5
var passive_slots: int = 5
var upgrade_counts: Dictionary = {}
var weapons: Dictionary = {}   # id -> node vũ khí / kỹ năng
var god_mode: bool = false

# Chỉ số mới
var damage_taken_mult: float = 1.0
var regen: float = 0.0
var crit_chance: float = 0.0
var crit_mult: float = 2.0
var lifesteal: float = 0.0
var soul_feast: float = 0.0   # Ăn hồn: máu hồi mỗi 30 lần hạ quái
var lifesteal_cap_bonus: float = 0.0   # Bùa ngải nâng giới hạn hút máu
var xp_gain_mult: float = 1.0
var cooldown_mult: float = 1.0
# ---- Chỉ số chung (giai đoạn 5a): mọi vũ khí và kỹ năng đọc qua các hàm bên dưới ----
var area_mult: float = 1.0          # Phạm vi
var summon_mult: float = 1.0        # sát thương lính triệu hồi
var summon_life: float = 1.0        # thời gian tồn tại của lính
var summon_bonus: int = 0           # thêm lính
var amount_bonus: int = 0           # Số lượng
var duration_mult: float = 1.0      # Hiệu lực
var proj_speed_mult: float = 1.0    # Tốc độ đạn
var luck: float = 0.0               # May mắn
var fire_interval: float = 0.8      # Bùa phóng: giây giữa các phát (trước khi nhân hồi chiêu)
# ---- Giai đoạn 5d: số lượt Đổi / Bỏ qua / Loại trên bảng lên cấp (mỗi trận) ----
var rerolls: int = 2
var skips: int = 2
var banishes: int = 2
var banished: Array = []   # id gốc của món bị loại (vd "lightning", "armor")
var talisman_evolved: bool = false
var talisman_on: bool = true   # nhân vật có vũ khí riêng thì không có Bùa phóng
var thorns: float = 0.0            # Gai mây: số cấp phản đòn
var dodge: float = 0.0             # Áo tơi: tỉ lệ né (tối đa 50%)
var curse: float = 0.0             # Lời nguyền: quái nhiều máu và đánh đau hơn
var no_regen: bool = false         # Bùa ngải: không bao giờ hồi phục được
var synergy: Synergy                # tộc hệ + bộ bị động
var thorns_mult: float = 1.0       # Bộ Hộ thân
var active_cd_mult: float = 1.0    # Bộ Pháp sư: hồi chiêu riêng của kỹ năng chủ động
var dash_cd_mult: float = 1.0      # Dép mo
var low_hp_bonus: bool = false     # Bộ Huyết mạch bậc 2
var still_bonus: bool = false      # Bộ Trấn thủ: đứng yên được +20% sát thương
var heal_mult: float = 1.0         # Âm khí cuối trận làm giảm hồi máu
var revives: int = 0

# Trạng thái chiến đấu
var shield_time: float = 0.0
var dash_timer: float = 0.0
var dash_vel := Vector3.ZERO
var normal_mask: int = 1
var last_move_dir := Vector3(0, 0, 1)
var hit_flash: float = 0.0
# Hoạt ảnh thủ tục cho mô hình: nhún khi chạy, nghiêng người, lắc hông, thở khi đứng, giật khi bắn / trúng đòn
static var anim_on: bool = true
var anim_t: float = 0.0
var anim_walk: float = 0.0
var anim_kick: float = 0.0   # bắn / vung vũ khí: phồng nhẹ
var blink_time: float = 0.0
var body_mat: StandardMaterial3D
var _heal_buffer: float = 0.0

# Thống kê sát thương
var total_dealt: float = 0.0
var total_taken: float = 0.0
var dps: float = 0.0
var _dps_acc: float = 0.0
var _dps_time: float = 0.0

@onready var shoot_timer: Timer = $ShootTimer
@onready var mesh: MeshInstance3D = $MeshInstance3D

static var ring_on: bool = true   # vòng sáng dưới chân (Cài đặt > Dễ nhìn)
var _ring: MeshInstance3D

# Vòng sáng vàng mờ dưới chân để luôn thấy mình giữa đám quái
func _make_ring() -> void:
	var m := TorusMesh.new()
	m.inner_radius = 0.62
	m.outer_radius = 0.74
	m.rings = 24
	m.ring_segments = 4
	_ring = MeshInstance3D.new()
	_ring.mesh = m
	_ring.material_override = Fx.glow_mat(Color(1.0, 0.8, 0.4), 1.2, 0.55, true)
	_ring.scale = Vector3(1, 0.05, 1)
	_ring.position.y = -0.92
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

func _ready() -> void:
	_make_ring.call_deferred()
	health = max_health
	collision_mask = 1 | 2 | 4   # va chạm: thân quái, hồ nước, vật cản
	normal_mask = collision_mask
	body_mat = StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.85, 0.9, 1.0)
	body_mat.emission_enabled = true
	body_mat.emission = Color(1.0, 0.25, 0.25)
	body_mat.emission_energy_multiplier = 0.0
	mesh.material_override = body_mat
	set_model(SaveData.selected_character()["id"])
	synergy = Synergy.new()
	synergy.player = self
	add_child(synergy)
	synergy.recompute()

func _physics_process(delta: float) -> void:
	invuln_time = maxf(invuln_time - delta, 0.0)
	shield_time = maxf(shield_time - delta, 0.0)
	hit_flash = maxf(hit_flash - delta, 0.0)
	blink_time = maxf(blink_time - delta, 0.0)
	if is_dead:
		return

	body_mat.emission_energy_multiplier = hit_flash / 0.25 * 2.0
	if model != null:
		_flash_mat.set_shader_parameter("amount", hit_flash / 0.25)
		if velocity.length_squared() > 0.5:   # quay mặt theo hướng chạy
			model.rotation.y = lerp_angle(model.rotation.y, atan2(last_move_dir.x, last_move_dir.z), minf(delta * 14.0, 1.0))
		if anim_on:
			_animate_model(delta)
	mesh.visible = blink_time <= 0.0 or int(blink_time * 25.0) % 2 == 0
	if _ring != null:
		_ring.visible = ring_on
		_ring.rotation.y += delta * 0.8

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir != Vector2.ZERO and dust_on:   # bụi đất tung sau gót khi chạy
		_dust_t -= delta
		if _dust_t <= 0.0:
			_dust_t = 0.22
			Fx.burst(get_tree().current_scene, global_position + Vector3(0, 0.1, 0) - last_move_dir * 0.3, Color(0.55, 0.5, 0.45, 0.6), 3, 0.18, 1.2, 0.45)
	if input_dir != Vector2.ZERO:
		last_move_dir = Vector3(input_dir.x, 0.0, input_dir.y).normalized()
	if dash_timer > 0.0:
		dash_timer -= delta
		velocity = dash_vel
		if dash_timer <= 0.0:
			collision_mask = normal_mask
	else:
		velocity.x = input_dir.x * speed
		velocity.z = input_dir.y * speed
	move_and_slide()

	# Hồi máu (regen + hút máu) gom lại để không phát tín hiệu mỗi khung hình
	if not no_regen:
		_heal_buffer += regen * delta
	if health >= max_health:
		_heal_buffer = 0.0
	elif _heal_buffer >= 0.3:
		heal(_heal_buffer)
		_heal_buffer = 0.0

	_dps_time += delta
	if _dps_time >= 2.0:
		dps = _dps_acc / _dps_time
		_dps_acc = 0.0
		_dps_time = 0.0

# ---------- Sát thương ----------

# Mọi vũ khí gây sát thương lên quái đều gọi hàm này (base đã nhân damage_mult)
# src = vũ khí gây sát thương (node, hoặc "talisman" / "thorns") để thống kê cuối trận
var damage_by: Dictionary = {}
func deal_damage(enemy: Node, base: float, src: Variant = null) -> void:
	if not is_instance_valid(enemy):
		return
	var crit := randf() < crit_chance
	var amount := base * (crit_mult if crit else 1.0)
	if enemy.get("is_elite") or enemy.get("is_boss"):
		amount *= slayer_mult
	if low_hp_bonus and health < max_health * 0.3:
		amount *= 1.3
	if still_bonus:
		amount *= 1.2
	if enemy.has_meta("ink_mark"):   # Bút lông: quái bị đóng dấu mực nhận thêm sát thương
		var mark: Array = enemy.get_meta("ink_mark")
		if Time.get_ticks_msec() < int(mark[0]):
			amount *= float(mark[1])
	enemy.take_damage(amount, crit)
	Fx.hit(get_tree().current_scene, (enemy as Node3D).global_position + Vector3(0, 0.5, 0), Color(1.0, 0.75, 0.4) if crit else Color(1.0, 0.95, 0.85))
	synergy.on_hit(enemy, amount, crit)
	if src != null:
		damage_by[src] = float(damage_by.get(src, 0.0)) + amount
	_heal_buffer += amount * minf(lifesteal, MAX_LIFESTEAL + lifesteal_cap_bonus)

func record_damage_dealt(amount: float) -> void:
	total_dealt += amount
	_dps_acc += amount

# source = quái gây đòn (để Gai mây phản lại), có thể null
func take_damage(amount: float, source: Node = null) -> void:
	if invuln_time > 0.0 or is_dead:
		return
	var scene := get_tree().current_scene
	if thorns > 0.0 and is_instance_valid(source) and source.is_in_group("enemy"):
		deal_damage(source, 12.0 * thorns * thorns_mult * damage_mult, "thorns")
	if dodge > 0.0 and randf() < dodge:   # Áo tơi: né hẳn đòn này
		invuln_time = 0.3
		Sound.play(get_tree(), "dodge")
		Fx.burst(scene, global_position + Vector3(0, 1.0, 0), Color(0.6, 0.9, 1.0), 6, 0.12, 4.0, 0.3)
		return

	if synergy.try_guard():   # Bộ Hộ thân: khiên chặn 1 đòn
		invuln_time = 0.3
		return

	if shield_time > 0.0:   # khiên chặn hoàn toàn
		invuln_time = 0.15
		Fx.burst(scene, global_position, Color(0.5, 0.8, 1.0), 6, 0.15, 5.0, 0.3)
		return

	amount *= maxf(damage_taken_mult, MIN_DMG_TAKEN)
	invuln_time = 0.5 + extra_invuln
	Sound.play(get_tree(), "hurt")
	hit_flash = 0.25
	blink_time = 0.5
	DamageNumber.spawn(
		scene,
		global_position + Vector3(0, 1.5, 0),
		amount,
		Color(0.6, 0.6, 0.6) if god_mode else Color(1.0, 0.3, 0.3),
		1.4
	)
	Fx.burst(scene, global_position, Color(1.0, 0.3, 0.3), 8, 0.2, 5.0, 0.4)
	Fx.shake(get_tree(), 0.25)
	get_tree().call_group("hud", "flash_damage")
	if god_mode:
		return

	total_taken += amount
	health = maxf(health - amount, 0.0)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		if revives > 0:
			_revive()
		else:
			_die()

# Các hàm chỉ số chung cho vũ khí và kỹ năng
func area(v: float) -> float:
	return v * area_mult

func cd(v: float) -> float:
	return v * maxf(cooldown_mult, MIN_CD_MULT)   # hồi chiêu giảm tối đa 30%

func dur(v: float) -> float:
	return v * duration_mult

func pspeed(v: float) -> float:
	return v * proj_speed_mult

func add_gold(amount: int) -> void:
	gold += maxi(1, roundi(amount * gold_mult))
	gold_changed.emit(gold)

func heal(amount: float) -> void:
	if is_dead:
		return
	var before := health
	health = minf(health + amount * heal_mult, max_health)
	if health != before:
		health_changed.emit(health, max_health)

func _revive() -> void:
	revives -= 1
	health = max_health * 0.5
	health_changed.emit(health, max_health)
	invuln_time = 2.5
	var scene := get_tree().current_scene
	Fx.ring(scene, Vector3(global_position.x, 0.05, global_position.z), 12.0, Color(1.0, 0.9, 0.4), 0.6)
	Fx.burst(scene, global_position, Color(1.0, 0.9, 0.4), 24, 0.3, 9.0, 0.8, true)
	Fx.shake(get_tree(), 0.5)
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var away := e.global_position - global_position
		away.y = 0.0
		if away.length() < 12.0:
			e.knockback(away.normalized() * 20.0)
	get_tree().call_group("hud", "announce", "BÙA HỘ MỆNH PHÁT SÁNG!", Color(1.0, 0.9, 0.4))

func _die() -> void:
	is_dead = true
	Sound.play(get_tree(), "death", 0.0)
	Sound.music(get_tree(), "")
	mesh.hide()
	var scene := get_tree().current_scene
	Fx.burst(scene, global_position, Color(0.85, 0.9, 1.0), 40, 0.35, 10.0, 0.9, true)
	Fx.ring(scene, Vector3(global_position.x, 0.05, global_position.z), 6.0, Color(1.0, 0.3, 0.3), 0.7)
	Fx.shake(get_tree(), 0.8)

	# Quay chậm khoảng 1 giây (tính theo thời gian thật) rồi mới hiện bảng thua
	var prev_scale := Engine.time_scale
	Engine.time_scale = prev_scale * 0.25
	await get_tree().create_timer(1.0, true, false, true).timeout
	Engine.time_scale = prev_scale
	SaveData.save()
	died.emit()

func start_dash(dir: Vector3, distance: float, time: float) -> void:
	dash_vel = dir.normalized() * (distance / time)
	dash_timer = time
	collision_mask = normal_mask & ~1   # lướt xuyên quái nhưng không xuyên hồ, đá, cây
	invuln_time = maxf(invuln_time, time + 0.1)

# ---------- Kinh nghiệm & thống kê ----------

func add_kill(elite: bool = false) -> void:
	kills += 1
	if soul_feast > 0.0 and kills % 30 == 0 and not is_dead:
		heal(soul_feast)
	get_tree().call_group("hud", "on_kill_combo")
	var newly := SaveData.add_stat("total_kills")
	if elite:
		newly += SaveData.add_stat("elite_kills")
	announce_unlocks(newly)

func announce_unlocks(ids: Array) -> void:
	for id: String in ids:
		var info: Dictionary = WEAPONS.get(id, {})
		get_tree().call_group("hud", "announce", "MỞ KHÓA: %s!" % info.get("name", id), Color(0.5, 1.0, 0.6))

func add_xp(amount: int) -> void:
	if is_dead:
		return
	amount = maxi(1, roundi(amount * xp_gain_mult))
	xp += amount
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = roundi(xp_base + (level - 1) * xp_step + pow(maxi(level - xp_accel_from, 0), 2.0) * xp_accel)
		leveled_up.emit()
	xp_changed.emit(xp, xp_to_next, level)

# Lên cấp xong (chọn thẻ xong): cột sáng vàng + sóng đẩy lùi quái quanh mình cho dễ thở
static var dust_on := true   # F1: bụi chân khi chạy
var _dust_t := 0.0
static var levelup_push: float = 14.0   # F1: lực đẩy (0 = tắt)
static var levelup_radius: float = 5.5

func level_up_burst() -> void:
	var scene := get_tree().current_scene
	var base := Vector3(global_position.x, 0.06, global_position.z)
	Fx.ring(scene, base, levelup_radius, Color(1.0, 0.85, 0.4), 0.45)
	Fx.burst(scene, global_position + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.45), 24, 0.22, 7.0, 0.6, true)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.5
	cyl.bottom_radius = 0.7
	cyl.height = 8.0
	Fx.pop_mesh(scene, cyl, base + Vector3(0, 4.0, 0), Color(1.0, 0.85, 0.4), 0.6, Vector3(0.3, 1.0, 0.3), Vector3(1.4, 1.0, 1.4))
	Sound.play(get_tree(), "nova")
	if levelup_push <= 0.0:
		return
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if not e.has_method("knockback"):
			continue
		var off := e.global_position - global_position
		off.y = 0.0
		var d := off.length()
		if d < levelup_radius and d > 0.01:
			e.knockback(off / d * levelup_push * (1.0 - d / levelup_radius * 0.5))

# ---------- Vũ khí, kỹ năng và nâng cấp ----------

func get_actives() -> Array:
	var list: Array = []
	for id: String in weapons:
		if WEAPONS[id]["kind"] == "active":
			list.append(weapons[id])
	return list

func get_upgrade_pool() -> Array:
	var pool: Array = []
	var has_active := not get_actives().is_empty()

	var weapons_full := weapon_slots_used() >= weapon_slots
	var passives_full := passive_slots_used() >= passive_slots
	for up: Dictionary in GENERIC_UPGRADES:
		var taken: int = upgrade_counts.get(up["id"], 0)
		if taken >= up.get("max", 9999) or banished.has(up["id"]):
			continue
		if up.get("needs_active", false) and not has_active:
			continue
		if up.get("tradeoff", false) and level < 5:
			continue
		if up["id"] == "regen" and no_regen:
			continue
		var is_passive: bool = up.get("slot", true)
		if is_passive and taken == 0 and passives_full:
			continue   # hết ô bị động: chỉ được nâng món đã có
		var entry := up.duplicate()
		var sname := Synergy.set_of(up["id"])
		if sname != "":
			entry["desc"] = "%s  [Bộ %s]" % [up["desc"], sname]
		entry["tag"] = "Bị động" if is_passive else ("Hồi máu" if up["id"] == "heal" else "Đánh đổi")
		if up.get("tradeoff", false):
			entry["weight"] = 0.6
		var pair := _evolution_partner(up["id"])
		if pair != "":
			entry["name"] = "%s   ★ %s" % [up["name"], pair]
		pool.append(entry)

	for id: String in WEAPONS:
		if banished.has(id):
			continue
		var info: Dictionary = WEAPONS[id]
		var is_active: bool = info["kind"] == "active"
		if weapons.has(id):
			var w: Node3D = weapons[id]
			if w.level < w.max_level:
				pool.append({
					"id": "upgrade_" + id,
					"name": "%s: lên cấp %d" % [w.weapon_name, w.level + 1],
					"desc": w.next_upgrade_desc(),
					"tag": "Kỹ năng" if is_active else "Vũ khí",
					"weight": 2.0,
				})
		elif SaveData.is_unlocked(id) and not weapons_full:
			pool.append({
				"id": "new_" + id,
				"name": ("Kỹ năng mới: " if is_active else "Vũ khí mới: ") + info["name"],
				"desc": "%s  [%s]" % [info["desc"], ", ".join(WEAPON_TAGS.get(id, []))] if WEAPON_TAGS.has(id) else info["desc"],
				"tag": "Mới",
				"weight": 3.0,
			})
	# Gần như mọi thứ đã tối đa: cho thêm Túi tiền để không bao giờ trống lựa chọn
	if pool.size() < 3:
		pool.append({"id": "gold_bag", "name": "Túi tiền", "desc": "Nhận 25 vàng", "tag": "Khác", "slot": false})
	return pool

# "new_sword" / "upgrade_sword" -> "sword"; nâng cấp chung giữ nguyên id
static func base_id(id: String) -> String:
	return id.trim_prefix("new_").trim_prefix("upgrade_")

func banish(id: String) -> void:
	var b := base_id(id)
	if not banished.has(b):
		banished.append(b)

# Bốc độ hiếm cho một lá bị động theo cấp người chơi và May mắn. Trả về [tên, màu, hệ số] hoặc [] nếu Thường.
func roll_rarity() -> Array:
	for r: Array in RARITIES:
		var min_lv: int = r[2]
		if level < min_lv:
			continue
		var chance: float = minf(r[3] * (level - min_lv + 1) * (1.0 + luck), r[4])
		if randf() < chance:
			return [r[0], r[1], r[5]]
	return []

# Tính lại tộc hệ + bộ bị động
func recompute_set_bonuses() -> void:
	if synergy != null:
		synergy.recompute()

# Danh sách id vũ khí đang đủ điều kiện tiến hóa
# Tên vũ khí đang sở hữu (chưa tiến hóa) ghép cặp với món bị động này, hoặc ""
func _evolution_partner(passive_id: String) -> String:
	for wid: String in EVOLUTIONS:
		if EVOLUTIONS[wid]["passive"] != passive_id:
			continue
		if wid == "talisman" and talisman_on and not talisman_evolved:
			return "Bùa phóng"
		if weapons.has(wid) and not weapons[wid].evolved:
			return weapons[wid].weapon_name
	return ""

func get_evolvable() -> Array:
	var list: Array = []
	for wid: String in EVOLUTIONS:
		var passive: String = EVOLUTIONS[wid]["passive"]
		var have: int = upgrade_counts.get(passive, 0)
		if wid == "talisman":
			var max_n: int = 3
			for up: Dictionary in GENERIC_UPGRADES:
				if up["id"] == passive:
					max_n = up.get("max", 3)
			if talisman_on and not talisman_evolved and have >= max_n:
				list.append(wid)
		elif weapons.has(wid):
			var w: Node3D = weapons[wid]
			if not w.evolved and w.level >= w.max_level and have > 0:
				list.append(wid)
	return list

func evolve(wid: String) -> void:
	Sound.play(get_tree(), "evolve", 0.0)
	if wid == "talisman":
		talisman_evolved = true
	elif weapons.has(wid):
		weapons[wid].evolve()
	SaveData.mark_seen("evo_" + wid)
	SaveData.add_stat("evolutions")
	abilities_changed.emit()
	Fx.shake(get_tree(), 0.4)
	Fx.ring(get_tree().current_scene, Vector3(global_position.x, 0.05, global_position.z), 6.0, Color(1.0, 0.85, 0.4), 0.6)
	_evolve_fx(EVOLUTIONS[wid]["name"])

# Khoảnh khắc tiến hóa: cột sáng vàng, vòng bùa lớn dưới chân, hạt sáng bắn tung, chữ tên mới
func _evolve_fx(new_name: String) -> void:
	var scene := get_tree().current_scene
	var base := Vector3(global_position.x, 0.0, global_position.z)
	var gold_col := Color(1.0, 0.8, 0.35)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.9
	cyl.bottom_radius = 1.3
	cyl.height = 14.0
	cyl.cap_top = false
	cyl.cap_bottom = false
	var pillar := Fx.pop_mesh(scene, cyl, base + Vector3(0, 7.0, 0), gold_col, 1.2, Vector3(0.2, 1.0, 0.2), Vector3(1.6, 1.0, 1.6))
	if pillar != null:
		(pillar.material_override as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var rune := Fx.area(gold_col, 1.2, 1.2)
	rune.scale = Vector3(5.0, 1.0, 5.0)
	Fx.pop_node(scene, rune, base + Vector3(0, 0.07, 0), 1.6)
	Fx.burst(scene, base + Vector3(0, 1.0, 0), gold_col, 40, 0.3, 9.0, 0.9, true)
	Fx.burst(scene, base + Vector3(0, 2.5, 0), Color(1.0, 0.95, 0.7), 24, 0.2, 5.0, 1.2, true)
	get_tree().call_group("hud", "announce", "✦ TIẾN HÓA: %s ✦" % new_name.to_upper(), gold_col)

func weapon_slots_used() -> int:
	return 1 + weapons.size()   # 1 = Bùa phóng có sẵn

func passive_slots_used() -> int:
	var n := 0
	for up: Dictionary in GENERIC_UPGRADES:
		if up.get("slot", true) and upgrade_counts.get(up["id"], 0) > 0:
			n += 1
	return n

func get_taken_upgrades() -> Array:
	var taken: Array = []
	for up: Dictionary in GENERIC_UPGRADES:
		var n: int = upgrade_counts.get(up["id"], 0)
		if n > 0:
			taken.append([up["name"], "x%d" % n])
	return taken

# Chỉ số riêng của nhân vật đã chọn (SaveData.CHARACTERS), gọi lúc bắt đầu trận
func apply_character(c: Dictionary) -> void:
	match c["id"]:
		"thay_phap":
			cooldown_mult *= 0.85
			max_health -= 20.0
		"vo_su":
			max_health += 40.0
			damage_taken_mult *= 0.9
			speed *= 0.95
		"ba_dong":
			luck += 0.3
			area_mult += 0.1
			damage_mult *= 0.9
		"thay_lang":
			area_mult += 0.15
			max_health -= 10.0
		"ong_tu":
			cooldown_mult *= 0.9
		"linh_canh":
			damage_taken_mult *= 0.85
			speed *= 0.95
		"ngu_phu":
			speed *= 1.1
			pickup_range *= 1.3
			max_health -= 10.0
		"muc_dong":
			xp_gain_mult += 0.15
			luck += 0.1
			max_health -= 15.0
	health = max_health
	health_changed.emit(health, max_health)
	body_mat.albedo_color = c["color"]
	set_model(c["id"])
	if c["start"] != "":   # chỉ 1 vũ khí đầu trận: vũ khí riêng thay cho Bùa phóng
		talisman_on = false
		shoot_timer.stop()
		_add_weapon(c["start"])

# ---------- Mô hình nhân vật (assets/models/characters/<id>.glb, dựng bằng Blender) ----------
var model: Node3D
static var _flash_mat: ShaderMaterial

func set_model(cid: String) -> void:
	var path := "res://assets/models/characters/%s.glb" % cid
	if not ResourceLoader.exists(path):
		return
	if model != null:
		model.queue_free()
	model = (load(path) as PackedScene).instantiate()
	mesh.add_child(model)   # nằm dưới mesh để nhấp nháy bất tử vẫn hoạt động
	model.position = Vector3(0, -1.0, 0)
	model.scale = Vector3.ONE * 1.25
	mesh.mesh = null        # ẩn hình viên nhộng cũ
	if _flash_mat == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never;\nuniform float amount = 0.0;\nvoid fragment() { ALBEDO = vec3(1.0, 0.2, 0.2) * amount; }"
		_flash_mat = ShaderMaterial.new()
		_flash_mat.shader = sh
	for mi: Node in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = _flash_mat

func _animate_model(delta: float) -> void:
	var run := clampf(Vector2(velocity.x, velocity.z).length() / maxf(speed, 0.1), 0.0, 1.4)
	anim_walk = lerpf(anim_walk, run, minf(delta * 10.0, 1.0))
	anim_t += delta * (2.2 + 10.0 * anim_walk)
	anim_kick = maxf(anim_kick - delta * 6.0, 0.0)
	var s := sin(anim_t)
	var breathe := sin(Time.get_ticks_msec() * 0.0024) * 0.03 * (1.0 - minf(anim_walk, 1.0))
	model.position.y = -1.0 + absf(s) * 0.14 * anim_walk
	model.rotation.x = 0.16 * anim_walk - hit_flash * 1.2          # chạy thì chúi về trước, trúng đòn thì ngửa ra
	model.rotation.z = s * 0.09 * anim_walk                         # lắc hông theo nhịp bước
	var sq := Vector3(1.0 + anim_kick * 0.12, 1.0 + breathe - anim_kick * 0.08, 1.0 + anim_kick * 0.12)
	if dash_timer > 0.0:   # lướt: kéo dài người
		sq = Vector3(0.85, 0.85, 1.35)
	model.scale = model.scale.lerp(Vector3.ONE * 1.25 * sq, minf(delta * 18.0, 1.0))

func _add_weapon(id: String) -> void:
	if weapons.has(id):
		return
	SaveData.mark_seen(id)
	var script: GDScript = WEAPONS[id]["script"]
	var w: Node3D = script.new()
	w.player = self
	add_child(w)
	weapons[id] = w
	recompute_set_bonuses()
	abilities_changed.emit()

func remove_weapon(id: String) -> void:
	if not weapons.has(id):
		return
	var w: Node3D = weapons[id]
	weapons.erase(id)
	w.queue_free()
	recompute_set_bonuses()
	abilities_changed.emit()

# m = hệ số độ hiếm (1 = Thường, 2 = Hiếm, 3 = Quý, 4 = Huyền thoại)
func apply_upgrade(id: String, m: float = 1.0) -> void:
	if id.begins_with("new_"):
		_add_weapon(id.trim_prefix("new_"))
		return
	if id.begins_with("upgrade_"):
		var w: Node3D = weapons[id.trim_prefix("upgrade_")]
		w.upgrade()
		return

	upgrade_counts[id] = upgrade_counts.get(id, 0) + 1
	SaveData.mark_seen(id)
	if Synergy.set_of(id) != "":
		recompute_set_bonuses.call_deferred()
	match id:
		"damage":
			damage_mult *= 1.0 + 0.25 * m
		"speed":
			speed *= 1.0 + 0.1 * m
		"max_hp":
			max_health += 20.0 * m
			health += 20.0 * m
			health_changed.emit(health, max_health)
		"heal":
			heal(20.0 * m)
		"magnet":
			pickup_range *= 1.0 + 0.4 * m
		"amount":
			amount_bonus += 1
		"area":
			area_mult += 0.1 * m
		"duration":
			duration_mult += 0.12 * m
		"proj_speed":
			proj_speed_mult += 0.12 * m
		"luck":
			luck += 0.1 * m
		"armor":
			damage_taken_mult *= pow(0.94, m)
		"regen":
			regen += 0.2 * m
		"crit":
			crit_chance += 0.08 * m
		"lifesteal":
			lifesteal += 0.002 * m
		"soul_feast":
			soul_feast += 3.0 * m
		"xp_gain":
			xp_gain_mult += 0.15 * m
		"cooldown":
			cooldown_mult *= pow(0.95, m)
		"revive":
			revives += 1
		"gold_bag":
			add_gold(25)
		"greed":
			gold_mult += 0.15 * m
		"slayer":
			slayer_mult += 0.2 * m
		"tough":
			extra_invuln += 0.1 * m
		"bia_da":
			damage_taken_mult *= pow(0.97, m)
		"kiem_dao":
			damage_mult *= 1.0 + 0.08 * m
		"chuoi_hat":
			area_mult += 0.06 * m
		"an_tin":
			duration_mult += 0.08 * m
		"sandals":
			dash_cd_mult *= pow(0.94, m)
			speed *= 1.0 + 0.04 * m
		"kite":
			pickup_range *= 1.0 + 0.15 * m
			speed *= 1.0 + 0.04 * m
		"thorns":
			thorns += m
		"dodge":
			dodge = minf(dodge + 0.04 * m, 0.3)
		"ong_tien":
			gold_mult += 0.1 * m
			luck += 0.05 * m
		"khan_ran":
			speed *= 1.0 + 0.05 * m
			dodge = minf(dodge + 0.02 * m, 0.3)
		"nghe":
			regen += 0.1 * m
			max_health += 8.0 * m
			health += 8.0 * m
			health_changed.emit(health, max_health)
		"sung_trau":
			damage_mult *= 1.0 + 0.06 * m
			damage_taken_mult *= pow(0.98, m)
		"hat_sen":
			cooldown_mult *= pow(0.97, m)
			xp_gain_mult += 0.05 * m
		"bua_sai":
			summon_mult += 0.12 * m
			summon_life += 0.1 * m
		"nhang_th":
			summon_mult += 0.05 * m
			if upgrade_counts.get("nhang_th", 0) in [2, 4]:
				summon_bonus += 1
		"vong_bac":
			slayer_mult += 0.1 * m
			damage_taken_mult *= pow(0.98, m)
		# ---- Vật phẩm đánh đổi ----
		"dog_blood":
			slayer_mult += 0.3 * m
			_scale_max_health(0.85)
		"effigy":
			xp_gain_mult += 0.25 * m
			curse += 0.15
		"ngai":
			lifesteal += 0.01 * m
			lifesteal_cap_bonus += 0.01 * m
			curse += 0.25 * m   # hút máu vượt giới hạn: quái khỏe hơn
			regen = 0.0
			no_regen = true
		"garlic":
			damage_taken_mult *= pow(0.8, m)
			speed *= 0.9
		"wood_bell":
			cooldown_mult *= pow(0.88, m)
			damage_mult *= 0.9
		"joss":
			pickup_range *= 1.0 + 0.3 * m
			luck += 0.2 * m
			_scale_max_health(0.8)

func _scale_max_health(f: float) -> void:
	max_health *= f
	health = minf(health, max_health)
	health_changed.emit(health, max_health)

# Màn hình chỉ số đọc từ đây. Mỗi mục là [tên, giá trị].
func get_stats() -> Dictionary:
	var stats := {
		"Nhân vật": [
			["Cấp", str(level)],
			["Máu", "%d / %d" % [ceili(health), ceili(max_health)]],
			["Tốc độ di chuyển", "%.1f" % speed],
			["Tầm hút kinh nghiệm", "%.1f" % pickup_range],
			["Hệ số sát thương", "x%.2f" % damage_mult],
			["Giảm sát thương nhận", "%d%%" % roundi((1.0 - damage_taken_mult) * 100.0)],
			["Hồi máu", "%.1f / giây" % regen],
			["Tỉ lệ chí mạng", "%d%% (x%.1f)" % [roundi(crit_chance * 100.0), crit_mult]],
			["Hút máu", "%d%%" % roundi(lifesteal * 100.0)],
			["Kinh nghiệm nhận thêm", "+%d%%" % roundi((xp_gain_mult - 1.0) * 100.0)],
			["Hồi chiêu", "x%.2f" % maxf(cooldown_mult, 0.4)],
			["Phạm vi", "%d%%" % roundi(area_mult * 100.0)],
			["Số lượng", "+%d" % amount_bonus],
			["Hiệu lực", "%d%%" % roundi(duration_mult * 100.0)],
			["Tốc độ đạn", "%d%%" % roundi(proj_speed_mult * 100.0)],
			["May mắn", "%d%%" % roundi(luck * 100.0)],
			["Lời nguyền", "+%d%%" % roundi(curse * 100.0)],
			["Né đòn", "%d%%" % roundi(dodge * 100.0)],
			["Phản đòn (Gai mây)", "%.0f" % (12.0 * thorns * damage_mult)],
			["Số lần hồi sinh còn lại", str(revives)],
		],
		"Vũ khí: " + ("Thiên Bùa Vạn Tiễn" if talisman_evolved else "Bùa phóng"): [
			["Sát thương", "%.1f" % (damage * damage_mult)],
			["Tốc độ bắn", "%.2f phát/giây" % (1.0 / cd(fire_interval))],
			["Số viên mỗi lần bắn", str(projectile_count + amount_bonus)],
			["Tầm bắn", "%.1f" % attack_range],
		],
	}
	for id: String in weapons:
		var w: Node3D = weapons[id]
		var prefix := "Kỹ năng" if WEAPONS[id]["kind"] == "active" else "Vũ khí"
		stats["%s: %s (cấp %d)" % [prefix, w.weapon_name, w.level]] = w.get_stats()
	stats["Thống kê sát thương"] = [
		["DPS hiện tại", "%.1f" % dps],
		["Tổng sát thương gây ra", str(roundi(total_dealt))],
		["Tổng sát thương nhận vào", str(roundi(total_taken))],
	]
	stats["Tộc hệ và Bộ"] = synergy.describe()
	stats["Vật phẩm"] = []
	return stats

# ---------- Bùa phóng (vũ khí khởi đầu) ----------

func _on_shoot_timer_timeout() -> void:
	shoot_timer.wait_time = cd(fire_interval) * (0.66 if talisman_evolved else 1.0)   # đọc lại mỗi phát để nâng cấp hồi chiêu có hiệu lực ngay
	if is_dead or not talisman_on:
		return
	var target := _find_nearest_enemy()
	if target != null:
		Sound.play(get_tree(), "shoot")
	if target == null:
		return
	var base_dir := target.global_position - global_position
	base_dir.y = 0.0
	base_dir = base_dir.normalized()
	var n := projectile_count + amount_bonus + (2 if talisman_evolved else 0)
	for i in n:
		var offset := (i - (n - 1) / 2.0) * 0.2
		anim_kick = 1.0
		var projectile := projectile_scene.instantiate()
		projectile.direction = base_dir.rotated(Vector3.UP, offset)
		projectile.damage = damage * damage_mult * (1.5 if talisman_evolved else 1.0)
		projectile.shooter = self
		projectile.speed = pspeed(projectile.speed)
		projectile.lifetime = dur(projectile.lifetime)
		projectile.scale = Vector3.ONE * area_mult
		get_tree().current_scene.add_child(projectile)
		projectile.global_position = Vector3(global_position.x, 0.6, global_position.z)

# Điểm này có nằm trong tường / chướng ngại vật (lớp 4) không. Đạn bay dùng để biết khi nào phải vỡ.
var _block_query: PhysicsPointQueryParameters3D
func is_blocked(pos: Vector3) -> bool:
	if _block_query == null:
		_block_query = PhysicsPointQueryParameters3D.new()
		_block_query.collision_mask = 4
	_block_query.position = Vector3(pos.x, 0.5, pos.z)
	return not get_world_3d().direct_space_state.intersect_point(_block_query, 1).is_empty()

# Hiệu ứng khi đạn đập vào tường
func projectile_hit_wall(pos: Vector3) -> void:
	Fx.burst(get_tree().current_scene, pos, Color(0.85, 0.8, 0.7), 5, 0.1, 3.0, 0.25)

func _find_nearest_enemy() -> Node3D:
	var nearest: Node3D = null
	var best := attack_range * attack_range
	for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
		if enemy.is_in_group("breakable"):
			continue   # tự ngắm thì ưu tiên quái, không ngắm chum vò
		var d := global_position.distance_squared_to(enemy.global_position)
		if d < best:
			best = d
			nearest = enemy
	return nearest
