extends Control
class_name VirtualJoystick

## Simple draggable touch joystick. output is `value`, a Vector2 in [-1,1] per axis.

@export var radius: float = 80.0

var value: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _origin: Vector2 = Vector2.ZERO

@onready var base: Control = $Base
@onready var knob: Control = $Base/Knob

func _ready() -> void:
	base.pivot_offset = base.size * 0.5
	knob.pivot_offset = knob.size * 0.5

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			_origin = event.position
			base.position = _origin - base.size * 0.5
			knob.position = base.position + base.size * 0.5 - knob.size * 0.5
			base.visible = true
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			value = Vector2.ZERO
			knob.position = base.position + base.size * 0.5 - knob.size * 0.5
			base.visible = false
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var offset: Vector2 = event.position - _origin
		var clamped: Vector2 = offset.limit_length(radius)
		value = clamped / radius
		knob.position = base.position + base.size * 0.5 - knob.size * 0.5 + clamped
