extends CanvasLayer
# Màn trùm xuất hiện: dừng game, viền điện ảnh, camera lia tới trùm, tên trùm bút lông + danh xưng, rồi lia về.
# Bấm phím bất kỳ để bỏ qua. Tắt trong F1.

static var enabled: bool = true
static var hold_time: float = 1.8

const TITLES := {
	"Ma Chúa": "Chúa tể bóng đêm",
	"Thủy quái": "Ác thần dưới đáy sông",
	"Hồ ly chín đuôi": "Yêu hồ nghìn năm",
}

var boss: Node3D
var cam: Camera3D
var start_pos: Vector3
var start_basis: Basis
var t := 0.0
var total := 0.0
var bars: Array = []
var name_box: VBoxContainer

static func play(main: Node, b: Node3D) -> void:
	if not enabled:
		return
	await main.get_tree().create_timer(0.35).timeout   # chờ trùm trồi lên xong
	if not is_instance_valid(b) or main.get_tree().paused:
		return
	var s = load("res://scripts/boss_intro.gd").new()
	s.boss = b
	main.add_child(s)

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_set_hud(false)
	cam = get_viewport().get_camera_3d()
	start_pos = cam.global_position
	start_basis = cam.global_basis
	total = 0.6 + hold_time + 0.6
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		b.custom_minimum_size.y = 0
		if not top:
			b.grow_vertical = Control.GROW_DIRECTION_BEGIN
		bars.append(b)
	name_box = VBoxContainer.new()
	name_box.alignment = BoxContainer.ALIGNMENT_CENTER
	name_box.modulate.a = 0.0
	add_child(name_box)
	name_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	name_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	name_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	name_box.offset_bottom = -110
	var title := Label.new()
	title.text = TITLES.get(boss.boss_name, "Trùm")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1, 0.85, 0.85, 0.85))
	name_box.add_child(title)
	var nm := Label.new()
	nm.text = boss.boss_name
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.title(nm, 72, Color(1.0, 0.35, 0.3))
	name_box.add_child(nm)
	Sound.play(get_tree(), "boss_roar", 0.0)

func _input(event: InputEvent) -> void:
	if t > 0.3 and (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		get_viewport().set_input_as_handled()
		t = maxf(t, total - 0.6)

func _process(delta: float) -> void:
	t += delta
	var bar_h := 80.0 * clampf(minf(t, total - t) / 0.3, 0.0, 1.0)
	for b: ColorRect in bars:
		b.custom_minimum_size.y = bar_h
		b.size.y = bar_h
	if not is_instance_valid(boss):
		_end()
		return
	var close: Vector3 = boss.global_position + Vector3(0, 7, 6)
	var k := 0.0
	if t < 0.6:
		k = smoothstep(0.0, 1.0, t / 0.6)
	elif t < total - 0.6:
		k = 1.0
		cam.shake_power = 0.25 if t < 1.2 else 0.0
	else:
		k = 1.0 - smoothstep(0.0, 1.0, (t - (total - 0.6)) / 0.6)
	cam.global_position = start_pos.lerp(close, k)
	var look := Basis.looking_at(boss.global_position + Vector3(0, 1.2, 0) - cam.global_position)
	cam.global_basis = start_basis.slerp(look.orthonormalized(), k).orthonormalized()
	name_box.modulate.a = clampf(minf(t - 0.5, total - 0.5 - t) / 0.3, 0.0, 1.0)
	if t >= total:
		_end()

func _end() -> void:
	cam.global_position = start_pos
	cam.global_basis = start_basis
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null or not hud.game_over_box.visible:   # đừng bỏ dừng nếu màn kết thúc đang mở
		get_tree().paused = false
	_set_hud(true)
	queue_free()

func _set_hud(on: bool) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and "root" in hud and hud.root != null:
		hud.root.visible = on
