class_name BaseLevel
extends Node2D

@onready var lasso: Lasso = $Lasso
@onready var victory_menu: Control = $CanvasLayer/MarginContainer/victory_menu
@onready var lasso_mode_label: Label = $CanvasLayer/MarginContainer/LassoModeLabel
@export var music: AudioStream
var selected_blocks: Dictionary = {}
var lasso_was_on: bool = false
var place_armed: bool = false

func _ready() -> void:
	LoadSFX.stop_all_loops()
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

	if not SaveManager.visiting():
		SaveManager.swap_out.clear()
	elif SaveManager.swapping():
		for platform in _get_platforms():
			_set_highlight(platform, 0.7)


func _process(_delta: float) -> void:
	if SaveManager.lasso_on != lasso_was_on:
		lasso_was_on = SaveManager.lasso_on
		_show_blocked(lasso_was_on)
		_freeze_player(lasso_was_on)
		_lasso_mode_changed(lasso_was_on)

	if not SaveManager.lasso_on:
		return

	if SaveManager.carried.is_empty():
		if Input.is_action_just_pressed("level_select"):
			LoadSFX.open_menu()
			if not SaveManager.visiting() and not selected_blocks.is_empty():
				_start_swap()
			else:
				_on_lasso_deleted()
				SaveManager.open_level_select_from_level()
		return

	var mouse_position: Vector2 = get_global_mouse_position()
	for item in SaveManager.carried:
		item["block"].global_position = mouse_position + item["offset"]

	if Input.is_action_just_pressed("mouseClick"):
		place_armed = true
	elif place_armed and Input.is_action_just_released("mouseClick"):
		_place_carried()


func _input(event: InputEvent) -> void:
	if not SaveManager.swapping():
		return
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return

	var mouse_position: Vector2 = get_global_mouse_position()
	for platform in _get_platforms():
		if _get_rect(platform).has_point(mouse_position):
			_swap_with(platform)
			return

func _lasso_mode_changed(active: bool) -> void:
	lasso_mode_label.visible = active
	Music.slow_music(active)
	if active:
		LoadSFX.open_lasso()
	else:
		LoadSFX.close_lasso()


func _freeze_player(frozen: bool) -> void:
	var player: Node = get_node_or_null("Player")
	if player:
		player.process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT


func _get_platforms() -> Array:
	return get_tree().get_nodes_in_group("platform").filter(
		func(node): return is_ancestor_of(node) and not node.is_queued_for_deletion()
	)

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


func _get_rect(platform: Node) -> Rect2:
	var collision_shape: CollisionShape2D = platform.get_node_or_null("CollisionShape2D")
	if collision_shape == null or not (collision_shape.shape is RectangleShape2D):
		return Rect2()

	var size: Vector2 = collision_shape.shape.size
	return Rect2(collision_shape.global_position - size / 2.0, size)


func _is_inside(platform: Node, polygon: PackedVector2Array) -> bool:
	var rect: Rect2 = _get_rect(platform)
	if not rect.has_area():
		return false

	var corners: Array = [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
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
		_set_highlight(platform, 0.7)

	if selected_blocks.is_empty():
		lasso.reset_loop()


func _on_lasso_moved(offset: Vector2) -> void:
	for block in selected_blocks:
		block.global_position += offset

func _on_lasso_deleted() -> void:
	_restore_selected_positions()
	_clear_selection()


func _on_lasso_accepted() -> void:
	if SaveManager.visiting():
		if selected_blocks.is_empty():
			return
		_take_selected()
		SaveManager.return_home()
	else:
		_clear_selection()
		SaveManager.save_game()


func _restore_selected_positions() -> void:
	for block in selected_blocks:
		block.global_position = selected_blocks[block]


func _clear_selection() -> void:
	selected_blocks.clear()
	for platform in _get_platforms():
		_set_highlight(platform, 0.0)

func _start_swap() -> void:
	_restore_selected_positions()
	var center: Vector2 = _get_selection_center()
	SaveManager.swap_out.clear()

	for block in selected_blocks:
		var is_spawned: bool = block.is_in_group("spawned")
		var node_path: String = str(get_path_to(block))
		SaveManager.swap_out.append({
			"data": [
				block.scene_file_path,
				block.global_position.x, block.global_position.y,
				block.width, block.height,
				block.get_meta("origin", scene_file_path),
				block.get_meta("origin_name", node_path),
			],
			"path": "" if is_spawned else node_path,
			"offset": block.global_position - center,
		})

	_clear_selection()
	SaveManager.open_level_select_from_level()

func _swap_with(platform: Node2D) -> void:
	var target: Vector2 = platform.global_position

	selected_blocks.clear()
	selected_blocks[platform] = target
	_take_selected()

	SaveManager.finish_swap(self, target)
	SaveManager.return_home()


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
	SaveManager.lasso_on = false
	SaveManager.save_game()

func _on_flag_body_entered(_body: Node2D) -> void:
	LoadSFX.stop_all_loops()
	LoadSFX.victory()
	SaveManager.complete_level()
	victory_menu.visible = true
	get_tree().paused = true
