extends Node
# Đêm trôi dần qua 5 canh: chạng vạng (cam tím) -> nửa đêm (tối xanh thẫm) -> gần sáng (hồng nhạt).
# Chỉ đụng ánh trăng (DirectionalLight3D) và độ sáng tổng (adjustment_brightness) nên không giẫm lên sự kiện.
# Canh ba, canh tư quái dữ hơn (main.night_dmg).

static var enabled: bool = true
static var midnight_dmg: float = 0.15   # sát thương quái cộng thêm lúc khuya nhất (F1)

# [mốc 0..1 của trận, màu trăng, độ sáng trăng, độ sáng tổng]
const KEYS := [
	[0.0, Color(1.0, 0.68, 0.5), 1.0, 1.06],
	[0.2, Color(0.8, 0.72, 0.95), 0.9, 1.0],
	[0.5, Color(0.55, 0.65, 1.0), 0.65, 0.88],
	[0.8, Color(0.6, 0.68, 1.0), 0.7, 0.92],
	[1.0, Color(1.0, 0.75, 0.8), 1.05, 1.1],
]
const WATCHES := ["Canh một: chạng vạng", "Canh hai", "Canh ba: nửa đêm", "Canh tư: ma quỷ dữ nhất", "Canh năm: sắp sáng rồi!"]

var main: Node
var last_watch := 0
var lights: Array = []

func _process(_delta: float) -> void:
	if main == null or main.player == null or not enabled:
		return
	var p := clampf(main.elapsed / (main.win_minutes * 60.0), 0.0, 1.0)
	if main.endless:   # Vô tận: kẹt mãi ở canh khuya nhất
		p = 0.65
	var i := 0
	while i < KEYS.size() - 2 and p > KEYS[i + 1][0]:
		i += 1
	var a: Array = KEYS[i]
	var b: Array = KEYS[i + 1]
	var k := smoothstep(a[0], b[0], p)
	var col: Color = (a[1] as Color).lerp(b[1], k)
	var energy := lerpf(a[2], b[2], k)
	var bright := lerpf(a[3], b[3], k)
	if lights.is_empty():   # tìm 1 lần rồi nhớ: find_children trên cả cảnh mỗi khung rất tốn
		lights = main.find_children("*", "DirectionalLight3D", true, false)
	for light: Node in lights:
		if not is_instance_valid(light):
			lights.clear()
			return
		var dl := light as DirectionalLight3D
		dl.light_color = col
		dl.light_energy = 0.85 * energy
		dl.rotation.x = deg_to_rad(lerpf(-25.0, -70.0, sin(p * PI)))   # trăng lên cao lúc nửa đêm
	var we: WorldEnvironment = main.get_node_or_null("NightEnv")
	if we != null and we.environment != null:
		we.environment.adjustment_brightness = bright
	# Canh ba, canh tư: quái dữ hơn
	main.night_dmg = 1.0 + midnight_dmg * clampf(1.0 - absf(p - 0.65) / 0.25, 0.0, 1.0)
	var watch := mini(int(p * 5.0), 4)
	if watch != last_watch and not main.endless:
		last_watch = watch
		main.hud.announce(WATCHES[watch], Color(0.85, 0.8, 1.0))
