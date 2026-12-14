extends CharacterBody3D

@export var move_speed: float = 3.2
@export var gravity: float = 20.0
@export var detect_range: float = 14.0
@export var attack_range: float = 1.8
@export var attack_damage: float = 10.0
@export var attack_cooldown: float = 1.2

enum State { IDLE, CHASE, ATTACK, DEAD }

var state: State = State.IDLE
var _attack_timer: float = 0.0
var health: Health
var _player: Node3D = null

func _ready() -> void:
	add_to_group("enemies")
	health = $Health
	health.died.connect(_on_died)

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	_attack_timer = max(0.0, _attack_timer - delta)

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")

	if _player:
		var dist := global_position.distance_to(_player.global_position)
		if dist <= attack_range:
			state = State.ATTACK
		elif dist <= detect_range:
			state = State.CHASE
		else:
			state = State.IDLE

	match state:
		State.CHASE:
			_chase(delta)
		State.ATTACK:
			velocity.x = 0.0
			velocity.z = 0.0
			_try_attack()
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, move_speed * 4.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, move_speed * 4.0 * delta)

	move_and_slide()

func _chase(delta: float) -> void:
	var dir: Vector3 = (_player.global_position - global_position)
	dir.y = 0.0
	dir = dir.normalized()
	velocity.x = dir.x * move_speed
	velocity.z = dir.z * move_speed
	if dir.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 8.0 * delta)

func _try_attack() -> void:
	if _attack_timer > 0.0:
		return
	_attack_timer = attack_cooldown
	if _player and _player.has_node("Health"):
		_player.get_node("Health").take_damage(attack_damage)

func take_damage_from(amount: float) -> void:
	health.take_damage(amount)

func _on_died() -> void:
	state = State.DEAD
	set_physics_process(false)
	var col := get_node_or_null("CollisionShape3D")
	if col:
		col.disabled = true
	# simple death feedback: sink and fade out, then free
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y - 2.0, 1.2)
	tw.tween_callback(queue_free)
