extends Node3D

# Rồng giấy: con rồng giấy nhiều đốt bay vòng uốn lượn quanh bạn, đốt nào chạm quái cũng gây sát thương.

var player: Node3D
var weapon_name := "Rồng giấy"
var level := 1
var max_level := 6

var damage := 12.0
var segments := 6
var radius := 3.5
var turn_speed := 1.6
var hit_cd := 0.5
var evolved := false

var t := 0.0
var nodes: Array = []
var last_hit: Dictionary = {}   # enemy -> thời điểm trúng gần nhất

func _ready() -> void:
	_rebuild()

func _rebuild() -> void:
	for n: Node in nodes:
		n.queue_free()
	nodes.clear()
	for i in segments:
		var b := SphereMesh.new()   # đốt thân tròn, nhỏ dần về đuôi
		var s := 0.55 if i == 0 else 0.42 - i * 0.017
		b.radius = s * 0.5
		b.height = s * 0.8
		b.radial_segments = 10
		b.rings = 5
		var mi := MeshInstance3D.new()
		mi.mesh = b
		mi.material_override = Fx.glow_mat(Color(1.0, 0.25, 0.15) if i == 0 else Color(1.0, 0.75, 0.2) if i % 2 == 0 else Color(0.9, 0.2, 0.15), 0.8)
		mi.top_level = true
		add_child(mi)
		if i == 0:
			mi.add_child(Fx.glow_sprite(Color(1.0, 0.5, 0.15), 1.6, 1.2))
			Fx.trail(mi, Color(1.0, 0.55, 0.2), 0.4, 20)
		elif i % 3 == 0:
			mi.add_child(Fx.glow_sprite(Color(1.0, 0.7, 0.25), 0.9, 0.8))
		nodes.append(mi)

func _physics_process(delta: float) -> void:
	t += delta * player.pspeed(turn_speed)
	var p: Vector3 = player.global_position
	var r: float = player.area(radius)
	var dmg: float = damage * player.damage_mult
	var now := Time.get_ticks_msec() / 1000.0
	var enemies := get_tree().get_nodes_in_group("enemy")
	for i in nodes.size():
		var a := t - i * 0.28
		var rr := r * (1.0 + 0.25 * sin(a * 2.3))
		var pos := p + Vector3(cos(a) * rr, 1.0 + 0.3 * sin(a * 3.0), sin(a) * rr)
		var node: MeshInstance3D = nodes[i]
		node.global_position = pos
		for e: Node3D in enemies:
			var off := e.global_position - pos
			off.y = 0.0
			if off.length() < 0.7 * e.size_mult and now - float(last_hit.get(e, -9.0)) > hit_cd:
				last_hit[e] = now
				player.deal_damage(e, dmg, self)
	if last_hit.size() > 400:
		last_hit.clear()

# Tiến hóa: Rồng Thiêng Thăng Long
func evolve() -> void:
	evolved = true
	weapon_name = "Rồng Thiêng Thăng Long"
	segments += 6
	damage *= 1.6
	_rebuild()

func upgrade() -> void:
	level += 1
	if level == max_level:
		segments += 3
		damage *= 1.6
		_rebuild()
		return
	match level:
		2: segments += 2; _rebuild()
		3: damage *= 1.35
		4: radius *= 1.2
		5: turn_speed *= 1.25

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Rồng dài thêm 2 đốt"
		3: return "Sát thương +35%"
		4: return "Bay vòng rộng thêm 20%"
		5: return "Bay nhanh hơn 25%"
	return "TỐI ĐA: thêm 3 đốt, sát thương +60%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi đốt", "%.1f" % (damage * player.damage_mult)],
		["Số đốt", str(segments)],
		["Bán kính bay", "%.1f m" % player.area(radius)],
	]
