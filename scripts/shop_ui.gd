extends PanelContainer

# Cửa hàng nâng cấp vĩnh viễn, dựng bằng code. Dạng cuộn mực áp mép trái:
# tab nhóm món ở trên, lưới ô món (biểu tượng, chấm cấp, giá) bên trái, chi tiết + nút mua bên phải.
# main_menu.gd và hud.gd tạo và mở bảng này; đóng thì phát tín hiệu closed.

signal closed

const GOLD := Color(1.0, 0.82, 0.4)
const TABS := [
	["Sức mạnh", ["might", "area", "amount", "duration", "proj_speed", "cooldown", "luck"]],
	["Sinh tồn", ["max_hp", "armor", "recovery", "revival", "move_speed"]],
	["Tiện ích", ["magnet", "growth", "greed", "reroll", "skip", "banish", "weapon_slot", "passive_slot"]],
	["Mở khóa", ["unlock_hat", "unlock_mirror", "unlock_seal"]],
	["Cây bùa", []],   # ô lấy theo nhân vật đang chọn (Shop.tree_ids)
]
const ICONS := {
	"might": "💪", "area": "🌀", "amount": "📑", "duration": "🕯", "proj_speed": "🪶", "cooldown": "🧘",
	"luck": "🍀", "max_hp": "❤", "armor": "🥋", "recovery": "💚", "revival": "🪬", "move_speed": "👟",
	"magnet": "🧲", "growth": "📖", "greed": "💰", "reroll": "🎲", "skip": "⏭", "banish": "🚫",
	"weapon_slot": "⚔", "passive_slot": "🧿", "unlock_hat": "👒", "unlock_mirror": "🪞", "unlock_seal": "🧧",
}

var gold_label: Label
var tab_row: HBoxContainer
var grid: GridContainer
var detail: VBoxContainer
var tab := 0
var tree_note: Label
var selected_id := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_stylebox_override("panel", UiStyle.sheet())
	# Áp sát mép trái, cao hết màn hình như các trang menu khác
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 0.0
	anchor_bottom = 1.0
	offset_left = 0
	offset_right = 0
	offset_top = 0
	offset_bottom = 0
	grow_horizontal = Control.GROW_DIRECTION_END

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "Cửa hàng"
	UiStyle.title(title, 56)
	title.add_theme_constant_override("outline_size", 8)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var coin := Icons.rect("coin", 30)
	if coin != null:
		coin.size_flags_vertical = Control.SIZE_SHRINK_END
		head.add_child(coin)
	gold_label = Label.new()
	gold_label.add_theme_font_size_override("font_size", 24)
	gold_label.add_theme_color_override("font_color", GOLD)
	gold_label.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(gold_label)

	var note := Label.new()
	note.text = "Nâng cấp giữ mãi mãi, áp dụng từ trận sau. Mỗi lần mua, mọi món đắt thêm 10%."
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", UiStyle.TEXT_MUTED)
	box.add_child(note)

	tab_row = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	box.add_child(tab_row)
	tree_note = Label.new()
	tree_note.add_theme_font_size_override("font_size", 15)
	tree_note.add_theme_color_override("font_color", GOLD)
	tree_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tree_note.custom_minimum_size = Vector2(800, 0)
	box.add_child(tree_note)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 28)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.custom_minimum_size = Vector2(3 * 168 + 16, 0)
	body.add_child(grid)
	detail = VBoxContainer.new()
	detail.add_theme_constant_override("separation", 8)
	detail.custom_minimum_size = Vector2(270, 0)
	body.add_child(detail)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var close := Button.new()
	close.text = "‹  Quay lại"
	close.pressed.connect(_on_close)
	row.add_child(close)
	var refund := UiStyle.quiet(Button.new())
	refund.text = "Hoàn tiền tất cả"
	refund.tooltip_text = "Trả lại toàn bộ vàng đã dùng để mua lại từ đầu"
	refund.pressed.connect(_on_refund)
	row.add_child(refund)

	refresh()

func _item(id: String) -> Dictionary:
	return Shop.find(id)

func _ids() -> Array:
	if TABS[tab][0] == "Cây bùa":
		return Shop.tree_ids(SaveData.selected_character()["id"])
	return TABS[tab][1]

func _pips(lv: int, mx: int) -> String:
	return "●".repeat(lv) + "○".repeat(maxi(mx - lv, 0))

func refresh() -> void:
	gold_label.text = " %d" % Shop.gold()
	for c in tab_row.get_children():
		c.queue_free()
	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i][0]
		b.add_theme_font_size_override("font_size", 19)
		if i == tab:   # tab đang mở: gạch son đậm, chữ vàng
			b.add_theme_stylebox_override("normal", UiStyle.ink_button("pressed"))
			b.add_theme_color_override("font_color", GOLD)
		else:
			b.add_theme_color_override("font_color", UiStyle.TEXT_MUTED)
		b.pressed.connect(_on_tab.bind(i))
		tab_row.add_child(b)

	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	var ids: Array = _ids()
	tree_note.visible = TABS[tab][0] == "Cây bùa"
	tree_note.text = "Cây bùa của %s: mỗi nhánh mở từ bậc I lên bậc III. Đổi nhân vật ở Chơi để xem cây khác." % SaveData.selected_character()["name"]
	if selected_id == "" or not ids.has(selected_id):
		selected_id = ids[0]
	var group := ButtonGroup.new()
	for id: String in ids:
		var item := _item(id)
		if item.is_empty():
			continue
		var lv := Shop.level_of(id)
		var maxed: bool = lv >= item["max"]
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(168, 104)
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, UiStyle.tile(st))
		b.button_pressed = id == selected_id
		b.pressed.connect(_on_select.bind(id))
		grid.add_child(b)
		# Nội dung ô: biểu tượng to, tên, chấm cấp, giá
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(v)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var pic := Icons.rect(String(item.get("icon_id", id)) if Shop.req_met(item) else "lock", 44)
		if pic != null:
			pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(pic)
		else:
			_tile_label(v, item.get("icon", ICONS.get(id, "✦")) if Shop.req_met(item) else "🔒", 28, Color.WHITE)
		_tile_label(v, String(item["name"]).replace("Mở khóa: ", ""), 15, UiStyle.TEXT)
		_tile_label(v, _pips(lv, item["max"]), 14, GOLD)
		var can: bool = Shop.can_buy(item)
		var price_col := GOLD if can else Color(1, 0.6, 0.55, 0.7)
		_tile_label(v, "Tối đa" if maxed else "%d vàng" % Shop.price(item), 14, UiStyle.TEXT_MUTED if maxed else price_col)
	_show_detail()

func _tile_label(parent: Node, text: String, fsize: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _show_detail() -> void:
	for c in detail.get_children():
		detail.remove_child(c)
		c.queue_free()
	var item := _item(selected_id)
	if item.is_empty():
		return
	var lv := Shop.level_of(selected_id)
	var maxed: bool = lv >= item["max"]
	var pic := Icons.rect(selected_id, 76)
	if pic != null:
		pic.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		detail.add_child(pic)
	var name_l := Label.new()
	name_l.text = item["name"]
	UiStyle.title(name_l, 36)
	detail.add_child(name_l)
	var desc := Label.new()
	desc.text = item["desc"]
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(270, 0)
	desc.add_theme_font_size_override("font_size", 17)
	detail.add_child(desc)
	var lv_l := Label.new()
	lv_l.text = "Cấp %d / %d    %s" % [lv, item["max"], _pips(lv, item["max"])]
	lv_l.add_theme_font_size_override("font_size", 16)
	lv_l.add_theme_color_override("font_color", GOLD)
	detail.add_child(lv_l)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	detail.add_child(gap)
	var buy := Button.new()
	buy.custom_minimum_size = Vector2(250, 52)
	buy.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if maxed:
		buy.text = "Đã tối đa"
		buy.disabled = true
	elif not Shop.req_met(item):
		buy.text = "Cần mở %s trước" % Shop.find(item["req"])["name"]
		buy.disabled = true
	else:
		buy.text = "Mua  •  %d vàng" % Shop.price(item)
		buy.disabled = not Shop.can_buy(item)
		UiStyle.primary(buy)
		if buy.disabled:
			var need := Label.new()
			need.text = "Thiếu %d vàng" % (Shop.price(item) - Shop.gold())
			need.add_theme_font_size_override("font_size", 14)
			need.add_theme_color_override("font_color", Color(1, 0.6, 0.55))
			detail.add_child(buy)
			detail.add_child(need)
			return
	buy.pressed.connect(_on_buy.bind(item))
	detail.add_child(buy)

func _on_tab(i: int) -> void:
	tab = i
	selected_id = ""
	refresh()

func _on_select(id: String) -> void:
	selected_id = id
	_show_detail()

func _on_buy(item: Dictionary) -> void:
	if Shop.buy(item):
		Sound.play(get_tree(), "buy", 0.0)
		refresh()

func _on_refund() -> void:
	Shop.refund_all()
	refresh()

func _on_close() -> void:
	hide()
	closed.emit()
