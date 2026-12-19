class_name Sound
extends Node

# Âm thanh + nhạc nền, tạo hoàn toàn bằng code nên không cần file (không dính bản quyền).
# Tiếng mang chất dân gian: mõ, chiêng, trống cơm, chuông gió, sáo trúc, đàn bầu, đàn tranh.
# Có file thật thì bỏ vào res://sounds/<tên>.ogg (hoặc .wav / .mp3), ví dụ sounds/hit.ogg, sounds/music_battle.ogg:
# game sẽ dùng file đó thay cho âm tạo bằng code.
# Cách dùng: Sound.play(get_tree(), "hit")   /   Sound.music(get_tree(), "battle")

const RATE := 22050
const MUSIC_RATE := 16000
const MAX_POOL := 48            # số máy phát tạo sẵn; max_voices quyết định dùng bao nhiêu

# Mỗi âm: các lớp trộn vào nhau. Lớp = {wave, notes: [[tần số đầu, tần số cuối, giây], ...], vol, ...}
#   wave: sine / square / triangle / noise / fm (chuông, chiêng) / pluck (đàn gảy)
#   decay: tắt dần kiểu ngân (giây); không có thì nhỏ dần đều về cuối nốt
#   at: thời gian vào tiếng; vib: độ rung; delay: lớp bắt đầu trễ (giây)
#   mod / idx: tỉ lệ và độ sâu FM (1.41 = chiêng, 3.0 = chuông nhỏ); lp / hp: lọc trầm / lọc bổng (0..1)
#   Nốt có tần số đầu < 0 là khoảng lặng.
const DEFS := {
	# --- Chiến đấu ---
	"shoot": [{"wave": "noise", "notes": [[0, 0, 0.09]], "vol": 0.22, "lp": 0.18, "at": 0.02},
		{"wave": "sine", "notes": [[1400, 900, 0.07]], "vol": 0.05}],                                  # bùa phóng: vút giấy
	"hit": [{"wave": "sine", "notes": [[320, 180, 0.07]], "vol": 0.35, "decay": 0.03},
		{"wave": "noise", "notes": [[0, 0, 0.03]], "vol": 0.12, "lp": 0.35}],                          # cộc gỗ
	"crit": [{"wave": "fm", "notes": [[1568, 1568, 0.25]], "vol": 0.16, "decay": 0.08, "mod": 2.76, "idx": 1.5},
		{"wave": "sine", "notes": [[360, 200, 0.07]], "vol": 0.35, "decay": 0.03},
		{"wave": "noise", "notes": [[0, 0, 0.04]], "vol": 0.12, "lp": 0.5}],                          # cộc + keng
	"kill": [{"wave": "sine", "notes": [[620, 200, 0.22]], "vol": 0.18, "vib": 0.03},
		{"wave": "noise", "notes": [[0, 0, 0.18]], "vol": 0.1, "lp": 0.08, "at": 0.03}],              # hồn ma tan
	"hurt": [{"wave": "sine", "notes": [[150, 70, 0.18]], "vol": 0.45, "decay": 0.07},
		{"wave": "noise", "notes": [[0, 0, 0.1]], "vol": 0.18, "lp": 0.25}],
	"dodge": [{"wave": "noise", "notes": [[0, 0, 0.14]], "vol": 0.18, "lp": 0.12, "at": 0.03},
		{"wave": "sine", "notes": [[900, 1500, 0.1]], "vol": 0.08}],
	"death": [{"wave": "fm", "notes": [[98, 98, 2.2]], "vol": 0.35, "decay": 0.9, "mod": 1.41, "idx": 3.0},
		{"wave": "sine", "notes": [[440, 220, 1.2]], "vol": 0.18, "vib": 0.02, "at": 0.05}],          # chiêng trầm + đàn bầu rơi
	"heartbeat": [{"wave": "sine", "notes": [[70, 45, 0.1], [-1, 0, 0.07], [60, 40, 0.12]], "vol": 0.6}],
	# --- Nhặt đồ ---
	"gem": [{"wave": "fm", "notes": [[2093, 2093, 0.3]], "vol": 0.1, "decay": 0.09, "mod": 3.01, "idx": 0.8}],   # chuông gió
	"coin": [{"wave": "fm", "notes": [[2637, 2637, 0.06], [3520, 3520, 0.22]], "vol": 0.1, "decay": 0.07, "mod": 2.4, "idx": 1.2}],   # xu đồng
	"heal": [{"wave": "sine", "notes": [[784, 784, 0.1], [880, 880, 0.1], [1046, 1046, 0.25]], "vol": 0.25, "vib": 0.01, "at": 0.02},
		{"wave": "noise", "notes": [[0, 0, 0.45]], "vol": 0.03, "lp": 0.1}],                          # sáo trúc
	"break": [{"wave": "noise", "notes": [[0, 0, 0.15]], "vol": 0.25, "decay": 0.05, "lp": 0.5},
		{"wave": "fm", "notes": [[1900, 1900, 0.2], [2500, 2500, 0.15]], "vol": 0.06, "decay": 0.05, "mod": 2.3, "idx": 1.5, "delay": 0.02},
		{"wave": "sine", "notes": [[200, 120, 0.1]], "vol": 0.25, "decay": 0.03}],                    # vỡ chum sành
	# --- Sự kiện ---
	"levelup": [{"wave": "pluck", "notes": [[523, 523, 0.07], [587, 587, 0.07], [659, 659, 0.07], [784, 784, 0.07], [880, 880, 0.07], [1046, 1046, 0.5]], "vol": 0.18, "decay": 0.25},
		{"wave": "fm", "notes": [[1046, 1046, 0.8]], "vol": 0.08, "decay": 0.35, "mod": 3.5, "idx": 1.2, "delay": 0.35}],   # đàn tranh vuốt
	"chest": [{"wave": "fm", "notes": [[392, 392, 1.0]], "vol": 0.22, "decay": 0.45, "mod": 1.41, "idx": 2.5},
		{"wave": "pluck", "notes": [[659, 659, 0.08], [784, 784, 0.08], [880, 880, 0.08], [1046, 1046, 0.08], [1318, 1318, 0.5]], "vol": 0.12, "decay": 0.2, "delay": 0.15}],   # chiêng nhỏ
	"evolve": [{"wave": "fm", "notes": [[196, 196, 1.6]], "vol": 0.28, "decay": 0.7, "mod": 1.41, "idx": 3.5},
		{"wave": "pluck", "notes": [[523, 523, 0.06], [587, 587, 0.06], [659, 659, 0.06], [784, 784, 0.06], [880, 880, 0.06], [1046, 1046, 0.06], [1175, 1175, 0.06], [1318, 1318, 0.06], [1568, 1568, 0.6]], "vol": 0.14, "decay": 0.22}],
	"boss": [{"wave": "fm", "notes": [[110, 108, 2.5]], "vol": 0.4, "decay": 1.0, "mod": 1.41, "idx": 4.0},
		{"wave": "sine", "notes": [[130, 60, 0.24], [130, 60, 0.2], [130, 60, 0.16], [130, 60, 0.13], [130, 60, 0.11], [130, 60, 0.09], [130, 60, 0.08], [140, 45, 0.7]], "vol": 0.45, "decay": 0.08, "delay": 0.5},
		{"wave": "noise", "notes": [[0, 0, 0.5]], "vol": 0.08, "lp": 0.1}],                           # chiêng lớn + trống dồn
	"boss_die": [{"wave": "fm", "notes": [[82, 80, 2.5]], "vol": 0.4, "decay": 1.1, "mod": 1.41, "idx": 4.0},
		{"wave": "noise", "notes": [[0, 0, 0.7]], "vol": 0.2, "lp": 0.15},
		{"wave": "sine", "notes": [[300, 40, 0.9]], "vol": 0.25}],
	"win": [{"wave": "pluck", "notes": [[523, 523, 0.15], [587, 587, 0.15], [659, 659, 0.15], [784, 784, 0.15], [880, 880, 0.15], [1046, 1046, 0.8]], "vol": 0.2, "decay": 0.35},
		{"wave": "fm", "notes": [[262, 262, 2.0]], "vol": 0.2, "decay": 0.8, "mod": 1.41, "idx": 2.5, "delay": 0.75}],
	# --- Giao diện ---
	"click": [{"wave": "sine", "notes": [[1250, 1150, 0.06]], "vol": 0.22, "decay": 0.015},
		{"wave": "sine", "notes": [[2900, 2900, 0.02]], "vol": 0.05, "decay": 0.005}],                # mõ nhỏ
	"pick": [{"wave": "pluck", "notes": [[784, 784, 0.06], [1046, 1046, 0.35]], "vol": 0.16, "decay": 0.18}],
	"buy": [{"wave": "fm", "notes": [[2637, 2637, 0.07], [3136, 3136, 0.07], [3520, 3520, 0.3]], "vol": 0.1, "decay": 0.09, "mod": 2.4, "idx": 1.2},
		{"wave": "pluck", "notes": [[1046, 1046, 0.4]], "vol": 0.1, "decay": 0.2, "delay": 0.12}],
	# --- Vũ khí ---
	"sword": [{"wave": "noise", "notes": [[0, 0, 0.12]], "vol": 0.22, "lp": 0.3, "hp": 0.05, "at": 0.025},
		{"wave": "fm", "notes": [[2400, 2300, 0.2]], "vol": 0.04, "decay": 0.06, "mod": 1.5, "idx": 1.0, "delay": 0.03}],
	"sickle": [{"wave": "noise", "notes": [[0, 0, 0.1]], "vol": 0.2, "lp": 0.5, "hp": 0.2, "at": 0.02},
		{"wave": "sine", "notes": [[1800, 2600, 0.08]], "vol": 0.04}],
	"whip": [{"wave": "noise", "notes": [[0, 0, 0.08]], "vol": 0.15, "lp": 0.2, "at": 0.04},
		{"wave": "noise", "notes": [[0, 0, 0.025]], "vol": 0.3, "hp": 0.3, "delay": 0.07}],
	"dart": [{"wave": "noise", "notes": [[0, 0, 0.06]], "vol": 0.15, "lp": 0.4, "hp": 0.15, "at": 0.015},
		{"wave": "sine", "notes": [[2000, 1500, 0.05]], "vol": 0.04}],
	"firecracker": [{"wave": "noise", "notes": [[0, 0, 0.05], [-1, 0, 0.03], [0, 0, 0.04], [-1, 0, 0.05], [0, 0, 0.06]], "vol": 0.35, "decay": 0.015, "lp": 0.6},
		{"wave": "sine", "notes": [[120, 50, 0.15]], "vol": 0.3, "decay": 0.05}],                     # pháo đì đùng
	"drum": [{"wave": "sine", "notes": [[160, 100, 0.3]], "vol": 0.5, "decay": 0.1},
		{"wave": "noise", "notes": [[0, 0, 0.05]], "vol": 0.1, "lp": 0.2},
		{"wave": "fm", "notes": [[180, 180, 0.6]], "vol": 0.1, "decay": 0.25, "mod": 1.6, "idx": 1.5}],   # trống đồng: tùng
	"lightning": [{"wave": "noise", "notes": [[0, 0, 0.12]], "vol": 0.35, "decay": 0.04, "hp": 0.1},
		{"wave": "noise", "notes": [[0, 0, 0.6]], "vol": 0.3, "lp": 0.03, "delay": 0.03}],
	"lotus": [{"wave": "pluck", "notes": [[659, 659, 0.08], [880, 880, 0.4]], "vol": 0.12, "decay": 0.2},
		{"wave": "fm", "notes": [[1318, 1318, 0.4]], "vol": 0.05, "decay": 0.15, "mod": 3.0, "idx": 0.8, "delay": 0.08}],
	"lime": [{"wave": "noise", "notes": [[0, 0, 0.25]], "vol": 0.22, "lp": 0.08, "at": 0.01}],
	"stamp": [{"wave": "sine", "notes": [[110, 55, 0.35]], "vol": 0.55, "decay": 0.12},
		{"wave": "sine", "notes": [[700, 600, 0.1]], "vol": 0.2, "decay": 0.03},
		{"wave": "noise", "notes": [[0, 0, 0.2]], "vol": 0.15, "lp": 0.1}],
	"urn": [{"wave": "sine", "notes": [[520, 700, 0.08]], "vol": 0.25, "decay": 0.03},
		{"wave": "sine", "notes": [[300, 500, 0.5]], "vol": 0.1, "vib": 0.04, "at": 0.08, "delay": 0.06}],
	"windbell": [{"wave": "fm", "notes": [[1760, 1760, 0.5]], "vol": 0.08, "decay": 0.18, "mod": 3.01, "idx": 0.8},
		{"wave": "fm", "notes": [[2349, 2349, 0.5]], "vol": 0.07, "decay": 0.18, "mod": 3.01, "idx": 0.8, "delay": 0.06},
		{"wave": "fm", "notes": [[2637, 2637, 0.5]], "vol": 0.06, "decay": 0.18, "mod": 3.01, "idx": 0.8, "delay": 0.13}],
	"fan": [{"wave": "noise", "notes": [[0, 0, 0.28]], "vol": 0.24, "lp": 0.07, "at": 0.08}],
	"candle": [{"wave": "noise", "notes": [[0, 0, 0.1]], "vol": 0.15, "lp": 0.15, "at": 0.01},
		{"wave": "fm", "notes": [[1046, 1100, 0.3]], "vol": 0.07, "decay": 0.1, "mod": 2.0, "idx": 1.0}],
	"brush": [{"wave": "noise", "notes": [[0, 0, 0.18]], "vol": 0.14, "lp": 0.25, "hp": 0.1, "at": 0.05}],
	"hat": [{"wave": "noise", "notes": [[0, 0, 0.16]], "vol": 0.16, "lp": 0.15, "at": 0.03},
		{"wave": "sine", "notes": [[500, 800, 0.12]], "vol": 0.05}],
	"crossbow": [{"wave": "pluck", "notes": [[196, 180, 0.18]], "vol": 0.2, "decay": 0.06},
		{"wave": "noise", "notes": [[0, 0, 0.07]], "vol": 0.14, "lp": 0.35, "hp": 0.1, "delay": 0.02}],
	"staff": [{"wave": "noise", "notes": [[0, 0, 0.2]], "vol": 0.18, "lp": 0.12, "at": 0.05},
		{"wave": "sine", "notes": [[260, 180, 0.08]], "vol": 0.3, "decay": 0.03, "delay": 0.15}],
	# --- Intro, sự kiện ---
	"gong": [{"wave": "fm", "notes": [[110, 108, 2.6]], "vol": 0.32, "decay": 1.1, "mod": 1.41, "idx": 2.6},
		{"wave": "fm", "notes": [[220, 218, 2.0]], "vol": 0.12, "decay": 0.8, "mod": 2.76, "idx": 1.5},
		{"wave": "noise", "notes": [[0, 0, 0.15]], "vol": 0.15, "lp": 0.1, "decay": 0.05}],                  # cồng đình
	"flute": [{"wave": "sine", "notes": [[880, 880, 0.35], [784, 784, 0.3], [659, 640, 0.7]], "vol": 0.12, "vib": 0.03, "at": 0.06},
		{"wave": "noise", "notes": [[0, 0, 1.3]], "vol": 0.03, "lp": 0.3, "hp": 0.2, "at": 0.2}],            # sáo ma rợn
	"thunder": [{"wave": "noise", "notes": [[0, 0, 1.6]], "vol": 0.45, "lp": 0.04, "decay": 0.6},
		{"wave": "noise", "notes": [[0, 0, 0.12]], "vol": 0.3, "lp": 0.4, "decay": 0.04},
		{"wave": "sine", "notes": [[70, 40, 1.2]], "vol": 0.3, "decay": 0.5}],                                 # sấm rền
	"shrine": [{"wave": "fm", "notes": [[659, 659, 1.2]], "vol": 0.16, "decay": 0.5, "mod": 3.01, "idx": 1.2},
		{"wave": "fm", "notes": [[988, 988, 1.0]], "vol": 0.1, "decay": 0.4, "mod": 3.01, "idx": 1.0, "delay": 0.12},
		{"wave": "sine", "notes": [[330, 660, 0.5]], "vol": 0.1, "vib": 0.02, "delay": 0.05}],               # chuông miếu
	# --- Vũ khí mới ---
	"danbau": [{"wave": "pluck", "notes": [[392, 392, 0.06]], "vol": 0.12, "decay": 0.03},
		{"wave": "sine", "notes": [[392, 466, 0.22], [466, 392, 0.3]], "vol": 0.15, "vib": 0.035, "at": 0.01, "delay": 0.02}],   # đàn bầu: gảy rồi uốn cần, tiếng nhão luyến
	"danbau_echo": [{"wave": "sine", "notes": [[784, 740, 0.35]], "vol": 0.06, "vib": 0.03, "decay": 0.15}],                     # ngân vang nhỏ
	"net": [{"wave": "noise", "notes": [[0, 0, 0.3]], "vol": 0.18, "lp": 0.08, "at": 0.12},
		{"wave": "pluck", "notes": [[130, 120, 0.1]], "vol": 0.14, "decay": 0.05, "delay": 0.32}],                                # vút lưới + phịch xuống
	"net_tight": [{"wave": "noise", "notes": [[0, 0, 0.12]], "vol": 0.16, "lp": 0.2, "at": 0.01},
		{"wave": "sine", "notes": [[180, 90, 0.12]], "vol": 0.25, "decay": 0.05}],                                             # dây siết
	"flail": [{"wave": "fm", "notes": [[330, 300, 0.25]], "vol": 0.14, "decay": 0.06, "mod": 3.7, "idx": 3.0},
		{"wave": "noise", "notes": [[0, 0, 0.05]], "vol": 0.14, "hp": 0.3, "decay": 0.02}],                                     # chùy sắt cạch
	# --- Kỹ năng chủ động ---
	"skill": [{"wave": "sine", "notes": [[2200, 2200, 0.04]], "vol": 0.2, "decay": 0.01},
		{"wave": "sine", "notes": [[400, 900, 0.18]], "vol": 0.2, "vib": 0.01, "delay": 0.03}],      # song loan + sáo vút
	"nova": [{"wave": "fm", "notes": [[523, 523, 2.0]], "vol": 0.25, "decay": 0.8, "mod": 2.76, "idx": 2.0},
		{"wave": "sine", "notes": [[261, 261, 1.5]], "vol": 0.12, "decay": 0.6}],                     # chuông chùa
	"dash": [{"wave": "noise", "notes": [[0, 0, 0.2]], "vol": 0.25, "lp": 0.2, "at": 0.02},
		{"wave": "sine", "notes": [[300, 120, 0.2]], "vol": 0.12}],
	"holywater": [{"wave": "noise", "notes": [[0, 0, 0.2]], "vol": 0.18, "lp": 0.3, "decay": 0.08},
		{"wave": "sine", "notes": [[700, 1400, 0.06], [900, 1700, 0.06], [600, 1300, 0.08]], "vol": 0.12}],
	"dragonform": [{"wave": "fm", "notes": [[147, 145, 1.8]], "vol": 0.3, "decay": 0.7, "mod": 1.41, "idx": 3.5},
		{"wave": "noise", "notes": [[0, 0, 0.8]], "vol": 0.2, "lp": 0.05, "at": 0.1}],
	# --- Quái mới ---
	"enemy_shot": [{"wave": "noise", "notes": [[0, 0, 0.18]], "vol": 0.14, "lp": 0.15, "at": 0.03},
		{"wave": "sine", "notes": [[500, 260, 0.14]], "vol": 0.1, "vib": 0.04}],                      # phụt lửa ma
	"fuse": [{"wave": "noise", "notes": [[0, 0, 0.7]], "vol": 0.12, "hp": 0.4, "at": 0.02},
		{"wave": "square", "notes": [[880, 880, 0.05], [-1, 0, 0.1], [880, 880, 0.05], [-1, 0, 0.08], [990, 990, 0.05], [-1, 0, 0.05], [1100, 1100, 0.05]], "vol": 0.05}],   # ngòi xèo xèo + tít tít
	"explode": [{"wave": "noise", "notes": [[0, 0, 0.45]], "vol": 0.4, "lp": 0.12, "decay": 0.15},
		{"wave": "sine", "notes": [[120, 35, 0.4]], "vol": 0.45, "decay": 0.15}],                     # nổ pháo đùng
	"splash": [{"wave": "noise", "notes": [[0, 0, 0.3]], "vol": 0.25, "lp": 0.35, "decay": 0.1},
		{"wave": "sine", "notes": [[600, 1500, 0.08], [500, 1200, 0.07]], "vol": 0.08}],              # tõm nước
	"glass": [{"wave": "fm", "notes": [[2800, 2800, 0.25], [3300, 3300, 0.2]], "vol": 0.08, "decay": 0.06, "mod": 2.9, "idx": 2.0},
		{"wave": "noise", "notes": [[0, 0, 0.12]], "vol": 0.12, "hp": 0.5, "decay": 0.04}],           # gương vỡ
	"boss_roar": [{"wave": "fm", "notes": [[90, 70, 0.9]], "vol": 0.3, "decay": 0.4, "mod": 0.5, "idx": 5.0, "vib": 0.05},
		{"wave": "noise", "notes": [[0, 0, 0.7]], "vol": 0.15, "lp": 0.06, "at": 0.08}],              # trùm gầm
}
# Khoảng cách tối thiểu giữa 2 lần phát cùng một âm (tránh rè khi trăm con quái trúng đòn cùng lúc)
const MIN_GAP := {"hit": 0.05, "kill": 0.06, "gem": 0.05, "shoot": 0.08, "coin": 0.05, "crit": 0.08,
	"sword": 0.08, "sickle": 0.08, "whip": 0.08, "dart": 0.08, "firecracker": 0.08, "lightning": 0.1,
	"lotus": 0.1, "lime": 0.1, "stamp": 0.1, "windbell": 0.15, "candle": 0.08, "brush": 0.1, "hat": 0.08,
	"crossbow": 0.08, "staff": 0.1, "break": 0.06, "drum": 0.1, "fan": 0.1,
	"danbau": 0.1, "danbau_echo": 0.08, "net": 0.15, "net_tight": 0.12, "flail": 0.09,
	"enemy_shot": 0.12, "fuse": 0.2, "explode": 0.1, "splash": 0.15, "glass": 0.1}
# Số bản cùng một âm được kêu một lúc (mặc định 3)
const MAX_SAME := {"hit": 4, "kill": 4, "gem": 3, "coin": 3, "shoot": 2, "crit": 2, "brush": 2, "lightning": 2, "stamp": 2}
# Âm quan trọng: hết chỗ thì được giành máy phát của âm thường
const IMPORTANT := {"levelup": true, "chest": true, "evolve": true, "boss": true, "boss_die": true, "death": true,
	"win": true, "hurt": true, "click": true, "buy": true, "pick": true, "heal": true, "nova": true, "dragonform": true}
# Âm leng keng: đổi cao độ theo ngũ cung (cung, thương, giốc, chủy, vũ) cho nghe như chuông gió
const PENTA := {"gem": true, "coin": true}
const PENTA_RATIOS := [1.0, 1.125, 1.25, 1.5, 1.6667]

static var _host: Sound
static var disabled: bool = false   # dùng khi đo hiệu năng
static var muted: bool = false      # tắt hết hiệu ứng âm (menu F1), nhạc vẫn chạy
static var max_voices: int = 24     # số âm tối đa kêu cùng lúc (menu F1)
static var _cache: Dictionary = {}
static var _cache_lock := Mutex.new()   # luồng phụ tạo sẵn âm trong lúc luồng chính có thể cũng đang đọc
static var _last: Dictionary = {}
static var _music_tracks: Dictionary = {}
static var _music_wanted: String = ""
static var _music_task: int = -1
static var _sfx_ready: bool = false
static var _music_files: Dictionary = {}

var players: Array = []
var voice_name: PackedStringArray = PackedStringArray()
var voice_start: PackedFloat64Array = PackedFloat64Array()
var music_a: AudioStreamPlayer
var music_b: AudioStreamPlayer
var music_now: String = ""
var music_tween: Tween

# ---------- Gọi từ mọi nơi ----------

# Nhặt liên tục: mỗi lần nhặt cao lên một nốt ngũ cung (lên tới 2 quãng tám), ngừng 0.6 giây thì về lại
static var _chain := {}
static func chain(tree: SceneTree, sound_name: String) -> void:
	var now := Time.get_ticks_msec()
	var c: Array = _chain.get(sound_name, [0, 0])
	var n: int = c[0] + 1 if now - int(c[1]) < 600 else 0
	_chain[sound_name] = [n, now]
	var step := mini(n, 10)
	var ratio: float = PENTA_RATIOS[step % 5] * pow(2.0, floorf(step / 5.0))
	play(tree, sound_name, 0.0, ratio)

static func play(tree: SceneTree, sound_name: String, pitch_jitter: float = 0.06, pitch_set: float = 0.0) -> void:
	if muted:
		return
	var h := _get_host(tree)
	if h == null or not h.is_inside_tree():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(sound_name, -9.0)) < float(MIN_GAP.get(sound_name, 0.0)):
		return
	var slot := h._pick_voice(sound_name)
	if slot < 0:
		return
	var stream := _stream(sound_name) if _sfx_ready else _cached(sound_name)
	if stream == null:
		return   # luồng phụ chưa tạo xong âm này (chỉ trong vài giây đầu)
	_last[sound_name] = now
	var p: AudioStreamPlayer = h.players[slot]
	h.voice_name[slot] = sound_name
	h.voice_start[slot] = now
	p.stream = stream
	var pitch := 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	if PENTA.has(sound_name):
		pitch = PENTA_RATIOS[randi() % PENTA_RATIOS.size()]
	if pitch_set > 0.0:
		pitch = pitch_set
	p.pitch_scale = pitch
	p.play()

# track: "menu", "battle", "boss" hoặc "" để tắt nhạc
static func music(tree: SceneTree, track: String) -> void:
	var h := _get_host(tree)
	if h == null:
		return
	_music_wanted = track   # _process của nút quản lý sẽ đổi nhạc

# Số âm đang kêu (hiện trong menu F1)
static func active_voices() -> int:
	if not is_instance_valid(_host):
		return 0
	var n := 0
	for i in mini(max_voices, MAX_POOL):
		if (_host.players[i] as AudioStreamPlayer).playing:
			n += 1
	return n

static func _get_host(tree: SceneTree) -> Sound:
	if tree == null or disabled or DisplayServer.get_name() == "headless":
		return null
	if not is_instance_valid(_host):
		_host = Sound.new()
		tree.root.add_child.call_deferred(_host)   # nằm ở root nên không mất khi tải lại cảnh
	return _host

# ---------- Nút quản lý ----------

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	voice_name.resize(MAX_POOL)
	voice_start.resize(MAX_POOL)
	for i in MAX_POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		players.append(p)
		add_child(p)
	music_a = AudioStreamPlayer.new()
	music_b = AudioStreamPlayer.new()
	for m: AudioStreamPlayer in [music_a, music_b]:
		m.bus = "Music"
		m.volume_db = -80.0
		add_child(m)
	# Tạo 3 bản nhạc và mọi hiệu ứng âm trong luồng phụ để game không bị khựng
	if _music_tracks.is_empty() and _music_task == -1:
		_music_task = WorkerThreadPool.add_task(Sound._build_all_music)

# Chọn máy phát rảnh; trả -1 nếu âm này đã kêu đủ số bản hoặc hết chỗ
func _pick_voice(sound_name: String) -> int:
	var limit := mini(max_voices, MAX_POOL)
	var same := 0
	var free := -1
	var oldest := -1
	for i in limit:
		var p: AudioStreamPlayer = players[i]
		if not p.playing:
			if free < 0:
				free = i
			continue
		if voice_name[i] == sound_name:
			same += 1
		elif not IMPORTANT.has(voice_name[i]) and (oldest < 0 or voice_start[i] < voice_start[oldest]):
			oldest = i
	if same >= int(MAX_SAME.get(sound_name, 3)):
		return -1
	if free >= 0:
		return free
	if IMPORTANT.has(sound_name):
		if oldest < 0:   # toàn âm quan trọng: giành máy phát cũ nhất
			for i in limit:
				if oldest < 0 or voice_start[i] < voice_start[oldest]:
					oldest = i
		return oldest
	return -1

func _ready() -> void:
	# Mọi nút bấm trong game đều kêu "cốc" tiếng mõ khi bấm
	get_tree().node_added.connect(_on_node_added)

func _on_node_added(n: Node) -> void:
	if n is BaseButton and not n.has_meta("sfx_click"):
		n.set_meta("sfx_click", true)
		(n as BaseButton).pressed.connect(func() -> void: Sound.play(get_tree(), "click", 0.04))

func _exit_tree() -> void:
	if _music_task != -1:
		WorkerThreadPool.wait_for_task_completion(_music_task)
		_music_task = -1

func _process(_delta: float) -> void:
	if music_now != _music_wanted:
		_switch_music()

func _switch_music() -> void:
	if music_now == _music_wanted:
		return
	var stream: AudioStream = null
	if _music_wanted != "":
		if not _music_files.has(_music_wanted):
			_music_files[_music_wanted] = _file_stream("music_" + _music_wanted)   # chỉ dò file một lần
		stream = _music_files[_music_wanted]
		if stream == null:
			_cache_lock.lock()
			stream = _music_tracks.get(_music_wanted)
			_cache_lock.unlock()
			if stream == null:
				return   # bài này chưa tạo xong, _process sẽ thử lại
	music_now = _music_wanted
	# Chuyển nhạc mượt: bài cũ nhỏ dần, bài mới to dần
	var old := music_a
	music_a = music_b
	music_b = old
	if music_tween != null and music_tween.is_valid():
		music_tween.kill()
	var t := create_tween().set_parallel(true)
	music_tween = t
	t.tween_property(music_b, "volume_db", -80.0, 1.2)
	var faded := music_b
	t.chain().tween_callback(func() -> void:
		if faded != music_a:
			faded.stop())
	if stream != null:
		music_a.stream = stream
		music_a.volume_db = -40.0
		music_a.play()
		t.tween_property(music_a, "volume_db", -6.0, 1.2)

# ---------- Tạo âm ----------

static func _file_stream(sound_name: String) -> AudioStream:
	for ext in ["ogg", "wav", "mp3"]:
		var path := "res://sounds/%s.%s" % [sound_name, ext]
		if ResourceLoader.exists(path):
			return load(path)
	return null

static func _cached(sound_name: String) -> AudioStream:
	_cache_lock.lock()
	var s: AudioStream = _cache.get(sound_name)
	_cache_lock.unlock()
	return s

static func _stream(sound_name: String) -> AudioStream:
	_cache_lock.lock()
	var cached: bool = _cache.has(sound_name)
	var hit: AudioStream = _cache.get(sound_name)
	_cache_lock.unlock()
	if cached:
		return hit
	var s: AudioStream = _file_stream(sound_name)
	if s == null and DEFS.has(sound_name):
		var mix := PackedFloat32Array()
		for layer: Dictionary in DEFS[sound_name]:
			var buf := _render_layer(layer, RATE)
			if buf.size() > mix.size():
				var old_size := mix.size()
				mix.resize(buf.size())
				for i in range(old_size, mix.size()):
					mix[i] = 0.0
			for i in buf.size():
				mix[i] += buf[i]
		s = _to_wav(mix, RATE, false)
	_cache_lock.lock()
	_cache[sound_name] = s
	_cache_lock.unlock()
	return s

static func _osc(wave: String, phase: float) -> float:
	match wave:
		"square":
			return 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		"triangle":
			return 4.0 * absf(fmod(phase, 1.0) - 0.5) - 1.0
		"noise":
			return randf() * 2.0 - 1.0
	return sin(phase * TAU)

# Một lớp âm: các nốt nối tiếp nhau, mỗi nốt trượt tần số; tắt dần đều hoặc ngân kiểu chuông
static func _render_layer(layer: Dictionary, rate: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var wave: String = layer["wave"]
	var vol: float = layer["vol"]
	var decay: float = layer.get("decay", 0.0)
	var attack: float = maxf(float(layer.get("at", 0.004)), 0.001)
	var mod_ratio: float = layer.get("mod", 1.41)
	var idx: float = layer.get("idx", 2.0)
	var lp: float = layer.get("lp", 1.0)
	var hp: float = layer.get("hp", 0.0)
	var vib: float = layer.get("vib", 0.0)
	var delay := int(float(layer.get("delay", 0.0)) * rate)
	out.resize(delay)
	out.fill(0.0)
	var phase := 0.0
	var mphase := 0.0
	var lp_y := 0.0
	var hp_y := 0.0
	var fade := 0.01 * rate
	for note: Array in layer["notes"]:
		var n := int(float(note[2]) * rate)
		var f0: float = note[0]
		var f1: float = note[1]
		var start := out.size()
		out.resize(start + n)
		var rest := f0 < 0.0 or (f0 == 0.0 and wave != "noise")
		var d := exp(-1.0 / (decay * rate)) if decay > 0.0 else 1.0
		var env_e := 1.0
		for i in n:
			if rest:
				out[start + i] = 0.0   # khoảng lặng
				continue
			var k := float(i) / n
			var t := float(i) / rate
			var f := lerpf(f0, f1, k)
			if vib > 0.0:
				f *= 1.0 + sin(t * TAU * 5.5) * vib * minf(t * 5.0, 1.0)
			phase += f / rate
			var env := minf(1.0, i / (attack * rate))
			if decay > 0.0:
				env_e *= d
				env *= env_e * minf(1.0, (n - i) / fade)
			else:
				env *= pow(1.0 - k, 1.6)
			var s: float
			match wave:
				"fm":
					mphase += f * mod_ratio / rate
					s = sin(phase * TAU + idx * env * sin(mphase * TAU))   # độ sáng giảm theo độ to: tiếng chiêng
				"pluck":
					s = (sin(phase * TAU) + 0.5 * sin(phase * TAU * 2.0) * exp(-t * 12.0) + 0.3 * sin(phase * TAU * 3.0) * exp(-t * 20.0)) * 0.6
				_:
					s = _osc(wave, phase)
			if lp < 1.0:
				lp_y += lp * (s - lp_y)
				s = lp_y
			if hp > 0.0:
				hp_y += hp * (s - hp_y)
				s -= hp_y
			out[start + i] = s * env * vol
	return out

static func _to_wav(samples: PackedFloat32Array, rate: int, looped: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = bytes
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = samples.size()
	return w

# ---------- Nhạc nền: ngũ cung dân gian, sáo / đàn bầu / đàn tranh / trống cơm / mõ / chiêng ----------

const RHYTHMS := [
	[1, 0, 1, 1, 1, 0, 1, 0],
	[1, 1, 1, 0, 1, 0, 0, 0],
	[1, 0, 0, 1, 1, 0, 1, 1],
	[1, 0, 1, 0, 1, 1, 1, 0],
	[1, 0, 0, 0, 1, 0, 1, 0],
	[1, 1, 0, 1, 1, 0, 0, 0],
]

static func _build_all_music() -> void:
	# Tiếng giao diện ngắn tạo trước tiên để menu có tiếng mõ ngay
	for sound_name: String in ["click", "pick", "buy"]:
		_stream(sound_name)
	# Bài menu tạo trước để vào game là có nhạc ngay
	_store_track("menu", _build_track({
		"bpm": 70, "bars": 8, "scale": [0, 2, 5, 7, 9], "root": 220.0, "lead": "flute",
		"density": 0.5, "seed": 11, "drums": 0, "drone": true, "gong_every": 8}))
	# Tạo sẵn mọi hiệu ứng âm để lần đầu phát (tiếng chiêng boss dài 3 giây) không làm game khựng
	for sound_name: String in DEFS.keys():
		_stream(sound_name)
	_sfx_ready = true
	_store_track("battle", _build_track({
		"bpm": 116, "bars": 16, "scale": [0, 2, 4, 7, 9], "root": 220.0, "lead": "bau",
		"density": 0.8, "seed": 23, "drums": 1, "drone": false, "gong_every": 8}))
	# Nhạc riêng từng bản đồ: Bãi tha ma trầm buồn (điệu oán), Đầm lầy sen thong thả (điệu bắc, đàn tranh)
	_store_track("battle_tha_ma", _build_track({
		"bpm": 104, "bars": 16, "scale": [0, 3, 5, 7, 10], "root": 207.6, "lead": "flute",
		"density": 0.7, "seed": 51, "drums": 1, "drone": true, "gong_every": 4}))
	_store_track("battle_dam_lay", _build_track({
		"bpm": 112, "bars": 16, "scale": [0, 2, 5, 7, 9], "root": 246.9, "lead": "bau",
		"density": 0.75, "seed": 67, "drums": 1, "drone": false, "gong_every": 8}))
	# Vô tận: dồn dập hơn, điệu oán, trống mạnh, chiêng mỗi 2 nhịp
	_store_track("endless", _build_track({
		"bpm": 150, "bars": 16, "scale": [0, 1, 5, 7, 8], "root": 185.0, "lead": "bau",
		"density": 1.0, "seed": 91, "drums": 2, "drone": true, "gong_every": 2}))
	_store_track("boss", _build_track({
		"bpm": 138, "bars": 16, "scale": [0, 3, 5, 7, 10], "root": 196.0, "lead": "flute",
		"density": 0.95, "seed": 37, "drums": 2, "drone": true, "gong_every": 4}))

static func _store_track(track: String, w: AudioStreamWAV) -> void:
	_cache_lock.lock()
	_music_tracks[track] = w
	_cache_lock.unlock()

static func _build_track(cfg: Dictionary) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg["seed"])
	var beat := 60.0 / float(cfg["bpm"])
	var half := beat * 0.5
	var bars: int = cfg["bars"]
	var scale: Array = cfg["scale"]
	var root: float = cfg["root"]
	var buf := PackedFloat32Array()
	buf.resize(int(bars * 4 * beat * MUSIC_RATE))
	buf.fill(0.0)

	# --- Giai điệu: câu nhạc có cấu trúc a a' b c | d d' b kết, lặp lại thì lên quãng tám ---
	var motifs := {}
	for key: String in ["a", "b", "c", "d"]:
		motifs[key] = _make_motif(rng, float(cfg["density"]), 3 + rng.randi_range(0, 4), -1)
	motifs["a2"] = _vary(rng, motifs["a"])
	motifs["d2"] = _vary(rng, motifs["d"])
	motifs["c"] = _make_motif(rng, float(cfg["density"]), 4, 3)     # kết lửng ở bậc chủy
	motifs["end"] = _make_motif(rng, 0.4, 6, 5)                      # kết về chủ âm
	var form := ["a", "a2", "b", "c", "d", "d2", "b", "end"]
	var lead: String = cfg["lead"]
	var prev_f := 0.0
	for bar in bars:
		var lift := 5 if (bar >= 8 and bar < 12) else 0   # lượt hai: lên quãng tám cho sôi nổi
		var motif: Array = motifs[form[bar % form.size()]]
		for j in motif.size():
			var slot: int = motif[j][0]
			var next_slot: int = motif[j + 1][0] if j + 1 < motif.size() else 8
			var f := _step_freq(int(motif[j][1]) + lift, scale, root) * 2.0
			var t0 := (bar * 8 + slot) * half
			var dur := (next_slot - slot) * half
			var grace := 0.0
			if dur >= beat and rng.randf() < 0.45:
				grace = _step_freq(int(motif[j][1]) + lift + 1, scale, root) * 2.0   # luyến từ nốt trên xuống
			_instrument(buf, lead, t0, dur * 0.97, f, prev_f if lead == "bau" else grace, 0.2)
			prev_f = f

	# --- Đàn tranh rải hợp âm ngũ cung, bè trầm, trống ---
	var drums: int = cfg["drums"]
	for bar in bars:
		var chord_root := 0 if bar % 4 < 2 else (3 if bar % 4 == 2 else 1)
		if bar % 8 == 7:
			chord_root = 0
		for s in 8:
			var t := (bar * 8 + s) * half
			if drums == 0 and s % 2 == 1:
				continue
			var arp := [0, 2, 4, 5, 4, 2, 1, 3]
			var st: int = chord_root + int(arp[s])
			_instrument(buf, "tranh", t, half * 3.0, _step_freq(st, scale, root), 0.0, 0.07 if drums > 0 else 0.09)
		for b in 4:
			var t := (bar * 4 + b) * beat
			if b % 2 == 0:
				_instrument(buf, "bass", t, beat * 1.8, _step_freq(chord_root, scale, root) * 0.5, 0.0, 0.2)
			if drums >= 1:
				_instrument(buf, "trong" if drums == 1 else "trong_lon", t, 0.3, 0.0, 0.0, 0.35 if b % 2 == 0 else 0.22)
				_instrument(buf, "mo", t + beat * 0.5, 0.06, 0.0, 0.0, 0.12)
				if b == 3:
					_instrument(buf, "trong", t + beat * 0.5, 0.25, 0.0, 0.0, 0.2)
				if drums == 2:
					_instrument(buf, "mo", t + beat * 0.25, 0.05, 0.0, 0.0, 0.07)
					_instrument(buf, "mo", t + beat * 0.75, 0.05, 0.0, 0.0, 0.07)
			elif b == 2:
				_instrument(buf, "mo", t, 0.06, 0.0, 0.0, 0.06)
		if bar % int(cfg["gong_every"]) == 0:
			_instrument(buf, "gong", bar * 4 * beat, beat * 6.0, root * 0.5, 0.0, 0.16 if drums > 0 else 0.1)

	# --- Tiếng ngân nền (đàn đáy) cho không khí đêm ma mị ---
	if cfg["drone"]:
		var cycles := roundf(root * 0.5 * buf.size() / MUSIC_RATE)   # số chu kỳ tròn để lặp bài không bị "tách"
		for i in buf.size():
			var k := float(i) / buf.size()
			buf[i] += sin(k * cycles * TAU) * (0.035 + 0.015 * sin(k * 4.0 * TAU))

	# Chuẩn hóa độ to để 3 bài nghe đều nhau
	var peak := 0.001
	for v in buf:
		peak = maxf(peak, absf(v))
	var g := 0.8 / peak
	for i in buf.size():
		buf[i] *= g
	return _to_wav(buf, MUSIC_RATE, true)

# Bậc ngũ cung (0, 1, 2...) -> tần số; 5 bậc = 1 quãng tám
static func _step_freq(step: int, scale: Array, root: float) -> float:
	var semis: int = int(scale[posmod(step, 5)]) + 12 * floori(step / 5.0)
	return root * pow(2.0, semis / 12.0)

# Một ô nhịp giai điệu: [[vị trí nửa phách, bậc], ...]; end_step >= 0 thì nốt cuối dừng ở bậc đó
static func _make_motif(rng: RandomNumberGenerator, density: float, start: int, end_step: int) -> Array:
	var rhythm: Array = RHYTHMS[rng.randi() % RHYTHMS.size()].duplicate()
	for i in range(1, 8):
		if rhythm[i] == 1 and rng.randf() > density:
			rhythm[i] = 0
	var out := []
	var step := start
	for i in 8:
		if rhythm[i] == 0:
			continue
		out.append([i, step])
		var r := rng.randf()
		step = clampi(step + (1 if r < 0.4 else (-1 if r < 0.8 else rng.randi_range(-2, 2))), 0, 9)
	if end_step >= 0 and out.size() > 0:
		out[out.size() - 1][1] = end_step
	return out

static func _vary(rng: RandomNumberGenerator, motif: Array) -> Array:
	var out := []
	for n: Array in motif:
		out.append(n.duplicate())
	for i in range(maxi(out.size() - 2, 0), out.size()):
		out[i][1] = clampi(int(out[i][1]) + rng.randi_range(-2, 2), 0, 9)
	return out

const INSTRUMENT_ENV := {
	"flute": [4.0, 0.04], "bau": [1.4, 0.012], "tranh": [0.45, 0.003], "bass": [0.6, 0.006],
	"gong": [1.6, 0.01], "trong": [0.09, 0.002], "trong_lon": [0.16, 0.002], "mo": [0.022, 0.001],
}

static func _noise_at(i: int) -> float:
	return fmod(absf(sin(i * 12.9898) * 43758.5453), 1.0) * 2.0 - 1.0

# Các nhạc cụ. from_f: đàn bầu trượt từ nốt trước, sáo luyến từ nốt này. Vượt cuối bài thì quấn về đầu (lặp liền mạch).
static func _instrument(buf: PackedFloat32Array, kind: String, start_s: float, dur: float, freq: float, from_f: float, vol: float) -> void:
	var size := buf.size()
	var start := int(start_s * MUSIC_RATE)
	var n := int(dur * MUSIC_RATE)
	var phase := 0.0
	var mphase := 0.0
	var env_e := 1.0
	var shape: Array = INSTRUMENT_ENV.get(kind, [1.0, 0.005])   # [độ ngân giây, thời gian vào tiếng]
	var tau: float = shape[0]
	var attack: float = shape[1]
	var d := exp(-1.0 / (tau * MUSIC_RATE))
	var release := 0.02 * MUSIC_RATE
	var lp_y := 0.0
	for i in n:
		var t := float(i) / MUSIC_RATE
		env_e *= d
		var env := minf(1.0, t / attack) * env_e * minf(1.0, (n - i) / release)
		var s := 0.0
		match kind:
			"flute":
				var f := freq
				if from_f > 0.0 and t < 0.07:
					f = lerpf(from_f, freq, t / 0.07)
				f *= 1.0 + sin(t * TAU * 5.0) * 0.008 * clampf((t - 0.15) * 4.0, 0.0, 1.0)
				phase += f / MUSIC_RATE
				lp_y += 0.05 * (_noise_at(start + i) - lp_y)
				s = sin(phase * TAU) + 0.12 * sin(phase * TAU * 2.0) + lp_y * 0.5
				env *= minf(1.0, (n - i) / (0.06 * MUSIC_RATE))
			"bau":
				var f := freq
				if from_f > 0.0 and absf(from_f / freq - 1.0) < 0.5 and t < 0.08:
					f = lerpf(from_f, freq, smoothstep(0.0, 0.08, t))   # trượt phím đàn bầu
				f *= 1.0 + sin(t * TAU * 5.5) * 0.014 * clampf((t - 0.18) * 3.0, 0.0, 1.0)
				phase += f / MUSIC_RATE
				s = sin(phase * TAU) + 0.25 * sin(phase * TAU * 2.0) * exp(-t * 3.0)
			"tranh":
				phase += freq / MUSIC_RATE
				s = sin(phase * TAU) + 0.5 * sin(phase * TAU * 2.0) * exp(-t * 10.0) + 0.3 * sin(phase * TAU * 3.0) * exp(-t * 18.0)
			"bass":
				phase += freq / MUSIC_RATE
				s = 4.0 * absf(fmod(phase, 1.0) - 0.5) - 1.0
			"gong":
				phase += freq / MUSIC_RATE
				mphase += freq * 1.41 / MUSIC_RATE
				s = sin(phase * TAU + 3.0 * env * sin(mphase * TAU))
			"trong":
				phase += lerpf(190.0, 120.0, minf(t / 0.08, 1.0)) / MUSIC_RATE
				s = sin(phase * TAU) + _noise_at(start + i) * 0.15 * exp(-t * 60.0)
			"trong_lon":
				phase += lerpf(110.0, 50.0, minf(t / 0.12, 1.0)) / MUSIC_RATE
				s = sin(phase * TAU) + _noise_at(start + i) * 0.2 * exp(-t * 40.0)
			"mo":
				phase += 1050.0 / MUSIC_RATE
				s = sin(phase * TAU) + 0.3 * sin(phase * TAU * 2.4)
		buf[(start + i) % size] += s * env * vol
