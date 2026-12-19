extends Node2D

# Garden Gate protecting the sanctuary; damage visuals shift at 66% and 33% HP (6.8).
const PixelSprites := preload("res://scripts/core/pixel_sprites.gd")

var max_hp: int = 10
var hp: int = 10
var is_destroyed: bool = false

var _lane_manager: Node2D = null
var _segment_sprites: Array[Sprite2D] = []
var _flash_timer: float = 0.0
var _kills_tracked: int = 0


func setup(lane_manager: Node2D, config: Dictionary) -> void:
	_lane_manager = lane_manager
	var gate_cfg: Dictionary = config.get("gate", {})
	max_hp = maxi(1, int(gate_cfg.get("max_hp", 10)))
	hp = max_hp
	is_destroyed = false
	_kills_tracked = 0
	_build_segments()
	_refresh_visuals()


func _ready() -> void:
	if not EventBus.zombie_killed.is_connected(_on_zombie_killed):
		EventBus.zombie_killed.connect(_on_zombie_killed)


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		var tint := Color(1.0, 0.55, 0.55) if _flash_timer > 0.0 else Color.WHITE
		for spr in _segment_sprites:
			spr.modulate = tint


func reset() -> void:
	hp = max_hp
	is_destroyed = false
	_flash_timer = 0.0
	_kills_tracked = 0
	_refresh_visuals()


func get_damage_state() -> int:
	var ratio := float(hp) / float(max_hp)
	if ratio > 0.66:
		return 0
	if ratio > 0.33:
		return 1
	return 2


func take_damage(amount: int) -> void:
	if is_destroyed or amount <= 0:
		return
	hp = maxi(0, hp - amount)
	_flash_timer = 0.14
	_refresh_visuals()
	EventBus.gate_damaged.emit(amount)
	if hp <= 0:
		is_destroyed = true
		EventBus.run_ended.emit({
			"reason": "gate_destroyed",
			"kills": _kills_tracked,
			"gate_hp": 0,
		})


func _on_zombie_killed(_zombie: Node) -> void:
	_kills_tracked += 1


func _build_segments() -> void:
	for spr in _segment_sprites:
		if is_instance_valid(spr):
			spr.queue_free()
	_segment_sprites.clear()
	if _lane_manager == null:
		return

	for lane in range(_lane_manager.lane_count):
		var spr := Sprite2D.new()
		spr.centered = true
		spr.position = Vector2(_lane_manager.gate_x, _lane_manager.get_lane_center_y(lane))
		add_child(spr)
		_segment_sprites.append(spr)


func _refresh_visuals() -> void:
	var state := get_damage_state()
	var tex_key := "gate_intact" if state == 0 else ("gate_cracked" if state == 1 else "gate_broken")
	var tex := PixelSprites.get_texture(tex_key)
	for spr in _segment_sprites:
		if is_instance_valid(spr):
			spr.texture = tex
			spr.modulate = Color(1.0, 0.55, 0.55) if _flash_timer > 0.0 else Color.WHITE
