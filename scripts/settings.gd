extends RefCounted

# Cài đặt âm lượng và đồ họa. Giá trị lưu trong SaveData.data["settings"].
# Gọi apply(tree) khi vào game và mỗi khi người chơi đổi một mục.

const DEFAULTS := {
	"master": 80, "music": 70, "sfx": 80,     # âm lượng 0-100
	"fullscreen": false,
	"vsync": true,
	"fps": 0,              # 0 = không giới hạn
	"shadows": 0,          # 0 tắt, 1 thấp, 2 cao
	"quality": 1,          # đồ họa: 0 Thấp, 1 Vừa, 2 Cao
	"scale": 100,          # độ phân giải 3D, %
	"particles": true,     # hiệu ứng hạt / vòng sáng
	"shake": true,         # rung màn hình
	"ui_scale": 100,       # cỡ chữ / giao diện, %
	"ink": true,           # nét mực + bảng màu riêng (hậu kỳ)
	"outline": true,       # viền tối quanh quái cho dễ nhìn
	"player_ring": true,   # vòng sáng dưới chân người chơi
}
const FPS_OPTIONS := [0, 30, 60, 120, 144]
const SHADOW_NAMES := ["Tắt", "Thấp", "Cao"]

static func get_value(key: String) -> Variant:
	return SaveData.get_setting(key, DEFAULTS[key])

static func set_value(key: String, value: Variant, tree: SceneTree) -> void:
	SaveData.set_setting(key, value)
	apply(tree)

static func apply(tree: SceneTree) -> void:
	_apply_audio()
	var fullscreen: bool = get_value("fullscreen")
	var want_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var mode := DisplayServer.window_get_mode()
	var is_full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if is_full != fullscreen:
		DisplayServer.window_set_mode(want_mode)
	var vsync: bool = get_value("vsync")
	# MAILBOX: chống xé hình nhưng không khóa FPS theo nhịp màn hình (máy Duy bị kẹt 40 FPS khi dùng vsync thường)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_MAILBOX if vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(get_value("fps"))
	Fx.enabled = get_value("particles")
	Fx.shake_enabled = get_value("shake")
	load("res://scripts/enemy.gd").set_outline(get_value("outline"))
	InkPost.enabled = get_value("ink")
	InkPost.apply()
	load("res://scripts/player.gd").ring_on = get_value("player_ring")
	Fx.trails = int(get_value("quality")) >= 1   # Đồ họa Thấp: tắt vệt đuôi đạn
	Fx.hit_flashes = int(get_value("quality")) >= 1
	if tree == null:
		return
	tree.root.content_scale_factor = clampf(float(get_value("ui_scale")) / 100.0, 0.8, 1.5)
	tree.root.scaling_3d_scale = clampf(float(get_value("scale")) / 100.0, 0.5, 1.0)
	var shadows := int(get_value("shadows"))
	RenderingServer.directional_shadow_atlas_set_size(2048 if shadows == 1 else 4096, true)
	for light: Node in tree.root.find_children("*", "DirectionalLight3D", true, false):
		(light as DirectionalLight3D).shadow_enabled = shadows > 0
	Graphics.apply(tree, int(get_value("quality")))

# Bus Master có sẵn; Music và SFX được tạo nếu chưa có, để sau này gắn âm thanh vào
static func _apply_audio() -> void:
	for bus_name: String in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
	for pair: Array in [["Master", "master"], ["Music", "music"], ["SFX", "sfx"]]:
		var idx := AudioServer.get_bus_index(pair[0])
		var v: float = float(get_value(pair[1])) / 100.0
		AudioServer.set_bus_mute(idx, v <= 0.0)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
