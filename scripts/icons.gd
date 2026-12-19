class_name Icons
extends RefCounted

# Bộ icon nét mực (assets/icons/<id>.svg, sinh bằng assets/blender/build_icons.py) thay cho emoji.
# Không có file thì trả về null để chỗ gọi dùng lại emoji cũ.

static var _cache := {}

# Tộc hệ / bộ dùng icon của món tiêu biểu thay cho emoji
const TRAIT := {"Lửa": "aura", "Lôi": "lightning", "Bùa chú": "talisman", "Binh khí": "sword", "Thần linh": "seal",
	"Thủy": "holywater", "Mộc": "whip", "Triệu hồi": "paper", "Âm hồn": "soul", "Hộ thân": "armor", "Sát thủ": "crit",
	"Pháp sư": "area", "Phú quý": "greed", "Huyết mạch": "max_hp", "Trấn thủ": "bia_da", "Phong hành": "speed"}

# Hàng icon nhỏ cho danh sách tộc hệ "Lửa, Binh khí"
static func trait_row(names: Array, size: float) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 4)
	for n: String in names:
		var r := rect(TRAIT.get(n.strip_edges().trim_prefix("Bộ "), ""), size)
		if r != null:
			r.tooltip_text = n
			h.add_child(r)
	return h

static func tex(id: String) -> Texture2D:
	for prefix in ["new_", "upgrade_", "evo_"]:
		if id.begins_with(prefix):
			id = id.trim_prefix(prefix)
	if not _cache.has(id):
		var path := "res://assets/icons/%s.svg" % id
		_cache[id] = load(path) if ResourceLoader.exists(path) else null
	return _cache[id]

# Ô hình vuông chứa icon, co giãn giữ tỉ lệ; null nếu không có icon
static func rect(id: String, size: float) -> TextureRect:
	var t := tex(id)
	if t == null:
		return null
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
