extends Control

# Nền menu: bóng tối viền quanh, trăng mờ, đèn lồng giấy trôi chậm lên trời.

const COUNT := 8
var lanterns: Array = []   # {pos, speed, size, sway, phase}
var t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in COUNT:
		lanterns.append(_new_lantern(true))

func _new_lantern(anywhere: bool) -> Dictionary:
	var s := randf_range(0.5, 1.2)
	var vp := get_viewport_rect().size if is_inside_tree() else Vector2(1152, 648)
	return {
		"pos": Vector2(randf() * vp.x, (randf() * vp.y) if anywhere else vp.y + 40.0),
		"speed": 14.0 + 22.0 * s,
		"size": s,
		"sway": randf_range(8.0, 22.0),
		"phase": randf() * TAU,
	}

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	t += delta
	for i in lanterns.size():
		var l: Dictionary = lanterns[i]
		l["pos"].y -= l["speed"] * delta
		if l["pos"].y < -60.0:
			lanterns[i] = _new_lantern(false)
	queue_redraw()

func _draw() -> void:
	var vp := size
	# Đèn lồng (vẽ từ nhỏ/xa đến to/gần)
	var sorted := lanterns.duplicate()
	sorted.sort_custom(func(a, b): return a["size"] < b["size"])
	for l: Dictionary in sorted:
		var s: float = l["size"]
		var p: Vector2 = l["pos"] + Vector2(sin(t * 0.8 + l["phase"]) * l["sway"], 0.0)
		var flick := 0.85 + 0.15 * sin(t * 7.0 + l["phase"] * 3.0)
		draw_circle(p, 34.0 * s, Color(1.0, 0.55, 0.2, 0.07 * flick))
		draw_circle(p, 20.0 * s, Color(1.0, 0.6, 0.25, 0.12 * flick))
		var body := Rect2(p - Vector2(9, 12) * s, Vector2(18, 24) * s)
		draw_rect(body, Color(0.85, 0.25 * flick + 0.1, 0.1, 0.9))
		draw_rect(Rect2(body.position + Vector2(3, 3) * s, body.size - Vector2(6, 6) * s), Color(1.0, 0.75, 0.35, 0.55 * flick))
		draw_rect(Rect2(p + Vector2(-7, -15) * s, Vector2(14, 3) * s), Color(0.25, 0.1, 0.05))
		draw_rect(Rect2(p + Vector2(-7, 12) * s, Vector2(14, 3) * s), Color(0.25, 0.1, 0.05))
	# Viền tối quanh màn hình
	var edge := Color(0.0, 0.0, 0.02, 0.6)
	var clear := Color(0.0, 0.0, 0.02, 0.0)
	var band := vp.y * 0.28
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(vp.x, 0), Vector2(vp.x, band), Vector2(0, band)]), PackedColorArray([edge, edge, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(0, vp.y - band), Vector2(vp.x, vp.y - band), Vector2(vp.x, vp.y), Vector2(0, vp.y)]), PackedColorArray([clear, clear, edge, edge]))
