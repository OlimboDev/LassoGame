@tool
extends StaticBody2D

@export var height: int = 1:
	set(value):
		height = maxi(value, 1)
		if is_node_ready():
			_apply_size()
@export var width: int = 1:
	set(value):
		width = maxi(value, 1)
		if is_node_ready():
			_apply_size()

@export var solid: bool = false:
	set(value):
		solid = value
		if is_node_ready():
			_apply_size()

@export var brick: bool = false:
	set(value):
		brick = value
		if is_node_ready():
			_apply_size()

@onready var shape_node: CollisionShape2D = $CollisionShape2D

@onready var semi_block: NinePatchRect = $Block
@onready var semi_platform: NinePatchRect = $Platform
@onready var semi_ground: NinePatchRect = $Ground

@onready var solid_block: NinePatchRect = $SolidBlock
@onready var solid_platform: NinePatchRect = $SolidPlatform
@onready var solid_ground: NinePatchRect = $SolidGround

func _ready() -> void:
	_apply_size()

func _apply_size() -> void:
	for nine_patch in [semi_block, semi_platform, semi_ground, solid_block, solid_platform, solid_ground]:
		nine_patch.visible = false
		
	var block: NinePatchRect = solid_block if brick else semi_block
	var platform: NinePatchRect = solid_platform if brick else semi_platform
	var ground: NinePatchRect = solid_ground if brick else semi_ground
	var size: Vector2 = Vector2(width * 16, height * 16)

	if height >= 2 and width >= 2:
		ground.visible = true
		ground.size = size
		ground.position = -size / 2
	elif height == 1 and width >= 2:
		platform.visible = true
		platform.size = size
		platform.position = -size / 2
	else:
		block.visible = true
		size = Vector2(16, 16)

	_apply_collision(size)

func _apply_collision(size: Vector2) -> void:
	var new_shape := RectangleShape2D.new()
	new_shape.size = size - Vector2(2, 1)
	shape_node.shape = new_shape
	shape_node.position = Vector2(0, 0.5)
	shape_node.scale = Vector2.ONE
	if solid == true:
		shape_node.one_way_collision = false
	else: 
		shape_node.one_way_collision = true
	
