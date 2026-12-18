class_name Models
extends RefCounted
# Mô hình vũ khí dựng bằng Blender (assets/blender/build_weapons.py), màu nằm trong vertex color.

static var _meshes: Dictionary = {}
static var _mats: Dictionary = {}

static func mesh(kind: String) -> Mesh:
	if not _meshes.has(kind):
		var m: Mesh = null
		var path := "res://assets/models/weapons/%s.glb" % kind
		if ResourceLoader.exists(path):
			var n: Node = (load(path) as PackedScene).instantiate()
			var mis := n.find_children("*", "MeshInstance3D", true, false)
			if not mis.is_empty():
				m = (mis[0] as MeshInstance3D).mesh
			n.free()
		_meshes[kind] = m
	return _meshes[kind]

# Vật liệu dùng chung: tint nhân màu (bản tiến hóa), glow > 0 thì tự phát sáng nhẹ
static func mat(tint: Color = Color.WHITE, glow: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f" % [tint.to_html(), glow]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.albedo_color = tint
		m.roughness = 0.7
		if glow > 0.0:   # vật phát sáng (đèn, giấy, kim khí phép): không chịu bóng tối ban đêm, sáng thêm theo glow
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(tint.r * (0.75 + glow * 0.5), tint.g * (0.75 + glow * 0.5), tint.b * (0.75 + glow * 0.5), 1.0)
		_mats[key] = m
	return _mats[key]

# Tạo MeshInstance3D của một vũ khí (null nếu chưa có file)
# Tên mô hình theo trạng thái tiến hóa ("evo_x" nếu đã tiến hóa và có file, không thì "x")
static func evo(kind: String, evolved: bool) -> String:
	if evolved and mesh("evo_" + kind) != null:
		return "evo_" + kind
	return kind

static func make(kind: String, size: float = 1.0, tint: Color = Color.WHITE, glow: float = 0.0) -> MeshInstance3D:
	var m := mesh(kind)
	if m == null:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat(tint, glow)
	mi.scale = Vector3.ONE * size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
