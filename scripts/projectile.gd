extends Area3D

@export var speed: float = 20.0
@export var lifetime: float = 2.0

var direction := Vector3.FORWARD
var damage: float = 10.0
var shooter: Node

var paper: Node3D

func _ready() -> void:
	collision_mask = 1 | 4   # thân quái + tường / chướng ngại vật
	body_entered.connect(_on_body_entered)
	# Hình lá bùa giấy vàng có vạch chu sa đỏ (thay quả cầu mặc định của scene)
	var evolved: bool = is_instance_valid(shooter) and shooter.get("talisman_evolved")
	var paper_color := Color(1.0, 0.55, 0.2) if evolved else Color(1.0, 0.88, 0.35)
	$MeshInstance3D.hide()
	paper = Node3D.new()
	add_child(paper)
	var sheet := BoxMesh.new()
	sheet.size = Vector3(0.3, 0.03, 0.46)
	var mi := MeshInstance3D.new()
	mi.mesh = sheet
	mi.material_override = Fx.glow_mat(paper_color, 1.2 if evolved else 0.6)
	paper.add_child(mi)
	var stripe := BoxMesh.new()
	stripe.size = Vector3(0.07, 0.04, 0.34)
	var si := MeshInstance3D.new()
	si.mesh = stripe
	si.material_override = Fx.glow_mat(Color(0.85, 0.08, 0.05), 0.8)
	paper.add_child(si)
	add_child(Fx.glow_sprite(paper_color, 0.9, 1.2))
	Fx.trail(self, paper_color, 0.3, 14)

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	paper.rotation.y += delta * 14.0   # lá bùa xoay vù vù
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("enemy"):
		if is_instance_valid(shooter):
			shooter.deal_damage(body, damage, "talisman")
		else:
			body.take_damage(damage)
		queue_free()
	elif body.is_in_group("breakable"):
		body.break_open()
		queue_free()
	elif body is CollisionObject3D and (body as CollisionObject3D).collision_layer & 4:
		Fx.burst(get_tree().current_scene, global_position, Color(1.0, 0.85, 0.4), 5, 0.1, 3.0, 0.25)
		queue_free()   # lá bùa không bay xuyên tường
