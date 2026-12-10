@tool
class_name Spike
extends Area2D

@export var spike_count: int = 1:
	set(value):
		spike_count = maxi(value, 1)
		if is_node_ready():
			_apply_spikes()
			
@export_range(0, 360) var spike_rotation: int = 0:
	set(value):
		spike_rotation = clampf(value, 0, 360)
		if is_node_ready():
			_rotate_spikes()
			
@onready var spike: Area2D = $"."

@onready var sprite: Sprite2D = $Sprite
@onready var hitbox: CollisionShape2D = $Hitbox

const OFFSET: int = 40

func _ready() -> void:
	_apply_spikes()
	_rotate_spikes()

func _apply_spikes() -> void:
	for child in get_children():
		if child != sprite and child != hitbox:
			child.queue_free()

	for i in range(1, spike_count):
		
		var new_sprite: Sprite2D = sprite.duplicate()
		new_sprite.position.x = OFFSET * i
		add_child(new_sprite)

		var new_hitbox: CollisionShape2D = hitbox.duplicate()
		new_hitbox.position.x = OFFSET * i
		add_child(new_hitbox)

func _rotate_spikes() -> void:
	spike.rotation_degrees = spike_rotation
