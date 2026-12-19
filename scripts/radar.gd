extends Control
# Bản đồ nhỏ góc phải + mũi tên ở mép màn hình chỉ trùm / rương / Đèn trời khi chúng ở ngoài tầm nhìn.
# hud.gd tạo một nút này phủ toàn màn hình; vẽ bằng _draw cho rẻ (không tạo node con).

static var minimap_on: bool = true     # F1 / phím M
static var arrows_on: bool = true      # F1
static var minimap_range: float = 45.0 # bán kính (mét) hiện trên bản đồ nhỏ, F1 chỉnh được
const MAP_SIZE := 170.0
const MARGIN := 46.0

var player: Node3D
var world: Node3D
var map_tex: ImageTexture
var map_world_id := 0
var font: Font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font = get_theme_default_font()

func _process(_delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player")
	var scene := get_tree().current_scene
	if scene != null and "world" in scene:
		world = scene.world
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		minimap_on = not minimap_on

# Ảnh nền bản đồ nhỏ: dựng lại mỗi khi thế giới được sinh lại (đổi seed / đổi bản đồ)
func _ensure_map_texture() -> void:
	if world == null or world.fine_n == 0:
		return
	var key := hash([world.world_seed, world.map.get("id", "")])
	if map_tex != null and key == map_world_id:
		return
	map_world_id = key
	var n: int = world.cells
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var ground: Color = world.map.get("ground", Color(0.27, 0.35, 0.22))
	for z in n:
		for x in n:
			var p: Vector2 = world.cell_center(x, z)
			var c := ground.lightened(0.15)
			c.a = 0.75
			if world.fine_value(world.water_f, p.x, p.y) >= 128:
				c = Color(0.2, 0.4, 0.6, 0.85)
			elif world.fine_value(world.rock_f, p.x, p.y) >= 128 or world._is_frame(x, z):
				c = Color(0.35, 0.34, 0.38, 0.9)
			img.set_pixel(x, z, c)
	map_tex = ImageTexture.create_from_image(img)

func _draw() -> void:
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return
	var hud := get_parent()
	if hud != null and not hud.visible:
		return
	if minimap_on:
		_draw_minimap()
	if arrows_on:
		_draw_arrows()

func _targets() -> Array:
	var out: Array = []   # [node, màu, chữ]
	for c: Node3D in get_tree().get_nodes_in_group("chest"):
		out.append([c, Color(1.0, 0.8, 0.3), "Rương"])
	for l: Node3D in get_tree().get_nodes_in_group("sky_lantern"):
		out.append([l, Color(1.0, 0.6, 0.25), "Đèn trời"])
	for e: Node3D in get_tree().get_nodes_in_group("boss"):
		out.append([e, Color(0.85, 0.4, 1.0), e.get("boss_name") if e.get("boss_name") else "Trùm"])
	return out

func _draw_minimap() -> void:
	_ensure_map_texture()
	var vp := get_viewport_rect().size
	var rect := Rect2(vp.x - MAP_SIZE - 18.0, 58.0, MAP_SIZE, MAP_SIZE)
	var center := rect.get_center()
	var pp := player.global_position
	var scale_px := MAP_SIZE * 0.5 / minimap_range
	draw_rect(rect.grow(3.0), Color(0.05, 0.04, 0.06, 0.75))
	if map_tex != null:
		# Phần ảnh nền quanh người chơi: 1 điểm ảnh = 1 ô (CELL mét)
		var cell: float = world.CELL
		var half: float = world.HALF
		var src_c := Vector2((pp.x + half) / cell, (pp.z + half) / cell)
		var src_r := minimap_range / cell
		draw_texture_rect_region(map_tex, rect, Rect2(src_c - Vector2(src_r, src_r), Vector2(src_r, src_r) * 2.0))
	# Quái: chấm nhỏ (tối đa 160 chấm cho rẻ)
	var drawn := 0
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if drawn > 160:
			break
		if not "is_elite" in e:
			continue   # chum vò phá được cũng nằm trong nhóm enemy
		var d := Vector2(e.global_position.x - pp.x, e.global_position.z - pp.z) * scale_px
		if absf(d.x) > MAP_SIZE * 0.5 or absf(d.y) > MAP_SIZE * 0.5:
			continue
		drawn += 1
		if e.is_boss:
			draw_circle(center + d, 5.0, Color(0.85, 0.4, 1.0))
		elif e.is_elite:
			draw_circle(center + d, 2.6, Color(1.0, 0.55, 0.15))
		else:
			draw_rect(Rect2(center + d - Vector2(1, 1), Vector2(2, 2)), Color(1.0, 0.35, 0.3, 0.85))
	for t: Array in _targets():
		var n: Node3D = t[0]
		if not is_instance_valid(n) or n.is_in_group("boss"):
			continue
		var d := Vector2(n.global_position.x - pp.x, n.global_position.z - pp.z) * scale_px
		d = d.clamp(Vector2.ONE * -MAP_SIZE * 0.5, Vector2.ONE * MAP_SIZE * 0.5)
		draw_circle(center + d, 4.0, t[1])
		draw_arc(center + d, 5.5, 0, TAU, 12, Color(0, 0, 0, 0.6), 1.0)
	# Người chơi: tam giác trắng chỉ hướng đi
	var f: Vector3 = player.get("last_move_dir") if player.get("last_move_dir") != null else Vector3.FORWARD
	var dir := Vector2(f.x, f.z).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.UP
	var side := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([center + dir * 7.0, center - dir * 4.0 + side * 4.5, center - dir * 4.0 - side * 4.5]), Color.WHITE)
	draw_rect(rect.grow(3.0), Color(0.8, 0.65, 0.35, 0.8), false, 1.5)

func _draw_arrows() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var vp := get_viewport_rect().size
	var inner := Rect2(Vector2(MARGIN, MARGIN), vp - Vector2(MARGIN, MARGIN) * 2.0)
	var mid := vp * 0.5
	for t: Array in _targets():
		var n: Node3D = t[0]
		if not is_instance_valid(n):
			continue
		var wp := n.global_position + Vector3(0, 1.0, 0)
		var sp := cam.unproject_position(wp)
		if not cam.is_position_behind(wp) and inner.has_point(sp):
			continue   # đang thấy trên màn hình
		var d := sp - mid
		if cam.is_position_behind(wp):
			d = -d
		if d.length() < 1.0:
			continue
		# Kéo về mép khung trong
		var k := minf(absf(inner.size.x * 0.5 / d.x) if d.x != 0.0 else INF, absf(inner.size.y * 0.5 / d.y) if d.y != 0.0 else INF)
		var pos := mid + d * k
		var dirn := d.normalized()
		var col: Color = t[1]
		var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
		var tip := pos + dirn * 14.0
		var side := Vector2(-dirn.y, dirn.x)
		draw_colored_polygon(PackedVector2Array([tip, pos - dirn * 4.0 + side * 10.0, pos - dirn * 4.0 - side * 10.0]), Color(col.r, col.g, col.b, pulse))
		draw_polyline(PackedVector2Array([tip, pos - dirn * 4.0 + side * 10.0, pos - dirn * 4.0 - side * 10.0, tip]), Color(0, 0, 0, 0.7), 1.5)
		var dist := Vector2(n.global_position.x - player.global_position.x, n.global_position.z - player.global_position.z).length()
		var label := "%s %dm" % [tr(String(t[2])), roundi(dist)]
		var tpos := pos - dirn * 30.0 + Vector2(-font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x * 0.5, 5.0)
		draw_string_outline(font, tpos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.8))
		draw_string(font, tpos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
