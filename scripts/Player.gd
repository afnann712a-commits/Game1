extends CharacterBody3D

@export var move_speed: float = 6.0
@export var jump_velocity: float = 8.0
@export var gravity: float = 20.0
@export var attack_damage: float = 25.0
@export var attack_range: float = 2.2
@export var attack_cooldown: float = 0.5

var _attack_timer: float = 0.0
var joystick: VirtualJoystick
var camera_rig: Node3D
var health: Health

func _ready() -> void:
	add_to_group("player")
	health = $Health
	camera_rig = get_node_or_null("CameraRig")
	# UI is on a separate CanvasLayer under Main; found at runtime via group.
	call_deferred("_find_joystick")

func _find_joystick() -> void:
	var js = get_tree().get_first_node_in_group("move_joystick")
	if js:
		joystick = js
	var attack_btn = get_tree().get_first_node_in_group("attack_button")
	if attack_btn:
		attack_btn.pressed.connect(_on_attack_pressed)

func _physics_process(delta: float) -> void:
	if health.is_dead():
		return

	_attack_timer = max(0.0, _attack_timer - delta)

	var input_vec := Vector2.ZERO
	if joystick:
		input_vec = joystick.value

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	if input_vec.length() > 0.05:
		# joystick forward (-y) = move away from camera; convert to world space
		var cam_basis := Basis.IDENTITY
		if camera_rig:
			cam_basis = camera_rig.global_transform.basis
		var forward := -cam_basis.z
		forward.y = 0.0
		forward = forward.normalized()
		var right := cam_basis.x
		right.y = 0.0
		right = right.normalized()

		var dir := (right * input_vec.x + forward * -input_vec.y).normalized()
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed

		if dir.length() > 0.01:
			var target_angle := atan2(dir.x, dir.z)
			rotation.y = lerp_angle(rotation.y, target_angle, 12.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * 4.0 * delta)

	move_and_slide()

func _on_attack_pressed() -> void:
	if _attack_timer > 0.0 or health.is_dead():
		return
	_attack_timer = attack_cooldown

	var space_state := get_world_3d().direct_space_state
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		var to_enemy: Vector3 = enemy.global_position - global_position
		if to_enemy.length() <= attack_range:
			var forward := -global_transform.basis.z
			if forward.normalized().dot(to_enemy.normalized()) > 0.3:
				if enemy.has_method("take_damage_from"):
					enemy.take_damage_from(attack_damage)
