class_name SkyLantern
extends Node3D
# Sự kiện "Đèn trời": một chiếc đèn lồng giấy từ từ hạ xuống gần người chơi.
# Chạy tới chạm vào để nhận một phúc lành ngẫu nhiên. Hết giờ thì đèn bay đi mất.

const LIFETIME := 25.0
const PICK_RANGE := 1.8

var player: Node3D
var age := 0.0
var land_y := 1.0
var lantern: Node3D
var marker: Node3D

static func spawn(parent: Node, pos: Vector3) -> void:
	var s := SkyLantern.new()
	parent.add_child(s)
	s.global_position = Vector3(pos.x, 0.0, pos.z)

func _ready() -> void:
	add_to_group("sky_lantern")
	player = get_tree().get_first_node_in_group("player")
	lantern = Node3D.new()
	add_child(lantern)
	var mi := Models.make("lantern", 2.2, Color(1.0, 0.85, 0.5), 0.8)
	if mi != null:
		lantern.add_child(mi)
	lantern.add_child(Fx.glow_sprite(Color(1.0, 0.7, 0.3), 2.6, 0.9))
	lantern.position.y = 14.0
	Fx.trail(lantern, Color(1.0, 0.75, 0.35), 0.2, 6)
	# vòng bùa vàng dưới đất báo chỗ đèn sẽ đáp
	marker = Fx.area(Color(1.0, 0.8, 0.35), 0.7, 0.6)
	marker.scale = Vector3(1.6, 1.0, 1.6)
	marker.position.y = 0.06
	add_child(marker)
	get_tree().call_group("hud", "announce", "✦ ĐÈN TRỜI HẠ XUỐNG! ✦", Color(1.0, 0.8, 0.4))

func _process(delta: float) -> void:
	age += delta
	var descend := clampf(age / 3.5, 0.0, 1.0)
	var bob := sin(age * 2.2) * 0.25
	lantern.position.y = lerpf(14.0, land_y, 1.0 - pow(1.0 - descend, 3.0)) + bob
	lantern.rotation.y += delta * 0.8
	if age > LIFETIME - 3.0:   # sắp hết giờ: bay ngược lên trời
		lantern.position.y += (age - (LIFETIME - 3.0)) * 6.0
		marker.scale = Vector3.ONE * 1.6 * maxf(LIFETIME - age, 0.0) / 3.0
	if age >= LIFETIME:
		queue_free()
		return
	if descend >= 1.0 and player != null and age < LIFETIME - 3.0:
		var d := player.global_position - global_position
		d.y = 0.0
		if d.length() < PICK_RANGE:
			_bless()

func _bless() -> void:
	var scene := get_tree().current_scene
	var p := player
	var roll := randi() % 3
	var text := ""
	match roll:
		0:
			p.heal(p.max_health * 0.3)
			text = "Phúc lành: hồi 30% máu"
		1:
			for g in get_tree().get_nodes_in_group("gem"):
				g.pull = true
			text = "Phúc lành: hút hết ngọc kinh nghiệm"
		2:
			p.add_gold(30)
			text = "Phúc lành: +30 vàng"
	Sound.play(get_tree(), "gem", 0.0)
	Fx.burst(scene, lantern.global_position, Color(1.0, 0.8, 0.4), 30, 0.25, 7.0, 0.8, true)
	Fx.ring(scene, Vector3(global_position.x, 0.06, global_position.z), 4.0, Color(1.0, 0.85, 0.45), 0.5)
	get_tree().call_group("hud", "announce", text, Color(1.0, 0.85, 0.5))
	queue_free()
