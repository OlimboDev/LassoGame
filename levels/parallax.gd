extends Parallax2D

@export var player: Node2D
@export var factor := 0.05
@export var smoothing := 10.0
@export var wind := 0.0

var start_x := 0.0
var current_x := 0.0
var wind_x := 0.0

func _ready() -> void:
	if player:
		start_x = player.global_position.x

func _process(delta: float) -> void:
	var target := 0.0
	if player:
		target = -(player.global_position.x - start_x) * factor
	current_x = lerpf(current_x, target, 1.0 - exp(-smoothing * delta))

	wind_x += wind * delta
	if repeat_size.x > 0.0:
		wind_x = fposmod(wind_x, repeat_size.x)

	scroll_offset.x = current_x + wind_x
