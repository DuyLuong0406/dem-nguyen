class_name UiStyle
extends RefCounted

# Phong cách giao diện "sơn mài - giấy dó - mực tàu": mọi khung, nút, thanh đều vẽ bằng code
# (ảnh tạo một lần rồi dùng lại), không cần file ảnh ngoài.

const GOLD := Color(1.0, 0.82, 0.4)
const INK := Color(0.16, 0.08, 0.05)
const PAPER := Color(0.93, 0.86, 0.68)
const LACQUER := Color(0.13, 0.06, 0.045)
const RED := Color(0.62, 0.12, 0.08)

static var font_body: Font
static var font_bold: Font
static var font_title: Font
static var font_hand: Font
static var _cache: Dictionary = {}

static func fonts() -> void:
	if font_body != null:
		return
	font_body = _load_font("res://fonts/BeVietnamPro-Regular.ttf")
	font_bold = _load_font("res://fonts/BeVietnamPro-Bold.ttf")
	font_hand = _load_font("res://fonts/Pangolin-Regular.ttf")   # chữ viết tay cho nút (có tiếng Việt, tiếng Nga)
	font_title = _load_font("res://fonts/DancingScript.ttf", 700)
	var base: Variant = font_title.base_font if font_title is FontVariation else font_title
	if base is FontFile and font_hand is FontFile:   # tiêu đề tiếng Nga thiếu chữ thì mượn nét viết tay thay vì font hệ thống
		(base as FontFile).fallbacks = [font_hand]
	if font_hand != null and font_hand != ThemeDB.fallback_font:
		font_title.fallbacks = [font_hand]

static func _load_font(path: String, weight: int = 0) -> Font:
	if not ResourceLoader.exists(path):
		return ThemeDB.fallback_font
	var f: FontFile = load(path)
	if weight == 0:
		return f
	var v := FontVariation.new()
	v.base_font = f
	v.variation_opentype = {"wght": weight}
	return v

# Chữ tiêu đề kiểu bút lông
static func title(label: Label, size: int, color: Color = GOLD) -> void:
	fonts()
	# Tiếng Nga: chữ bút lông không có chữ Kirin, dùng chữ viết tay cho đồng bộ
	label.add_theme_font_override("font", font_hand if TranslationServer.get_locale() == "ru" else font_title)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.03, 0.02))
	label.add_theme_constant_override("outline_size", maxi(4, int(size / 6.0)))

# ---------- Ảnh tạo bằng code ----------

static func _grain(img: Image, base: Color, amount: float, seed_v: int) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed_v
	noise.frequency = 0.09
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			var n := noise.get_noise_2d(x, y * 3.0) * 0.6 + randf_range(-0.5, 0.5) * 0.4
			img.set_pixel(x, y, Color(base.r + n * amount, base.g + n * amount * 0.8, base.b + n * amount * 0.6, base.a))

# Nét viền vẽ tay: lượn nhẹ ±1px, dày mỏng và đậm nhạt theo nét cọ, góc chồm qua nhau như nét bút thật
static func _rect_line(img: Image, inset: int, color: Color, thick: int = 1) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var sd := float((inset * 7 + thick * 13 + int(color.r * 97.0) + w) % 31)
	for edge in 4:
		var horiz := edge < 2
		var length := w if horiz else h
		var ph := sd + edge * 1.7
		for k in range(maxi(inset - 2, 0), mini(length - inset + 2, length)):
			var off := roundi(sin(k * 0.23 + ph) * 0.7 + sin(k * 0.071 + ph * 2.0) * 0.6)
			var a := color.a * clampf(0.72 + 0.28 * sin(k * 0.37 + ph * 3.0) + 0.15 * sin(k * 1.3 + ph), 0.35, 1.0)
			var tk := thick + (1 if sin(k * 0.13 + ph) > 0.75 else 0)
			for t in tk:
				var i := inset + t + (off if inset > 0 else maxi(off, 0))
				var px: Vector2i
				match edge:
					0: px = Vector2i(k, i)
					1: px = Vector2i(k, h - 1 - i)
					2: px = Vector2i(i, k)
					_: px = Vector2i(w - 1 - i, k)
				if px.x < 0 or px.y < 0 or px.x >= w or px.y >= h:
					continue
				var under := img.get_pixelv(px)
				img.set_pixelv(px, under.blend(Color(color, a)) if inset > 0 else Color(color, maxf(a, under.a)))

# Hoa văn góc: móc mây nhỏ ở 4 góc
static func _corners(img: Image, color: Color, inset: int) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var pts: Array[Vector2i] = []
	for i in 7:
		pts.append(Vector2i(inset + i, inset + 3))
		pts.append(Vector2i(inset + 3, inset + i))
	for i in 3:
		pts.append(Vector2i(inset + 5 + i, inset + 5))
		pts.append(Vector2i(inset + 5, inset + 5 + i))
	pts.append(Vector2i(inset + 1, inset + 1))
	for p: Vector2i in pts:
		for c: Vector2i in [p, Vector2i(w - 1 - p.x, p.y), Vector2i(p.x, h - 1 - p.y), Vector2i(w - 1 - p.x, h - 1 - p.y)]:
			if c.x >= 0 and c.y >= 0 and c.x < w and c.y < h:
				img.set_pixel(c.x, c.y, color)

static func _tex(key: String, size: Vector2i, base: Color, grain: float, lines: Array, corner: Color, round_r: int = 0) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	_grain(img, base, grain, key.hash())
	for l: Array in lines:
		_rect_line(img, l[0], l[1], l[2] if l.size() > 2 else 1)
	if corner.a > 0.0:
		_corners(img, corner, 3)
	if round_r > 0:   # bo góc bằng cách xóa điểm ảnh ngoài cung tròn
		for y in round_r:
			for x in round_r:
				if Vector2(x, y).distance_to(Vector2(round_r, round_r)) > round_r:
					for c: Vector2i in [Vector2i(x, y), Vector2i(size.x - 1 - x, y), Vector2i(x, size.y - 1 - y), Vector2i(size.x - 1 - x, size.y - 1 - y)]:
						img.set_pixel(c.x, c.y, Color(0, 0, 0, 0))
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t

static func _sb(tex: Texture2D, margin: int, content: int) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.texture_margin_left = margin
	s.texture_margin_right = margin
	s.texture_margin_top = margin
	s.texture_margin_bottom = margin
	s.set_content_margin_all(content)
	return s

# Khung sơn mài tối, viền vàng kép, góc hoa văn mây
static func panel(content: int = 12) -> StyleBoxTexture:
	var t := _tex("panel", Vector2i(64, 64), Color(LACQUER, 0.94), 0.05,
		[[0, Color(0.05, 0.02, 0.01, 0.95), 1], [3, Color(GOLD, 0.85)], [5, Color(GOLD, 0.35)]], GOLD, 3)
	return _sb(t, 16, content)

# Giấy dó (lá bùa, thẻ lên cấp)
static func paper(border: Color = RED, content: int = 12) -> StyleBoxTexture:
	var key := "paper_%s" % border.to_html()
	var t := _tex(key, Vector2i(64, 64), PAPER, 0.07,
		[[0, Color(0.35, 0.22, 0.1), 1], [3, border, 2], [6, Color(border, 0.4)]], Color(border, 0.9), 2)
	return _sb(t, 16, content)

# Thẻ sơn mài viền màu riêng (nhân vật, bộ sưu tập, thành tích)
static func card(color: Color, content: int = 10) -> StyleBoxTexture:
	var key := "card_%s" % color.to_html()
	var t := _tex(key, Vector2i(48, 48), Color(0.16, 0.07, 0.05, 0.95), 0.05,
		[[0, Color(0.04, 0.01, 0.0, 0.95), 1], [2, color, 2], [5, Color(color, 0.3)]], color, 3)
	return _sb(t, 12, content)

# Nút sơn mài đỏ
static func button(state: String = "normal") -> StyleBoxTexture:
	var base := RED
	var line := Color(GOLD, 0.8)
	match state:
		"hover": base = Color(0.78, 0.2, 0.12); line = GOLD
		"pressed": base = Color(0.4, 0.07, 0.05); line = GOLD
		"disabled": base = Color(0.25, 0.17, 0.15); line = Color(0.55, 0.5, 0.45, 0.6)
	var t := _tex("btn_" + state, Vector2i(48, 48), base, 0.06,
		[[0, Color(0.12, 0.03, 0.02), 1], [2, line, 1], [4, Color(line, 0.25)]], Color(0, 0, 0, 0), 4)
	var s := _sb(t, 10, 12)
	s.content_margin_top = 9
	s.content_margin_bottom = 9
	return s

# Ô đồ: con dấu triện
static func seal(color: Color, filled: bool) -> StyleBoxTexture:
	var key := "seal_%s_%s" % [color.to_html(), filled]
	var base := Color(0.3, 0.05, 0.04, 0.9) if filled else Color(0.08, 0.04, 0.03, 0.55)
	var t := _tex(key, Vector2i(32, 32), base, 0.05,
		[[0, Color(color, 0.95 if filled else 0.3), 2]], Color(0, 0, 0, 0), 3)
	var s := _sb(t, 6, 2)
	return s

# Thanh máu / kinh nghiệm: khung mực + lõi màu có vân
static func bar_bg() -> StyleBoxTexture:
	var t := _tex("bar_bg", Vector2i(32, 16), Color(0.05, 0.02, 0.02, 0.8), 0.03,
		[[0, Color(GOLD, 0.6)]], Color(0, 0, 0, 0), 2)
	return _sb(t, 4, 0)

static func bar_fill(color: Color) -> StyleBoxTexture:
	var key := "bar_%s" % color.to_html()
	if not _cache.has(key):
		var img := Image.create(32, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			var k := 1.25 - float(y) / 16.0 * 0.55   # sáng trên, tối dưới như sơn bóng
			for x in 32:
				img.set_pixel(x, y, Color(color.r * k, color.g * k, color.b * k, 1.0))
		for x in 32:
			img.set_pixel(x, 2, Color(1, 1, 1, 0.35))
		_cache[key] = ImageTexture.create_from_image(img)
	var s := _sb(_cache[key], 3, 0)
	s.expand_margin_top = -1
	s.expand_margin_bottom = -1
	return s

# Theme chung cho HUD và menu
# ---------- Bộ quy tắc chung (Phần A) ----------
# 3 mức nhấn: Primary = triện đỏ (chỉ nút quan trọng nhất), Button thường = chữ mực có nét gạch,
# "Quiet" = chữ mờ cho việc ít dùng. Nền trang: "sheet" mực loang, không viền vàng.
const TEXT := Color(0.96, 0.92, 0.84)
const TEXT_MUTED := Color(0.96, 0.92, 0.84, 0.6)
const INK_LINE := Color(0.82, 0.18, 0.12)

static func ink_button(state: String) -> StyleBox:
	var line := Color(1, 0.95, 0.85, 0.14)
	var bg := Color(1, 1, 1, 0.0)
	match state:
		"hover", "focus":
			bg = Color(1.0, 0.75, 0.45, 0.07)
			line = INK_LINE
		"pressed":
			bg = Color(0.8, 0.2, 0.1, 0.18)
			line = INK_LINE
		"disabled":
			line = Color(1, 1, 1, 0.05)
	var key := "inkbtn_" + state
	if not _cache.has(key):   # nền trong, gạch chân bằng một nét cọ đầu to đuôi nhọn
		var w := 96
		var h := 32
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		img.fill(bg)
		for x in range(2, w - 2):
			var k := float(x) / w
			var tk := 1.0 + 2.2 * sin(k * PI) * (1.0 - k * 0.5)
			var yc := h - 4.0 + sin(x * 0.17) * 0.6
			for y in range(int(yc - tk * 0.5), int(yc + tk * 0.5) + 1):
				if y >= 0 and y < h:
					img.set_pixel(x, y, Color(line, line.a * clampf(0.8 + 0.2 * sin(x * 0.9), 0.5, 1.0)))
		_cache[key] = ImageTexture.create_from_image(img)
	var s := StyleBoxTexture.new()
	s.texture = _cache[key]
	s.texture_margin_left = 12
	s.texture_margin_right = 12
	s.texture_margin_bottom = 8
	s.texture_margin_top = 4
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	return s

# Ô / thẻ chọn được (cửa hàng, nhân vật): nền mực trong, viền vẽ tay; chọn thì viền son
static func tile(state: String) -> StyleBox:
	var bg := Color(0.05, 0.04, 0.05, 0.55)
	var line := Color(1, 0.95, 0.85, 0.16)
	var thick := 1
	match state:
		"hover", "focus":
			bg = Color(0.2, 0.1, 0.06, 0.7)
			line = Color(1.0, 0.75, 0.45, 0.55)
		"pressed":
			bg = Color(0.32, 0.07, 0.05, 0.8)
			line = INK_LINE
			thick = 2
		"disabled":
			bg = Color(0.05, 0.04, 0.05, 0.35)
	var t := _tex("tile_" + state, Vector2i(72, 48), bg, 0.03, [[1, line, thick]], Color(0, 0, 0, 0), 3)
	var sb := _sb(t, 8, 8)
	return sb

static func tile_flat(state: String) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.04, 0.05, 0.55)
	s.set_corner_radius_all(4)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.set_border_width_all(1)
	s.border_color = Color(1, 0.95, 0.85, 0.08)
	match state:
		"hover", "focus":
			s.bg_color = Color(0.2, 0.1, 0.06, 0.7)
			s.border_color = Color(1.0, 0.75, 0.45, 0.4)
		"pressed":
			s.bg_color = Color(0.32, 0.07, 0.05, 0.8)
			s.set_border_width_all(2)
			s.border_color = INK_LINE
		"disabled":
			s.bg_color = Color(0.05, 0.04, 0.05, 0.35)
	return s

# Trang menu dạng cuộn: mực loang đậm, mép phải là trục cuộn gỗ
static var _sheet_tex: ImageTexture
static var _sheet_tex_flip: ImageTexture

# Tấm giấy dó nhuộm mực: vân mực loang, mép phải xé răng cưa có nét cọ nâu, thay cho hộp phẳng viền thẳng
static func sheet(flip: bool = false) -> StyleBox:
	if _sheet_tex == null:
		var w := 256
		var h := 512
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		var n := FastNoiseLite.new()
		n.seed = 7
		n.frequency = 0.012
		n.fractal_octaves = 4
		var fib := FastNoiseLite.new()   # sợi giấy: nhiễu dãn dọc
		fib.seed = 3
		fib.frequency = 0.09
		for y in h:
			var edge_j := n.get_noise_1d(y * 3.0) * 7.0 + n.get_noise_1d(y * 17.0) * 3.0
			for x in w:
				var wash := n.get_noise_2d(x, y) * 0.5 + 0.5
				var fiber := fib.get_noise_2d(x * 0.15, y * 1.6) * 0.5 + 0.5
				var c := Color(0.05, 0.04, 0.055).lerp(Color(0.1, 0.07, 0.07), wash * 0.8 + fiber * 0.15)
				var a := 0.94
				var d := float(w - x) - (18.0 + edge_j)   # khoảng cách tới mép xé
				if d < 0.0:
					a = 0.0
				elif d < 6.0:   # nét cọ nâu đỏ dọc mép
					c = Color(0.42, 0.18, 0.08).lerp(Color(0.25, 0.1, 0.05), fiber)
					a = clampf(d / 1.5, 0.0, 1.0) * (0.75 + fiber * 0.25)
				elif d < 14.0:   # bóng mờ sát mép
					c = c.darkened(0.35 * (1.0 - (d - 6.0) / 8.0))
				img.set_pixel(x, y, Color(c, a))
		_sheet_tex = ImageTexture.create_from_image(img)
		img.flip_x()   # bản lật cho trang áp mép phải
		_sheet_tex_flip = ImageTexture.create_from_image(img)
	var s := StyleBoxTexture.new()
	s.texture = _sheet_tex_flip if flip else _sheet_tex
	if flip:
		s.texture_margin_left = 40
	else:
		s.texture_margin_right = 40
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.content_margin_left = 56
	s.content_margin_right = 44
	s.content_margin_top = 34
	s.content_margin_bottom = 30
	return s

static func primary(b: Button) -> Button:
	b.theme_type_variation = "Primary"
	return b

static func quiet(b: Button) -> Button:
	b.theme_type_variation = "Quiet"
	return b

# Bảng mực trong (thay khung sơn mài viền vàng): nền tối mờ, viền ấm rất nhạt
static func ink_panel(content: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.04, 0.055, 0.9)
	s.set_border_width_all(1)
	s.border_color = Color(1, 0.9, 0.75, 0.1)
	s.set_corner_radius_all(6)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 10
	s.content_margin_left = content + 4
	s.content_margin_right = content + 4
	s.content_margin_top = content
	s.content_margin_bottom = content
	return s

# Nét cọ: thanh có hai đầu xơ như vệt mực quét (dùng cho thanh máu, máu boss)
static func _brush_img(color: Color, key: String, alpha: float) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var w := 128
	var h := 24
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var top := PackedFloat32Array()
	var bot := PackedFloat32Array()
	for x in w:   # mép trên / dưới hơi gợn
		top.append(3.0 + sin(x * 0.21) * 1.2 + rng.randf() * 1.2)
		bot.append(h - 3.0 - sin(x * 0.17 + 1.0) * 1.2 - rng.randf() * 1.2)
	for y in h:
		for x in w:
			var a := 1.0 if y >= top[x] and y <= bot[x] else 0.0
			var edge := minf(x, w - 1 - x)   # hai đầu xơ: thưa dần
			if edge < 14:
				a *= 1.0 if rng.randf() < float(edge) / 14.0 + 0.25 else 0.0
			var k := 1.2 - float(y) / h * 0.5
			var streak := 0.9 + 0.1 * sin(y * 2.3 + x * 0.05)   # vệt sợi lông cọ
			img.set_pixel(x, y, Color(color.r * k * streak, color.g * k * streak, color.b * k * streak, a * alpha))
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t

static func brush_fill(color: Color) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = _brush_img(color, "brush_%s" % color.to_html(), 1.0)
	s.texture_margin_left = 14
	s.texture_margin_right = 14
	s.texture_margin_top = 4
	s.texture_margin_bottom = 4
	return s

static func brush_bg() -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = _brush_img(Color(0.12, 0.08, 0.08), "brush_bg", 0.75)
	s.texture_margin_left = 14
	s.texture_margin_right = 14
	s.texture_margin_top = 4
	s.texture_margin_bottom = 4
	return s

# Hình tròn (vầng trăng, ô kỹ năng)
static func disc(color: Color, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(999)
	s.set_border_width_all(bw)
	s.border_color = border
	s.anti_aliasing = true
	return s

# Ảnh hình tròn đặc (dùng cho vòng hồi chiêu TextureProgressBar)
static func circle_tex(size: int, color: Color) -> ImageTexture:
	var key := "circle_%d_%s" % [size, color.to_html()]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := (size - 1) / 2.0
	for y in size:
		for x in size:
			var d := Vector2(x - c, y - c).length()
			img.set_pixel(x, y, Color(color, color.a * clampf(c - d, 0.0, 1.0)))
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t

static func build_theme() -> Theme:
	fonts()
	var t := Theme.new()
	t.default_font = font_body
	t.default_font_size = 17
	t.set_color("font_outline_color", "Label", Color(0.08, 0.03, 0.02))
	t.set_constant("outline_size", "Label", 5)
	t.set_color("font_color", "Label", Color(1.0, 0.96, 0.88))

	t.set_stylebox("panel", "PanelContainer", ink_panel())
	t.set_stylebox("panel", "Panel", ink_panel())
	t.set_stylebox("panel", "TooltipPanel", ink_panel(8))

	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		t.set_stylebox(st, "Button", ink_button(st))
		t.set_stylebox(st, "OptionButton", ink_button(st))
		t.set_stylebox(st, "Primary", button("hover" if st == "focus" else st))
		t.set_stylebox(st, "Quiet", ink_button(st))
	t.set_type_variation("Primary", "Button")
	t.set_type_variation("Quiet", "Button")
	t.set_font_size("font_size", "Primary", 19)
	t.set_color("font_color", "Quiet", TEXT_MUTED)
	t.set_font_size("font_size", "Quiet", 15)
	t.set_font("font", "Button", font_hand)
	t.set_font_size("font_size", "Button", 18)
	t.set_font("font", "OptionButton", font_hand)
	t.set_color("font_color", "Button", Color(1.0, 0.93, 0.8))
	t.set_color("font_hover_color", "Button", Color(1.0, 0.95, 0.7))
	t.set_color("font_focus_color", "Button", Color(1.0, 0.95, 0.7))
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color(0.65, 0.6, 0.55))
	t.set_color("font_outline_color", "Button", Color(0.15, 0.02, 0.01))
	t.set_constant("outline_size", "Button", 4)

	t.set_stylebox("background", "ProgressBar", bar_bg())
	t.set_stylebox("fill", "ProgressBar", bar_fill(GOLD))
	return t
