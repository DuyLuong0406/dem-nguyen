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
		var sz := 1.7 if i == 0 else 1.4 - i * 0.04   # thân nhỏ dần về đuôi
		var mi: MeshInstance3D = Models.make("dragon_head" if i == 0 else "dragon_body", sz,
			Color(1.0, 0.85, 0.5) if evolved else Color.WHITE, 0.35)
		mi.top_level = true
		add_child(mi)
		if i == 0:
			mi.add_child(Fx.glow_sprite(Color(1.0, 0.5, 0.15), 1.6, 0.4))
			Fx.trail(mi, Color(1.0, 0.55, 0.2), 0.4, 20)
		elif i % 3 == 0:
			mi.add_child(Fx.glow_sprite(Color(1.0, 0.7, 0.25), 0.9, 0.3))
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
		var ahead := p + Vector3(cos(a + 0.05) * rr, pos.y, sin(a + 0.05) * rr)
		ahead.y = pos.y
		node.global_position = pos
		if ahead.distance_squared_to(pos) > 0.0001:
			node.look_at(ahead, Vector3.UP)   # đầu và đốt thân hướng theo đường bay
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
