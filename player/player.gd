extends CharacterBody2D


@export var WALK_SPEED: float = 300.0
@export var DECELERATION: float = 2000.0
@export var ACCELERATION: float = 1500.0
@export var SPRINT_SPEED: float = WALK_SPEED * 2

@export_multiline var TUTORIAL_TEXT: String

@onready var state_machine: StateMachine = $StateMachine
@onready var label: Label = $Label

@onready var coyote_timer: Timer = $coyote_timer
var SPEED: float = WALK_SPEED

func _physics_process(_delta: float) -> void:
	if TUTORIAL_TEXT != "" && not SaveManager.is_current_level_completed():
		label.text = _format_tutorial_text(TUTORIAL_TEXT)
	if SaveManager.lasso_on:
		velocity = Vector2.ZERO
	move_and_slide()


func _format_tutorial_text(text: String) -> String:
	for action: StringName in InputMap.get_actions():
		var placeholder: String = "[%s]" % action
		if not text.contains(placeholder):
			continue
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				var keycode: Key = event.keycode
				if keycode == KEY_NONE:
					keycode = DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode)
				text = text.replace(placeholder, OS.get_keycode_string(keycode).to_upper())
				break
	return text
