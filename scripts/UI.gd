extends CanvasLayer

@onready var health_bar: ProgressBar = $HealthBar
@onready var game_over_label: Label = $GameOverLabel

func _ready() -> void:
	game_over_label.visible = false
	call_deferred("_connect_player")

func _connect_player() -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_node("Health"):
		var hp: Health = player.get_node("Health")
		health_bar.max_value = hp.max_health
		health_bar.value = hp.current_health
		hp.changed.connect(_on_health_changed)
		hp.died.connect(_on_player_died)

func _on_health_changed(current: float, max_hp: float) -> void:
	health_bar.max_value = max_hp
	health_bar.value = current

func _on_player_died() -> void:
	game_over_label.visible = true
