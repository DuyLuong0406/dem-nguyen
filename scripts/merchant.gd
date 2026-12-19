class_name Merchant
extends Node3D
# Gánh hàng rong: cứ vài đợt lại ghé gần người chơi một lúc. Bước vào vòng để mở sạp, mua nâng cấp bằng vàng
# nhặt trong trận (vàng tiêu ở đây thì cuối trận mang về ít hơn). Học từ Brotato: đổi hàng tốn vàng tăng dần,
# giữ (khóa) món ưng ý cho lần ghé sau.

static var every_waves := 3      # mấy đợt ghé một lần (F1, 0 = tắt)
static var stay := 35.0          # giây đứng chờ trước khi đi mất
static var price_mult := 1.0     # hệ số giá (F1)
static var locked: Array = []    # món đã khóa, giữ cho lần ghé sau (trong trận)
const RADIUS := 2.0

var player: Node3D
var hud: Node
var age := 0.0
var open := false
var cooldown := 0.0
var reroll_cost := 5
var offers: Array = []          # [{up, price, sold, lock}]
var layer: CanvasLayer
var body: Node3D
var ring: MeshInstance3D

static func spawn_near(m: Node, p: Vector3) -> void:
	for i in 24:
		var a := randf() * TAU
		var pos := p + Vector3(cos(a), 0, sin(a)) * randf_range(7.0, 12.0)
		if m.world.is_walkable(pos):
			var s := Merchant.new()
			m.add_child(s)
			s.global_position = Vector3(pos.x, 0, pos.z)
			return

func _ready() -> void:
	add_to_group("merchant")
	player = get_tree().get_first_node_in_group("player")
	hud = get_tree().get_first_node_in_group("hud")
	body = Node3D.new()
	add_child(body)
	# người bán: áo nâu, nón lá, đòn gánh hai thúng
	_box(Vector3(0.45, 0.8, 0.3), Vector3(0, 0.55, 0), Color(0.45, 0.3, 0.2))
	_box(Vector3(0.28, 0.28, 0.28), Vector3(0, 1.1, 0), Color(0.9, 0.72, 0.55))
	var hat := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.42
	cm.height = 0.25
	hat.mesh = cm
	hat.material_override = Models.mat(Color(0.88, 0.78, 0.5))
	hat.position.y = 1.35
	body.add_child(hat)
	_box(Vector3(1.9, 0.05, 0.05), Vector3(0, 1.0, 0.1), Color(0.55, 0.4, 0.2))
	for x in [-0.85, 0.85]:
		_box(Vector3(0.45, 0.3, 0.45), Vector3(x, 0.35, 0.1), Color(0.6, 0.45, 0.25))
		_box(Vector3(0.36, 0.1, 0.36), Vector3(x, 0.55, 0.1), Color(1.0, 0.75, 0.3))
	var lamp := Fx.glow_sprite(Color(1.0, 0.65, 0.3), 1.4, 0.7)
	lamp.position.y = 1.8
	body.add_child(lamp)
	ring = Fx.area(Color(0.5, 0.9, 0.6), 0.6, 0.3)
	ring.scale = Vector3(RADIUS, 1, RADIUS)
	ring.position.y = 0.05
	add_child(ring)
	Sound.play(get_tree(), "coin", 0.0, 0.8)
	get_tree().call_group("hud", "announce", "GÁNH HÀNG RONG GHÉ QUA", Color(0.6, 1.0, 0.7))

func _box(size: Vector3, pos: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Models.mat(col)
	mi.position = pos
	body.add_child(mi)

func _process(delta: float) -> void:
	age += delta
	body.position.y = absf(sin(age * 2.0)) * 0.05
	if open or player == null or player.is_dead:
		return
	cooldown = maxf(cooldown - delta, 0.0)
	if age > stay:
		_leave()
		return
	if age > stay - 5.0:
		body.visible = fmod(age, 0.4) < 0.25   # nhấp nháy: sắp đi
	var off: Vector3 = player.global_position - global_position
	off.y = 0.0
	if off.length() < RADIUS and cooldown <= 0.0 and not get_tree().paused:
		_open_shop()

func _exit_tree() -> void:
	for o: Dictionary in offers:   # món đang giữ thì mang sang lần ghé sau
		if o["lock"] and not o["sold"]:
			o["lock"] = true
			locked.append(o)

func _leave() -> void:
	set_process(false)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(0.01, 1.4, 0.01), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

func _price(up: Dictionary) -> int:
	var wave: int = get_tree().current_scene.get("wave")
	var base := 30.0 + wave * 7.0
	if String(up.get("name", "")).begins_with("Vũ khí mới") or String(up.get("name", "")).begins_with("Kỹ năng mới"):
		base *= 1.5
	return roundi(base * price_mult * randf_range(0.85, 1.15))

func _roll() -> void:
	var keep: Array = []
	for o: Dictionary in offers:
		if o["lock"] and not o["sold"]:
			keep.append(o)
	offers = keep
	var pool: Array = player.get_upgrade_pool()
	var bag: Array = hud._pick_choices(pool, 8)
	for up: Dictionary in bag:
		if offers.size() >= 4:
			break
		var dup := false
		for o: Dictionary in offers:
			if o["up"]["id"] == up["id"]:
				dup = true
		if not dup:
			offers.append({"up": up, "price": _price(up), "sold": false, "lock": false})
	if offers.size() < 5:   # luôn có gà nướng hồi máu
		offers.append({"up": {"id": "heal", "name": "Gà nướng", "desc": "Hồi 40% máu", "tag": "Đồ ăn"}, "price": roundi((18 + get_tree().current_scene.get("wave") * 4) * price_mult), "sold": false, "lock": false, "food": true})

func _open_shop() -> void:
	open = true
	if offers.is_empty():
		offers = locked.duplicate(true)
		locked.clear()
		_roll()
	Sound.play(get_tree(), "buy", 0.0)
	get_tree().paused = true
	layer = CanvasLayer.new()
	layer.layer = 60
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(layer)
	_build()

func _build() -> void:
	for c in layer.get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	layer.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	var title := Label.new()
	title.text = "Gánh hàng rong"
	UiStyle.title(title, 34)
	head.add_child(title)
	var coin := Icons.rect("coin", 30)
	if coin != null:
		head.add_child(coin)
	var gold := Label.new()
	gold.text = str(player.gold)
	gold.add_theme_font_size_override("font_size", 26)
	gold.add_theme_color_override("font_color", UiStyle.GOLD)
	head.add_child(gold)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for i in offers.size():
		var o: Dictionary = offers[i]
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		row.add_child(col)
		var card: Button = hud._talisman_card(o["up"], i + 1)
		card.custom_minimum_size = Vector2(190, 330)
		card.disabled = o["sold"] or player.gold < o["price"]
		card.modulate.a = 0.35 if o["sold"] else 1.0
		card.pressed.connect(_buy.bind(i))
		col.add_child(card)
		var price := Button.new()
		price.text = "Đã mua" if o["sold"] else "%d" % o["price"]
		price.icon = null if o["sold"] else Icons.tex("coin")
		price.expand_icon = true
		price.add_theme_constant_override("icon_max_width", 22)
		price.disabled = card.disabled
		price.pressed.connect(_buy.bind(i))
		col.add_child(price)
		if not o.get("food", false) and not o["sold"]:
			var lk := Button.new()
			lk.toggle_mode = true
			lk.button_pressed = o["lock"]
			lk.icon = Icons.tex("lock")
			lk.expand_icon = true
			lk.add_theme_constant_override("icon_max_width", 22)
			lk.text = "Giữ" if not o["lock"] else "Đang giữ"
			lk.tooltip_text = "Giữ món này cho lần ghé sau, đổi hàng không mất"
			lk.toggled.connect(func(on: bool) -> void:
				o["lock"] = on
				lk.text = "Đang giữ" if on else "Giữ")
			col.add_child(lk)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 12)
	box.add_child(btns)
	var rr := Button.new()
	rr.text = "Đổi hàng  %d" % reroll_cost
	rr.icon = Icons.tex("reroll")
	rr.expand_icon = true
	rr.add_theme_constant_override("icon_max_width", 24)
	rr.custom_minimum_size = Vector2(180, 44)
	rr.disabled = player.gold < reroll_cost
	rr.pressed.connect(_reroll)
	btns.add_child(rr)
	var go := UiStyle.primary(Button.new())
	go.text = "Lên đường"
	go.custom_minimum_size = Vector2(200, 44)
	go.pressed.connect(_close)
	btns.add_child(go)
	(func() -> void: if is_instance_valid(go): go.grab_focus()).call_deferred()

func _buy(i: int) -> void:
	var o: Dictionary = offers[i]
	if o["sold"] or player.gold < o["price"]:
		return
	player.gold -= o["price"]
	player.gold_changed.emit(player.gold)
	o["sold"] = true
	if o.get("food", false):
		player.heal(player.max_health * 0.4)
	else:
		player.apply_upgrade(o["up"]["id"])
	Sound.play(get_tree(), "buy", 0.0)
	_build()

func _reroll() -> void:
	if player.gold < reroll_cost:
		return
	player.gold -= reroll_cost
	player.gold_changed.emit(player.gold)
	reroll_cost += 5
	var keep: Array = []
	for o: Dictionary in offers:
		if o["lock"] and not o["sold"]:
			keep.append(o)
	offers = keep
	_roll()
	Sound.play(get_tree(), "click", 0.0)
	_build()

func _close() -> void:
	layer.queue_free()
	get_tree().paused = false
	open = false
	cooldown = 3.0
	Sound.play(get_tree(), "click", 0.0)
	_leave()   # bấm Lên đường là gánh đi luôn, không đứng chờ nữa
	if offers.all(func(o: Dictionary) -> bool: return o["sold"]):
		_leave()
