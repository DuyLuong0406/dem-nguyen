class_name Shrine
extends Node3D
# Miếu thờ ven đường: đứng trong vòng để thắp nhang (vòng sáng đầy dần), đầy thì được chọn 1 trong 3 phúc lành
# vĩnh viễn cho trận này, độ hiếm ngẫu nhiên. Bỏ đi thì vòng nhang tụt dần. Mỗi miếu dùng được một lần.

static var every := 70.0       # giây giữa 2 lần miếu mọc (F1)
static var charge_time := 3.0  # giây đứng thắp nhang (F1)
const RADIUS := 2.4

const BLESS := [   # id icon, tên ngắn, hiệu ứng cơ bản (nhân với độ hiếm)
	["might", "Sát thương", "damage_mult", 0.08, true],
	["move_speed", "Tốc chạy", "speed", 0.06, true],
	["max_hp", "Máu tối đa", "max_health", 15.0, false],
	["area", "Phạm vi", "area_mult", 0.08, false],
	["crit", "Chí mạng", "crit_chance", 0.04, false],
	["magnet", "Hút ngọc", "pickup_range", 0.2, true],
	["greed", "Vàng", "gold_mult", 0.12, false],
	["recovery", "Hồi máu", "regen", 0.25, false],
	["growth", "Kinh nghiệm", "xp_gain_mult", 0.1, false],
	["duration", "Hiệu lực", "duration_mult", 0.1, false],
]
const TIERS := [["Thường", Color(0.55, 0.5, 0.44), 1.0, 60], ["Hiếm", Color(0.45, 0.7, 1.0), 1.6, 28], ["Quý", Color(0.8, 0.5, 1.0), 2.4, 10], ["Thần", Color(1.0, 0.75, 0.3), 3.5, 2]]

var player: Node3D
var charge := 0.0
var used := false
var ring: MeshInstance3D
var fill: MeshInstance3D
var flame: MeshInstance3D
var t := 0.0

static func spawn_near(m: Node, p: Vector3) -> void:
	for i in 24:
		var a := randf() * TAU
		var pos := p + Vector3(cos(a), 0, sin(a)) * randf_range(11.0, 18.0)
		if m.world.is_walkable(pos):
			var s := Shrine.new()
			m.add_child(s)
			s.global_position = Vector3(pos.x, 0, pos.z)
			return

func _ready() -> void:
	add_to_group("shrine")
	player = get_tree().get_first_node_in_group("player")
	_box(Vector3(1.2, 0.5, 1.0), Vector3(0, 0.25, 0), Color(0.42, 0.4, 0.38))        # bệ đá
	_box(Vector3(0.9, 0.8, 0.7), Vector3(0, 0.9, 0), Color(0.62, 0.48, 0.32))        # thân miếu
	_box(Vector3(0.36, 0.5, 0.05), Vector3(0, 0.85, 0.36), Color(0.25, 0.12, 0.08))  # cửa
	var roof := _box(Vector3(1.4, 0.16, 1.15), Vector3(0, 1.38, 0), Color(0.6, 0.15, 0.1))
	roof.rotation.z = 0.0
	_box(Vector3(0.9, 0.14, 0.8), Vector3(0, 1.52, 0), Color(0.55, 0.12, 0.08))
	_box(Vector3(0.12, 0.3, 0.12), Vector3(0, 0.62, 0.62), Color(0.5, 0.3, 0.15))    # bát nhang
	flame = Fx.glow_sprite(Color(1.0, 0.5, 0.2), 0.5, 1.2)
	flame.position = Vector3(0, 0.85, 0.62)
	add_child(flame)
	ring = Fx.area(Color(1.0, 0.75, 0.35), 0.45, 0.25)
	ring.scale = Vector3(RADIUS, 1, RADIUS)
	ring.position.y = 0.05
	add_child(ring)
	fill = Fx.area(Color(1.0, 0.85, 0.4), 1.2, 0.8)
	fill.scale = Vector3(0.01, 1, 0.01)
	fill.position.y = 0.07
	add_child(fill)
	var beam := Fx.glow_sprite(Color(1.0, 0.7, 0.35), 1.6, 0.6)   # đốm sáng trên mái cho dễ thấy từ xa
	beam.position.y = 2.2
	add_child(beam)
	get_tree().call_group("hud", "announce", "MIẾU THỜ HIỆN RA", Color(1.0, 0.75, 0.4))

func _box(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Models.mat(col)
	mi.position = pos
	add_child(mi)
	return mi

func _process(delta: float) -> void:
	t += delta
	flame.scale = Vector3.ONE * (1.0 + sin(t * 13.0) * 0.12 + charge * 0.8)
	if used or player == null or player.is_dead:
		return
	var off: Vector3 = player.global_position - global_position
	off.y = 0.0
	if off.length() < RADIUS:
		charge = minf(charge + delta / charge_time, 1.0)
		if fmod(t, 0.5) < delta:
			Fx.burst(get_tree().current_scene, global_position + Vector3(0, 0.9, 0.62), Color(0.8, 0.8, 0.8), 3, 0.1, 1.5, 0.8)
	else:
		charge = maxf(charge - delta * 0.25, 0.0)
	fill.scale = Vector3(RADIUS * charge + 0.01, 1, RADIUS * charge + 0.01)
	if charge >= 1.0:
		_bless()

func _bless() -> void:
	used = true
	Sound.play(get_tree(), "shrine", 0.0)
	Fx.burst(get_tree().current_scene, global_position + Vector3(0, 1.2, 0), Color(1.0, 0.85, 0.4), 30, 0.15, 7.0, 0.8, true)
	Fx.ring(get_tree().current_scene, global_position + Vector3(0, 0.08, 0), RADIUS * 1.5, Color(1.0, 0.8, 0.35), 0.5)
	var bag: Array = BLESS.duplicate()
	bag.shuffle()
	var opts: Array = []
	for b: Array in bag.slice(0, 3):
		opts.append([b, _tier()])
	_choice(opts)

func _tier() -> Array:
	var luck: float = player.luck
	var total := 0.0
	for tier: Array in TIERS:
		total += tier[3] * (1.0 + luck * float(TIERS.find(tier)))
	var roll := randf() * total
	for tier: Array in TIERS:
		roll -= tier[3] * (1.0 + luck * float(TIERS.find(tier)))
		if roll <= 0.0:
			return tier
	return TIERS[0]

func _value_text(b: Array, tier: Array) -> String:
	var v: float = b[3] * tier[2]
	if b[2] == "max_health":
		return "+%d" % roundi(v)
	if b[2] == "regen":
		return "+%.1f/s" % v
	return "+%d%%" % roundi(v * 100.0)

func _apply(b: Array, tier: Array) -> void:
	var v: float = b[3] * tier[2]
	var prop: String = b[2]
	if b[4]:
		player.set(prop, player.get(prop) * (1.0 + v))
	else:
		player.set(prop, player.get(prop) + v)
	if prop == "max_health":
		player.health += v
		player.health_changed.emit(player.health, player.max_health)

# Bảng chọn 3 lá phúc lành: icon to + tên ngắn + số, viền theo độ hiếm
func _choice(opts: Array) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 60
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	layer.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := Label.new()
	title.text = "Phúc lành của miếu"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.title(title, 34)
	box.add_child(title)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	for i in opts.size():
		var b: Array = opts[i][0]
		var tier: Array = opts[i][1]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(170, 210)
		btn.add_theme_stylebox_override("normal", UiStyle.paper(tier[1]))
		btn.add_theme_stylebox_override("hover", UiStyle.paper(UiStyle.GOLD))
		btn.add_theme_stylebox_override("focus", UiStyle.paper(UiStyle.GOLD))
		btn.add_theme_stylebox_override("pressed", UiStyle.paper(UiStyle.GOLD))
		btn.mouse_entered.connect(btn.grab_focus)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(v)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var pic := Icons.rect(b[0], 72)
		if pic != null:
			pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(pic)
		for line: Array in [[b[1], 18, UiStyle.INK], [_value_text(b, tier), 26, tier[1].darkened(0.3)], [tier[0], 13, tier[1].darkened(0.4)]]:
			var l := Label.new()
			l.text = line[0]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", line[1])
			l.add_theme_color_override("font_color", line[2])
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(l)
		btn.pressed.connect(func() -> void:
			_apply(b, tier)
			Sound.play(get_tree(), "pick", 0.0)
			get_tree().paused = false
			layer.queue_free()
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector3(1, 0.01, 1), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(queue_free))
		row.add_child(btn)
		btn.pivot_offset = btn.custom_minimum_size * 0.5
		btn.scale = Vector2(0.2, 0.2)
		btn.modulate.a = 0.0
		var ap := btn.create_tween()
		ap.tween_interval(0.08 * i)
		ap.tween_property(btn, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ap.parallel().tween_property(btn, "modulate:a", 1.0, 0.15)
		if i == 0:
			(func() -> void: if is_instance_valid(btn): btn.grab_focus()).call_deferred()
	get_tree().paused = true
