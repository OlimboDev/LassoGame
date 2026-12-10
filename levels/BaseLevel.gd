class_name BaseLevel
extends Node2D

@onready var lasso: Lasso = $Lasso
@onready var victory_menu: Control = $CanvasLayer/MarginContainer/victory_menu
@export var music: AudioStream
var selected_blocks: Dictionary = {}
var lasso_was_on: bool = false

func _ready() -> void:
	Music.play_music(music)
	SaveManager.apply_save()
	SaveManager.max_level = maxi(SaveManager.max_level, SaveManager.level_number())
	PauseHandler.enabled = true
	get_tree().paused = false

	if SaveManager.restore_player_pos:
		SaveManager.restore_player_pos = false
		var player: Node2D = get_node_or_null("Player")
		if player:
			player.global_position = SaveManager.home_player_pos

	lasso.loop_closed.connect(_on_lasso_closed)
	lasso.loop_deleted.connect(_on_lasso_deleted)
	lasso.loop_accepted.connect(_on_lasso_accepted)
	lasso.loop_moved.connect(_on_lasso_moved)


func _process(_delta: float) -> void:
	if SaveManager.lasso_on != lasso_was_on:
		lasso_was_on = SaveManager.lasso_on
		_show_blocked(lasso_was_on)
	
	if not SaveManager.lasso_on:
		return

	if SaveManager.carried.is_empty():
		if Input.is_action_just_pressed("level_select"):
			_on_lasso_deleted()
			SaveManager.open_level_select_from_level()
		return

	var mouse_position: Vector2 = get_global_mouse_position()
	for item in SaveManager.carried:
		item["block"].global_position = mouse_position + item["offset"]

	if Input.is_action_just_pressed("paste"):
		_place_carried()

func _get_platforms() -> Array:
	return get_tree().get_nodes_in_group("platform").filter(func(node): return is_ancestor_of(node))

func _show_blocked(active: bool) -> void:
	for node in get_tree().get_nodes_in_group("floor"):
		if is_ancestor_of(node):
			_set_highlight(node, 0.3 if active else 0.0, Color.RED)


func _set_highlight(platform: Node, strength: float, color: Color = Color(0.1, 1.0, 0.2)) -> void:
	for child in platform.get_children():
		if child is NinePatchRect and child.material:
			child.material = child.material.duplicate()
			child.material.set_shader_parameter("blink_color", color)
			child.material.set_shader_parameter("strength", strength)

func _is_inside(platform: Node, polygon: PackedVector2Array) -> bool:
	var collision_shape: CollisionShape2D = platform.get_node_or_null("CollisionShape2D")
	if collision_shape == null or not (collision_shape.shape is RectangleShape2D):
		return false

	var size: Vector2 = collision_shape.shape.size
	var top_left: Vector2 = collision_shape.global_position - size / 2.0
	var bottom_right: Vector2 = top_left + size
	var corners: Array = [
		top_left,
		Vector2(bottom_right.x, top_left.y),
		bottom_right,
		Vector2(top_left.x, bottom_right.y),
	]

	for corner in corners:
		if not Geometry2D.is_point_in_polygon(corner, polygon):
			return false
	return true

func _on_lasso_closed() -> void:
	var polygon: PackedVector2Array = lasso.get_polygon()
	for platform in _get_platforms():
		if not _is_inside(platform, polygon):
			continue

		selected_blocks[platform] = platform.global_position

		for child in platform.get_children():
			if child is NinePatchRect and child.material:
				child.material = child.material.duplicate()
		_set_highlight(platform, 0.7)


func _on_lasso_moved(offset: Vector2) -> void:
	for block in selected_blocks:
		block.global_position += offset

func _on_lasso_deleted() -> void:
	for block in selected_blocks:
		block.global_position = selected_blocks[block]
	_clear_selection()


func _on_lasso_accepted() -> void:
	if SaveManager.visiting():
		if selected_blocks.is_empty():
			return
		_take_selected()
		SaveManager.return_home()
	else:
		_clear_selection()


func _clear_selection() -> void:
	selected_blocks.clear()
	for platform in _get_platforms():
		_set_highlight(platform, 0.0)

func _take_selected() -> void:
	var center: Vector2 = _get_selection_center()

	for block in selected_blocks:
		if not block.has_meta("origin"):
			block.set_meta("origin", scene_file_path)
			block.set_meta("origin_name", str(get_path_to(block)))

		SaveManager.carried.append({"block": block, "offset": block.global_position - center})
		if not block.is_in_group("spawned"):
			SaveManager.mark_removed(str(get_path_to(block)))

		block.get_parent().remove_child(block)
		SaveManager.add_child(block)
		_set_highlight(block, 0.0)

	selected_blocks.clear()
	SaveManager.mark_recomplete(SaveManager.level_number())
	SaveManager.refresh_spawned()


func _get_selection_center() -> Vector2:
	var total: Vector2 = Vector2.ZERO
	for block in selected_blocks:
		total += block.global_position
	return total / selected_blocks.size()

func _place_carried() -> void:
	
	for item in SaveManager.carried:
		var block: Node2D = item["block"]
		var block_position: Vector2 = block.global_position
		SaveManager.remove_child(block)
		add_child(block, true)
		block.global_position = block_position
		block.add_to_group("spawned")

	SaveManager.carried.clear()
	SaveManager.save_game()

func _on_flag_body_entered(_body: Node2D) -> void:
	SaveManager.complete_level()
	victory_menu.visible = true
	get_tree().paused = true
