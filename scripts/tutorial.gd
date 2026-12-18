extends CanvasLayer
# Hướng dẫn chơi lần đầu: hiện lần lượt từng gợi ý nhỏ ở giữa dưới màn hình trong trận đầu tiên.
# Xong hết thì lưu "tutorial_done" để lần sau không hiện nữa. F1 có nút xem lại.

static var hint_time: float = 7.0   # mỗi gợi ý hiện bấy nhiêu giây (F1 chỉnh được)

# [điều kiện, chữ]; điều kiện: "t:<giây>" hoặc "level:<cấp>"
const STEPS := [
	["t:1", "Dùng W A S D hoặc phím mũi tên để chạy. Vũ khí tự đánh, bạn chỉ cần né quái!"],
	["t:9", "Quái chết rơi ngọc xanh. Chạy lại gần để hút ngọc và lên cấp."],
	["level:2", "Mỗi lần lên cấp, chọn 1 thẻ: vũ khí mới hoặc nâng cấp món đang có."],
	["t:35", "Bấm Space để lướt xuyên qua vòng vây. Kỹ năng khác dùng Q, E, R, F..."],
	["t:70", "Quái tinh anh có viền sáng, hạ được sẽ rơi Rương báu. Mũi tên ở mép màn hình chỉ đường tới rương."],
	["t:110", "Phím M bật/tắt bản đồ nhỏ, Tab xem chỉ số, Esc tạm dừng."],
	["t:150", "Sống đủ 12 phút để thắng. Phút thứ 5 trùm sẽ xuất hiện, cẩn thận nha!"],
]

var main: Node
var step := 0
var show_left := 0.0
var panel: PanelContainer
var label: Label

func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.05, 0.04, 0.88)
	sb.border_color = Color(0.95, 0.75, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -110
	panel.custom_minimum_size.x = 560
	label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	panel.add_child(label)
	panel.modulate.a = 0.0

func _process(delta: float) -> void:
	if main == null or main.player == null or get_tree().paused:
		return
	if show_left > 0.0:
		show_left -= delta
		panel.modulate.a = clampf(minf(show_left, hint_time - show_left) * 3.0, 0.0, 1.0)
		if show_left <= 0.0:
			step += 1
			if step >= STEPS.size():
				SaveData.set_setting("tutorial_done", true)
				SaveData.save()
				queue_free()
		return
	if step >= STEPS.size() or not _ready_for(STEPS[step][0]):
		return
	label.text = STEPS[step][1]
	show_left = hint_time
	Sound.play(get_tree(), "pick", 0.0)

func _ready_for(cond: String) -> bool:
	var parts := cond.split(":")
	match parts[0]:
		"t":
			return main.elapsed >= float(parts[1])
		"level":
			return main.player.level >= int(parts[1])
	return true

# main.start_run gọi: chỉ hiện ở trận đầu tiên (hoặc khi bấm "Xem lại hướng dẫn" trong F1)
static func start_if_needed(m: Node) -> void:
	if SaveData.get_setting("tutorial_done", false):
		return
	var t = load("res://scripts/tutorial.gd").new()
	t.main = m
	t.name = "Tutorial"
	m.add_child(t)
