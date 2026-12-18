extends "res://scripts/summon_base.gd"

# Hình nhân giấy: gọi những hình nhân giấy trắng dán bùa đỏ, chạy theo đánh quái gần nhất.

func _init() -> void:
	weapon_name = "Hình nhân giấy"
	damage = 9.0
	count = 2
	interval = 6.0
	life = 12.0
	speed_move = 5.5
	reach = 1.1
	hit_cd = 0.55
	color = Color(0.95, 0.93, 0.85)

func _make_body(h: Node3D) -> void:
	if _model(h, "paper_doll", 1.0, Color(1.0, 0.85, 0.45) if evolved else Color.WHITE, 0.5 if evolved else 0.1):
		return
	var paper := Color(1.0, 0.85, 0.35) if evolved else Color(0.95, 0.93, 0.85)
	_box(h, Vector3(0.45, 0.6, 0.08), Vector3(0, 0.55, 0), paper, 0.25)          # thân
	_box(h, Vector3(0.3, 0.3, 0.08), Vector3(0, 1.0, 0), paper, 0.25)            # đầu
	_box(h, Vector3(0.7, 0.1, 0.06), Vector3(0, 0.72, 0), paper, 0.25)           # tay
	_box(h, Vector3(0.12, 0.3, 0.09), Vector3(0, 0.55, 0.01), Color(0.9, 0.15, 0.1), 0.8)   # bùa đỏ
	if evolved:
		_box(h, Vector3(0.06, 0.9, 0.06), Vector3(0.38, 0.6, 0), Color(1.0, 0.75, 0.3), 0.8)   # giáo

# Tiến hóa: Thiên Binh Giấy (cặp Bùa sai khiến)
func evolve() -> void:
	evolved = true
	weapon_name = "Thiên Binh Giấy"
	count += 2
	damage *= 1.8
	reach += 0.4

func upgrade() -> void:
	level += 1
	if level == max_level:
		count += 1
		damage *= 1.6
		return
	match level:
		2: count += 1
		3: damage *= 1.3
		4: life += 4.0
		5: speed_move *= 1.3

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Thêm 1 hình nhân"
		3: return "Sát thương +30%"
		4: return "Tồn tại lâu thêm 4 giây"
		5: return "Chạy nhanh hơn 30%"
	return "TỐI ĐA: thêm 1 hình nhân, sát thương +60%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi đòn", "%.1f" % summon_damage()],
		["Số hình nhân", str(want_count())],
		["Tồn tại", "%.1f giây" % (player.dur(life) * player.summon_life)],
	]
