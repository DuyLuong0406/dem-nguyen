class_name ActiveSkill
extends Node3D

var player: Node3D
var weapon_name := "Kỹ năng"
var action_name := ""
var key_code: Key = KEY_NONE
var key_label := ""
var level := 1
var max_level := 5
var base_cooldown := 10.0
var cooldown_left := 0.0

func _ready() -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
		var ev := InputEventKey.new()
		ev.physical_keycode = key_code
		InputMap.action_add_event(action_name, ev)
	_setup()

func get_cooldown() -> float:
	return base_cooldown * maxf(player.cooldown_mult * player.active_cd_mult, player.MIN_CD_MULT)

func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	_tick(delta)
	if player.is_dead:
		return
	if cooldown_left <= 0.0 and Input.is_action_just_pressed(action_name):
		cooldown_left = get_cooldown()
		Sound.play(get_tree(), "skill")
		_activate()
		player.synergy.on_active_used()

func get_base_stats() -> Array:
	return [
		["Phím", key_label],
		["Hồi chiêu", "%.1f giây" % get_cooldown()],
	]

# Các hàm con sẽ ghi đè
func _setup() -> void:
	pass

func _tick(_delta: float) -> void:
	pass

func _activate() -> void:
	pass
