class_name Lasso
extends Node2D

signal loop_closed
signal loop_deleted
signal loop_accepted
signal loop_moved(offset: Vector2)

const MIN_POINT_DISTANCE: float = 5.0

@onready var current_line: Line2D = $Line2D

var selected: bool = false
var dragging: bool = false
var previous_mouse_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	current_line.closed = true


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("lassoToggle") and SaveManager.carried.is_empty():
		if SaveManager.visiting():
			SaveManager.return_home()
			return
		_toggle_lasso()

	visible = SaveManager.lasso_on

	if not SaveManager.lasso_on or not SaveManager.carried.is_empty():
		return

	if Input.is_action_just_pressed("cancel"):
		_exit_lasso()
		if SaveManager.visiting():
			SaveManager.return_home()
		return

	if SaveManager.swapping():
		return

	if selected:
		_drag_loop()
	else:
		_draw_loop()

func _confirm() -> void:
	var was_visiting: bool = SaveManager.visiting()
	_reset()
	loop_accepted.emit()
	if not was_visiting:
		_exit_lasso()

func get_polygon() -> PackedVector2Array:
	return current_line.global_transform * current_line.points


func _toggle_lasso() -> void:
	SaveManager.lasso_on = not SaveManager.lasso_on
	if not SaveManager.lasso_on:
		_reset()
		loop_deleted.emit()


func _exit_lasso() -> void:
	SaveManager.lasso_on = false
	visible = false
	_reset()
	loop_deleted.emit()


func _reset() -> void:
	current_line.clear_points()
	selected = false
	dragging = false
	global_position = Vector2.ZERO

func _draw_loop() -> void:
	if Input.is_action_just_pressed("mouseClick"):
		LoadSFX.draw_lasso_start()
		current_line.clear_points()
		current_line.default_color = Color.WHITE

	elif Input.is_action_pressed("mouseClick"):
		var mouse_position: Vector2 = current_line.get_local_mouse_position()
		var point_count: int = current_line.get_point_count()
		var last_point_is_far_enough: bool = (
			point_count == 0
			or current_line.get_point_position(point_count - 1).distance_to(mouse_position) >= MIN_POINT_DISTANCE
		)
		if last_point_is_far_enough:
			current_line.add_point(mouse_position)

	elif Input.is_action_just_released("mouseClick") and current_line.get_point_count() > 2:
		LoadSFX.draw_lasso_stop()
		LoadSFX.lasso_close()
		selected = true
		current_line.default_color = Color.GREEN
		loop_closed.emit()
		if SaveManager.visiting() and selected:
			_confirm()

func _drag_loop() -> void:
	var mouse_position: Vector2 = get_global_mouse_position()

	if Input.is_action_just_pressed("mouseClick"):
		previous_mouse_position = mouse_position
		dragging = Geometry2D.is_point_in_polygon(mouse_position, get_polygon())

	if Input.is_action_just_released("mouseClick") and dragging:
		_confirm()
		return

	if dragging:
		var offset: Vector2 = mouse_position - previous_mouse_position
		global_position += offset
		previous_mouse_position = mouse_position
		loop_moved.emit(offset)

func reset_loop() -> void:
	current_line.default_color = Color.RED
	selected = false
	await get_tree().create_timer(0.1).timeout
	if current_line.default_color == Color.RED:
		_reset()
