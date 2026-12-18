extends Node3D

# Gương bát quái: các tia sáng quét vòng quanh người, đốt mọi quái nằm trên tia.

var player: Node3D
var weapon_name := "Gương bát quái"
var level := 1
var max_level := 5

var damage := 7.0
var count := 1           # số tia
var length := 5.5
var turn_speed := 1.6    # vòng quay (radian / giây)
var tick := 0.4          # mỗi quái bị đốt tối đa 1 lần mỗi tick
var evolved := false

var angle := 0.0
var beams: Array = []
var mirror: MeshInstance3D
var last_hit: Dictionary = {}   # id quái -> thời điểm bị đốt gần nhất
var clock := 0.0
var built_sig := ""

func _ready() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 0.35
	disc.bottom_radius = 0.35
	disc.height = 0.06
	disc.radial_segments = 8
	mirror = MeshInstance3D.new()
	mirror.mesh = disc
	mirror.material_override = Fx.glow_mat(Color(1.0, 0.9, 0.55), 1.5)
	mirror.position.y = 2.1
	add_child(mirror)

func _rebuild(n: int, len_m: float) -> void:
	for b: Node in beams:
		b.queue_free()
	beams.clear()
	for i in n:
		var box := BoxMesh.new()
		box.size = Vector3(0.16 if not evolved else 0.26, 0.08, len_m)
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.material_override = Fx.glow_mat(Color(1.0, 0.6, 0.2) if evolved else Color(1.0, 0.95, 0.6), 2.5, 0.75, true)
		mi.top_level = true
		add_child(mi)
		beams.append(mi)

func _physics_process(delta: float) -> void:
	clock += delta
	var n := count + int(player.amount_bonus)
	var len_m: float = player.area(length)
	var sig := "%d|%.2f|%s" % [n, len_m, evolved]
	if sig != built_sig:
		built_sig = sig
		_rebuild(n, len_m)
	angle += player.pspeed(turn_speed) * delta
	mirror.rotation.y = angle
	var center: Vector3 = player.global_position
	var dmg: float = damage * player.damage_mult
	var dirs: Array = []
	for i in n:
		var a := angle + TAU * i / n
		var dir := Vector3(sin(a), 0.0, cos(a))
		dirs.append(dir)
		var b: MeshInstance3D = beams[i]
		b.global_position = center + dir * (len_m * 0.5) + Vector3(0, 0.5, 0)
		b.rotation = Vector3(0, a, 0)
		b.scale.x = 1.0 + sin(clock * 20.0 + i) * 0.25   # tia rung nhẹ cho có cảm giác năng lượng
	var half_w: float = player.area(0.6)
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off := e.global_position - center
		off.y = 0.0
		if off.length() > len_m + 0.5:
			continue
		var id := e.get_instance_id()
		if clock - float(last_hit.get(id, -99.0)) < tick:
			continue
		for d: Vector3 in dirs:
			var along := off.dot(d)
			if along > 0.0 and along < len_m and (off - d * along).length() < half_w:
				last_hit[id] = clock
				player.deal_damage(e, dmg, self)
				break
	if last_hit.size() > 400:
		last_hit.clear()

# Tiến hóa: Bát Quái Chiếu Yêu
func evolve() -> void:
	evolved = true
	weapon_name = "Bát Quái Chiếu Yêu"
	count += 2
	damage *= 2.0
	length += 2.0

func upgrade() -> void:
	level += 1
	if level == max_level:   # cấp tối đa: mạnh vọt lên
		count += 1
		damage *= 1.6
		return
	if level % 2 == 0:
		count += 1
	else:
		damage *= 1.3
		length += 0.8

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: thêm 1 tia, sát thương +60%"
	if (level + 1) % 2 == 0:
		return "Thêm 1 tia sáng"
	return "Sát thương +30%, tia dài thêm 0.8m"

func get_stats() -> Array:
	return [
		["Sát thương mỗi lần đốt", "%.1f" % (damage * player.damage_mult)],
		["Số tia", str(count + int(player.amount_bonus))],
		["Độ dài tia", "%.1f m" % player.area(length)],
	]
