extends Node3D

const DEBUG_MENU := preload("res://scripts/debug_menu.gd")
const WORLD_GEN := preload("res://scripts/world_gen.gd")
const BREAKABLE := preload("res://scripts/breakable.gd")
const MAIN_MENU := preload("res://scripts/main_menu.gd")
const SETTINGS := preload("res://scripts/settings.gd")
# Mỗi loại quái: chỉ số gốc + đợt bắt đầu xuất hiện + trọng số ngẫu nhiên
const ENEMY_TYPES := [
	{"name": "Ma thường", "hp": 25.0, "speed": 3.0, "damage": 3.0, "xp": 1, "scale": 1.0,
		"color": Color(0.75, 0.7, 0.85), "min_wave": 1, "weight": 10},
	{"name": "Ma trơi", "hp": 10.0, "speed": 4.8, "damage": 3.0, "xp": 1, "scale": 0.7,
		"color": Color(0.35, 0.95, 0.8), "min_wave": 2, "weight": 5},
	{"name": "Trâu ma", "hp": 60.0, "speed": 1.8, "damage": 6.0, "xp": 4, "scale": 1.5,
		"color": Color(0.55, 0.35, 0.2), "min_wave": 4, "weight": 3, "floats": false},
	# Quái có hành vi riêng ("ai", xem enemy.gd)
	{"name": "Ma lửa", "hp": 16.0, "speed": 2.6, "damage": 3.0, "xp": 2, "scale": 0.9,
		"color": Color(1.0, 0.7, 0.45), "min_wave": 3, "weight": 3, "ai": "ranged"},
	{"name": "Ma da", "hp": 30.0, "speed": 3.0, "damage": 4.0, "xp": 2, "scale": 1.0,
		"color": Color(0.6, 0.85, 0.8), "min_wave": 4, "weight": 3, "ai": "diver"},
	{"name": "Cương thi", "hp": 55.0, "speed": 2.3, "damage": 5.0, "xp": 3, "scale": 1.1,
		"color": Color(0.8, 0.85, 0.95), "min_wave": 5, "weight": 3, "ai": "hopper", "floats": false},
	{"name": "Quỷ bộc", "hp": 18.0, "speed": 3.8, "damage": 4.0, "xp": 2, "scale": 0.9,
		"color": Color(1.0, 0.75, 0.6), "min_wave": 6, "weight": 2, "ai": "bomber", "floats": false},
	{"name": "Ma gương", "hp": 45.0, "speed": 2.6, "damage": 4.0, "xp": 3, "scale": 1.15,
		"color": Color(0.85, 0.9, 1.0), "min_wave": 8, "weight": 2, "splits": 1},
]
# Quái chỉ sinh ra từ quái khác / trùm (không tự xuất hiện)
const MINION_TYPES := [
	{"name": "Ma gương con", "hp": 15.0, "speed": 3.4, "damage": 3.0, "xp": 1, "scale": 0.65,
		"color": Color(0.8, 0.9, 1.0)},
	{"name": "Ma rước đèn", "hp": 70.0, "speed": 2.6, "damage": 4.0, "xp": 3, "scale": 1.1,
		"color": Color(1.0, 0.8, 0.45), "ai": "march", "lifetime": 26.0, "gold_drop": 0.8},
	{"name": "Hồ ly ảo ảnh", "hp": 60.0, "speed": 3.0, "damage": 5.0, "xp": 2, "scale": 1.6,
		"color": Color(1.0, 0.7, 0.95), "ai": "ranged", "lifetime": 12.0},
]
# Boss: to, chậm, máu trâu, biết gồng rồi lao tới (hành vi nằm trong enemy.gd)
const BOSS_TYPE := {"name": "Ma Chúa", "hp": 800.0, "speed": 2.4, "damage": 14.0, "xp": 60, "scale": 2.8,
	"color": Color(0.4, 0.12, 0.5), "boss": true}
# Các trùm luân phiên: mỗi trận xáo thứ tự, mỗi lần ra một trùm khác nhau
const BOSS_TYPES := [
	BOSS_TYPE,
	{"name": "Thủy quái", "hp": 900.0, "speed": 1.8, "damage": 13.0, "xp": 60, "scale": 2.6,
		"color": Color(0.45, 0.8, 0.85), "boss": true, "ai": "boss_water", "floats": true},
	{"name": "Hồ ly chín đuôi", "hp": 700.0, "speed": 3.4, "damage": 12.0, "xp": 60, "scale": 2.3,
		"color": Color(1.0, 0.8, 0.6), "boss": true, "ai": "boss_fox"},
]
var boss_order: Array = []
var spawn_rate_mult: float = 1.0   # Nguyệt thực: < 1 = quái ra dày hơn
const EVENTS := preload("res://scripts/events.gd")

@export var enemy_scene: PackedScene
@export var spawn_radius: float = 20.0
@export var wave_duration: float = 45.0   # giây mỗi đợt
@export var elite_wave_every: int = 3     # cứ mỗi N đợt có một đợt tinh anh
@export var max_enemies: int = 300
@export var win_minutes: float = 12.0     # sống đủ bấy nhiêu phút là thắng
@export var boss_every_minutes: float = 5.0   # boss xuất hiện ở phút 5, 10, ... (trước giờ thắng)
@export var boss_hp: float = 1600.0           # máu gốc của boss, vẫn nhân theo thời gian
@export var max_breakables: int = 5           # số chum/vò/đèn lồng tối đa quanh người chơi
# Cân bằng: mỗi phút quái mạnh thêm bao nhiêu (menu F1 chỉnh được)
# Hệ số = đầu trận + tăng đều × phút + tăng tốc × phút²: đầu trận yếu, về sau mạnh dần nhanh hơn
@export var hp_start: float = 0.6
@export var hp_growth: float = 0.25
@export var hp_accel: float = 0.03
@export var boss_hp_growth: float = 0.6   # mỗi boss sau có thêm 60% máu so với boss đầu
# Kiểu Vampire Survivors: luôn giữ tối thiểu ngần này quái quanh người chơi, tăng theo phút
@export var min_alive_base: int = 12
@export var min_alive_per_min: float = 18.0
@export var late_alive_per_min: float = 14.0   # cuối trận: mức quái tối thiểu tăng thêm mỗi phút
@export var late_dmg_accel: float = 0.04      # cuối trận: sát thương quái cộng thêm × (phút sau late_start)²
@export var dmg_start: float = 1.0
@export var dmg_growth: float = 0.07
@export var dmg_accel: float = 0.008
# Đàn quái: vào lúc ngẫu nhiên, một bầy ma ùa tới từ một hướng
# Cuối trận (từ phút late_start): quái ra nhanh, đông, trâu hơn; hồi máu bị Âm khí giảm
@export var late_start: float = 6.0
@export var late_hp_accel: float = 1.0       # máu cộng thêm × (phút sau late_start)²
@export var late_spawn_boost: float = 0.4    # mỗi phút sau late_start: tốc sinh quái +25%
@export var spawn_speedup: float = 0.085     # mỗi phút: khoảng cách giữa các lượt sinh quái ngắn lại bấy nhiêu giây
@export var heal_penalty: float = 0.3         # Âm khí: giảm 30% hồi máu
@export var horde_min_gap: float = 90.0
@export var horde_max_gap: float = 170.0
@export var horde_base_size: int = 18
@export var sky_lantern_gap: float = 75.0   # giây giữa hai lần Đèn trời hạ xuống (0 = tắt)
var next_sky_lantern: float = 50.0
var next_shrine: float = 35.0

@onready var player: Node3D = $Player
@onready var hud: CanvasLayer = $CanvasLayer
@onready var spawn_timer: Timer = $SpawnTimer

var world: Node3D
var elapsed: float = 0.0
var wave: int = 1
var spawning_enabled: bool = true      # menu debug điều khiển
var wave_clock_running: bool = true    # menu debug điều khiển
var run_won: bool = false
# Chế độ Vô tận: chọn "Tiếp tục" sau khi thắng; trận kéo dài tới khi gục, tính điểm lên bảng xếp hạng
var endless: bool = false
var endless_from: float = 0.0     # giây lúc bắt đầu Vô tận
var endless_gold0: int = 0        # vàng đã cất lúc thắng (Vô tận chỉ cất phần thêm)
var endless_rank: int = -1        # hạng của lượt vừa chơi trên bảng điểm (-1: không lọt)
static var endless_boss_minutes: float = 2.0   # Vô tận: cứ bấy nhiêu phút một trùm (F1)
var bosses_spawned: int = 0
var breakable_timer: float = 0.0
var next_horde: float = 0.0
var gold_banked: bool = false
var menu: CanvasLayer
var difficulty: int = 1
var diff_hp: float = 1.0      # hệ số máu quái theo độ khó (F1 chỉnh được)
var night_dmg: float = 1.0    # canh khuya quái dữ hơn (night_cycle.gd)
var diff_dmg: float = 1.0     # hệ số sát thương quái theo độ khó (F1 chỉnh được)

const LOADING := preload("res://scripts/loading_screen.gd")
const INTRO := preload("res://scripts/intro.gd")

func _ready() -> void:
	I18n.apply_saved()
	InkPost.attach(get_node_or_null("Camera3D") as Camera3D)
	Merchant.locked = []   # món giữ ở gánh hàng chỉ có tác dụng trong một trận
	world = WORLD_GEN.new()
	add_child(world)
	world.apply_map(Maps.selected())
	world.generate(randi() % 1000000)
	var ev := EVENTS.new()
	ev.name = "Events"
	add_child(ev)
	var nc = load("res://scripts/night_cycle.gd").new()
	nc.main = self
	nc.name = "NightCycle"
	add_child(nc)
	player.global_position = Vector3(0, 1, 0)
	# Đặt camera ngay trên người chơi (lúc menu game tạm dừng nên camera chưa tự bám theo)
	var cam: Camera3D = $Camera3D
	cam.global_position = player.global_position + cam.offset
	SETTINGS.apply(get_tree())
	hud.setup(player)
	menu = MAIN_MENU.new()
	menu.setup(hud, player, self)
	add_child(menu)
	if hud.quick_restart:
		hud.quick_restart = false
		start_run()
	else:
		menu.open_main_menu()
		Sound.music(get_tree(), "menu")
		# Lần đầu mở game: màn chờ rồi phim mở đầu (nếu chưa xem)
		LOADING.show_boot(self, func() -> void: INTRO.play_if_needed(self))
	_make_fade()
	player.died.connect(_bank_gold)
	next_horde = randf_range(horde_min_gap, horde_max_gap)
	_update_spawn_interval()
	hud.update_wave(wave, elapsed, _is_elite_wave())

	if OS.is_debug_build():
		var dbg: CanvasLayer = DEBUG_MENU.new()
		dbg.setup(player, self, hud)
		add_child(dbg)

# Đèn trời đáp ở một chỗ đi được, cách người chơi 9-16m
func _spawn_sky_lantern() -> void:
	for i in 20:
		var a := randf() * TAU
		var pos := player.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(9.0, 16.0)
		if world.is_walkable(pos):
			SkyLantern.spawn(self, pos)
			return

func _process(delta: float) -> void:
	if wave_clock_running:
		elapsed += delta
		if player.heal_mult == 1.0 and heal_penalty > 0.0 and elapsed >= late_start * 60.0:
			player.heal_mult = 1.0 - heal_penalty
			hud.announce("ÂM KHÍ DÂNG CAO! Hồi máu giảm %d%%" % roundi(heal_penalty * 100.0), Color(0.7, 0.5, 1.0))
	var new_wave := int(elapsed / wave_duration) + 1
	if new_wave != wave:
		wave = new_wave
		_on_new_wave()
	hud.win_seconds = win_minutes * 60.0
	hud.update_wave(wave, elapsed, _is_elite_wave())
	if not run_won and not player.is_dead and elapsed >= win_minutes * 60.0:
		_win()
	var next_boss := (bosses_spawned + 1) * boss_every_minutes * 60.0
	if endless:
		next_boss = endless_from + (bosses_spawned - _bosses_at_win + 1) * endless_boss_minutes * 60.0
	if (next_boss < win_minutes * 60.0 or endless) and elapsed >= next_boss:
		bosses_spawned += 1
		spawn_boss()

	if spawning_enabled and elapsed >= next_horde:
		next_horde = elapsed + randf_range(horde_min_gap, horde_max_gap) * (0.5 if elapsed > 600.0 else 1.0)
		if elapsed > 600.0:
			spawn_horde()   # sau phút 10: quái tràn gấp đôi
		spawn_horde()
	if spawning_enabled and sky_lantern_gap > 0.0 and elapsed >= next_sky_lantern and not player.is_dead:
		next_sky_lantern = elapsed + sky_lantern_gap * randf_range(0.8, 1.2)
		_spawn_sky_lantern()
	if spawning_enabled and Shrine.every > 0.0 and elapsed >= next_shrine and not player.is_dead:
		next_shrine = elapsed + Shrine.every * randf_range(0.8, 1.2)
		if get_tree().get_node_count_in_group("shrine") < 2:
			Shrine.spawn_near(self, player.global_position)
	breakable_timer -= delta
	if breakable_timer <= 0.0:
		breakable_timer = 2.0
		_update_breakables()

# Rải vật phá được quanh người chơi (ngoài tầm nhìn), xóa cái ở quá xa
func _update_breakables() -> void:
	var list := get_tree().get_nodes_in_group("breakable")
	var count := 0
	for b: Node3D in list:
		if b.global_position.distance_to(player.global_position) > 45.0:
			b.queue_free()
		else:
			count += 1
	if count < max_breakables:
		var pos := _find_spawn_pos(randf_range(12.0, 22.0))
		if pos != Vector3.INF:
			var b: Node3D = BREAKABLE.new()
			add_child(b)
			b.global_position = Vector3(pos.x, 0.0, pos.z)

# Bấm Bắt đầu ở menu (hoặc Chơi lại): cộng nâng cấp cửa hàng + chỉ số nhân vật rồi chạy
# Đổi bản đồ (menu chọn bản đồ): sinh lại thế giới + màu đêm
func set_map(id: String) -> void:
	SaveData.set_setting("map", id)
	SaveData.save()
	if world.map.get("id", "") == id:
		return
	world.apply_map(Maps.get_map(id))
	debug_regenerate(randi() % 1000000)
	SETTINGS.apply(get_tree())

func start_run() -> void:
	if world.map.get("id", "") != Maps.selected()["id"]:
		set_map(Maps.selected()["id"])
	difficulty = SaveData.difficulty_index()
	var d: Dictionary = SaveData.DIFFICULTIES[difficulty]
	diff_hp = d["hp"]
	diff_dmg = d["dmg"]
	player.gold_mult *= d["gold"]
	SaveData.run_achievements.clear()
	Shop.apply_to(player)   # cộng nâng cấp vĩnh viễn đã mua
	player.apply_character(SaveData.selected_character())
	get_tree().paused = false
	Sound.music(get_tree(), Maps.battle_track(get_tree()))

# Menu tạm dừng / màn kết thúc: cất vàng rồi tải lại cảnh, hiện menu chính
func go_to_main_menu() -> void:
	_bank_gold()
	hud.quick_restart = false
	fade_then(func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene())

# Màn đen mờ dần khi vào cảnh, tối dần trước khi tải lại cảnh
var fade_rect: ColorRect
func _make_fade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 200
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	fade_rect = ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade_rect)
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var t := fade_rect.create_tween()
	t.tween_property(fade_rect, "color:a", 0.0, 0.5)

func fade_then(action: Callable) -> void:
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP   # chặn bấm thêm trong lúc chuyển cảnh
	var t := fade_rect.create_tween()
	t.tween_property(fade_rect, "color:a", 1.0, 0.35)
	t.tween_callback(action)

# Hết trận (thắng, thua hay bỏ về menu): cộng vàng vào ví và ghi kỷ lục cho thành tích
func _bank_gold() -> void:
	if gold_banked:
		return
	gold_banked = true
	if endless:   # phần thắng đã cất rồi: chỉ cất vàng thêm và ghi điểm
		SaveData.add_stat("gold", player.gold - endless_gold0)
		SaveData.add_stat("gold_earned", player.gold - endless_gold0)
		SaveData.add_stat("play_time", int(elapsed - endless_from))
		SaveData.set_max("best_time", int(elapsed))
		SaveData.set_max("best_level", player.level)
		endless_rank = SaveData.add_endless_score({"score": endless_score(), "time": int(elapsed), "kills": player.kills,
			"char": SaveData.selected_character()["name"], "map": world.map.get("name", ""), "date": Time.get_date_string_from_system()})
		SaveData.save()
		return
	SaveData.add_stat("gold", player.gold)
	SaveData.add_stat("gold_earned", player.gold)
	SaveData.add_stat("runs")
	SaveData.set_max("best_time", int(elapsed))
	SaveData.set_max("best_level", player.level)
	SaveData.add_stat("play_time", int(elapsed))
	SaveData.save()

# Một bầy ma (thường + ma trơi) xuất hiện thành hình vòng cung ở một hướng rồi ùa tới
func spawn_horde() -> void:
	var size := horde_base_size + roundi(elapsed / 60.0 * 2.0)
	var mult := get_multipliers()
	var center_angle := randf() * TAU
	var placed := 0
	for i in size:
		if get_tree().get_nodes_in_group("enemy").size() >= max_enemies:
			break
		var angle := center_angle + randf_range(-0.6, 0.6)
		var dist := randf_range(15.0, 19.0)
		var pos := player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * dist
		pos.y = 0.5
		if not world.is_walkable(pos, 1.0):
			continue
		var type: Dictionary = ENEMY_TYPES[1] if randf() < 0.4 else ENEMY_TYPES[0]
		var enemy := enemy_scene.instantiate()
		enemy.setup(type, mult["hp"], mult["dmg"], mult["xp"], false)
		add_child(enemy)
		enemy.global_position = pos
		placed += 1
	if placed > 0:
		hud.announce("ĐÀN MA ÙA TỚI!", Color(0.7, 0.85, 1.0))
		Fx.shake(get_tree(), 0.3)

func spawn_boss() -> void:
	var pos := _find_spawn_pos(14.0)
	if pos == Vector3.INF:
		pos = player.global_position + Vector3(14.0, 0.0, 0.0)
	if boss_order.is_empty():
		boss_order = BOSS_TYPES.duplicate()
		boss_order.shuffle()
		if bosses_spawned <= 1:   # trùm mở màn theo bản đồ
			var fb: String = world.map.get("first_boss", "")
			for b: Dictionary in boss_order:
				if b["name"] == fb:
					boss_order.erase(b)
					boss_order.push_front(b)
					break
	var type: Dictionary = boss_order.pop_front().duplicate()
	type["hp"] = boss_hp * type["hp"] / 800.0 * (1.0 + bosses_spawned * boss_hp_growth)
	var mult := get_multipliers()
	var boss := enemy_scene.instantiate()
	boss.setup(type, mult["hp"], mult["dmg"], mult["xp"], false)
	add_child(boss)
	boss.global_position = pos
	hud.show_boss(boss)
	load("res://scripts/boss_intro.gd").play(self, boss)
	hud.announce("%s XUẤT HIỆN!" % type["name"].to_upper(), Color(0.85, 0.4, 1.0))
	Sound.play(get_tree(), "boss", 0.0)
	Sound.music(get_tree(), "boss")
	Fx.shake(get_tree(), 0.4)

func _win() -> void:
	Sound.music(get_tree(), "")
	run_won = true
	SaveData.add_stat("wins")
	if difficulty >= 2:
		SaveData.add_stat("wins_hard")
	if difficulty >= 3:
		SaveData.add_stat("wins_nightmare")
	SaveData.record_char_win(SaveData.selected_character()["id"])
	var mid: String = world.map.get("id", "lang")
	var first_win := not SaveData.has_won_map(mid)
	SaveData.record_map_win(mid)
	var nxt := Maps.index_of(mid) + 1
	if first_win and nxt < Maps.LIST.size():
		hud.announce("MỞ BẢN ĐỒ MỚI: %s" % Maps.LIST[nxt]["name"].to_upper(), Color(1.0, 0.85, 0.4))
	_bank_gold()
	hud.show_victory()

var _bosses_at_win := 0

# Điểm Vô tận = quái hạ + 10 điểm mỗi giây sống thêm sau khi trời sáng + 25 điểm mỗi cấp
func endless_score() -> int:
	return player.kills + int(maxf(elapsed - endless_from, 0.0)) * 10 + player.level * 25

func start_endless() -> void:
	endless = true
	endless_from = elapsed
	endless_gold0 = player.gold
	_bosses_at_win = bosses_spawned
	gold_banked = false
	Sound.music(get_tree(), "endless")
	hud.announce("VÔ TẬN! Đêm không bao giờ sáng...", Color(0.75, 0.5, 1.0))

func _is_elite_wave() -> bool:
	return wave % elite_wave_every == 0

func _update_spawn_interval() -> void:
	var late := maxf(elapsed / 60.0 - late_start, 0.0)
	spawn_timer.wait_time = maxf(0.25, 1.1 - elapsed / 60.0 * spawn_speedup) / (1.0 + late * late_spawn_boost) * spawn_rate_mult

func _on_new_wave() -> void:
	_update_spawn_interval()
	if Merchant.every_waves > 0 and wave > 1 and (wave - 1) % Merchant.every_waves == 0 and not player.is_dead:
		Merchant.spawn_near(self, player.global_position)
	var text := "ĐỢT %d" % wave
	var color := Color.WHITE
	for t: Dictionary in ENEMY_TYPES:
		if t["min_wave"] == wave:
			text += " - %s xuất hiện!" % t["name"]
	if _is_elite_wave():
		text = "ĐỢT %d: TINH ANH XUẤT HIỆN!" % wave
		color = Color(1.0, 0.35, 0.3)
	hud.announce(text, color)
	var newly := SaveData.set_max("best_wave", wave)
	SaveData.save()
	player.announce_unlocks(newly)


func _type_weight(t: Dictionary) -> float:
	return float(t["weight"]) * float(world.map.get("enemies", {}).get(t["name"], 1.0))

func _pick_type() -> Dictionary:
	var total := 0.0
	for t: Dictionary in ENEMY_TYPES:
		if t["min_wave"] <= wave:
			total += _type_weight(t)
	var roll := randf() * total
	for t: Dictionary in ENEMY_TYPES:
		if t["min_wave"] > wave:
			continue
		roll -= _type_weight(t)
		if roll < 0.0:
			return t
	return ENEMY_TYPES[0]

func _on_spawn_timer_timeout() -> void:
	if not spawning_enabled:
		return
	if get_tree().get_nodes_in_group("enemy").size() >= max_enemies:
		return
	var minutes := elapsed / 60.0
	var late := maxf(minutes - late_start, 0.0)
	var count := 1 + floori(minutes / 2.0) + floori(late / 1.5)   # cứ 2 phút thêm 1 con mỗi lượt; cuối trận thêm nữa
	# Ít quái quá thì bù nhanh cho đủ mức tối thiểu (màn hình luôn đông dần theo thời gian)
	var alive := get_tree().get_nodes_in_group("enemy").size()
	var target := mini(max_enemies, min_alive_base + int(minutes * min_alive_per_min + late * late_alive_per_min))
	if alive < target:
		count += mini(target - alive, 6 + int(late * 2.0))
	count = mini(count, max_enemies - alive)
	for i in count:
		_spawn_enemy()

func get_multipliers() -> Dictionary:
	var minutes := elapsed / 60.0
	return {
		"hp": (hp_start + minutes * hp_growth + minutes * minutes * hp_accel + pow(maxf(minutes - late_start, 0.0), 2.0) * late_hp_accel) * (1.0 + player.curse) * diff_hp,
		"dmg": (dmg_start + minutes * dmg_growth + minutes * minutes * dmg_accel + pow(maxf(minutes - late_start, 0.0), 2.0) * late_dmg_accel) * (1.0 + player.curse) * diff_dmg * night_dmg,
		"xp": 1.0 + minutes * 0.2,
	}
	
# forced_type / force_elite / distance chỉ dùng cho menu debug; sinh quái bình thường để trống
func _spawn_enemy(forced_type: Dictionary = {}, force_elite: bool = false, distance: float = -1.0) -> void:
	var r := spawn_radius if distance < 0.0 else distance
	var pos := _find_spawn_pos(r)
	if pos == Vector3.INF:
		return   # không tìm được chỗ hợp lệ lần này, bỏ qua

	var mult := get_multipliers()
	var elite := force_elite or (_is_elite_wave() and randf() < 0.2)
	var type: Dictionary = forced_type if not forced_type.is_empty() else _pick_type()

	var enemy := enemy_scene.instantiate()
	enemy.setup(type, mult["hp"], mult["dmg"], mult["xp"], elite)
	add_child(enemy)
	enemy.global_position = pos

func type_by_name(n: String) -> Dictionary:
	for t: Dictionary in ENEMY_TYPES + MINION_TYPES + BOSS_TYPES:
		if t["name"] == n:
			return t
	return {}

# Quái con do quái khác / trùm gọi ra (Ma gương vỡ, Thủy quái gọi Ma da, ảo ảnh Hồ ly). hp > 0: đặt máu thẳng
func spawn_minion(type_name: String, pos: Vector3, hp: float = -1.0, elite: bool = false) -> Node3D:
	if get_tree().get_node_count_in_group("enemy") >= max_enemies + 20:
		return null
	var type := type_by_name(type_name)
	if type.is_empty():
		return null
	pos.y = 0.5
	if world.is_blocked_at(pos.x, pos.z) and not type.get("floats", true):
		return null
	var mult := get_multipliers()
	var e := enemy_scene.instantiate()
	e.setup(type, mult["hp"], mult["dmg"], mult["xp"], elite)
	if hp > 0.0:
		e.max_health = hp
	add_child(e)
	e.global_position = pos
	return e

# Thử vài góc ngẫu nhiên quanh người chơi; ở góc bản đồ thì thu nhỏ bán kính
func _find_spawn_pos(r: float) -> Vector3:
	for attempt in 16:
		var rr := r if attempt < 10 else r * 0.7
		var angle := randf() * TAU
		var pos := player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * rr
		pos.y = 0.5
		if world.is_walkable(pos, 1.0):
			return pos
	return Vector3.INF

# ---------- Hàm cho menu debug ----------

func debug_set_wave(w: int) -> void:
	wave = maxi(1, w)
	elapsed = (wave - 1) * wave_duration
	_on_new_wave()
	hud.update_wave(wave, elapsed, _is_elite_wave())

func debug_regenerate(seed_value: int) -> void:
	for e: Node in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	for g: Node in get_tree().get_nodes_in_group("gem"):
		g.queue_free()
	world.generate(seed_value)
	player.global_position = Vector3(0, 1, 0)

func debug_spawn(type_index: int, count: int, elite: bool) -> void:
	for i in count:
		_spawn_enemy(ENEMY_TYPES[type_index], elite, randf_range(7.0, 11.0))
