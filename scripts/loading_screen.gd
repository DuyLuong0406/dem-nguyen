extends CanvasLayer
# Màn hình chờ: nền đen mực, chữ "Đêm Nguyên", đèn lồng đung đưa, thanh tải, mẹo chơi.
# Hai kiểu: boot (khi vừa mở game, chờ nhạc dựng xong) và run (khi bấm Bắt đầu, che lúc tạo bản đồ).

static var boot_min_time: float = 2.2   # giây tối thiểu của màn mở game (F1)
static var run_min_time: float = 1.6    # giây tối thiểu của màn tải trận (F1)
static var booted: bool = false         # màn mở game chỉ hiện một lần mỗi lần chạy game

const TIPS := [
	"Đứng yên là chết! Luôn di chuyển vòng quanh đàn ma.",
	"Space để lướt xuyên qua vòng vây, lúc lướt không bị chặn bởi quái.",
	"Vũ khí đạt cấp tối đa cùng với món bị động hợp cặp sẽ tiến hóa khi mở rương.",
	"Quái tinh anh có viền sáng, hạ được sẽ rơi Rương báu.",
	"Gà nướng trong thùng, chum vỡ được sẽ hồi máu.",
	"Tab để xem chỉ số và bộ vũ khí của bạn.",
	"Đèn trời bay ngang trời, chạm vào để nhận quà.",
	"Nguyệt thực: quái ra dồn dập nhưng kinh nghiệm gấp đôi.",
	"Mưa đêm làm quái chậm lại, tranh thủ nhặt ngọc nha.",
	"Ma lửa đứng xa bắn cầu lửa, hãy ưu tiên hạ trước.",
	"Quỷ bộc châm ngòi là sắp nổ, chạy xa ngay!",
	"Ma gương vỡ ra hai con nhỏ, đừng đứng sát khi đánh nó.",
	"Thắng một bản đồ để mở khóa bản đồ tiếp theo.",
	"Vàng kiếm được trong trận dùng để mua nâng cấp vĩnh viễn ở Cửa hàng.",
	"Đổi lựa chọn (Đổi), bỏ qua (Bỏ) và loại món (Loại) giúp build đúng ý hơn.",
	"Mỗi nhân vật bắt đầu với một vũ khí riêng, thử hết nha!",
]

var mode := "boot"
var subtitle := ""
var t := 0.0
var min_time := 2.0
var work_done := false
var closing := false
var on_closed: Callable
var root: Control
var lantern: Control
var bar: ColorRect
var bar_back: ColorRect

# Màn mở game: hiện ngay, tự tắt khi nhạc dựng xong và đủ thời gian tối thiểu
static func show_boot(parent: Node, done: Callable) -> void:
	if booted:
		return
	booted = true
	var s = load("res://scripts/loading_screen.gd").new()
	s.mode = "boot"
	s.on_closed = done
	s.min_time = boot_min_time
	parent.add_child(s)

# Màn tải trận: gọi work (tạo bản đồ...) sau khi màn đã vẽ ra, rồi gọi done khi mờ xong
static func show_run(parent: Node, map_name: String, work: Callable, done: Callable) -> void:
	var s = load("res://scripts/loading_screen.gd").new()
	s.mode = "run"
	s.subtitle = map_name
	s.min_time = run_min_time
	s.on_closed = done
	parent.add_child(s)
	await parent.get_tree().process_frame
	await parent.get_tree().process_frame
	work.call()
	s.work_done = true

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.025, 0.04)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	lantern = Control.new()
	lantern.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lantern.draw.connect(_draw_lantern)
	root.add_child(lantern)
	lantern.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	lantern.position.y -= 190

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.position.y += 60
	col.custom_minimum_size.x = 700
	var title := Label.new()
	title.text = "Đêm Nguyên" if mode == "boot" else subtitle
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.title(title, 64 if mode == "boot" else 48)
	col.add_child(title)
	var sub := Label.new()
	sub.text = "Người canh đêm và lũ ma quỷ" if mode == "boot" else "Đang thắp đèn, dựng làng..."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	col.add_child(sub)

	bar_back = ColorRect.new()
	bar_back.color = Color(1, 1, 1, 0.1)
	bar_back.custom_minimum_size = Vector2(360, 4)
	bar_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(bar_back)
	bar = ColorRect.new()
	bar.color = Color(1.0, 0.75, 0.35)
	bar.size = Vector2(0, 4)
	bar_back.add_child(bar)

	var tip := Label.new()
	tip.text = "Mẹo: " + TIPS[randi() % TIPS.size()]
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 17)
	tip.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7, 0.85))
	tip.custom_minimum_size.x = 700
	col.add_child(tip)

func _process(delta: float) -> void:
	t += delta
	lantern.queue_redraw()
	if mode == "boot" and not work_done:
		# Chờ nhạc menu dựng xong ở luồng phụ (tối đa 6 giây)
		work_done = Sound._music_tracks.has("menu") or t > 6.0
	var target := clampf(t / min_time, 0.0, 1.0) * (1.0 if work_done else 0.85)
	bar.size.x = lerpf(bar.size.x, bar_back.size.x * target, minf(delta * 6.0, 1.0))
	if work_done and t >= min_time and not closing:
		closing = true
		var tw := root.create_tween()
		tw.tween_property(root, "modulate:a", 0.0, 0.5)
		tw.tween_callback(func() -> void:
			if on_closed.is_valid():
				on_closed.call()
			queue_free())

# Đèn lồng đỏ đung đưa, quầng sáng nhấp nháy
func _draw_lantern() -> void:
	var swing := sin(t * 2.2) * 0.18
	lantern.draw_set_transform(Vector2.ZERO, swing, Vector2.ONE)
	var glow := 0.85 + 0.15 * sin(t * 9.0) * sin(t * 3.1)
	for i in 6:
		lantern.draw_circle(Vector2(0, 70), 70.0 - i * 10.0, Color(1.0, 0.55, 0.2, 0.05 * glow))
	lantern.draw_line(Vector2(0, -10), Vector2(0, 30), Color(0.6, 0.5, 0.35), 2.0)
	lantern.draw_rect(Rect2(-22, 30, 44, 8), Color(0.85, 0.65, 0.25))
	lantern.draw_circle(Vector2(0, 70), 34.0, Color(0.85, 0.15, 0.1) * Color(glow, glow, glow))
	lantern.draw_rect(Rect2(-26, 50, 52, 40), Color(0.9, 0.2, 0.12) * Color(glow, glow, glow))
	lantern.draw_circle(Vector2(0, 70), 14.0, Color(1.0, 0.85, 0.5, 0.9 * glow))
	for x in [-14, 0, 14]:
		lantern.draw_line(Vector2(x, 42), Vector2(x, 98), Color(0.5, 0.08, 0.05, 0.6), 1.5)
	lantern.draw_rect(Rect2(-22, 100, 44, 8), Color(0.85, 0.65, 0.25))
	for x in [-8, 0, 8]:
		lantern.draw_line(Vector2(x, 108), Vector2(x * 1.3, 130), Color(0.9, 0.3, 0.15), 2.0)
