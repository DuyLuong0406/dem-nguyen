extends Node3D

# Chùy xích: quả chùy gai buộc xích văng quanh người theo quán tính, chạy càng nhanh chùy càng văng xa,
# đứng yên thì quay vòng sát người. Đập trúng quái thì hất văng ra.

var player: Node3D
var weapon_name := "Chùy xích"
var level := 1
var max_level := 6

var damage := 26.0
var count := 1
var chain_len := 2.8
var spin := 4.5          # rad / giây
var push := 5.0
var evolved := false

var angle := 0.0
var balls: Array = []    # {ball, chain, pos, hit}
const HIT_CD := 0.45

func _physics_process(delta: float) -> void:
	var n: int = count + int(player.amount_bonus)
	while balls.size() < n:
		_add_ball()
	while balls.size() > n:
		var b: Dictionary = balls.pop_back()
		(b["ball"] as Node).queue_free()
		(b["chain"] as Node).queue_free()
	angle += spin * delta
	var p: Vector3 = player.global_position + Vector3(0, 0.8, 0)
	var v: Vector3 = player.velocity
	v.y = 0.0
	var fling := clampf(v.length() / 6.0, 0.0, 1.2)   # chạy nhanh thì xích căng dài hơn
	var dmg: float = damage * player.damage_mult
	var now := Time.get_ticks_msec()
	for i in balls.size():
		var b: Dictionary = balls[i]
		var a := angle + TAU * i / balls.size()
		var L: float = player.area(chain_len) * (0.75 + 0.45 * fling)
		var want := p + Vector3(cos(a), 0, sin(a)) * L - v * 0.12   # văng trễ sau hướng chạy
		b["pos"] = (b["pos"] as Vector3).lerp(want, minf(delta * 20.0, 1.0))
		var ball: Node3D = b["ball"]
		ball.global_position = b["pos"]
		ball.rotation.y += delta * 8.0
		var chain: MeshInstance3D = b["chain"]
		var mid: Vector3 = (p + (b["pos"] as Vector3)) * 0.5
		var span: float = p.distance_to(b["pos"])
		chain.global_position = mid
		chain.scale = Vector3(1, 1, maxf(span, 0.1))
		if span > 0.1:
			chain.look_at(b["pos"], Vector3.UP)
		var hit: Dictionary = b["hit"]
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			var off: Vector3 = e.global_position - ball.global_position
			off.y = 0.0
			if off.length() < (0.95 if not evolved else 1.3) * e.size_mult and now > int(hit.get(e, 0)):
				hit[e] = now + int(HIT_CD * 1000.0)
				player.deal_damage(e, dmg * (1.0 + 0.5 * fling), self)
				Sound.play(get_tree(), "flail", 0.12)
				if is_instance_valid(e):
					var out := e.global_position - p
					out.y = 0.0
					e.knockback(out.normalized() * push)
		if hit.size() > 60:
			hit.clear()

func _add_ball() -> void:
	var ball: Node3D = Models.make(Models.evo("flail", evolved), 1.0, Color(1.0, 0.85, 0.5) if evolved else Color.WHITE, 0.3 if evolved else 0.0)
	if ball == null:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.35
		sm.height = 0.7
		mi.mesh = sm
		ball = mi
	ball.top_level = true
	add_child(ball)
	var chain := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.06, 0.06, 1.0)
	chain.mesh = cm
	chain.material_override = Models.mat(Color(0.45, 0.42, 0.4))
	chain.top_level = true
	add_child(chain)
	balls.append({"ball": ball, "chain": chain, "pos": player.global_position, "hit": {}})

# Tiến hóa: Chùy Sấm Đồng Cổ
func evolve() -> void:
	evolved = true
	weapon_name = "Chùy Sấm Đồng Cổ"
	for b: Dictionary in balls:
		(b["ball"] as Node).queue_free()
		(b["chain"] as Node).queue_free()
	balls.clear()
	count += 1
	damage *= 1.8
	chain_len *= 1.2

func upgrade() -> void:
	level += 1
	if level == max_level:
		count += 1
		damage *= 1.25
		return
	match level:
		2: damage *= 1.3
		3: chain_len *= 1.2
		4: spin *= 1.25
		5: damage *= 1.3

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Sát thương +30%"
		3: return "Xích dài thêm 20%"
		4: return "Quay nhanh hơn 25%"
		5: return "Sát thương +30%"
	return "TỐI ĐA: thêm 1 quả chùy, sát thương +25%"

func get_stats() -> Array:
	return [
		["Sát thương", "%.1f (chạy nhanh tới x1.6)" % (damage * player.damage_mult)],
		["Số chùy", str(count + int(player.amount_bonus))],
		["Dài xích", "%.1f m" % player.area(chain_len)],
	]
