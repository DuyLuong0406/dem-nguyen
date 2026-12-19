extends CanvasLayer

const CHEST_S := preload("res://scripts/chest.gd")
const HUD_S := preload("res://scripts/hud.gd")
const ENEMY_SCRIPT := preload("res://scripts/enemy.gd")
const SHOT_SCRIPT := preload("res://scripts/enemy_shot.gd")
const EVENTS_SCRIPT := preload("res://scripts/events.gd")
const RADAR_SCRIPT := preload("res://scripts/radar.gd")
const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const INTRO := preload("res://scripts/intro.gd")
const BOSS_INTRO := preload("res://scripts/boss_intro.gd")
const NIGHT := preload("res://scripts/night_cycle.gd")
const MAIN := preload("res://scripts/main.gd")
const WORLD_S := preload("res://scripts/world_gen.gd")
const LOADING := preload("res://scripts/loading_screen.gd")
const CHEST_SCRIPT := preload("res://scripts/chest.gd")
const BREAKABLE_SCRIPT := preload("res://scripts/breakable.gd")
const SETTINGS := preload("res://scripts/settings.gd")

# Các biến này cố ý không khai báo kiểu, vì menu đọc/ghi trực tiếp nhiều thứ của player/main/hud
var player
var main
var hud

var panel: PanelContainer
var scroll: ScrollContainer
var content: VBoxContainer
var info_label: Label

var pause_on_open := true
var wave_input := 1
var spawn_type_idx := 0
var spawn_count := 10
var spawn_elite := false
var xp_amount := 20
var level_amount := 1
var seed_input := 0
var test_sound := "hit"
# main.gd gọi hàm này TRƯỚC khi add_child
func setup(p, m, h) -> void:
	player = p
	main = m
	hud = h

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = 1.0   # chơi lại thì tốc độ game về bình thường

	info_label = Label.new()
	info_label.add_theme_font_size_override("font_size", 14)
	info_label.add_theme_color_override("font_outline_color", Color.BLACK)
	info_label.add_theme_constant_override("outline_size", 4)
	add_child(info_label)
	info_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 10)
	info_label.grow_vertical = Control.GROW_DIRECTION_BEGIN

	panel = PanelContainer.new()
	panel.hide()
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.08, 0.1, 0.94)
	panel.add_theme_stylebox_override("panel", bg)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -420
	panel.offset_right = 0

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)

	var root := VBoxContainer.new()
	margin.add_child(root)

	var title := Label.new()
	title.text = "DEBUG / TEST   (F1 để đóng)"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
	root.add_child(title)

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)

func _process(_delta: float) -> void:
	# Dòng thông tin debug cũng là HUD trận: ẩn khi đang ở menu chính
	# Dòng thông tin debug chỉ hiện khi đang mở menu F1 cho HUD gọn
	info_label.modulate.a = 1.0 if panel.visible else 0.0
	if not info_label.visible or Engine.get_process_frames() % 10 != 0:
		return
	var god := "   |   BẤT TỬ" if player.god_mode else ""
	info_label.text = "[F1] Menu debug   FPS: %d   Quái: %d   Đợt: %d   DPS: %.0f   Tốc độ: x%.2f   Âm: %d/%d%s" % [
		Engine.get_frames_per_second(),
		get_tree().get_nodes_in_group("enemy").size(),
		main.wave,
		player.dps,
		Engine.time_scale,
		Sound.active_voices(),
		Sound.max_voices,
		god,
	]

# ---------- Mở / đóng ----------

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1 or event.keycode == KEY_QUOTELEFT:
			if panel.visible:
				_close()
			else:
				_open()
			get_viewport().set_input_as_handled()

# Đang có bảng lên cấp / thua / chỉ số thì game phải giữ nguyên trạng thái tạm dừng
func _is_blocked() -> bool:
	return hud._choice_open() or hud.stats_panel.visible or (main.menu != null and main.menu.visible)

func _open() -> void:
	if _is_blocked():
		return
	wave_input = main.wave
	seed_input = main.world.world_seed
	_rebuild()
	panel.show()
	if pause_on_open:
		get_tree().paused = true

func _close() -> void:
	panel.hide()
	get_tree().paused = _is_blocked()

# Sau hành động có thể làm hiện bảng lên cấp thì tự đóng menu để bạn chọn nâng cấp
func _after_action() -> void:
	if _is_blocked():
		_close()
	else:
		_rebuild()

# ---------- Dựng giao diện ----------

func _rebuild() -> void:
	var saved := scroll.scroll_vertical
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	_build_player()
	_build_weapons()
	_build_unlocks()
	_build_world()
	_build_world_gen()
	_build_enemy_info()
	_build_game()
	_build_sound()
	await get_tree().process_frame
	scroll.scroll_vertical = saved

func _build_world_gen() -> void:
	var w = main.world
	_heading("Thế giới (seed hiện tại: %d)" % w.world_seed)
	_add_row("Seed", _spin(seed_input, 0, 999999, 1, func(v): seed_input = int(v)))
	_stat_row("Ngưỡng hồ (cao = ít hồ)", w.water_threshold, -1, 1, 0.01, func(v): w.water_threshold = v)
	_stat_row("Ngưỡng bãi đá (thấp = ít đá)", w.rock_threshold, -1, 1, 0.01, func(v): w.rock_threshold = v)
	_stat_row("Số chướng ngại vật", w.obstacle_count, 0, 600, 10, func(v): w.obstacle_count = int(v))
	_check("Bọt sóng ven bờ (tạo lại để thấy)", w.foam_on, func(v): w.foam_on = v)
	_stat_row("Độ sáng bọt sóng", w.foam_strength, 0, 3, 0.1, func(v): w.foam_strength = v; var f = w.get_node_or_null("Foam"); if f: f.material_override.set_shader_parameter("strength", v))
	_button_row([
		_button("Tạo lại (seed trên)", func(): _regen(seed_input)),
		_button("Seed ngẫu nhiên", func(): _regen(randi() % 1000000)),
	])

func _regen(seed_value: int) -> void:
	main.debug_regenerate(seed_value)
	seed_input = main.world.world_seed
	_rebuild()

func _build_unlocks() -> void:
	_heading("Mở khóa (lưu ở user://save.json)")
	for id: String in SaveData.UNLOCKS:
		var u: Dictionary = SaveData.UNLOCKS[id]
		var state := "ĐÃ MỞ" if SaveData.is_unlocked(id) else "%d / %d" % [SaveData.get_stat(u["stat"]), u["need"]]
		var l := Label.new()
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.text = "%s: %s (%s)" % [player.WEAPONS[id]["name"], u["desc"], state]
		content.add_child(l)
	_button_row([
		_button("Mở khóa tất cả", _unlock_all),
		_button("Xóa tiến độ", _reset_save),
	])

func _unlock_all() -> void:
	SaveData.unlock_all()
	_rebuild()

func _reset_save() -> void:
	SaveData.reset()
	_rebuild()

func _build_enemy_info() -> void:
	var m: Dictionary = main.get_multipliers()
	_heading("Chỉ số quái hiện tại (máu x%.2f, sát thương x%.2f)" % [m["hp"], m["dmg"]])
	for t: Dictionary in main.ENEMY_TYPES:
		var xp_normal := maxi(1, roundi(t["xp"] * m["xp"]))
		var xp_elite := maxi(1, roundi(t["xp"] * m["xp"] * 5.0))
		var l := Label.new()
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.text = "%s%s\n  Thường: %d máu, %.1f sát thương, %d XP\n  Tinh anh: %d máu, %.1f sát thương, %d XP" % [
			t["name"],
			"" if t["min_wave"] <= main.wave else "  (chưa xuất hiện, từ đợt %d)" % t["min_wave"],
			roundi(t["hp"] * m["hp"]), t["damage"] * m["dmg"], xp_normal,
			roundi(t["hp"] * m["hp"] * 4.0), t["damage"] * m["dmg"] * 1.5, xp_elite,
		]
		content.add_child(l)

func _heading(text: String) -> void:
	content.add_child(HSeparator.new())
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	content.add_child(l)

func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	return b

func _action(text: String, action: Callable) -> void:
	content.add_child(_button(text, action))

func _button_row(buttons: Array) -> void:
	var row := HBoxContainer.new()
	for b: Button in buttons:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	content.add_child(row)

func _add_row(label_text: String, control: Control) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label_text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(control)
	content.add_child(row)

func _spin(value: float, min_v: float, max_v: float, step: float, on_change: Callable) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(120, 0)
	s.value_changed.connect(on_change)   # nối SAU khi gán value để không bị kích hoạt sớm
	return s

func _check(text: String, value: bool, on_toggle: Callable) -> void:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = value
	c.toggled.connect(on_toggle)
	content.add_child(c)

# ---------- Mục: Nhân vật ----------

func _build_player() -> void:
	_heading("Nhân vật")
	_check("Bất tử", player.god_mode, func(on): player.god_mode = on)
	_stat_row("Quái đi lượn (0 = thẳng)", ENEMY_SCRIPT.weave, 0, 1.5, 0.05, func(v): ENEMY_SCRIPT.weave = v)
	_check("Hiệu ứng quái xuất hiện", ENEMY_SCRIPT.spawn_fx_on, func(v): ENEMY_SCRIPT.spawn_fx_on = v)
	_stat_row("Vô tận: phút giữa 2 trùm", MAIN.endless_boss_minutes, 0.5, 6, 0.5, func(v): MAIN.endless_boss_minutes = v)
	_stat_row("Giá cây bùa (hệ số)", Shop.tree_cost, 0.1, 3, 0.1, func(v): Shop.tree_cost = v)
	_stat_row("Gió lay cây cỏ (bản đồ sau)", WORLD_S.wind, 0, 3, 0.1, func(v): WORLD_S.wind = v)
	_check("Hoạt ảnh nhân vật", PLAYER_SCRIPT.anim_on, func(v): PLAYER_SCRIPT.anim_on = v)
	_check("Hoạt ảnh quái (đi, vồ, ngã)", ENEMY_SCRIPT.anim_on, func(v): ENEMY_SCRIPT.anim_on = v)
	_check("Đêm chuyển canh (ánh trăng đổi màu)", NIGHT.enabled, func(v): NIGHT.enabled = v)
	_stat_row("Canh khuya: sát thương quái thêm", NIGHT.midnight_dmg, 0, 1, 0.05, func(v): NIGHT.midnight_dmg = v)
	_check("Màn trùm xuất hiện", BOSS_INTRO.enabled, func(v): BOSS_INTRO.enabled = v)
	_stat_row("Màn trùm: giữ tên (giây)", BOSS_INTRO.hold_time, 0.5, 5, 0.1, func(v): BOSS_INTRO.hold_time = v)
	_action("Xem phim mở đầu", func(): INTRO.play_if_needed(main, true))
	_stat_row("Phim mở đầu: tốc độ", INTRO.speed, 0.25, 4, 0.25, func(v): INTRO.speed = v)
	_stat_row("Màn chờ mở game: tối thiểu (giây)", LOADING.boot_min_time, 0, 8, 0.1, func(v): LOADING.boot_min_time = v)
	_stat_row("Màn tải trận: tối thiểu (giây)", LOADING.run_min_time, 0, 8, 0.1, func(v): LOADING.run_min_time = v)
	_action("Hồi đầy máu", _heal_full)

	_add_row("Số cấp muốn cộng", _spin(level_amount, 1, 20, 1, func(v): level_amount = int(v)))
	_action("Cộng cấp", _give_levels)
	_add_row("Lượng XP muốn cộng", _spin(xp_amount, 1, 100000, 10, func(v): xp_amount = int(v)))
	_action("Cộng XP", _give_xp)

	_stat_row("Tốc độ di chuyển", player.speed, 1, 30, 0.5, func(v): player.speed = v)
	_stat_row("Hệ số sát thương", player.damage_mult, 0.1, 1000, 0.01, func(v): player.damage_mult = v)
	_stat_row("Tầm hút XP", player.pickup_range, 1, 100, 1, func(v): player.pickup_range = v)
	_stat_row("Máu tối đa", player.max_health, 1, 100000, 10, _set_max_health)
	_stat_row("Bùa: số viên gốc mỗi lần bắn", player.projectile_count, 1, 50, 1, func(v): player.projectile_count = int(v))
	_stat_row("Bùa: giây giữa các phát (gốc)", player.fire_interval, 0.05, 5, 0.01, func(v): player.fire_interval = v)
	_stat_row("Chỉ số chung: Phạm vi (1 = 100%)", player.area_mult, 0.2, 5, 0.05, func(v): player.area_mult = v)
	_stat_row("Chỉ số chung: Số lượng (+)", player.amount_bonus, 0, 10, 1, func(v): player.amount_bonus = int(v))
	_stat_row("Chỉ số chung: Hiệu lực (1 = 100%)", player.duration_mult, 0.2, 5, 0.05, func(v): player.duration_mult = v)
	_stat_row("Gai mây: số cấp phản đòn", player.thorns, 0, 20, 1, func(v): player.thorns = v)
	_stat_row("Áo tơi: tỉ lệ né (0.5 = 50%)", player.dodge, 0, 0.9, 0.01, func(v): player.dodge = v)
	_stat_row("Chỉ số chung: Tốc độ đạn (1 = 100%)", player.proj_speed_mult, 0.2, 5, 0.05, func(v): player.proj_speed_mult = v)
	_stat_row("Lượt đổi lựa chọn còn lại", player.rerolls, 0, 99, 1, func(v): player.rerolls = int(v))
	_stat_row("Lượt bỏ qua còn lại", player.skips, 0, 99, 1, func(v): player.skips = int(v))
	_stat_row("Lượt loại món còn lại", player.banishes, 0, 99, 1, func(v): player.banishes = int(v))
	_stat_row("Chỉ số chung: May mắn (0 đến 1)", player.luck, 0, 3, 0.05, func(v): player.luck = v)

	_stat_row("Tỉ lệ chí mạng (0 đến 1)", player.crit_chance, 0, 1, 0.01, func(v): player.crit_chance = v)
	_stat_row("Hồi máu mỗi giây", player.regen, 0, 1000, 0.5, func(v): player.regen = v)
	_stat_row("Hệ số hồi chiêu", player.cooldown_mult, 0.05, 5, 0.05, func(v): player.cooldown_mult = v)
	_stat_row("Số ô vũ khí + kỹ năng", player.weapon_slots, 1, 10, 1, func(v): player.weapon_slots = int(v))
	_stat_row("Số ô bị động", player.passive_slots, 1, 10, 1, func(v): player.passive_slots = int(v))

func _stat_row(label_text: String, current: float, min_v: float, max_v: float, step: float, setter: Callable) -> void:
	_add_row(label_text, _spin(current, min_v, max_v, step, setter))

func _set_max_health(v: float) -> void:
	player.max_health = v
	player.health = minf(player.health, v)
	player.health_changed.emit(player.health, player.max_health)

func _heal_full() -> void:
	player.health = player.max_health
	player.health_changed.emit(player.health, player.max_health)

func _give_levels() -> void:
	for i in level_amount:
		player.add_xp(player.xp_to_next - player.xp)
	_after_action()

func _give_xp() -> void:
	player.add_xp(xp_amount)
	_after_action()

# ---------- Mục: Vũ khí & nâng cấp ----------

func _build_weapons() -> void:
	_heading("Vũ khí & kỹ năng")
	for id: String in player.WEAPONS:
		var info: Dictionary = player.WEAPONS[id]
		var kind_text := "Kỹ năng" if info["kind"] == "active" else "Vũ khí"
		var label := Label.new()
		content.add_child(label)
		if player.weapons.has(id):
			var w: Node3D = player.weapons[id]
			label.text = "%s: %s (cấp %d/%d)" % [kind_text, info["name"], w.level, w.max_level]
			_button_row([
				_button("+1 cấp", _weapon_up.bind(id)),
				_button("Tối đa", _weapon_max.bind(id)),
				_button("Gỡ", _weapon_remove.bind(id)),
			])
		else:
			var locked := not SaveData.is_unlocked(id)
			label.text = "%s: %s (chưa có)%s" % [kind_text, info["name"], "  [ĐANG KHÓA]" if locked else ""]
			_action("Thêm (bỏ qua khóa)" if locked else "Thêm", _weapon_add.bind(id))
	_action("Hồi chiêu xong ngay (mọi kỹ năng)", _reset_cooldowns)

	_heading("Nhận nâng cấp chung (bấm là nhận ngay)")
	for up: Dictionary in player.GENERIC_UPGRADES:
		_action(up["name"], _apply_generic.bind(up["id"]))

func _weapon_remove(id: String) -> void:
	player.remove_weapon(id)
	_rebuild()

func _reset_cooldowns() -> void:
	for a: Node3D in player.get_actives():
		a.cooldown_left = 0.0

func _weapon_add(id: String) -> void:
	player._add_weapon(id)
	_rebuild()

func _weapon_up(id: String) -> void:
	var w: Node3D = player.weapons[id]
	if w.level < w.max_level:
		w.upgrade()
	_rebuild()

func _weapon_max(id: String) -> void:
	var w: Node3D = player.weapons[id]
	while w.level < w.max_level:
		w.upgrade()
	_rebuild()


func _apply_generic(id: String) -> void:
	player.apply_upgrade(id)
	_rebuild()   # để các ô chỉ số cập nhật theo

# ---------- Mục: Đợt & quái ----------

func _build_world() -> void:
	_heading("Sự kiện, bản đồ nhỏ, lên cấp")
	_check("Bật sự kiện giữa trận", EVENTS_SCRIPT.enabled, func(on): EVENTS_SCRIPT.enabled = on)
	_button_row([
		_button("Mưa đêm", func(): main.get_node("Events").start("rain")),
		_button("Nguyệt thực", func(): main.get_node("Events").start("eclipse")),
		_button("Rước ma", func(): main.get_node("Events").start("procession")),
	])
	_stat_row("Sự kiện: giây tối thiểu giữa 2 lần", EVENTS_SCRIPT.gap_min, 20, 600, 5, func(v): EVENTS_SCRIPT.gap_min = v)
	_stat_row("Sự kiện: giây tối đa giữa 2 lần", EVENTS_SCRIPT.gap_max, 20, 600, 5, func(v): EVENTS_SCRIPT.gap_max = v)
	_stat_row("Mưa đêm kéo dài (giây)", EVENTS_SCRIPT.rain_time, 5, 120, 1, func(v): EVENTS_SCRIPT.rain_time = v)
	_stat_row("Nguyệt thực kéo dài (giây)", EVENTS_SCRIPT.eclipse_time, 5, 120, 1, func(v): EVENTS_SCRIPT.eclipse_time = v)
	_stat_row("Số ma trong đoàn rước", EVENTS_SCRIPT.procession_size, 1, 40, 1, func(v): EVENTS_SCRIPT.procession_size = int(v))
	_check("Bản đồ nhỏ (phím M)", RADAR_SCRIPT.minimap_on, func(on): RADAR_SCRIPT.minimap_on = on)
	_check("Mũi tên chỉ trùm / rương / Đèn trời", RADAR_SCRIPT.arrows_on, func(on): RADAR_SCRIPT.arrows_on = on)
	_stat_row("Bản đồ nhỏ: bán kính (m)", RADAR_SCRIPT.minimap_range, 15, 120, 5, func(v): RADAR_SCRIPT.minimap_range = v)
	_stat_row("Lên cấp: lực đẩy quái (0 = tắt)", PLAYER_SCRIPT.levelup_push, 0, 40, 1, func(v): PLAYER_SCRIPT.levelup_push = v)
	_stat_row("Nét mực: độ dày (px)", InkPost.line_width, 0.5, 4, 0.1, func(v): InkPost.line_width = v; InkPost.apply())
	_stat_row("Nét mực: độ đậm", InkPost.line_strength, 0, 1, 0.05, func(v): InkPost.line_strength = v; InkPost.apply())
	_stat_row("Bảng màu riêng: mức kéo màu", InkPost.palette_amount, 0, 1, 0.05, func(v): InkPost.palette_amount = v; InkPost.apply())
	_stat_row("Vân giấy", InkPost.paper, 0, 0.3, 0.01, func(v): InkPost.paper = v; InkPost.apply())
	_stat_row("Bụi chân khi chạy (1 = bật)", 1 if PLAYER_SCRIPT.dust_on else 0, 0, 1, 1, func(v): PLAYER_SCRIPT.dust_on = v > 0.5)
	_stat_row("Hồn bay lên khi quái chết: tỉ lệ", load("res://scripts/enemy.gd").soul_chance, 0, 1, 0.05, func(v): load("res://scripts/enemy.gd").soul_chance = v)
	_stat_row("Lên cấp: bán kính đẩy", PLAYER_SCRIPT.levelup_radius, 1, 15, 0.5, func(v): PLAYER_SCRIPT.levelup_radius = v)

	_heading("Đợt & quái")
	_add_row("Nhảy tới đợt", _spin(wave_input, 1, 99, 1, func(v): wave_input = int(v)))
	_action("Nhảy tới đợt này", func(): main.debug_set_wave(wave_input))
	_check("Tắt sinh quái tự động", not main.spawning_enabled, func(on): main.spawning_enabled = not on)
	_check("Đóng băng đồng hồ đợt", not main.wave_clock_running, func(on): main.wave_clock_running = not on)
	_stat_row("Số phút sống sót để thắng", main.win_minutes, 0.5, 60, 0.5, func(v): main.win_minutes = v)
	_action("Thắng ngay", func(): main.elapsed = main.win_minutes * 60.0)
	_stat_row("Tỉ lệ tinh anh rớt rương (0 đến 1)", ENEMY_SCRIPT.chest_drop_chance, 0, 1, 0.05, func(v): ENEMY_SCRIPT.chest_drop_chance = v)
	_action("Thả rương cạnh nhân vật", _drop_test_chest)
	_action("Đưa mọi vũ khí lên cấp tối đa", _max_all_weapons)
	_stat_row("Boss xuất hiện mỗi (phút)", main.boss_every_minutes, 0.5, 60, 0.5, func(v): main.boss_every_minutes = v)
	_stat_row("Máu gốc của boss", main.boss_hp, 50, 100000, 50, func(v): main.boss_hp = v)
	_stat_row("Máu boss sau tăng thêm (mỗi con)", main.boss_hp_growth, 0, 5, 0.1, func(v): main.boss_hp_growth = v)
	_stat_row("Số quái tối thiểu đầu trận", main.min_alive_base, 0, 100, 1, func(v): main.min_alive_base = int(v))
	_stat_row("Số quái tối thiểu thêm mỗi phút", main.min_alive_per_min, 0, 50, 1, func(v): main.min_alive_per_min = v)
	_action("Gọi boss ngay (luân phiên)", main.spawn_boss)
	_button_row([
		_button("Ma Chúa", func(): main.boss_order = [main.BOSS_TYPES[0]]; main.spawn_boss()),
		_button("Thủy quái", func(): main.boss_order = [main.BOSS_TYPES[1]]; main.spawn_boss()),
		_button("Hồ ly", func(): main.boss_order = [main.BOSS_TYPES[2]]; main.spawn_boss()),
	])
	_stat_row("Tỉ lệ quái thường rớt vàng", ENEMY_SCRIPT.gold_chance_normal, 0, 1, 0.01, func(v): ENEMY_SCRIPT.gold_chance_normal = v)
	_stat_row("Tỉ lệ tinh anh rớt vàng", ENEMY_SCRIPT.gold_chance_elite, 0, 1, 0.05, func(v): ENEMY_SCRIPT.gold_chance_elite = v)
	_stat_row("Tỉ lệ boss rớt vàng", ENEMY_SCRIPT.gold_chance_boss, 0, 1, 0.05, func(v): ENEMY_SCRIPT.gold_chance_boss = v)
	_stat_row("Số vật phá được quanh người", main.max_breakables, 0, 60, 1, func(v): main.max_breakables = int(v))
	_stat_row("Vật phá được: tỉ lệ ra vàng", BREAKABLE_SCRIPT.gold_chance, 0, 1, 0.05, func(v): BREAKABLE_SCRIPT.gold_chance = v)
	_stat_row("Vật phá được: tỉ lệ ra gà nướng", BREAKABLE_SCRIPT.heal_chance, 0, 1, 0.05, func(v): BREAKABLE_SCRIPT.heal_chance = v)
	_action("Cộng 100 vàng", func(): player.add_gold(100))
	_action("Cộng 1000 vàng vào ví", func(): SaveData.add_stat("gold", 1000); SaveData.save())
	_stat_row("Hệ số giá cửa hàng", Shop.price_mult, 0, 10, 0.1, func(v): Shop.price_mult = v)
	_stat_row("Máu quái đầu trận (hệ số)", main.hp_start, 0.1, 5, 0.05, func(v): main.hp_start = v)
	_stat_row("Máu quái tăng mỗi phút", main.hp_growth, 0, 3, 0.01, func(v): main.hp_growth = v)
	_stat_row("Máu quái tăng tốc (× phút²)", main.hp_accel, 0, 0.2, 0.001, func(v): main.hp_accel = v)
	_stat_row("Sát thương quái đầu trận (hệ số)", main.dmg_start, 0.1, 5, 0.05, func(v): main.dmg_start = v)
	_stat_row("Sát thương quái tăng mỗi phút", main.dmg_growth, 0, 3, 0.01, func(v): main.dmg_growth = v)
	_stat_row("Sát thương quái tăng tốc (× phút²)", main.dmg_accel, 0, 0.2, 0.001, func(v): main.dmg_accel = v)
	_stat_row("Sinh quái nhanh dần (giây/phút)", main.spawn_speedup, 0, 0.3, 0.005, func(v): main.spawn_speedup = v)
	_stat_row("Kinh nghiệm lên cấp 2", PLAYER_SCRIPT.xp_base, 1, 50, 1, func(v): PLAYER_SCRIPT.xp_base = v)
	_stat_row("Kinh nghiệm cần thêm mỗi cấp", PLAYER_SCRIPT.xp_step, 0, 30, 0.5, func(v): PLAYER_SCRIPT.xp_step = v)
	_stat_row("Kinh nghiệm tăng tốc (× cấp²)", PLAYER_SCRIPT.xp_accel, 0, 5, 0.05, func(v): PLAYER_SCRIPT.xp_accel = v)
	_stat_row("Kinh nghiệm tăng tốc từ cấp", PLAYER_SCRIPT.xp_accel_from, 1, 60, 1, func(v): PLAYER_SCRIPT.xp_accel_from = int(v))
	_stat_row("Đàn quái: cách nhau ít nhất (giây)", main.horde_min_gap, 10, 600, 5, func(v): main.horde_min_gap = v)
	_stat_row("Đàn quái: cách nhau nhiều nhất (giây)", main.horde_max_gap, 10, 600, 5, func(v): main.horde_max_gap = v)
	_stat_row("Đàn quái: số con gốc", main.horde_base_size, 1, 150, 1, func(v): main.horde_base_size = int(v))
	_action("Gọi đàn quái ngay", main.spawn_horde)
	_stat_row("Độ khó: hệ số máu quái", main.diff_hp, 0.1, 10, 0.1, func(v): main.diff_hp = v)
	_stat_row("Độ khó: hệ số sát thương quái", main.diff_dmg, 0.1, 10, 0.1, func(v): main.diff_dmg = v)
	_stat_row("Cuối trận bắt đầu từ phút", main.late_start, 0, 15, 0.5, func(v): main.late_start = v)
	_stat_row("Cuối trận: máu quái thêm (× phút²)", main.late_hp_accel, 0, 3, 0.05, func(v): main.late_hp_accel = v)
	_stat_row("Cuối trận: sát thương quái thêm (× phút²)", main.late_dmg_accel, 0, 0.5, 0.01, func(v): main.late_dmg_accel = v)
	_stat_row("Cuối trận: quái tối thiểu thêm mỗi phút", main.late_alive_per_min, 0, 40, 1, func(v): main.late_alive_per_min = v)
	_stat_row("Cuối trận: tốc sinh quái mỗi phút", main.late_spawn_boost, 0, 1, 0.05, func(v): main.late_spawn_boost = v)
	_stat_row("Âm khí: giảm hồi máu", main.heal_penalty, 0, 0.9, 0.05, func(v): main.heal_penalty = v)
	_stat_row("Số quái tối đa", main.max_enemies, 50, 600, 10, func(v): main.max_enemies = int(v))
	_stat_row("Tộc Lửa: tỉ lệ đốt", Synergy.burn_chance, 0, 1, 0.05, func(v): Synergy.burn_chance = v)
	_stat_row("Tộc Lửa: đốt mỗi giây (% đòn)", Synergy.burn_ratio, 0, 2, 0.05, func(v): Synergy.burn_ratio = v)
	_stat_row("Tộc Âm hồn: sát thương hồn", Synergy.ghost_damage, 0, 200, 5, func(v): Synergy.ghost_damage = v)
	_stat_row("Bộ Phong hành: sát thương gió", Synergy.wind_damage, 0, 100, 1, func(v): Synergy.wind_damage = v)
	_stat_row("Bộ Hộ thân: hồi khiên (giây)", Synergy.guard_cooldown, 3, 60, 1, func(v): Synergy.guard_cooldown = v)
	_stat_row("Lực tách đàn quái", ENEMY_SCRIPT.sep_strength, 0, 10, 0.1, func(v): ENEMY_SCRIPT.sep_strength = v)
	_stat_row("Trần số ngọc trên đất", ENEMY_SCRIPT.max_gems, 20, 2000, 10, func(v): ENEMY_SCRIPT.max_gems = int(v))
	_stat_row("Máu tinh anh (gấp mấy lần)", ENEMY_SCRIPT.elite_hp_mult, 1, 20, 0.5, func(v): ENEMY_SCRIPT.elite_hp_mult = v)
	_stat_row("Độ sáng tinh anh", ENEMY_SCRIPT.elite_glow, 0, 3, 0.1, func(v): ENEMY_SCRIPT.elite_glow = v)
	_stat_row("Ma lửa: giây giữa 2 lần bắn", ENEMY_SCRIPT.shot_cd, 0.5, 10, 0.1, func(v): ENEMY_SCRIPT.shot_cd = v)
	_stat_row("Đạn quái: sát thương (x chạm)", ENEMY_SCRIPT.shot_dmg, 0, 5, 0.1, func(v): ENEMY_SCRIPT.shot_dmg = v)
	_stat_row("Đạn quái: tốc độ (x)", SHOT_SCRIPT.speed_mult, 0.2, 3, 0.1, func(v): SHOT_SCRIPT.speed_mult = v)
	_stat_row("Quỷ bộc: bán kính nổ", ENEMY_SCRIPT.bomb_radius, 0.5, 8, 0.1, func(v): ENEMY_SCRIPT.bomb_radius = v)
	_stat_row("Quỷ bộc: sát thương nổ (x chạm)", ENEMY_SCRIPT.bomb_dmg, 0, 8, 0.1, func(v): ENEMY_SCRIPT.bomb_dmg = v)
	_stat_row("Ma gương: số con khi vỡ", ENEMY_SCRIPT.split_count, 0, 6, 1, func(v): ENEMY_SCRIPT.split_count = int(v))
	_stat_row("Trùm mới: giây giữa 2 chiêu", ENEMY_SCRIPT.boss_attack_cd, 1, 12, 0.1, func(v): ENEMY_SCRIPT.boss_attack_cd = v)

	var opt := OptionButton.new()
	for i in main.ENEMY_TYPES.size():
		opt.add_item(main.ENEMY_TYPES[i]["name"], i)
	opt.select(spawn_type_idx)
	opt.item_selected.connect(func(i): spawn_type_idx = i)
	_add_row("Loại quái", opt)
	_add_row("Số lượng", _spin(spawn_count, 1, 100, 1, func(v): spawn_count = int(v)))
	_check("Tinh anh", spawn_elite, func(on): spawn_elite = on)
	_action("Sinh quái quanh người chơi", _spawn_now)
	_button_row([
		_button("Giết hết (rớt XP)", _kill_all),
		_button("Xóa hết quái", _clear_enemies),
	])

func _spawn_now() -> void:
	main.debug_spawn(spawn_type_idx, spawn_count, spawn_elite)

func _kill_all() -> void:
	for e: Node in get_tree().get_nodes_in_group("enemy"):
		if e.has_method("die"):
			e.die()

func _clear_enemies() -> void:
	for e: Node in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()

# ---------- Mục: Game ----------

func _build_game() -> void:
	_heading("Game")
	_add_row("Tốc độ game", _spin(Engine.time_scale, 0.1, 10, 0.1, func(v): Engine.time_scale = v))
	_check("Tạm dừng game khi mở menu", pause_on_open, _on_pause_toggled)
	_check("Hiện số sát thương bay lên", DamageNumber.enabled, func(on): DamageNumber.enabled = on)
	_check("Bật hiệu ứng hạt", Fx.enabled, func(on): Fx.enabled = on)
	_check("Bật rung màn hình", Fx.shake_enabled, func(on): Fx.shake_enabled = on)
	_check("Vệt đuôi đạn", Fx.trails, func(on): Fx.trails = on)
	_check("Chớp sáng khi trúng đòn", Fx.hit_flashes, func(on): Fx.hit_flashes = on)
	_check("Hiện thông tin FPS / số quái", info_label.visible, func(on): info_label.visible = on)
	_stat_row("Liên sát: giây nối chuỗi", hud.combo_window, 0.5, 10, 0.1, func(v): hud.combo_window = v)
	_stat_row("Liên sát: thưởng mỗi N mạng (0 = tắt)", hud.combo_reward_every, 0, 500, 10, func(v): hud.combo_reward_every = int(v))
	_stat_row("Gánh hàng: mấy đợt ghé 1 lần (0 = tắt)", Merchant.every_waves, 0, 20, 1, func(v): Merchant.every_waves = int(v))
	_stat_row("Gánh hàng: hệ số giá", Merchant.price_mult, 0.2, 5, 0.1, func(v): Merchant.price_mult = v)
	_stat_row("Rương: quay kiểu máy xèng (1 = bật)", 1 if HUD_S.chest_reel else 0, 0, 1, 1, func(v): HUD_S.chest_reel = v > 0.5)
	_stat_row("Rương vàng: tỉ lệ", CHEST_S.golden_chance, 0, 1, 0.02, func(v): CHEST_S.golden_chance = v)
	_stat_row("Miếu thờ: giây giữa 2 lần (0 = tắt)", Shrine.every, 0, 600, 5, func(v): Shrine.every = v)
	_stat_row("Miếu thờ: giây thắp nhang", Shrine.charge_time, 0.5, 10, 0.5, func(v): Shrine.charge_time = v)
	_stat_row("Đèn trời: giây giữa 2 lần (0 = tắt)", main.sky_lantern_gap, 0, 600, 5, func(v): main.sky_lantern_gap = v)
	_check("Camera nhìn trước hướng chạy", main.get_viewport().get_camera_3d().look_ahead > 0.0, func(on): main.get_viewport().get_camera_3d().look_ahead = 0.35 if on else 0.0)
	_action("Chơi lại ngay", _restart)

# ---------- Mục: Âm thanh ----------

func _build_sound() -> void:
	_heading("Âm thanh")
	_add_row("Âm lượng tổng (%)", _spin(SETTINGS.get_value("master"), 0, 100, 5, func(v): SETTINGS.set_value("master", int(v), get_tree())))
	_add_row("Âm lượng nhạc nền (%)", _spin(SETTINGS.get_value("music"), 0, 100, 5, func(v): SETTINGS.set_value("music", int(v), get_tree())))
	_add_row("Âm lượng hiệu ứng (%)", _spin(SETTINGS.get_value("sfx"), 0, 100, 5, func(v): SETTINGS.set_value("sfx", int(v), get_tree())))
	_add_row("Số âm tối đa cùng lúc", _spin(Sound.max_voices, 4, Sound.MAX_POOL, 1, func(v): Sound.max_voices = int(v)))
	_check("Tắt hết hiệu ứng âm (nhạc vẫn chạy)", Sound.muted, func(on): Sound.muted = on)
	var opt := OptionButton.new()
	var names: Array = Sound.DEFS.keys()
	for i in names.size():
		opt.add_item(names[i])
		if names[i] == test_sound:
			opt.select(i)
	opt.item_selected.connect(func(i): test_sound = names[i])
	_add_row("Nghe thử âm", opt)
	_button_row([_button("Phát thử", func(): Sound.play(get_tree(), test_sound, 0.0)),
		_button("Nhạc menu", func(): Sound.music(get_tree(), "menu")),
		_button("Nhạc trận", func(): Sound.music(get_tree(), "battle")),
		_button("Nhạc tha ma", func(): Sound.music(get_tree(), "battle_tha_ma")),
		_button("Nhạc đầm sen", func(): Sound.music(get_tree(), "battle_dam_lay")),
		_button("Nhạc boss", func(): Sound.music(get_tree(), "boss"))])

func _on_pause_toggled(on: bool) -> void:
	pause_on_open = on
	get_tree().paused = on

func _max_all_weapons() -> void:
	for id: String in player.weapons:
		var w: Node3D = player.weapons[id]
		while w.level < w.max_level:
			w.upgrade()
	_rebuild()

func _drop_test_chest() -> void:
	var c: Node3D = CHEST_SCRIPT.new()
	main.add_child(c)
	c.global_position = player.global_position + Vector3(2.5, 0, 0)

func _restart() -> void:
	hud.quick_restart = true
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()
