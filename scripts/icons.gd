class_name Icons
extends RefCounted

# Bộ icon nét mực (assets/icons/<id>.svg, sinh bằng assets/blender/build_icons.py) thay cho emoji.
# Không có file thì trả về null để chỗ gọi dùng lại emoji cũ.

static var _cache := {}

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
