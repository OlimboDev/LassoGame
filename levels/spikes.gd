extends Node

@onready var restart_menu: Control = $"../CanvasLayer/MarginContainer/restart_menu"

func _ready() -> void:
	for child in get_children():
		if child is Spike:
			child.body_entered.connect(_on_spike_body_entered)

func _on_spike_body_entered(body: Node2D) -> void:
	LoadSFX.stop_all_loops()
	LoadSFX.death()
	PauseHandler.enabled = false
	restart_menu.visible = true
	get_tree().paused = true
