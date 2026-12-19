extends CanvasLayer
const RADAR := preload("res://scripts/radar.gd")

# Bảng màu chung của giao diện
const GOLD := Color(1.0, 0.82, 0.4)
const PANEL_BG := Color(0.07, 0.05, 0.11, 0.82)
const PANEL_BORDER := Color(0.85, 0.68, 0.32, 0.85)
const HP_COLOR := Color(0.88, 0.22, 0.25)
const HP_LOW_COLOR := Color(1.0, 0.55, 0.15)
const XP_COLOR := Color(0.3, 0.65, 1.0)

var player: Node3D
var root: Control          # mọi phần tử giao diện nằm dưới nút này để dùng chung theme
var xp_bar: ProgressBar
var hp_bar: ProgressBar
var hp_low := false
var level_label: Label
var time_label: Label
var wave_label: Label
var kills_label: Label
var gold_label: Label
var announce_label: Label
# Liên sát: giết liên tục trong combo_window giây thì đếm dồn; mốc 50/100/... có thưởng
var combo_label: Label
var combo := 0
var combo_timer := 0.0
var combo_window := 2.5
const STREAK := {25: ["Hăng máu!", Color(1.0, 0.85, 0.5), 0.9], 60: ["Không cản nổi!", Color(1.0, 0.65, 0.3), 1.0],
	120: ["Càn quét!", Color(1.0, 0.45, 0.25), 1.12], 250: ["Thần sát!", Color(1.0, 0.3, 0.3), 1.25],
	500: ["Diêm vương cũng sợ!", Color(0.9, 0.4, 1.0), 1.5]}
var combo_reward_every := 50
var level_up_box: VBoxContainer
var game_over_box: VBoxContainer
var chest_box: VBoxContainer
var shop_ui: PanelContainer
const SHOP_UI := preload("res://scripts/shop_ui.gd")
# true khi bấm "Chơi lại": trận mới bỏ qua màn hình bắt đầu
static var quick_restart: bool = false
var stats_panel: PanelContainer
var stats_content: VBoxContainer

var pending_levels: int = 0
var pending_chests: int = 0
var current_choices: Array = []
var banish_mode: bool = false   # true: bấm vào món nào thì loại món đó thay vì chọn
var elapsed: float = 0.0
var wave: int = 1
var last_second: int = -1
var last_kills: int = -1
var win_seconds: float = 720.0   # main.gd cập nhật theo win_minutes
var announce_tween: Tween

var damage_flash: TextureRect
var damage_tween: Tween
var skill_bar: HBoxContainer
var skill_slots: Array = []
var boss_panel: PanelContainer
var boss_bar: ProgressBar
var boss_name_label: Label
var boss: Node3D
var inventory_box: VBoxContainer
var synergy_label: Label
var weapon_row: HBoxContainer
var passive_row: HBoxContainer
var inventory_sig := ""
var inventory_timer := 0.0
var toast: PanelContainer        # thông báo thành tích góc phải
var toast_label: Label
var toast_time: float = 0.0
var choice_dim: ColorRect        # làm tối màn hình khi đang chọn lên cấp / rương / kết thúc


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("hud")
	# Xóa các nút cũ còn sót trong main.tscn (XPLabel, HPBar): giao diện giờ dựng hết bằng code
	for old in get_children():
		old.queue_free()

	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _build_theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var radar := RADAR.new()   # bản đồ nhỏ + mũi tên chỉ trùm / rương / Đèn trời
	radar.name = "Radar"
	root.add_child(radar)

	# Viền đỏ khi bị đánh
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	grad.colors = PackedColorArray([Color(1, 0, 0, 0), Color(1, 0, 0, 0), Color(1, 0, 0, 0.6)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	damage_flash = TextureRect.new()
	damage_flash.texture = tex
	damage_flash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	damage_flash.stretch_mode = TextureRect.STRETCH_SCALE
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	damage_flash.modulate.a = 0.0
	root.add_child(damage_flash)
	damage_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Thanh kỹ năng chủ động ở đáy màn hình
	skill_bar = HBoxContainer.new()
	skill_bar.add_theme_constant_override("separation", 10)
	root.add_child(skill_bar)
	skill_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)
	skill_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	skill_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN

	# Thanh kinh nghiệm: mảnh, chạy ngang mép trên màn hình
	xp_bar = _make_bar(XP_COLOR, root, 10)
	xp_bar.custom_minimum_size = Vector2(0, 10)
	xp_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)

	# Góc trên trái: triện đỏ ghi cấp + thanh máu nét cọ
	var left_box := HBoxContainer.new()
	left_box.add_theme_constant_override("separation", 8)
	left_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(left_box)
	left_box.position = Vector2(12, 18)
	var lv_seal := PanelContainer.new()
	lv_seal.add_theme_stylebox_override("panel", UiStyle.disc(Color(0.62, 0.12, 0.08), Color(1, 0.8, 0.5, 0.7), 2))
	lv_seal.custom_minimum_size = Vector2(40, 40)
	lv_seal.tooltip_text = "Cấp hiện tại"
	left_box.add_child(lv_seal)
	level_label = _make_label(17, lv_seal)
	level_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.8))
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	level_label.add_theme_constant_override("outline_size", 3)
	hp_bar = _make_bar(HP_COLOR, left_box, 12)
	hp_bar.add_theme_stylebox_override("fill", UiStyle.brush_fill(HP_COLOR))
	hp_bar.add_theme_stylebox_override("background", UiStyle.brush_bg())
	hp_bar.custom_minimum_size = Vector2(230, 22)
	hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	# Giữa trên: đồng hồ nằm trong vầng trăng, số đợt nhỏ bên dưới
	var center_box := VBoxContainer.new()
	center_box.add_theme_constant_override("separation", 2)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center_box)
	center_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	center_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	center_box.offset_top = 12
	var moon := PanelContainer.new()
	var moon_sb := UiStyle.disc(Color(0.98, 0.93, 0.76, 0.92), Color(1, 0.95, 0.75, 0.35), 3)
	moon_sb.shadow_color = Color(1.0, 0.9, 0.6, 0.3)
	moon_sb.shadow_size = 14
	moon.add_theme_stylebox_override("panel", moon_sb)
	moon.custom_minimum_size = Vector2(76, 76)
	moon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center_box.add_child(moon)
	time_label = _make_label(19, moon)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	time_label.add_theme_color_override("font_color", UiStyle.INK)
	time_label.add_theme_constant_override("outline_size", 0)
	time_label.add_theme_font_override("font", UiStyle.font_bold)
	wave_label = _make_label(13, center_box)
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_label.modulate = Color(1, 1, 1, 0.8)

	# Góc trên phải: số quái đã hạ
	# Góc phải: số quái đã hạ + vàng trên một hàng, dùng biểu tượng thay chữ
	var right_box := HBoxContainer.new()
	right_box.add_theme_constant_override("separation", 14)
	right_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right_box)
	right_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	right_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right_box.offset_top = 14
	right_box.offset_right = -12
	var skull := Icons.rect("skull", 26)
	if skull != null:
		right_box.add_child(skull)
	kills_label = _make_label(18, right_box)
	var coin := Icons.rect("coin", 26)
	if coin != null:
		right_box.add_child(coin)
	gold_label = _make_label(18, right_box)
	gold_label.add_theme_color_override("font_color", GOLD)
	gold_label.text = "0"

	# Thông báo lớn (đầu đợt mới)
	announce_label = _make_label(38, root)
	UiStyle.title(announce_label, 46)
	announce_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	announce_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	announce_label.offset_top = 205
	announce_label.offset_bottom = 289
	announce_label.add_theme_constant_override("outline_size", 8)
	announce_label.modulate.a = 0.0

	combo_label = _make_label(34, root)
	UiStyle.title(combo_label, 34)
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	combo_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	combo_label.offset_left = -330
	combo_label.offset_right = -28
	combo_label.offset_top = -120
	combo_label.offset_bottom = -60
	combo_label.add_theme_constant_override("outline_size", 8)
	combo_label.pivot_offset = Vector2(300, 30)
	combo_label.modulate.a = 0.0

	# Thanh máu boss: giữa trên, dưới đồng hồ; chỉ hiện khi có boss
	boss_panel = _make_panel()
	boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	boss_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	boss_panel.offset_top = 120
	boss_panel.hide()
	var boss_box := VBoxContainer.new()
	boss_panel.add_child(boss_box)
	boss_name_label = _make_label(18, boss_box)
	boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name_label.add_theme_color_override("font_color", Color(0.85, 0.5, 1.0))
	boss_bar = _make_bar(Color(0.6, 0.2, 0.8), boss_box, 13)
	boss_bar.add_theme_stylebox_override("fill", UiStyle.brush_fill(Color(0.62, 0.22, 0.85)))
	boss_bar.add_theme_stylebox_override("background", UiStyle.brush_bg())
	boss_bar.custom_minimum_size = Vector2(460, 20)

	# Góc trên trái, dưới thanh máu: các ô vũ khí (hàng trên) và món bị động (hàng dưới) đang có
	inventory_box = VBoxContainer.new()
	inventory_box.add_theme_constant_override("separation", 4)
	inventory_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(inventory_box)
	inventory_box.position = Vector2(12, 66)
	weapon_row = HBoxContainer.new()
	weapon_row.add_theme_constant_override("separation", 4)
	inventory_box.add_child(weapon_row)
	passive_row = HBoxContainer.new()
	passive_row.add_theme_constant_override("separation", 4)
	inventory_box.add_child(passive_row)
	# Dòng nhỏ: tộc hệ / bộ đang kích hoạt, vd "🔥2  ⚡4  🛡2"
	synergy_label = _make_label(13, inventory_box)
	synergy_label.add_theme_constant_override("outline_size", 4)
	synergy_label.tooltip_text = "Tộc hệ và bộ đang kích hoạt. Xem chi tiết ở [Tab]"

	choice_dim = ColorRect.new()
	choice_dim.color = Color(0.02, 0.01, 0.04, 0.6)
	choice_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choice_dim.hide()
	root.add_child(choice_dim)
	choice_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	level_up_box = _make_center_box()
	(level_up_box.get_parent() as PanelContainer).add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	game_over_box = _make_center_box()
	chest_box = _make_center_box()
	shop_ui = SHOP_UI.new()
	shop_ui.set_anchors_preset(Control.PRESET_CENTER)
	shop_ui.grow_horizontal = Control.GROW_DIRECTION_BOTH
	shop_ui.grow_vertical = Control.GROW_DIRECTION_BOTH
	shop_ui.hide()
	root.add_child(shop_ui)
	_make_stats_panel()

	# Thông báo thành tích: hiện vài giây ở góc phải, dưới số quái đã hạ
	toast = _make_panel()
	toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	toast.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	toast.offset_top = 110
	toast.offset_right = -12
	toast.add_theme_stylebox_override("panel", UiStyle.paper(UiStyle.GOLD.darkened(0.3), 12))
	toast_label = _make_label(16, toast)
	toast_label.add_theme_color_override("font_color", UiStyle.INK)
	toast_label.add_theme_constant_override("outline_size", 0)
	toast.hide()

# ---------- Dựng giao diện ----------

func _build_theme() -> Theme:
	return UiStyle.build_theme()

func _box(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2 if border.a > 0.0 else 0)
	s.set_corner_radius_all(radius)
	return s

func _make_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(p)
	return p

func _make_bar(color: Color, parent: Node, font_size: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.add_theme_stylebox_override("fill", UiStyle.bar_fill(color))
	bar.add_theme_stylebox_override("background", UiStyle.bar_bg())
	parent.add_child(bar)

	var text := Label.new()
	text.name = "Text"
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", font_size)
	bar.add_child(text)
	return bar

func _make_label(font_size: int, parent: Node) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 6)
	parent.add_child(label)
	return label

# Hộp chọn ở giữa màn hình, nằm trong một khung; khung ẩn/hiện theo hộp
func _make_center_box() -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.hide()
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.hide()
	panel.add_child(box)
	box.visibility_changed.connect(_sync_panel.bind(panel, box))
	return box

func _sync_panel(panel: Control, box: Control) -> void:
	panel.visible = box.visible

func _make_stats_panel() -> void:
	# Lớp phủ tối toàn màn hình, giữa là tờ "Sổ tay trận đấu"
	stats_panel = PanelContainer.new()
	stats_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := StyleBoxFlat.new()
	dim.bg_color = Color(0.02, 0.01, 0.03, 0.72)
	stats_panel.add_theme_stylebox_override("panel", dim)
	stats_panel.hide()
	root.add_child(stats_panel)
	var center := CenterContainer.new()
	stats_panel.add_child(center)
	var sheet := PanelContainer.new()
	sheet.custom_minimum_size = Vector2(1120, 620)
	sheet.add_theme_stylebox_override("panel", UiStyle.ink_panel(22))
	center.add_child(sheet)
	stats_content = VBoxContainer.new()
	stats_content.add_theme_constant_override("separation", 12)
	sheet.add_child(stats_content)

func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _set_bar(bar: ProgressBar, current: float, maximum: float, text: String) -> void:
	# Thanh chạy mượt; giảm thì nảy nhẹ cho cảm giác "đau"
	var dropped := maximum == bar.max_value and current < bar.value - 0.5
	bar.max_value = maximum
	var tw := bar.create_tween()
	tw.tween_property(bar, "value", current, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if dropped:
		bar.pivot_offset = bar.size * 0.5
		var tw2 := bar.create_tween()
		tw2.tween_property(bar, "scale", Vector2(1.04, 1.25), 0.06)
		tw2.tween_property(bar, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	(bar.get_node("Text") as Label).text = text

func _fmt_time(seconds: float) -> String:
	return "%02d:%02d" % [floori(seconds / 60.0), int(seconds) % 60]

# ---------- Kết nối với người chơi ----------

func setup(p: Node3D) -> void:
	player = p
	player.xp_changed.connect(_on_xp_changed)
	player.health_changed.connect(_on_health_changed)
	player.leveled_up.connect(_on_leveled_up)
	player.died.connect(_on_player_died)
	player.gold_changed.connect(func(g: int) -> void:
		gold_label.text = "%d" % g
		gold_label.pivot_offset = gold_label.size * 0.5
		gold_label.scale = Vector2.ONE * 1.35)
	_on_xp_changed(player.xp, player.xp_to_next, player.level)
	_on_health_changed(player.health, player.max_health)
	player.abilities_changed.connect(_rebuild_skill_bar)
	_rebuild_skill_bar()

func _on_xp_changed(current: int, needed: int, level: int) -> void:
	_set_bar(xp_bar, current, needed, "%d / %d" % [current, needed])
	level_label.text = str(level)
	xp_bar.self_modulate = Color(1.8, 1.8, 1.8)   # chớp sáng mỗi lần nhặt ngọc
	_flash_t = 0.12

func _on_health_changed(current: float, maximum: float) -> void:
	_set_bar(hp_bar, current, maximum, "%d / %d" % [ceili(current), ceili(maximum)])
	# Máu dưới 30% thì thanh chuyển cam cho dễ để ý
	var low := current < maximum * 0.3
	if low != hp_low:
		hp_low = low
		hp_bar.add_theme_stylebox_override("fill", UiStyle.brush_fill(HP_LOW_COLOR if low else HP_COLOR))

# ---------- Đợt, thời gian, thông báo (main.gd gọi) ----------

func update_wave(w: int, t: float, is_elite: bool) -> void:
	elapsed = t
	wave = w
	var s := int(t)
	if s == last_second:
		return
	last_second = s
	time_label.text = _fmt_time(t)
	var goal := "còn %s" % _fmt_time(maxf(win_seconds - t, 0.0))
	if get_parent().endless:
		goal = "Vô tận  •  %d điểm" % get_parent().endless_score()
	wave_label.text = ("Đợt %d  •  Tinh anh  •  " % w if is_elite else "Đợt %d  •  " % w) + goal
	wave_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4) if is_elite else Color(0.85, 0.85, 0.9))

func announce(text: String, color: Color = Color.WHITE) -> void:
	announce_label.text = text
	announce_label.add_theme_color_override("font_color", color)
	announce_label.modulate.a = 1.0
	if announce_tween != null:
		announce_tween.kill()
	announce_tween = create_tween()
	announce_tween.tween_interval(2.5)
	announce_tween.tween_property(announce_label, "modulate:a", 0.0, 0.8)

# ---------- Hiệu ứng viền đỏ và thanh kỹ năng ----------

func flash_damage() -> void:
	if damage_tween != null:
		damage_tween.kill()
	damage_flash.modulate.a = 1.0
	damage_tween = create_tween()
	damage_tween.tween_property(damage_flash, "modulate:a", 0.0, 0.35)

func _rebuild_skill_bar() -> void:
	_clear(skill_bar)
	skill_slots.clear()
	for a: Node3D in player.get_actives():
		# Ô tròn: biểu tượng giữa, vòng tối quét theo hồi chiêu, phím bấm trong triện nhỏ bên dưới
		var slot := VBoxContainer.new()
		slot.add_theme_constant_override("separation", -8)
		slot.tooltip_text = a.weapon_name
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		var disc := PanelContainer.new()
		disc.custom_minimum_size = Vector2(54, 54)
		disc.add_theme_stylebox_override("panel", UiStyle.disc(Color(0.06, 0.05, 0.07, 0.85), Color(1, 0.85, 0.5, 0.8), 2))
		disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(disc)
		var icon_node: Control = Icons.rect(_active_id(a), 44)
		if icon_node == null:
			var icon_label := Label.new()
			icon_label.text = player.icon(_active_id(a))
			icon_label.add_theme_font_size_override("font_size", 24)
			icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			icon_node = icon_label
		disc.add_child(icon_node)
		var sweep := TextureProgressBar.new()   # phần còn hồi chiêu: quạt tối quét theo chiều kim đồng hồ
		sweep.texture_progress = UiStyle.circle_tex(50, Color(0, 0, 0, 0.62))
		sweep.fill_mode = TextureProgressBar.FILL_COUNTER_CLOCKWISE
		sweep.max_value = 1.0
		sweep.step = 0.001
		sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		disc.add_child(sweep)
		var status := Label.new()
		status.add_theme_font_size_override("font_size", 15)
		status.add_theme_constant_override("outline_size", 5)
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		disc.add_child(status)
		var key_seal := PanelContainer.new()
		var ks := UiStyle.disc(Color(0.62, 0.12, 0.08))
		ks.content_margin_left = 6
		ks.content_margin_right = 6
		ks.set_corner_radius_all(4)
		key_seal.add_theme_stylebox_override("panel", ks)
		key_seal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		key_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(key_seal)
		var key := Label.new()
		key.text = a.key_label
		key.add_theme_font_size_override("font_size", 11)
		key.add_theme_constant_override("outline_size", 0)
		key_seal.add_child(key)
		skill_bar.add_child(slot)
		skill_slots.append({"node": a, "panel": disc, "status": status, "bar": sweep})

func _active_id(node: Node3D) -> String:
	for id: String in player.weapons:
		if player.weapons[id] == node:
			return id
	return ""

# main.gd gọi khi boss xuất hiện
func show_boss(b: Node3D) -> void:
	boss = b
	boss_name_label.text = b.boss_name
	boss_panel.show()

# ---------- Ô vũ khí / bị động ở góc dưới trái ----------

func _update_inventory() -> void:
	var evo_ready: Array = player.get_evolvable()
	var talisman_name := "Thiên Bùa" if player.talisman_evolved else "Bùa phóng"
	# Mỗi món: [biểu tượng, chữ nhỏ ở góc (cấp / ★ / ✦), tên + cấp để hiện khi rê chuột]
	var t_mark := "✦" if player.talisman_evolved else ("★" if evo_ready.has("talisman") else "")
	var weapons: Array = [[player.icon("talisman"), t_mark, talisman_name, "talisman"]] if player.talisman_on else []
	for id: String in player.weapons:
		var w: Node3D = player.weapons[id]
		var lv := "✦" if w.get("evolved") else ("★" if evo_ready.has(id) else str(w.level))
		weapons.append([player.icon(id), lv, "%s (cấp %d)" % [w.weapon_name, w.level], id])
	var passives: Array = []
	for up: Dictionary in player.GENERIC_UPGRADES:
		var n: int = player.upgrade_counts.get(up["id"], 0)
		if up.get("slot", true) and n > 0:
			passives.append([player.icon(up["id"]), str(n), "%s (cấp %d)" % [up["name"], n], up["id"]])
	synergy_label.text = player.synergy.summary()
	var sig := "%s|%s|%d|%d" % [weapons, passives, player.weapon_slots, player.passive_slots]
	if sig == inventory_sig:
		return
	inventory_sig = sig
	_fill_row(weapon_row, weapons, player.weapon_slots, GOLD)
	_fill_row(passive_row, passives, player.passive_slots, Color(0.55, 0.8, 1.0))

func _fill_row(row: HBoxContainer, items: Array, slots: int, color: Color) -> void:
	_clear(row)
	for i in slots:
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(32, 32)
		cell.add_theme_stylebox_override("panel", UiStyle.seal(color, i < items.size()))
		row.add_child(cell)
		if i >= items.size():   # ô trống: mờ dần về cuối hàng, đỡ thành lưới ô vuông cứng
			cell.modulate.a = maxf(0.55 - (i - items.size()) * 0.12, 0.12)
			continue
		var item: Array = items[i]
		cell.tooltip_text = item[2]
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		var pic := Icons.rect(item[3], 26)
		if pic != null:
			cell.add_child(pic)
		else:
			var icon_label := Label.new()
			icon_label.text = item[0]
			icon_label.add_theme_font_size_override("font_size", 16)
			icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			cell.add_child(icon_label)
		# Cấp (hoặc ★ chờ rương / ✦ đã tiến hóa) ở góc dưới phải
		var lv := Label.new()
		lv.text = item[1]
		lv.add_theme_font_size_override("font_size", 9)
		lv.add_theme_constant_override("outline_size", 3)
		lv.add_theme_color_override("font_color", Color(1.0, 0.6, 0.25) if item[1] in ["★", "✦"] else color)
		lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lv.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		cell.add_child(lv)

# Sắp hết máu (dưới 30%): viền đỏ đập theo nhịp tim + tiếng tim đập
var heart_timer: float = 0.0
func _update_heartbeat(delta: float) -> void:
	if player == null or player.is_dead or get_tree().paused or player.health > player.max_health * 0.3:
		heart_timer = 0.0
		return
	heart_timer -= delta
	if heart_timer <= 0.0:
		heart_timer = 0.9
		Sound.play(get_tree(), "heartbeat", 0.0)
		if damage_tween:
			damage_tween.kill()
		damage_flash.modulate.a = 0.55
		damage_tween = create_tween()
		damage_tween.tween_property(damage_flash, "modulate:a", 0.0, 0.7)

func on_kill_combo() -> void:
	combo += 1
	combo_timer = combo_window
	if combo < 5:
		return
	combo_label.text = "x%d" % combo
	var heat := clampf(combo / 150.0, 0.0, 1.0)   # càng dồn càng đỏ rực
	combo_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55).lerp(Color(1.0, 0.35, 0.2), heat))
	combo_label.modulate.a = 1.0
	combo_label.scale = Vector2.ONE * (1.25 + heat * 0.25)
	if STREAK.has(combo):   # danh hiệu liên sát, mỗi mốc kêu cao hơn
		var st: Array = STREAK[combo]
		announce(st[0], st[1])
		Sound.play(get_tree(), "crit", 0.0, st[2])
		combo_label.scale = Vector2.ONE * 2.2
	if combo_reward_every > 0 and combo % combo_reward_every == 0 and player != null:
		for g in get_tree().get_nodes_in_group("gem"):
			g.pull = true
		var reward := int(combo / float(combo_reward_every)) * 5
		player.add_gold(reward)
		announce("LIÊN SÁT %d!" % combo, Color(1.0, 0.6, 0.3))
		Fx.hitstop(get_tree(), 0.08)
		Sound.play(get_tree(), "gong", 0.0)

var _flash_t := 0.0
func _update_flash(delta: float) -> void:
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			xp_bar.self_modulate = Color.WHITE
	if gold_label.scale.x > 1.0:
		gold_label.scale = gold_label.scale.lerp(Vector2.ONE, 1.0 - exp(-14.0 * delta))

func _update_combo(delta: float) -> void:
	if combo == 0:
		return
	combo_label.scale = combo_label.scale.lerp(Vector2.ONE, 1.0 - exp(-12.0 * delta))
	combo_timer -= delta
	if combo_timer < 0.6:
		combo_label.modulate.a = maxf(combo_timer / 0.6, 0.0)
	if combo_timer <= 0.0:
		combo = 0
		combo_label.modulate.a = 0.0

func _process(delta: float) -> void:
	_update_toast(delta)
	_update_combo(delta)
	_update_flash(delta)
	choice_dim.visible = _choice_open()
	boss_panel.modulate.a = 0.0 if choice_dim.visible else 1.0
	announce_label.visible = not choice_dim.visible
	_update_heartbeat(delta)
	inventory_timer -= delta
	if inventory_timer <= 0.0 and player != null:
		inventory_timer = 0.25
		_update_inventory()
	if boss_panel.visible:
		if is_instance_valid(boss) and boss.health > 0.0:
			_set_bar(boss_bar, boss.health, boss.max_health, "%d / %d" % [ceili(boss.health), ceili(boss.max_health)])
		else:
			boss_panel.hide()
	if player != null and player.kills != last_kills:
		last_kills = player.kills
		kills_label.text = "%d" % last_kills
	for s: Dictionary in skill_slots:
		var a: Node3D = s["node"]
		if not is_instance_valid(a):
			continue
		var is_ready: bool = a.cooldown_left <= 0.0
		(s["bar"] as Range).value = 0.0 if is_ready else a.cooldown_left / a.get_cooldown()
		((s["panel"] as Control).get_child(0) as Control).modulate.a = 1.0 if is_ready else 0.3
		(s["status"] as Label).text = "" if is_ready else ("%.1f" % a.cooldown_left if a.cooldown_left < 10.0 else "%d" % ceili(a.cooldown_left))

# Lấy lần lượt thành tích vừa đạt (SaveData.pending_achievements) và hiện ~3.5 giây mỗi cái
func _update_toast(delta: float) -> void:
	if toast_time > 0.0:
		toast_time -= delta
		toast.modulate.a = clampf(toast_time / 0.4, 0.0, 1.0)
		if toast_time <= 0.0:
			toast.hide()
		return
	if SaveData.pending_achievements.is_empty():
		return
	var a: Dictionary = SaveData.pending_achievements.pop_front()
	var text := "THÀNH TÍCH: %s\n%s\n+%d vàng vào ví" % [a["name"], a["desc"], a.get("gold", 0)]
	if a.has("char"):
		text += "\nMở khóa nhân vật: %s!" % SaveData.get_character(a["char"])["name"]
	toast_label.text = text
	toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	toast.offset_top = 110
	toast.modulate.a = 1.0
	toast.show()
	toast_time = 3.5

# ---------- Lên cấp ----------

var burst_on_resume := false   # vừa lên cấp: chọn xong thì nổ sóng đẩy quái ra

func _on_leveled_up() -> void:
	pending_levels += 1
	burst_on_resume = true
	if not _choice_open():
		_show_level_up()

func _show_level_up() -> void:
	Sound.play(get_tree(), "levelup", 0.0)
	_clear(level_up_box)
	var title := Label.new()
	title.text = "Loại món nào?" if banish_mode else "LÊN CẤP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.title(title, 34, Color(1.0, 0.45, 0.4) if banish_mode else GOLD)
	var slots := HBoxContainer.new()   # ô trống: icon + số, không cần chữ
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	slots.modulate = Color(1, 1, 1, 0.8)
	for sl: Array in [["weapon_slot", player.weapon_slots_used(), player.weapon_slots], ["passive_slot", player.passive_slots_used(), player.passive_slots]]:
		var sic := Icons.rect(sl[0], 26)
		if sic != null:
			slots.add_child(sic)
		var sn := Label.new()
		sn.text = "%d/%d    " % [sl[1], sl[2]]
		slots.add_child(sn)
	level_up_box.add_child(title)
	level_up_box.add_child(slots)

	# Đang chọn món để loại thì giữ nguyên các lựa chọn cũ, không bốc lại
	if not banish_mode or current_choices.is_empty():
		# May mắn: có tỉ lệ ra thêm lựa chọn thứ 4
		var choice_count := 4 if randf() < player.luck else 3
		current_choices = _pick_choices(player.get_upgrade_pool(), choice_count)
		# Độ hiếm: chỉ lá bị động và đánh đổi (vũ khí vẫn lên 1 cấp như cũ)
		for i in current_choices.size():
			var c: Dictionary = current_choices[i].duplicate()
			if c.get("tag", "") in ["Bị động", "Đánh đổi"] and c["id"] != "amount":
				var r: Array = player.roll_rarity()
				if not r.is_empty():
					c["rarity_name"] = r[0]
					c["rarity_color"] = r[1]
					c["rarity_mult"] = r[2]
			current_choices[i] = c
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 14)
	level_up_box.add_child(cards)
	for i in current_choices.size():
		var up: Dictionary = current_choices[i]
		var card := _talisman_card(up, i + 1)
		card.pressed.connect(_on_upgrade_chosen.bind(up["id"], up.get("rarity_mult", 1.0)))
		cards.add_child(card)
		if i == 0:
			(func() -> void: if is_instance_valid(card) and card.is_inside_tree(): card.grab_focus()).call_deferred()

	# Hàng nút Đổi / Bỏ qua / Loại, số lượt có hạn mỗi trận
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	level_up_box.add_child(row)
	row.add_child(_small_button("Đổi %d" % player.rerolls, player.rerolls > 0 and not banish_mode, _on_reroll, "reroll"))
	row.add_child(_small_button("Bỏ %d" % player.skips, player.skips > 0 and not banish_mode, _on_skip, "skip"))
	var banish_text := "Hủy" if banish_mode else "Loại %d" % player.banishes
	row.add_child(_small_button(banish_text, banish_mode or player.banishes > 0, _on_banish_toggle, "banish"))

	level_up_box.show()
	get_tree().paused = true

# Lá bùa giấy dó dựng đứng: số phím ở góc, biểu tượng to, tên, nhãn loại / độ hiếm, mô tả, nhãn tộc hệ / bộ
func _talisman_card(up: Dictionary, index: int) -> Button:
	var rarity: String = up.get("rarity_name", "")
	var edge: Color = up["rarity_color"] if rarity != "" else UiStyle.RED
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(196, 292)
	btn.add_theme_stylebox_override("normal", UiStyle.paper(edge))
	btn.add_theme_stylebox_override("focus", UiStyle.paper(UiStyle.GOLD.darkened(0.1)))
	btn.add_theme_stylebox_override("hover", UiStyle.paper(UiStyle.GOLD.darkened(0.1)))
	btn.add_theme_stylebox_override("pressed", UiStyle.paper(UiStyle.GOLD))
	btn.mouse_entered.connect(func() -> void: btn.grab_focus())
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	btn.add_child(v)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 12
	v.offset_right = -12
	v.offset_top = 10
	v.offset_bottom = -12
	var ink := UiStyle.INK
	var key := _ink_label(v, str(index), 14, Color(0.7, 0.12, 0.08))
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var pic := Icons.rect(up["id"], 72)
	if pic != null:
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(pic)
	else:
		_ink_label(v, player.icon(up["id"]), 44, Color.WHITE)
	var full_name: String = up["name"]
	var pair := ""
	if full_name.contains("   ★"):
		pair = "★" + full_name.get_slice("   ★", 1)
		full_name = full_name.get_slice("   ★", 0)
	var tag := String(up.get("tag", ""))
	for pre: String in ["Vũ khí mới: ", "Kỹ năng mới: "]:
		if full_name.begins_with(pre):   # tách "Vũ khí mới" ra nhãn nhỏ cho tên gọn
			full_name = full_name.substr(pre.length())
			tag = pre.trim_suffix(": ") + ("  •  " + tag if tag != "" and tag != "Mới" else "")
	var name_l := _ink_label(v, full_name, 19, ink)
	name_l.add_theme_font_override("font", UiStyle.font_hand)
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if rarity != "":
		tag += "  •  %s x%d" % [rarity, int(up["rarity_mult"])]
	_ink_label(v, tag, 12, edge.darkened(0.35) if rarity != "" else Color(0.5, 0.15, 0.08))
	var line := ColorRect.new()
	line.color = Color(ink, 0.25)
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(line)
	var desc := String(up["desc"])
	var chips := ""
	var m := RegEx.create_from_string("\\[([^\\]]+)\\]\\s*$").search(desc)
	if m != null and m.get_start() > 0:
		chips = m.get_string(1)
		desc = desc.substr(0, m.get_start()).strip_edges()
	var d := _ink_label(v, desc, 14, Color(ink, 0.9))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if pair != "":
		_ink_label(v, pair, 12, Color(0.75, 0.4, 0.05)).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if chips != "":   # tộc hệ hiện bằng icon nhỏ (rê chuột để xem tên)
		var trow := Icons.trait_row(chips.split(","), 26)
		if trow.get_child_count() > 0:
			v.add_child(trow)
		else:
			_ink_label(v, "◆ " + chips.replace(", ", "  ◆ "), 12, Color(0.55, 0.12, 0.08)).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return btn

func _ink_label(parent: Node, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _pick_choices(pool: Array, count: int) -> Array:
	var result: Array = []
	var bag := pool.duplicate()
	for i in mini(count, bag.size()):
		var total := 0.0
		for e: Dictionary in bag:
			total += e.get("weight", 1.0)
		var roll := randf() * total
		for j in bag.size():
			roll -= bag[j].get("weight", 1.0)
			if roll <= 0.0 or j == bag.size() - 1:
				result.append(bag[j])
				bag.remove_at(j)
				break
	return result

func _small_button(text: String, enabled: bool, action: Callable, icon_id: String = "") -> Button:
	var b := Button.new()
	b.text = text
	if icon_id != "":
		b.icon = Icons.tex(icon_id)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 24)
	b.custom_minimum_size = Vector2(0, 36)
	b.add_theme_font_size_override("font_size", 15)
	b.disabled = not enabled
	b.pressed.connect(action)
	return b

func _on_reroll() -> void:
	player.rerolls -= 1
	current_choices = []
	_show_level_up()

func _on_skip() -> void:
	player.skips -= 1
	current_choices = []
	pending_levels -= 1
	level_up_box.hide()
	_show_next_or_resume()

func _on_banish_toggle() -> void:
	banish_mode = not banish_mode
	_show_level_up()

func _on_upgrade_chosen(id: String, rarity_mult: float = 1.0) -> void:
	Sound.play(get_tree(), "pick", 0.0)
	if banish_mode:
		# Loại món: món này không bao giờ xuất hiện lại trong trận, rồi bốc lại lựa chọn mới
		player.banish(id)
		player.banishes -= 1
		banish_mode = false
		current_choices = []
		_show_level_up()
		return
	player.apply_upgrade(id, rarity_mult)
	pending_levels -= 1
	current_choices = []
	level_up_box.hide()
	_show_next_or_resume()

func _choice_open() -> bool:
	return level_up_box.visible or chest_box.visible or game_over_box.visible or shop_ui.visible

# ---------- Cửa hàng (từ màn kết thúc) ----------

# Mở cửa hàng từ màn kết thúc; đóng thì quay lại màn đó (menu chính có cửa hàng riêng)
func _open_shop(from: VBoxContainer) -> void:
	from.hide()
	shop_ui.refresh()
	shop_ui.show()
	if shop_ui.closed.is_connected(_on_shop_closed):
		shop_ui.closed.disconnect(_on_shop_closed)
	shop_ui.closed.connect(_on_shop_closed.bind(from), CONNECT_ONE_SHOT)

func _on_shop_closed(from: VBoxContainer) -> void:
	from.show()

# Sau khi đóng một bảng: còn lên cấp hoặc rương đang chờ thì mở tiếp, hết thì chơi tiếp
func _show_next_or_resume() -> void:
	if game_over_box.visible:
		return
	if pending_levels > 0:
		_show_level_up()
	elif pending_chests > 0:
		_show_chest()
	else:
		get_tree().paused = false
		if burst_on_resume and player != null and player.has_method("level_up_burst"):
			burst_on_resume = false
			player.level_up_burst()

# ---------- Rương báu (chest.gd gọi qua nhóm "hud") ----------

var golden_queue: Array = []
func open_chest(golden: bool = false) -> void:
	pending_chests += 1
	golden_queue.append(golden)
	if not _choice_open():
		_show_chest()

func _show_chest() -> void:
	Sound.play(get_tree(), "chest", 0.0)
	pending_chests -= 1
	var golden: bool = golden_queue.pop_front() if not golden_queue.is_empty() else false
	SaveData.add_stat("chests")
	_clear(chest_box)
	var reveal: Array = []   # các dòng phần thưởng hiện lần lượt
	var title := Label.new()
	title.text = "Rương Báu!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.title(title, 40)
	chest_box.add_child(title)

	# Có vũ khí đủ điều kiện thì rương dành cho TIẾN HÓA (mỗi rương 1 vũ khí), không tặng món thường
	var evolvable: Array = player.get_evolvable()
	if not evolvable.is_empty():
		var wid: String = evolvable[0]
		var info: Dictionary = player.EVOLUTIONS[wid]
		var old_name: String = "Bùa phóng" if wid == "talisman" else player.weapons[wid].weapon_name
		player.evolve(wid)
		title.text = "TIẾN HÓA!"
		var evo := Label.new()
		evo.text = "%s  →  %s" % [old_name, info["name"]]
		evo.add_theme_font_size_override("font_size", 24)
		evo.add_theme_color_override("font_color", Color(1.0, 0.6, 0.25))
		evo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chest_box.add_child(evo)
		var evo_desc := Label.new()
		evo_desc.text = info["desc"]
		evo_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chest_box.add_child(evo_desc)
		var evo_pic := Icons.rect(wid, 96)
		if evo_pic != null:
			evo_pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			chest_box.add_child(evo_pic)
			chest_box.move_child(evo_pic, evo.get_index())
			evo_pic.set_meta("reel", evo_pic.texture)
			reveal.append(evo_pic)
		reveal.append(evo)
		reveal.append(evo_desc)

	# 65% được 1 món, 25% được 2 món, 10% được 3 món (khi tiến hóa thì không có món thường)
	var roll: float = randf() - player.luck * 0.3   # May mắn làm rương dễ ra nhiều món hơn
	var count := 0 if not evolvable.is_empty() else (3 if roll < 0.1 else (2 if roll < 0.35 else 1))
	if golden:   # rương vàng: thêm 2 món (kể cả khi tiến hóa), vàng gấp ba
		count += 2
		title.text = "RƯƠNG VÀNG!" if evolvable.is_empty() else "TIẾN HÓA + RƯƠNG VÀNG!"
		title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	for i in count:
		var pick := _pick_choices(player.get_upgrade_pool(), 1)
		if pick.is_empty():
			break
		var up: Dictionary = pick[0]
		player.apply_upgrade(up["id"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		chest_box.add_child(row)
		var ic := Icons.rect(up["id"], 44)
		if ic != null:
			row.add_child(ic)
			row.set_meta("reel", ic.texture)   # quay ô như máy xèng rồi mới dừng ở món thật
			row.set_meta("reel_icon", ic)
		var nm := Label.new()
		nm.text = String(up["name"]).get_slice("   ★", 0)
		nm.add_theme_font_size_override("font_size", 20)
		row.add_child(nm)
		reveal.append(row)

	var bonus := randi_range(10, 25) * (3 if golden else 1)
	player.add_gold(bonus)
	var gold_row := HBoxContainer.new()
	gold_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var coin_ic := Icons.rect("coin", 28)
	if coin_ic != null:
		gold_row.add_child(coin_ic)
	var gold_line := Label.new()
	gold_line.text = "+%d" % bonus
	gold_line.add_theme_font_size_override("font_size", 20)
	gold_line.add_theme_color_override("font_color", GOLD)
	gold_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gold_row.add_child(gold_line)
	chest_box.add_child(gold_row)
	reveal.append(gold_row)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	chest_box.add_child(gap)
	var btn := UiStyle.primary(Button.new())
	btn.text = "Nhận"
	btn.custom_minimum_size = Vector2(260, 52)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(_on_chest_closed)
	chest_box.add_child(btn)
	(func() -> void: if is_instance_valid(btn) and btn.is_inside_tree(): btn.grab_focus()).call_deferred()
	level_up_box.hide()
	chest_box.show()
	get_tree().paused = true
	# Hiện từng món như quay số: mờ → bật to → về cỡ thường, mỗi món một tiếng leng keng cao dần
	for c: Control in reveal:
		c.modulate.a = 0.0
	if _reveal_tw != null and _reveal_tw.is_valid():
		_reveal_tw.kill()   # rương trước còn đang quay số mà đã mở rương mới
	var tw := chest_box.create_tween()
	_reveal_tw = tw
	_chest_fx(golden)
	var pool_tex: Array = []   # ảnh để quay: lấy từ các món có thể ra
	for u: Dictionary in player.get_upgrade_pool():
		var tx := Icons.tex(String(u["id"]))
		if tx != null:
			pool_tex.append(tx)
	tw.tween_interval(0.35)
	for i in reveal.size():
		var c: Control = reveal[i]
		var reel: Texture2D = c.get_meta("reel") if c.has_meta("reel") else null
		var ric: TextureRect = (c.get_meta("reel_icon") if c.has_meta("reel_icon") else c) as TextureRect
		if reel != null and ric != null and pool_tex.size() > 1 and chest_reel:
			# Máy xèng: ảnh nhảy nhanh rồi chậm dần, mỗi lần nhảy một tiếng tách cao dần
			tw.tween_callback(func() -> void:
				if is_instance_valid(c):
					c.modulate.a = 1.0)
			var steps := maxi(6, 12 - i * 3) + (2 if golden else 0)   # món sau quay ngắn hơn cho đỡ chờ
			for k in steps:
				var dt := 0.03 + pow(float(k) / steps, 2.2) * 0.16
				tw.tween_callback(func() -> void:
					if not is_instance_valid(ric):
						return
					ric.texture = pool_tex[randi() % pool_tex.size()]
					ric.pivot_offset = ric.size * 0.5
					ric.scale = Vector2(1.0, 0.8)
					Sound.play(get_tree(), "click", 0.0, 1.0 + k * 0.05))
				tw.tween_interval(dt)
			tw.tween_callback(func() -> void:
				if not is_instance_valid(ric):
					return
				ric.texture = reel
				ric.scale = Vector2.ONE
				c.pivot_offset = c.size * 0.5
				c.scale = Vector2.ONE * 1.7
				Sound.play(get_tree(), "evolve" if i == 0 and title.text != "Rương Báu!" else "coin", 0.0, 1.0 + i * 0.12)
				_ui_burst(c.get_global_rect().get_center(), Color(1.0, 0.85, 0.35) if golden else Color(1.0, 0.6, 0.3)))
			tw.tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_interval(0.15)
			continue
		tw.tween_callback(func() -> void:
			if not is_instance_valid(c):
				return
			c.pivot_offset = c.size * 0.5
			c.scale = Vector2.ONE * 1.6
			Sound.play(get_tree(), "coin", 0.0, 1.0 + i * 0.12))
		tw.tween_property(c, "modulate:a", 1.0, 0.12)
		tw.parallel().tween_property(c, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.18)
	tw.tween_callback(func() -> void: _coin_fountain(14 if golden else 6))

static var chest_reel := true   # F1: quay kiểu máy xèng khi mở rương
var _rays: Control

# Nền sau rương: tia sáng xoay chậm (rương vàng thì vàng rực và nhanh hơn)
const RAYS_SHADER := """
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(1.0, 0.7, 0.3, 0.35);
uniform float speed = 0.15;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float a = atan(p.y, p.x) + TIME * speed;
	float rays = smoothstep(0.35, 0.9, sin(a * 12.0) * 0.5 + 0.5);
	float fall = smoothstep(0.75, 0.05, length(p));
	COLOR = vec4(tint.rgb, tint.a * rays * fall);
}
"""

func _chest_fx(golden: bool) -> void:
	if _rays == null or not is_instance_valid(_rays):
		var r := ColorRect.new()
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mt := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = RAYS_SHADER
		mt.shader = sh
		r.material = mt
		root.add_child(r)
		_rays = r
	var panel := chest_box.get_parent() as Control
	root.move_child(_rays, panel.get_index())   # nằm ngay sau khung rương
	var m := _rays.material as ShaderMaterial
	m.set_shader_parameter("tint", Color(1.0, 0.85, 0.3, 0.5) if golden else Color(1.0, 0.6, 0.3, 0.3))
	m.set_shader_parameter("speed", 0.35 if golden else 0.15)
	_rays.show()
	_rays.modulate.a = 0.0
	_rays.create_tween().tween_property(_rays, "modulate:a", 1.0, 0.3)

# Pháo giấy tung ra từ một điểm trên màn hình (UI, chạy cả khi game tạm dừng)
func _ui_burst(at: Vector2, color: Color) -> void:
	if not Fx.enabled:
		return
	for k in 14:
		var bit := ColorRect.new()
		bit.size = Vector2(randf_range(5, 10), randf_range(3, 6))
		bit.color = color.lerp(Color.WHITE, randf() * 0.4) if k % 3 else Color(0.85, 0.2, 0.15)
		bit.position = at
		bit.rotation = randf() * TAU
		bit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bit)
		var dir := Vector2.from_angle(randf() * TAU) * randf_range(60, 170)
		var tw := bit.create_tween().set_parallel()
		tw.tween_property(bit, "position", at + dir + Vector2(0, 40), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(bit, "rotation", bit.rotation + randf_range(-6, 6), 0.6)
		tw.tween_property(bit, "modulate:a", 0.0, 0.6).set_delay(0.25)
		tw.chain().tween_callback(bit.queue_free)

# Mưa đồng xu rơi từ trên xuống quanh khung rương
func _coin_fountain(n: int) -> void:
	if not Fx.enabled:
		return
	var tex := Icons.tex("coin")
	var vp := get_viewport().get_visible_rect().size
	for k in n:
		var c := TextureRect.new()
		c.texture = tex
		c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c.size = Vector2(26, 26)
		c.pivot_offset = c.size * 0.5
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var x := vp.x * 0.5 + randf_range(-260, 260)
		c.position = Vector2(x, vp.y * 0.5 + 40)
		root.add_child(c)
		var up := randf_range(180, 320)
		var tw := c.create_tween()
		tw.tween_interval(k * 0.05)
		tw.tween_property(c, "position:y", c.position.y - up, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(c, "position:y", vp.y + 40, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(c, "rotation", randf_range(-8, 8), 1.05)
		tw.tween_callback(c.queue_free)
		if k % 3 == 0:
			tw.parallel().tween_callback(func() -> void: Sound.play(get_tree(), "coin", 0.08, 1.3 + k * 0.03)).set_delay(0.0)

var _reveal_tw: Tween
func _on_chest_closed() -> void:
	if _reveal_tw != null and _reveal_tw.is_valid():
		# đang quay mà bấm Nhận: bỏ qua hoạt cảnh, hiện hết món thật trước đã
		_reveal_tw.kill()
		_reveal_tw = null
		for c in chest_box.find_children("*", "Control", true, false):
			(c as Control).modulate.a = 1.0
			(c as Control).scale = Vector2.ONE
			if c.has_meta("reel") and c is TextureRect:
				(c as TextureRect).texture = c.get_meta("reel")
			if c.has_meta("reel_icon"):
				var ri: TextureRect = c.get_meta("reel_icon")
				if is_instance_valid(ri):
					ri.texture = c.get_meta("reel")
					ri.scale = Vector2.ONE
		return
	if _rays != null and is_instance_valid(_rays):
		_rays.hide()
	chest_box.hide()
	_show_next_or_resume()

# ---------- Thua cuộc ----------

# Bảng sát thương của từng vũ khí trong trận, xếp từ cao xuống thấp
func _add_damage_table() -> void:
	var rows: Array = []
	var total := 0.0
	for src: Variant in player.damage_by:
		var dmg: float = player.damage_by[src]
		var label := ""
		if src is String:
			label = {"talisman": "Thiên Bùa Vạn Tiễn" if player.talisman_evolved else "Bùa phóng", "thorns": "Gai mây", "burn": "Đốt", "chain": "Sét lan", "ghost": "Hồn ma", "wind": "Gió cuốn", "set": "Sóng phép", "ward": "Vòng bảo hộ"}.get(src, src)
		elif is_instance_valid(src):
			label = src.weapon_name
		else:
			continue
		rows.append([label, dmg])
		total += dmg
	if rows.is_empty():
		return
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var head := Label.new()
	head.text = "Sát thương gây ra"
	head.add_theme_font_size_override("font_size", 16)
	head.add_theme_color_override("font_color", UiStyle.TEXT_MUTED)
	game_over_box.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 3)
	game_over_box.add_child(grid)
	var top: float = rows[0][1]
	for r: Array in rows.slice(0, 7):
		var n := Label.new()
		n.text = r[0]
		n.custom_minimum_size = Vector2(230, 0)
		n.add_theme_font_size_override("font_size", 15)
		grid.add_child(n)
		var bar := ProgressBar.new()   # thanh nét cọ dài theo tỉ lệ so với món mạnh nhất
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(260, 16)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.max_value = top
		bar.value = r[1]
		bar.add_theme_stylebox_override("fill", UiStyle.brush_fill(Color(0.85, 0.3, 0.18)))
		bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
		grid.add_child(bar)
		var v := Label.new()
		v.text = "%d  (%d%%)" % [roundi(r[1]), roundi(r[1] / total * 100.0)]
		v.add_theme_font_size_override("font_size", 14)
		v.add_theme_color_override("font_color", UiStyle.TEXT_MUTED)
		grid.add_child(v)

func _on_player_died() -> void:
	get_parent()._bank_gold()   # cất vàng + ghi kỷ lục trước, để màn kết thúc thấy thành tích mới
	if get_parent().endless:
		_show_end_screen("VÔ TẬN: %d ĐIỂM" % get_parent().endless_score(), Color(0.8, 0.55, 1.0))
	else:
		_show_end_screen("BẠN ĐÃ GỤC", Color(1.0, 0.4, 0.38))

# main.gd gọi khi sống đủ thời gian
func show_victory() -> void:
	Sound.play(get_tree(), "win", 0.0)
	Sound.music(get_tree(), "menu")
	_show_end_screen("CHIẾN THẮNG! Trời đã sáng", GOLD, true)

func _show_end_screen(title_text: String, color: Color, can_endless: bool = false) -> void:
	_clear(game_over_box)
	game_over_box.add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = title_text
	UiStyle.title(title, 54, color)
	title.add_theme_constant_override("outline_size", 8)
	game_over_box.add_child(title)
	var line := ColorRect.new()
	line.color = UiStyle.INK_LINE
	line.custom_minimum_size = Vector2(110, 3)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	game_over_box.add_child(line)

	# Bốn con số lớn: thời gian, cấp, quái hạ, vàng
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 34)
	game_over_box.add_child(stats)
	for st: Array in [[_fmt_time(elapsed), "sống sót"], [str(player.level), "cấp"], [str(player.kills), "kẻ địch hạ"], ["%d" % player.gold, "vàng mang về"]]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", -2)
		stats.add_child(col)
		var big := Label.new()
		big.text = st[0]
		big.add_theme_font_size_override("font_size", 30)
		big.add_theme_font_override("font", UiStyle.font_bold)
		big.add_theme_color_override("font_color", GOLD if st[1] == "vàng mang về" else UiStyle.TEXT)
		col.add_child(big)
		var cap := Label.new()
		cap.text = st[1]
		cap.add_theme_font_size_override("font_size", 13)
		cap.add_theme_color_override("font_color", UiStyle.TEXT_MUTED)
		col.add_child(cap)
	var diff: Dictionary = SaveData.DIFFICULTIES[get_parent().difficulty]
	var home := Label.new()
	home.text = "Độ khó %s" % diff["name"]
	home.add_theme_font_size_override("font_size", 14)
	home.add_theme_color_override("font_color", diff["color"])
	game_over_box.add_child(home)
	if get_parent().endless:
		_add_endless_board()
	else:
		_add_damage_table()
	for a: Dictionary in SaveData.run_achievements:
		var al := Label.new()
		al.text = "✦  Thành tích mới: %s  (+%d vàng)" % [a["name"], a.get("gold", 0)]
		al.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
		game_over_box.add_child(al)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	game_over_box.add_child(row)
	var btn := UiStyle.primary(Button.new())
	btn.text = "Chơi lại"
	btn.custom_minimum_size = Vector2(210, 52)
	btn.pressed.connect(_on_restart_pressed)
	if can_endless:   # thắng rồi: mời đi tiếp vào Vô tận
		var go := UiStyle.primary(Button.new())
		go.text = "Tiếp tục: Vô tận ›"
		go.tooltip_text = "Đêm không bao giờ sáng. Sống càng lâu điểm càng cao."
		go.custom_minimum_size = Vector2(230, 52)
		go.pressed.connect(_on_endless_pressed)
		row.add_child(go)
		btn = go
		var again := Button.new()
		again.text = "Chơi lại"
		again.pressed.connect(_on_restart_pressed)
		row.add_child(again)
	else:
		row.add_child(btn)
	var shop_btn := Button.new()
	shop_btn.text = "Cửa hàng"
	shop_btn.pressed.connect(_open_shop.bind(game_over_box))
	row.add_child(shop_btn)
	var menu_btn := Button.new()
	menu_btn.text = "Về menu chính"
	menu_btn.pressed.connect(func() -> void: get_parent().go_to_main_menu())
	row.add_child(menu_btn)
	(func() -> void: if is_instance_valid(btn) and btn.is_inside_tree(): btn.grab_focus()).call_deferred()

	game_over_box.show()
	level_up_box.hide()
	chest_box.hide()
	stats_panel.hide()
	get_tree().paused = true

func _on_endless_pressed() -> void:
	game_over_box.hide()
	get_tree().paused = false
	get_parent().start_endless()

# Bảng điểm Vô tận (10 lượt cao nhất), tô vàng lượt vừa chơi
func _add_endless_board() -> void:
	var head := Label.new()
	head.text = "Bảng điểm Vô tận"
	UiStyle.title(head, 30, Color(0.8, 0.55, 1.0))
	game_over_box.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 26)
	game_over_box.add_child(grid)
	var list := SaveData.endless_scores()
	for i in mini(list.size(), 10):
		var e: Dictionary = list[i]
		var col := GOLD if i == get_parent().endless_rank else UiStyle.TEXT
		for txt in ["#%d" % (i + 1), str(e["score"]), _fmt_time(float(e["time"])), "%s • %s" % [e["char"], e["map"]]]:
			var l := Label.new()
			l.text = txt
			l.add_theme_font_size_override("font_size", 15)
			l.add_theme_color_override("font_color", col)
			grid.add_child(l)

func _on_restart_pressed() -> void:
	quick_restart = true
	get_parent().fade_then(func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene())

# ---------- Màn hình chỉ số (phím Tab) ----------

func _input(event: InputEvent) -> void:
	# Phím 1-4 chọn nhanh lá bùa khi lên cấp
	if level_up_box.visible and event is InputEventKey and event.pressed and not event.echo:
		var k: int = (event as InputEventKey).keycode - KEY_1
		if k >= 0 and k < current_choices.size():
			var up: Dictionary = current_choices[k]
			_on_upgrade_chosen(up["id"], up.get("rarity_mult", 1.0))
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("show_stats"):
		if _choice_open():
			return
		_toggle_stats()
		get_viewport().set_input_as_handled()

func _toggle_stats() -> void:
	if stats_panel.visible:
		stats_panel.hide()
		get_tree().paused = false
	else:
		_build_stats()
		stats_panel.show()
		get_tree().paused = true

func _build_stats() -> void:
	_clear(stats_content)
	# Đầu trang: tên sổ + các con số chính của trận
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	stats_content.add_child(head)
	var title := Label.new()
	title.text = "Sổ tay trận đấu"
	UiStyle.title(title, 40)
	head.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	for chip: Array in [["Thời gian", _fmt_time(elapsed)], ["Đợt", str(wave)], ["Đã hạ", str(player.kills)], ["Sát thương/giây", str(roundi(player.dps))]]:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", -2)
		head.add_child(box)
		_tab_label(box, chip[1], 26, UiStyle.TEXT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tab_label(box, chip[0], 12, UiStyle.TEXT_MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var line := ColorRect.new()
	line.color = Color(UiStyle.INK_LINE, 0.7)
	line.custom_minimum_size = Vector2(0, 2)
	stats_content.add_child(line)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 26)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stats_content.add_child(cols)
	_tab_character(_tab_column(cols, "Nhân vật", 300))
	_tab_weapons(_tab_column(cols, "Vũ khí & kỹ năng", 420))
	_tab_synergy(_tab_column(cols, "Hệ & bộ", 330))

	var foot := HBoxContainer.new()
	stats_content.add_child(foot)
	_tab_label(foot, "✦ đã tiến hóa    ★ sẵn sàng", 12, UiStyle.TEXT_MUTED)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp2)
	var close_btn := Button.new()
	close_btn.text = "Đóng  [Tab]"
	UiStyle.quiet(close_btn)
	close_btn.pressed.connect(_toggle_stats)
	foot.add_child(close_btn)

func _tab_label(parent: Node, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 0)
	parent.add_child(l)
	return l

# Một cột: tiêu đề có gạch chu sa + vùng cuộn
func _tab_column(parent: Node, heading: String, width: float) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(width, 0)
	col.add_theme_constant_override("separation", 6)
	parent.add_child(col)
	var h := _tab_label(col, heading, 20, UiStyle.GOLD)
	h.add_theme_font_override("font", UiStyle.font_bold)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	return body

func _tab_character(body: VBoxContainer) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	body.add_child(top)
	var seal := PanelContainer.new()
	seal.custom_minimum_size = Vector2(46, 46)
	seal.add_theme_stylebox_override("panel", UiStyle.disc(UiStyle.RED, UiStyle.GOLD, 2))
	top.add_child(seal)
	var lv := _tab_label(seal, str(player.level), 20, UiStyle.TEXT)
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var hpbox := VBoxContainer.new()
	hpbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(hpbox)
	_tab_label(hpbox, "Máu  %d / %d" % [ceili(player.health), ceili(player.max_health)], 15, UiStyle.TEXT)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	bar.max_value = player.max_health
	bar.value = player.health
	bar.add_theme_stylebox_override("fill", UiStyle.brush_fill(HP_COLOR))
	bar.add_theme_stylebox_override("background", UiStyle.brush_bg())
	hpbox.add_child(bar)
	var stats: Dictionary = player.get_stats()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 2)
	body.add_child(grid)
	for e: Array in stats["Nhân vật"]:
		if e[0] in ["Cấp", "Máu"]:
			continue
		var n := _tab_label(grid, e[0], 14, UiStyle.TEXT_MUTED)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tab_label(grid, e[1], 14, UiStyle.TEXT).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var taken: Array = player.get_taken_upgrades()
	if not taken.is_empty():
		_tab_label(body, "Nâng cấp chung", 14, UiStyle.GOLD)
		var flow := HFlowContainer.new()
		body.add_child(flow)
		for t: Array in taken:
			var chip := PanelContainer.new()
			chip.add_theme_stylebox_override("panel", UiStyle.tile("normal"))
			flow.add_child(chip)
			_tab_label(chip, "%s %s" % [t[0], t[1]], 12, UiStyle.TEXT)

func _tab_weapons(body: VBoxContainer) -> void:
	var evo_ready: Array = player.get_evolvable()
	var rows: Array = [["talisman", "Thiên Bùa Vạn Tiễn" if player.talisman_evolved else "Bùa phóng", -1, -1, player.talisman_evolved]]
	for id: String in player.weapons:
		var w: Node3D = player.weapons[id]
		rows.append([id, w.weapon_name, w.level, w.max_level, w.get("evolved") == true])
	var top := 1.0
	for r: Array in rows:
		top = maxf(top, _tab_damage_of(r[0]))
	for r: Array in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		body.add_child(row)
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(46, 46)
		cell.add_theme_stylebox_override("panel", UiStyle.seal(GOLD, true))
		row.add_child(cell)
		var pic := Icons.rect(r[0], 40)
		if pic != null:
			cell.add_child(pic)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 1)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var name_row := HBoxContainer.new()
		info.add_child(name_row)
		_tab_label(name_row, r[1], 15, UiStyle.TEXT)
		if r[4]:
			_tab_label(name_row, "  ✦ Tiến hóa", 12, Color(1.0, 0.6, 0.25))
		elif evo_ready.has(r[0]):
			_tab_label(name_row, "  ★ Sẵn sàng tiến hóa", 12, Color(1.0, 0.6, 0.25))
		if int(r[3]) > 0:
			var pips := ""
			for k in int(r[3]):
				pips += "●" if k < int(r[2]) else "○"
			_tab_label(name_row, "   " + pips, 11, GOLD)
		var dmg := _tab_damage_of(r[0])
		var bar_row := HBoxContainer.new()
		bar_row.add_theme_constant_override("separation", 8)
		info.add_child(bar_row)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(250, 10)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.max_value = top
		bar.value = dmg
		bar.add_theme_stylebox_override("fill", UiStyle.brush_fill(Color(0.85, 0.3, 0.18)))
		bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
		bar_row.add_child(bar)
		_tab_label(bar_row, "%d st" % roundi(dmg), 12, UiStyle.TEXT_MUTED)
	# Vật phẩm bị động: lưới ô có số cấp
	var passives: Array = []
	for up: Dictionary in player.GENERIC_UPGRADES:
		var n: int = player.upgrade_counts.get(up["id"], 0)
		if up.get("slot", true) and n > 0:
			passives.append([up["id"], up["name"], n])
	if passives.is_empty():
		return
	_tab_label(body, "Vật phẩm bị động", 14, UiStyle.GOLD)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	body.add_child(grid)
	for pv: Array in passives:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		grid.add_child(h)
		var pic := Icons.rect(pv[0], 28)
		if pic != null:
			h.add_child(pic)
		_tab_label(h, "%s  cấp %d" % [pv[1], pv[2]], 13, UiStyle.TEXT)

func _tab_damage_of(id: String) -> float:
	if id == "talisman":
		return float(player.damage_by.get("talisman", 0.0))
	var w: Variant = player.weapons.get(id)
	return float(player.damage_by.get(w, 0.0)) if w != null else 0.0

func _tab_synergy(body: VBoxContainer) -> void:
	var syn: Node = player.synergy
	var any := false
	for pair: Array in [[syn.TRAITS, syn.trait_counts, syn.trait_tier, syn.TRAIT_STEPS, ""], [syn.SETS, syn.set_counts, syn.set_tier, syn.SET_STEPS, "Bộ "]]:
		var defs: Dictionary = pair[0]
		var steps: Array = pair[3]
		for key: String in defs:
			var n: int = pair[1].get(key, 0)
			if n == 0:
				continue
			any = true
			var ti: int = pair[2].get(key, 0)
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", UiStyle.tile("pressed" if ti > 0 else "normal"))
			body.add_child(card)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 1)
			card.add_child(v)
			var hr := HBoxContainer.new()
			v.add_child(hr)
			var tic := Icons.rect(Icons.TRAIT.get(key, ""), 22)
			if tic != null:
				hr.add_child(tic)
			var nm := _tab_label(hr, "%s%s" % [pair[4], key], 15, UiStyle.TEXT if ti > 0 else UiStyle.TEXT_MUTED)
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var marks := ""
			for st: int in steps:   # mốc đã đạt sáng, mốc chưa đạt mờ
				marks += ("◆%d " if n >= st else "◇%d ") % st
			_tab_label(hr, marks, 12, GOLD if ti > 0 else UiStyle.TEXT_MUTED)
			var cur := _tab_label(v, defs[key]["desc"][ti - 1] if ti > 0 else "Cần %d món để kích hoạt (đang có %d)" % [steps[0], n], 12, UiStyle.TEXT if ti > 0 else UiStyle.TEXT_MUTED)
			cur.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cur.custom_minimum_size = Vector2(300, 0)
			if ti > 0 and ti < steps.size():
				var nx := _tab_label(v, "Mốc %d: %s" % [steps[ti], defs[key]["desc"][ti]], 11, UiStyle.TEXT_MUTED)
				nx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				nx.custom_minimum_size = Vector2(300, 0)
	if not any:
		_tab_label(body, "Chưa có hệ nào. Gom 2 món cùng hệ để kích hoạt nha!", 13, UiStyle.TEXT_MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
