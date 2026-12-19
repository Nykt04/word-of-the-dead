extends Node2D

# Visual seed shot fired along the Guardian's lane per correct keystroke (damage is applied on word completion).
const PixelSprites := preload("res://scripts/core/pixel_sprites.gd")

var speed: float = 560.0
var _target_ref: WeakRef = null
var _target_x: float = 656.0
var _max_x: float = 664.0

@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	_sprite.texture = PixelSprites.get_texture("seed_projectile")


func setup(start_pos: Vector2, target_zombie: Node, p_speed: float, max_x: float = 664.0) -> void:
	position = start_pos
	speed = p_speed
	_max_x = max_x
	if target_zombie != null and is_instance_valid(target_zombie):
		_target_ref = weakref(target_zombie)
		_target_x = target_zombie.position.x
	else:
		_target_x = max_x


func _process(delta: float) -> void:
	if _target_ref != null:
		var z: Node = _target_ref.get_ref()
		if z != null and is_instance_valid(z) and not z.is_dead:
			_target_x = z.position.x

	position.x += speed * delta
	if position.x >= _target_x or position.x >= _max_x:
		if _target_ref != null:
			var z_hit: Node = _target_ref.get_ref()
			if z_hit != null and is_instance_valid(z_hit) and not z_hit.is_dead:
				z_hit.flash_hit()
		queue_free()
