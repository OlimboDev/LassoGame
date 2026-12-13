extends Control

@export var last_level: bool = false
@onready var next_button: Button = $PanelContainer/MarginContainer/VBoxContainer/NextButton

func _ready() -> void:
	if last_level:
		next_button.visible = false
	hide()


func _on_restart_button_pressed() -> void:
	get_tree().reload_current_scene()


func _on_exit_button_pressed() -> void:
	get_tree().change_scene_to_file("res://UI/start_menu.tscn")


func _on_next_button_pressed() -> void:
	SaveManager.play_level(SaveManager.level_number() + 1)


func _on_select_button_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://UI/level_select.tscn")
