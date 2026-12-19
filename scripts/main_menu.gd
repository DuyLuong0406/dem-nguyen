extends CanvasLayer

# Menu chính + menu tạm dừng (Esc), dựng bằng code.
# Lúc ở menu: HUD trận bị ẩn, thế giới đứng yên phía sau lớp nền tối.
# main.gd gọi setup() trước add_child, rồi open_main_menu() hoặc bắt đầu trận ngay (Chơi lại).

const SETTINGS := preload("res://scripts/settings.gd")
const SHOP_UI := preload("res://scripts/shop_ui.gd")
const VERSION := "0.9.0 (demo)"   # đổi khi ra bản mới, nhớ ghi vào CHANGELOG.md
const GOLD := Color(1.0, 0.82, 0.4)
const MUTED := Color(1, 1, 1, 0.6)

# Không khai báo kiểu vì đọc trực tiếp nhiều thứ của hud/player/main
var hud
var player
var main

var root: Control
var page: PanelContainer
var content: VBoxContainer
var shop_ui: PanelContainer
var in_pause: bool = false      # true: đang là menu tạm dừng giữa trận
var on_sub_page: bool = false

func setup(h, p, m) -> void:
	hud = h
	player = p
	main = m

var backdrop: Control
var dim: ColorRect
var scene3d: SubViewportContainer   # cảnh đêm 3D sau menu chính
var main_layer: Control            # trang chính kiểu mới (không khung)

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS

	root = Control.new()
	root.theme = hud.root.theme
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	scene3d = preload("res://scripts/menu_scene.gd").new()
	root.add_child(scene3d)
	scene3d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim = ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP   # chặn bấm xuyên xuống game
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop = preload("res://scripts/menu_backdrop.gd").new()
	root.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	main_layer = Control.new()
	main_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(main_layer)
	main_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page = PanelContainer.new()
	root.add_child(page)
	page.set_anchors_preset(Control.PRESET_CENTER)
	page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	page.grow_vertical = Control.GROW_DIRECTION_BOTH
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	page.add_child(margin)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	margin.add_child(content)

	shop_ui = SHOP_UI.new()
	shop_ui.set_anchors_preset(Control.PRESET_CENTER)
	shop_ui.grow_horizontal = Control.GROW_DIRECTION_BOTH
	shop_ui.grow_vertical = Control.GROW_DIRECTION_BOTH
	shop_ui.hide()
	root.add_child(shop_ui)
	shop_ui.closed.connect(_on_shop_closed)
	visible = false

# ---------- Mở / đóng ----------

func open_main_menu() -> void:
	in_pause = false
	backdrop.show()
	scene3d.show()
	visible = true
	hud.root.hide()          # HUD trận không được hiện ở menu chính
	get_tree().paused = true
	_show_main()

func open_pause() -> void:
	in_pause = true
	backdrop.hide()
	scene3d.hide()
	visible = true
	get_tree().paused = true
	_show_pause()

func _close() -> void:
	visible = false
	hud.root.show()
	get_tree().paused = false

func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if visible:
		if shop_ui.visible:
			return
		if on_sub_page:
			_back()
		elif in_pause:
			_close()
		get_viewport().set_input_as_handled()
	elif not hud._choice_open() and not hud.stats_panel.visible and not player.is_dead:
		open_pause()
		get_viewport().set_input_as_handled()

func _back() -> void:
	SaveData.save()   # lưu cài đặt / nhân vật vừa chọn
	if hub_back.is_valid() and not in_pause:   # trang con của Chuẩn bị / Sổ tay: quay về trang gom nhóm
		var h := hub_back
		hub_back = Callable()
		h.call()
		return
	if in_pause:
		_show_pause()
	else:
		_show_main()

# ---------- Trang gom nhóm: Chuẩn bị, Sổ tay ----------

var hub_back: Callable   # trang gom nhóm để nút Quay lại trở về

func _hub(title: String, items: Array, self_fn: Callable) -> void:
	hub_back = Callable()
	_begin_page(true)
	_page_title(title)
	for item: Array in items:
		var target: Callable = item[1]
		content.add_child(_ink_item(item[0], func() -> void:
			hub_back = self_fn
			target.call(), 26))
	_back_button()

# Nút "Chơi": chọn nhân vật -> chọn bản đồ -> vào trận
var play_flow := false

func _start_flow() -> void:
	play_flow = true
	hub_back = Callable()
	_show_characters()

func _show_notebook() -> void:
	_hub("Sổ tay", [["Bộ sưu tập", _show_collection], ["Thành tích", _show_achievements], ["Thống kê", _show_stats],
		["Xem lại phần mở đầu", func() -> void:
			hub_back = Callable()
			_show_main()
			preload("res://scripts/intro.gd").play_if_needed(main, true)]], _show_notebook)

# ---------- Trang chính ----------

func _show_main() -> void:
	play_flow = false
	_begin_page(false)
	page.hide()
	dim.hide()               # trang chính: thấy rõ cảnh đêm 3D phía sau
	main_layer.show()
	scene3d.set_character(SaveData.selected_character()["id"])
	char_preview = ""
	for c in main_layer.get_children():
		main_layer.remove_child(c)
		c.queue_free()

	# Cột trái: tên game thư pháp + các mục menu chữ dọc, không hộp
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	main_layer.add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	col.position = Vector2(70, 0)
	col.offset_top = -270
	col.offset_bottom = 270
	var title := _label_in(col, "Đêm Nguyên", 96, GOLD)
	UiStyle.title(title, 96)
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.02, 0.85))
	var sub := _label_in(col, "Người canh đêm và lũ ma quỷ", 18, Color(0.95, 0.9, 0.8, 0.75))
	sub.add_theme_constant_override("outline_size", 4)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 26)
	col.add_child(gap)
	var first: Button = null
	for item: Array in [
		["Chơi", _start_flow], ["Cửa hàng", _open_shop], ["Sổ tay", _show_notebook],
		["Cài đặt", _show_settings], ["Thoát game", _quit],
	]:
		var b := _ink_item(item[0], item[1], 34 if first == null else 23)
		col.add_child(b)
		if first == null:
			first = b
	(func() -> void: if is_instance_valid(first) and first.is_inside_tree(): first.grab_focus()).call_deferred()
	_reveal(col)

	# Số phiên bản góc trái dưới
	var ver := _label_in(main_layer, "Đêm Nguyên  v" + VERSION, 15, Color(1, 1, 1, 0.45))
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ver.offset_left = 20
	ver.offset_bottom = -14

	# Con dấu triện đỏ góc phải dưới: nhân vật, vàng, độ khó
	var seal := PanelContainer.new()
	seal.add_theme_stylebox_override("panel", UiStyle.seal(Color(0.85, 0.2, 0.12), true))
	main_layer.add_child(seal)
	seal.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	seal.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	seal.grow_vertical = Control.GROW_DIRECTION_BEGIN
	seal.offset_right = -36
	seal.offset_bottom = -32
	seal.rotation = deg_to_rad(-2.5)
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 12)
	seal.add_child(m)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	m.add_child(box)
	var c: Dictionary = SaveData.selected_character()
	_label_in(box, c["name"], 20, Color(1.0, 0.92, 0.8)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_in(box, Maps.selected()["name"], 16, Color(0.85, 0.95, 1.0)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_in(box, "%d vàng" % Shop.gold(), 17, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var d: Dictionary = SaveData.DIFFICULTIES[SaveData.difficulty_index()]
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	row.add_child(_ink_item("‹", _change_difficulty.bind(-1), 22))
	var dl := _label_in(row, d["name"], 18, d["color"])
	dl.tooltip_text = "Máu quái x%.1f, vàng x%.1f" % [d["hp"], d["gold"]]
	dl.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(_ink_item("›", _change_difficulty.bind(1), 22))

# Mục menu kiểu chữ viết: không hộp, rê chuột / chọn thì hiện đèn lồng và nét mực gạch dưới
# Các dòng hiện dần lần lượt như mực thấm, tên game thở nhẹ ánh vàng (đỡ cảm giác bảng tĩnh)
func _reveal(col: Control) -> void:
	var i := 0
	for c: Node in col.get_children():
		var ci := c as CanvasItem
		if ci == null:
			continue
		ci.modulate.a = 0.0
		var tw := ci.create_tween()
		tw.tween_interval(0.08 * i)
		tw.tween_property(ci, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
		i += 1
	var title := col.get_child(0) as Label
	if title != null:
		var glow := title.create_tween().set_loops()
		glow.tween_property(title, "self_modulate", Color(1.12, 1.05, 0.9), 2.4).set_trans(Tween.TRANS_SINE)
		glow.tween_property(title, "self_modulate", Color(0.92, 0.9, 0.88), 2.4).set_trans(Tween.TRANS_SINE)

func _ink_item(text: String, action: Callable, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8, 0.82))
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_focus_color", GOLD)
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.5, 0.3))
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02, 0.9))
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 6
	empty.content_margin_right = 6
	var ink := StyleBoxFlat.new()   # nét mực đỏ son dưới chữ
	ink.bg_color = Color(0, 0, 0, 0)
	ink.border_width_bottom = 3
	ink.border_color = Color(0.8, 0.15, 0.1, 0.9)
	ink.content_margin_left = 6
	ink.content_margin_right = 6
	for st in ["normal", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, empty)
	b.add_theme_stylebox_override("hover", ink)
	b.add_theme_stylebox_override("focus", ink)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(action)
	var plain := text
	var lit := func() -> void: b.text = "›  " + plain
	var unlit := func() -> void:
		if not b.has_focus() and not b.is_hovered():
			b.text = plain
	if text.length() > 1:
		b.mouse_entered.connect(lit)
		b.focus_entered.connect(lit)
		b.mouse_exited.connect(unlit)
		b.focus_exited.connect(unlit)
	return b

func _change_difficulty(step: int) -> void:
	var n := SaveData.DIFFICULTIES.size()
	SaveData.set_setting("difficulty", (SaveData.difficulty_index() + step + n) % n)
	SaveData.save()
	_show_main()

# ---------- Thống kê ----------

func _show_stats() -> void:
	_begin_page(true)
	_page_title("Thống kê")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(grid)
	var t := SaveData.get_stat("play_time")
	var best := SaveData.get_stat("best_time")
	for row: Array in [
		["Tổng thời gian chơi", "%d giờ %02d phút" % [floori(t / 3600.0), floori(t / 60.0) % 60]],
		["Số trận đã chơi", str(SaveData.get_stat("runs"))],
		["Số trận thắng", str(SaveData.get_stat("wins"))],
		["Thắng ở Khó / Ác mộng", "%d / %d" % [SaveData.get_stat("wins_hard"), SaveData.get_stat("wins_nightmare")]],
		["Kẻ địch đã hạ", str(SaveData.get_stat("total_kills"))],
		["Tinh anh đã hạ", str(SaveData.get_stat("elite_kills"))],
		["Boss đã hạ", str(SaveData.get_stat("boss_kills"))],
		["Rương đã mở", str(SaveData.get_stat("chests"))],
		["Vũ khí đã tiến hóa", str(SaveData.get_stat("evolutions"))],
		["Tổng vàng mang về", str(SaveData.get_stat("gold_earned"))],
		["Kỷ lục sống sót", "%02d:%02d" % [floori(best / 60.0), best % 60]],
		["Kỷ lục cấp", str(SaveData.get_stat("best_level"))],
		["Kỷ lục đợt", str(SaveData.get_stat("best_wave"))],
	]:
		_label_in(grid, row[0], 17, Color.WHITE)
		_label_in(grid, row[1], 17, GOLD)
	# Bảng điểm Vô tận (mở sau khi thắng một trận rồi chọn "Tiếp tục")
	var list := SaveData.endless_scores()
	_label_in(content, "Bảng điểm Vô tận", 22, Color(0.8, 0.55, 1.0)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if list.is_empty():
		_label_in(content, "Chưa có. Thắng một trận rồi chọn \"Tiếp tục: Vô tận\" nhé!", 15, UiStyle.TEXT_MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in list.size():
		var e: Dictionary = list[i]
		_label_in(content, "#%d   %d điểm   %02d:%02d   %s • %s" % [i + 1, e["score"], floori(e["time"] / 60.0), int(e["time"]) % 60, e["char"], e["map"]],
			15, GOLD if i == 0 else Color.WHITE).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_back_button()

func _on_play() -> void:
	SaveData.save()
	# Màn tải trận che lúc tạo bản đồ; giữ game dừng tới khi màn tải mờ hết
	var work := func() -> void:
		visible = false
		hud.root.show()
		main.start_run()
		get_tree().paused = true
	var done := func() -> void:
		get_tree().paused = false
	preload("res://scripts/loading_screen.gd").show_run(main, Maps.selected()["name"], work, done)

func _quit() -> void:
	SaveData.save()
	get_tree().quit()

# ---------- Menu tạm dừng (Esc) ----------

func _show_pause() -> void:
	# Cuộn mực áp mép trái như các trang con, nhưng Esc vẫn là "chơi tiếp"
	_begin_page(true)
	on_sub_page = false
	_page_title("Tạm dừng")
	var info := _label("%s   •   Cấp %d   •   Hạ %d" % [hud._fmt_time(hud.elapsed), player.level, player.kills], 16, UiStyle.TEXT_MUTED)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var syn: String = player.synergy.summary()
	if syn != "":
		_label(syn, 16, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	content.add_child(gap)
	var play := UiStyle.primary(_button("Chơi tiếp", _close, Vector2(260, 52)))
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(play)
	(func() -> void: if is_instance_valid(play) and play.is_inside_tree(): play.grab_focus()).call_deferred()
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 8)
	content.add_child(gap2)
	for item: Array in [["Cài đặt", _show_settings], ["Về menu chính", _to_main_menu], ["Thoát game", _quit]]:
		content.add_child(_ink_item(item[0], item[1], 22))

func _to_main_menu() -> void:
	main.go_to_main_menu()

# ---------- Cửa hàng ----------

func _open_shop() -> void:
	page.hide()
	main_layer.hide()
	dim.show()
	dim.color = Color(0.02, 0.01, 0.05, 0.25)
	shop_ui.refresh()
	shop_ui.show()

func _on_shop_closed() -> void:
	page.show()
	_back()

# ---------- Chọn nhân vật ----------

var char_preview: String = ""   # nhân vật đang xem (có thể đang khóa), khác nhân vật đã chọn

func _show_characters() -> void:
	if char_preview == "":
		char_preview = SaveData.selected_character()["id"]
	_begin_page(true, true)
	scene3d.focus = true
	scene3d.set_character(char_preview)
	_page_title("Chọn nhân vật")
	var selected: Dictionary = SaveData.selected_character()
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 26)
	# Khung cố định: rộng/cao không đổi theo tên, mô tả hay ngôn ngữ, nên đổi nhân vật không làm ô nhảy chỗ
	cols.custom_minimum_size = Vector2(CHAR_LIST_W + 26 + CHAR_INFO_W, 9 * 42 + 8 * 4)
	cols.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(cols)

	# Danh sách chân dung: chấm màu + tên, khóa thì hiện ổ khóa
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	list.custom_minimum_size.x = CHAR_LIST_W
	cols.add_child(list)
	var group := ButtonGroup.new()
	var cur: Dictionary = {}
	for c: Dictionary in SaveData.CHARACTERS:
		var unlocked := SaveData.is_character_unlocked(c)
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "●  " + c["name"]   # cùng một ký hiệu cho mọi ô để chữ thẳng hàng
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 18)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if not unlocked:
			b.icon = Icons.tex("lock")
		elif c["id"] == selected["id"]:
			b.icon = Icons.tex("seal")   # đang dùng: dấu ấn đỏ ở mép phải
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, UiStyle.tile(st))
		b.add_theme_color_override("font_color", c["color"] if unlocked else Color(UiStyle.TEXT_MUTED, 0.45))
		b.add_theme_color_override("font_pressed_color", Color.WHITE)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.custom_minimum_size = Vector2(CHAR_LIST_W, 42)
		b.size_flags_horizontal = Control.SIZE_FILL
		b.clip_text = true   # tên dài (tiếng Nga...) bị cắt "…" thay vì nới ô
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.button_pressed = c["id"] == char_preview
		b.pressed.connect(_preview_character.bind(c["id"]))
		list.add_child(b)
		if c["id"] == char_preview:
			cur = c
	if cur.is_empty():
		cur = selected

	# Chi tiết nhân vật đang xem
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 8)
	info.custom_minimum_size = Vector2(CHAR_INFO_W, 0)
	info.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cols.add_child(info)
	var unlocked_cur := SaveData.is_character_unlocked(cur)
	var col: Color = cur["color"] if unlocked_cur else UiStyle.TEXT_MUTED
	var name_l := _label_in(info, cur["name"], 40, col)
	UiStyle.title(name_l, 42, col)
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.custom_minimum_size.x = CHAR_INFO_W
	_wrap(_label_in(info, cur["desc"], 17, UiStyle.TEXT))
	for perk: String in String(cur["perks"]).split("•"):
		_wrap(_label_in(info, "◆  " + perk.strip_edges(), 15, Color(0.78, 0.9, 1.0)))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	info.add_child(spacer)
	if not unlocked_cur:
		var need := _achievement(cur["unlock"])
		_wrap(_label_in(info, "Mở khóa khi đạt thành tích \"%s\"\n%s" % [need["name"], need["desc"]], 15, GOLD))
	elif cur["id"] == selected["id"]:
		_label_in(info, "✓  Đang dùng nhân vật này", 17, GOLD)
	else:
		var pick := UiStyle.primary(_button("Chọn nhân vật này", _select_character.bind(cur["id"]), Vector2(260, 52)))
		pick.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		info.add_child(pick)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	content.add_child(gap)
	if play_flow and unlocked_cur:
		var next := UiStyle.primary(_button("Chọn bản đồ  ›", func() -> void:
			SaveData.select_character(cur["id"])
			scene3d.set_character(cur["id"])
			hub_back = _show_characters
			_show_maps(), Vector2(260, 52)))
		next.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		content.add_child(next)
	_back_button()

const CHAR_LIST_W := 250
const CHAR_INFO_W := 400
var _skip_slide := false   # đổi nội dung tại chỗ (xem nhân vật khác) thì không trượt lại

func _preview_character(id: String) -> void:
	char_preview = id
	_skip_slide = true
	_show_characters()

func _select_character(id: String) -> void:
	SaveData.select_character(id)
	char_preview = id
	_skip_slide = true
	scene3d.set_character(id)
	_show_characters()

# Ô trong trang con: nền mực trong, đã có / đã đạt thì có vạch màu bên trái
func _card_box(color: Color) -> StyleBox:
	var s := UiStyle.tile_flat("normal")
	if color.a > 0.0:
		s.border_width_left = 4
		s.border_color = Color(color, 0.9)
		s.bg_color = Color(color.r * 0.18, color.g * 0.14, color.b * 0.12, 0.75)
	return s

# ---------- Bộ sưu tập ----------

func _show_collection() -> void:
	_begin_page(true)
	_page_title("Bộ sưu tập")
	var total_label := _label("", 15, MUTED)
	var list := _scroll_list(Vector2(940, 420))
	var found := 0
	var total := 0
	var sections := [
		["Vũ khí", Color(1.0, 0.82, 0.4), []],
		["Kỹ năng chủ động", Color(0.5, 0.9, 1.0), []],
		["Vật phẩm bị động", Color(0.45, 0.65, 1.0), []],
		["Vật phẩm đánh đổi", Color(1.0, 0.45, 0.4), []],
		["Tiến hóa", Color(1.0, 0.6, 0.25), []],
	]
	# Mỗi mục: [id đã gặp, tên, mô tả]
	sections[0][2].append(["talisman", "Bùa phóng", "Vũ khí có sẵn: tự bắn bùa vào kẻ địch gần nhất"])
	for id: String in player.WEAPONS:
		var w: Dictionary = player.WEAPONS[id]
		sections[0 if w["kind"] == "weapon" else 1][2].append([id, w["name"], w["desc"]])
	for up: Dictionary in player.GENERIC_UPGRADES:
		if up["id"] == "heal":
			continue
		sections[3 if up.get("tradeoff", false) else 2][2].append([up["id"], up["name"], up["desc"]])
	for wid: String in player.EVOLUTIONS:
		var e: Dictionary = player.EVOLUTIONS[wid]
		sections[4][2].append(["evo_" + wid, e["name"], e["desc"]])

	for sec: Array in sections:
		_label_in(list, sec[0], 20, sec[1])
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		list.add_child(grid)
		for item: Array in sec[2]:
			var seen: bool = item[0] == "talisman" or SaveData.is_seen(item[0])
			total += 1
			if seen:
				found += 1
			var cell := PanelContainer.new()
			cell.custom_minimum_size = Vector2(222, 82)
			cell.add_theme_stylebox_override("panel", _card_box(Color(sec[1], 0.7) if seen else Color(0, 0, 0, 0)))
			grid.add_child(cell)
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", 2)
			cell.add_child(box)
			var head := HBoxContainer.new()
			head.add_theme_constant_override("separation", 6)
			box.add_child(head)
			var pic := Icons.rect(item[0], 28) if seen else null
			if pic != null:
				head.add_child(pic)
			_label_in(head, (item[1] if pic != null else "%s  %s" % [player.icon(item[0]), item[1]]) if seen else "?  ???", 16, sec[1] if seen else MUTED)
			var d := _label_in(box, item[2] if seen else "Chưa gặp. Nhặt trong trận để mở.", 12, Color(1, 1, 1, 0.85 if seen else 0.4))
			_wrap(d)
			d.custom_minimum_size = Vector2(200, 0)
	total_label.text = "Đã khám phá %d / %d" % [found, total]
	_back_button()

# ---------- Thành tích ----------

func _achievement(id: String) -> Dictionary:
	for a: Dictionary in SaveData.ACHIEVEMENTS:
		if a["id"] == id:
			return a
	return {"name": id, "desc": ""}

func _show_achievements() -> void:
	_begin_page(true)
	_page_title("Thành tích")
	var done := 0
	for a: Dictionary in SaveData.ACHIEVEMENTS:
		if SaveData.has_achievement(a["id"]):
			done += 1
	_label("Đã đạt %d / %d" % [done, SaveData.ACHIEVEMENTS.size()], 15, MUTED)
	var list := _scroll_list(Vector2(940, 420))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	list.add_child(grid)
	for a: Dictionary in SaveData.ACHIEVEMENTS:
		var got := SaveData.has_achievement(a["id"])
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(455, 0)
		cell.add_theme_stylebox_override("panel", _card_box(GOLD if got else Color(0, 0, 0, 0)))
		grid.add_child(cell)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 3)
		cell.add_child(box)
		_label_in(box, ("✔ " if got else "") + a["name"], 18, GOLD if got else Color(0.8, 0.8, 0.85))
		_label_in(box, a["desc"], 13, Color(1, 1, 1, 0.85))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 5)
		bar.max_value = a["need"]
		bar.value = a["need"] if got else SaveData.achievement_progress(a)
		box.add_child(bar)
		var txt := Label.new()
		txt.text = "Hoàn thành" if got else _progress_text(a)
		txt.add_theme_font_size_override("font_size", 13)
		txt.add_theme_color_override("font_color", GOLD if got else UiStyle.TEXT_MUTED)
		box.add_child(txt)
		if a.has("char"):
			var c: Dictionary = SaveData.get_character(a["char"])
			_label_in(box, "Thưởng: mở khóa nhân vật %s" % c["name"], 13, Color(0.5, 1.0, 0.6))
		_label_in(box, "Thưởng: %d vàng" % a.get("gold", 0), 13, GOLD)
	_back_button()

# ---------- Chọn bản đồ ----------

func _show_maps() -> void:
	_begin_page(true)
	_page_title("Chọn bản đồ")
	_label("Thắng một bản đồ để mở bản tiếp theo.", 15, MUTED)
	var list := _scroll_list(Vector2(760, 420))
	var cur: String = Maps.selected()["id"]
	for i in Maps.LIST.size():
		var m: Dictionary = Maps.LIST[i]
		var open := Maps.is_unlocked(m["id"])
		var chosen: bool = m["id"] == cur
		var cell := PanelContainer.new()
		cell.add_theme_stylebox_override("panel", _card_box(GOLD if chosen else Color(0, 0, 0, 0)))
		list.add_child(cell)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		cell.add_child(row)
		var swatch := TextureRect.new()   # tranh nhỏ vẽ tay: đất, ao nước, trăng của bản đồ
		swatch.texture = _map_thumb(m, open)
		swatch.custom_minimum_size = Vector2(96, 60)
		swatch.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(swatch)
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 3)
		row.add_child(box)
		var won := SaveData.has_won_map(m["id"])
		_label_in(box, ("· " if not open else "") + m["name"] + ("  ✔ đã thắng" if won else ""), 20, GOLD if chosen else Color(0.95, 0.92, 0.85))
		var d := _label_in(box, m["desc"] if open else "Thắng bản đồ \"%s\" để mở." % Maps.LIST[i - 1]["name"], 14, Color(1, 1, 1, 0.8 if open else 0.5))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if open:
			var b := Button.new()
			b.text = "Đang chọn" if chosen else "Chọn"
			b.disabled = chosen
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.pressed.connect(func() -> void:
				Sound.play(get_tree(), "click")
				main.set_map(m["id"])
				_show_maps())
			row.add_child(b)
	if play_flow:   # nút Chơi tách riêng, to, nằm dưới danh sách
		var go := UiStyle.primary(Button.new())
		go.text = "Chơi  ›   %s" % Maps.selected()["name"]
		go.custom_minimum_size = Vector2(340, 60)
		go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		go.add_theme_font_size_override("font_size", 24)
		go.pressed.connect(func() -> void:
			Sound.play(get_tree(), "click")
			play_flow = false
			hub_back = Callable()
			_on_play())
		content.add_child(go)
		(func() -> void: if is_instance_valid(go): go.grab_focus()).call_deferred()
	_back_button()

# Tranh thu nhỏ của bản đồ, sinh bằng nhiễu theo màu bản đồ; chưa mở thì xám mờ
func _map_thumb(m: Dictionary, open: bool) -> ImageTexture:
	var w := 96
	var h := 60
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = hash(m["id"])
	n.frequency = 0.06
	var ground: Color = m["ground"]
	var fog: Color = m["fog"]
	var water := Color(0.12, 0.2, 0.35)
	for y in h:
		for x in w:
			var v := n.get_noise_2d(x, y)
			var c := ground.lerp(fog, 0.25 + 0.3 * float(y) / h)   # xa thì sương dày
			if v > 0.32:
				c = water.lerp(Color(0.5, 0.6, 0.8), (v - 0.32) * 1.2)
			elif v < -0.4:
				c = c.darkened(0.35)   # bụi cây, đá
			c = c.lightened(clampf(1.0 - Vector2(x - 72, y - 14).length() / 26.0, 0.0, 1.0) * 0.35)   # quầng trăng
			if Vector2(x - 72, y - 14).length() < 6.0:
				c = Color(1.0, 0.95, 0.8)
			var edge := minf(minf(x, w - 1 - x), minf(y, h - 1 - y))
			var a := clampf(edge / 3.0 + n.get_noise_2d(x * 3.0, y * 3.0) * 0.6, 0.0, 1.0)   # mép tranh loang
			if not open:
				var g := c.get_luminance() * 0.5
				c = Color(g, g, g)
			img.set_pixel(x, y, Color(c, a))
	return ImageTexture.create_from_image(img)

func _progress_text(a: Dictionary) -> String:
	var v := SaveData.achievement_progress(a)
	if a["stat"] == "best_time":
		var need: int = a["need"]
		return "%02d:%02d / %02d:%02d" % [floori(v / 60.0), v % 60, floori(need / 60.0), need % 60]
	return "%d / %d" % [v, a["need"]]

# ---------- Hướng dẫn ----------

# ---------- Cài đặt ----------

func _show_settings() -> void:
	_begin_page(true)
	_page_title("Cài đặt")
	# Hai cột: trái âm thanh + hiệu ứng, phải đồ họa
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 36)
	content.add_child(cols)
	var left := _settings_grid(cols)
	var grid := _settings_grid(cols)

	_section(left, "Âm thanh")
	_slider_row(left, "Âm lượng tổng", "master", 0, 100, 5, "%d%%")
	_slider_row(left, "Nhạc nền", "music", 0, 100, 5, "%d%%")
	_slider_row(left, "Hiệu ứng âm thanh", "sfx", 0, 100, 5, "%d%%")
	_section(left, "Hiệu ứng")
	_check_row(left, "Hiệu ứng hạt", "particles")
	_check_row(left, "Rung màn hình", "shake")
	_section(left, "Dễ nhìn")
	_slider_row(left, "Cỡ chữ giao diện", "ui_scale", 80, 150, 10, "%d%%")
	_check_row(left, "Viền tối quanh quái", "outline")
	_check_row(left, "Nét mực vẽ tay", "ink")
	_check_row(left, "Vòng sáng dưới chân", "player_ring")
	_section(grid, "Ngôn ngữ / Language")
	_label_in(grid, "Ngôn ngữ", 16, Color.WHITE)
	var lang := OptionButton.new()
	lang.custom_minimum_size = Vector2(230, 0)
	for st in ["normal", "hover", "pressed", "focus"]:
		var lb: StyleBox = UiStyle.button("normal" if st == "normal" else "hover").duplicate()
		lb.content_margin_top = 5
		lb.content_margin_bottom = 5
		lang.add_theme_stylebox_override(st, lb)
	for l: Array in I18n.LANGS:
		lang.add_item(l[1])
	lang.selected = maxi(0, I18n.LANGS.map(func(l: Array) -> String: return l[0]).find(String(SaveData.get_setting("lang", "vi"))))
	lang.item_selected.connect(func(i: int) -> void:
		SaveData.set_setting("lang", I18n.LANGS[i][0])
		SaveData.save()
		I18n.set_lang(I18n.LANGS[i][0]))
	grid.add_child(lang)
	_section(grid, "Đồ họa")
	_check_row(grid, "Toàn màn hình", "fullscreen")
	_check_row(grid, "VSync (chống xé hình)", "vsync")
	var fps_names: Array = []
	for f: int in SETTINGS.FPS_OPTIONS:
		fps_names.append("Không giới hạn" if f == 0 else "%d FPS" % f)
	_option_row(grid, "Giới hạn FPS", "fps", fps_names, SETTINGS.FPS_OPTIONS)
	_option_row(grid, "Chất lượng đồ họa", "quality", Graphics.NAMES, [0, 1, 2])
	_option_row(grid, "Chất lượng bóng đổ", "shadows", SETTINGS.SHADOW_NAMES, [0, 1, 2])
	_slider_row(grid, "Độ phân giải 3D", "scale", 50, 100, 5, "%d%%")
	_section(grid, "Dữ liệu")
	var wipe := _button("Xóa toàn bộ tiến trình", _ask_reset, Vector2(230, 40))
	wipe.add_theme_color_override("font_color", Color(1.0, 0.5, 0.42))
	grid.add_child(wipe)
	grid.add_child(Control.new())
	_label("Game chưa có âm thanh: âm lượng được lưu sẵn để dùng khi thêm nhạc.", 12, MUTED)
	_back_button()

# Xóa tiến trình: hỏi 2 lần cho chắc, giữ lại cài đặt
func _ask_reset() -> void:
	_confirm("Xóa toàn bộ tiến trình?",
		"Vàng, nâng cấp, nhân vật, bản đồ, thành tích và kỷ lục sẽ mất hết.\nCài đặt vẫn được giữ lại.",
		"Xóa", func() -> void:
			_confirm("Chắc chắn chưa?", "Không thể hoàn tác đâu nha.", "Xóa vĩnh viễn", _do_reset))

func _do_reset() -> void:
	SaveData.reset()
	char_preview = ""
	Sound.play(get_tree(), "gong")
	_show_settings()
	_toast("Đã xóa toàn bộ tiến trình")

func _confirm(title: String, body: String, ok_text: String, on_ok: Callable) -> void:
	var shade := ColorRect.new()   # nền tối chặn bấm phía sau
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiStyle.sheet())
	box.custom_minimum_size = Vector2(460, 0)
	center.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	var t := _label_in(v, title, 30, Color(1.0, 0.55, 0.45))
	UiStyle.title(t, 32, Color(1.0, 0.55, 0.45))
	_wrap(_label_in(v, body, 17, UiStyle.TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var no := UiStyle.primary(_button("Hủy", shade.queue_free, Vector2(170, 46)))
	row.add_child(no)
	var yes := _button(ok_text, func() -> void:
		shade.queue_free()
		on_ok.call(), Vector2(190, 46))
	yes.add_theme_color_override("font_color", Color(1.0, 0.5, 0.42))
	row.add_child(yes)
	no.grab_focus.call_deferred()   # mặc định chọn Hủy, lỡ bấm Enter cũng không mất gì
	shade.modulate.a = 0.0
	shade.create_tween().tween_property(shade, "modulate:a", 1.0, 0.15)

func _toast(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", GOLD)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l.position.y -= 60
	add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

func _settings_grid(parent: Node) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	parent.add_child(grid)
	return grid

func _section(grid: GridContainer, text: String) -> void:
	_label_in(grid, text, 19, GOLD)
	grid.add_child(Control.new())

func _slider_row(grid: GridContainer, text: String, key: String, lo: float, hi: float, step: float, fmt: String) -> void:
	_label_in(grid, text, 16, Color.WHITE)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	grid.add_child(row)
	var slider := HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = step
	slider.custom_minimum_size = Vector2(170, 24)
	slider.value = float(SETTINGS.get_value(key))
	row.add_child(slider)
	var value_label := _label_in(row, fmt % int(slider.value), 15, GOLD)
	value_label.custom_minimum_size = Vector2(56, 0)
	slider.value_changed.connect(func(v: float) -> void:
		value_label.text = fmt % int(v)
		SETTINGS.set_value(key, int(v), get_tree()))

func _check_row(grid: GridContainer, text: String, key: String) -> void:
	_label_in(grid, text, 16, Color.WHITE)
	var check := CheckButton.new()
	check.button_pressed = bool(SETTINGS.get_value(key))
	check.text = "Bật" if check.button_pressed else "Tắt"
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		check.add_theme_stylebox_override(st, StyleBoxEmpty.new())   # gọn: chỉ có công tắc + chữ
	grid.add_child(check)
	check.toggled.connect(func(on: bool) -> void:
		check.text = "Bật" if on else "Tắt"
		SETTINGS.set_value(key, on, get_tree()))

func _option_row(grid: GridContainer, text: String, key: String, names: Array, values: Array) -> void:
	_label_in(grid, text, 16, Color.WHITE)
	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(230, 0)
	for st in ["normal", "hover", "pressed", "focus"]:
		var b: StyleBox = UiStyle.button("normal" if st == "normal" else "hover").duplicate()
		b.content_margin_top = 5
		b.content_margin_bottom = 5
		opt.add_theme_stylebox_override(st, b)
	for n: String in names:
		opt.add_item(n)
	opt.selected = maxi(0, values.find(int(SETTINGS.get_value(key))))
	grid.add_child(opt)
	opt.item_selected.connect(func(i: int) -> void: SETTINGS.set_value(key, values[i], get_tree()))

# ---------- Tiện ích dựng giao diện ----------

func _begin_page(sub: bool, dock_right: bool = false) -> void:
	on_sub_page = sub
	page.show()
	dim.show()
	main_layer.hide()
	if not in_pause:
		scene3d.focus = false
		dim.color = Color(0.02, 0.01, 0.05, 0.25)   # trang con: vẫn thấy cảnh đêm phía sau
	else:
		dim.color = Color(0.02, 0.01, 0.05, 0.55)
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	# Khung co về 0 rồi tự nở đều 2 phía theo nội dung mới, luôn nằm giữa màn hình
	page.offset_left = 0
	page.offset_right = 0
	page.offset_top = 0
	page.offset_bottom = 0
	if sub:
		# Trang con: cuộn giấy mực áp sát mép trái (hoặc phải), cao hết màn hình, trượt vào
		page.add_theme_stylebox_override("panel", _sheet(dock_right))
		var ax := 1.0 if dock_right else 0.0
		page.anchor_left = ax
		page.anchor_right = ax
		page.anchor_top = 0.0
		page.anchor_bottom = 1.0
		page.grow_horizontal = Control.GROW_DIRECTION_BEGIN if dock_right else Control.GROW_DIRECTION_END
		_fit_page.call_deferred(dock_right)
		if _skip_slide:
			_skip_slide = false
		else:
			_slide_in(-1.0 if not dock_right else 1.0)
	else:
		page.remove_theme_stylebox_override("panel")
		page.set_anchors_preset(Control.PRESET_CENTER)
		page.grow_horizontal = Control.GROW_DIRECTION_BOTH
		page.grow_vertical = Control.GROW_DIRECTION_BOTH

# Đặt bề rộng trang con đúng bằng nội dung (áp mép trái hoặc phải)
func _fit_page(right: bool, again: bool = true) -> void:
	var w := page.get_combined_minimum_size().x
	if again:   # nhãn tự xuống dòng chỉ đo đúng sau một khung hình: đo lại lần nữa để khung không nở lệch
		get_tree().process_frame.connect(_fit_page.bind(right, false), CONNECT_ONE_SHOT)
	var vw := get_viewport().get_visible_rect().size.x
	scene3d.focus_frac = ((vw - w) * 0.5 if right else w + (vw - w) * 0.5) / vw
	if right:
		page.offset_left = -w
		page.offset_right = 0
	else:
		page.offset_left = 0
		page.offset_right = w

func _sheet(right: bool) -> StyleBox:
	var s := UiStyle.sheet(right)
	if right:   # mép xé nằm bên trái khi trang áp mép phải
		s.content_margin_left = 44
		s.content_margin_right = 56
	return s

func _slide_in(dir: float) -> void:
	page.modulate.a = 0.0
	(func() -> void:
		var x := page.position.x
		var tw := page.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(page, "position:x", x, 0.25).from(x + dir * 70.0)
		tw.tween_property(page, "modulate:a", 1.0, 0.2)).call_deferred()
func _label(text: String, font_size: int, color: Color) -> Label:
	var l := _label_in(content, text, font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if on_sub_page else HORIZONTAL_ALIGNMENT_CENTER
	return l

func _label_in(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	parent.add_child(l)
	return l

func _wrap(l: Label) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _button(text: String, action: Callable, min_size: Vector2 = Vector2(232, 50)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.pressed.connect(action)
	return b

func _back_button() -> void:
	var b := _ink_item("‹  Quay lại", _back, 20)
	b.tooltip_text = "Phím Esc"
	content.add_child(b)

# Tiêu đề trang con: thư pháp lệch trái + nét son ngắn bên dưới
func _page_title(text: String) -> Label:
	var l := _label_in(content, text, 52, GOLD)
	UiStyle.title(l, 56)
	l.add_theme_constant_override("outline_size", 8)
	var line := ColorRect.new()
	line.color = UiStyle.INK_LINE
	line.custom_minimum_size = Vector2(90, 3)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(line)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	content.add_child(gap)
	return l

func _scroll_list(size: Vector2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	return list
