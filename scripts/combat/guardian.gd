extends Node2D

# Pod Sprout Guardian: hops between lanes (0.08s tween), spits seeds on correct keys, wilts on typos.
const PixelSprites := preload("res://scripts/core/pixel_sprites.gd")
const SeedProjectileScene := preload("res://scenes/player/seed_projectile.tscn")

var current_lane: int = 2
var hop_duration: float = 0.08
var seed_speed: float = 560.0

var _lane_manager: Node2D = null
var _projectile_container: Node = null
var _locked_zombie_ref: WeakRef = null
var _hop_tween: Tween = null
var _recoil_tween: Tween = null
var _wilt_duration: float = 0.0
var _wilt_remaining: float = 0.0
var _shiver_phase: float = 0.0

@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	_sprite.texture = PixelSprites.get_texture("guardian_sprout")
	EventBus.word_started.connect(_on_word_started)
	EventBus.key_correct.connect(_on_key_correct)
	EventBus.wilt_started.connect(_on_wilt_started)
	EventBus.wilt_ended.connect(_on_wilt_ended)
	EventBus.lock_cleared.connect(_on_lock_cleared)


func setup(lane_manager: Node2D, projectile_container: Node, config: Dictionary) -> void:
	_lane_manager = lane_manager
	_projectile_container = projectile_container
	var g_cfg: Dictionary = config.get("guardian", {})
	hop_duration = float(g_cfg.get("hop_duration", 0.08))
	seed_speed = float(g_cfg.get("seed_speed", 560.0))
	reset()


func reset() -> void:
	_kill_tweens()
	_locked_zombie_ref = null
	_wilt_duration = 0.0
	_wilt_remaining = 0.0
	_shiver_phase = 0.0
	if _lane_manager != null:
		current_lane = _lane_manager.lane_count / 2
		position = Vector2(_lane_manager.guardian_x, _lane_manager.get_lane_center_y(current_lane))
	if is_node_ready():
		_sprite.texture = PixelSprites.get_texture("guardian_sprout")
		_sprite.position = Vector2.ZERO
		_sprite.scale = Vector2.ONE
		_sprite.modulate = Color.WHITE
	queue_redraw()


func hop_to_lane(lane: int) -> void:
	if _lane_manager == null or not _lane_manager.is_valid_lane(lane):
		return
	current_lane = lane
	var target_y: float = _lane_manager.get_lane_center_y(lane)
	if is_equal_approx(position.y, target_y):
		return
	if _hop_tween != null and _hop_tween.is_valid():
		_hop_tween.kill()
	_hop_tween = create_tween()
	_hop_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hop_tween.tween_property(self, "position:y", target_y, hop_duration)


func _on_word_started(zombie: Node) -> void:
	if zombie != null and is_instance_valid(zombie) and "lane" in zombie:
		_locked_zombie_ref = weakref(zombie)
		hop_to_lane(int(zombie.lane))


func _on_lock_cleared() -> void:
	_locked_zombie_ref = null


func _on_key_correct(_ch: String) -> void:
	var target: Node = _locked_zombie_ref.get_ref() if _locked_zombie_ref != null else null
	if target != null and is_instance_valid(target) and "lane" in target:
		hop_to_lane(int(target.lane))
	_fire_seed(target)


func _on_wilt_started(duration: float) -> void:
	_wilt_duration = maxf(0.05, duration)
	_wilt_remaining = _wilt_duration
	_shiver_phase = 0.0
	if is_node_ready():
		_sprite.texture = PixelSprites.get_texture("guardian_wilted")
		_sprite.modulate = Color("#d8c8c0")
	queue_redraw()


func _on_wilt_ended() -> void:
	_wilt_remaining = 0.0
	_wilt_duration = 0.0
	if is_node_ready():
		_sprite.texture = PixelSprites.get_texture("guardian_sprout")
		_sprite.position = Vector2.ZERO
		_sprite.modulate = Color.WHITE
	queue_redraw()


func _fire_seed(target: Node) -> void:
	if _projectile_container == null or _lane_manager == null:
		return
	var proj: Node2D = SeedProjectileScene.instantiate()
	var lane_y: float = _lane_manager.get_lane_center_y(current_lane)
	var muzzle := Vector2(_lane_manager.guardian_x + 8.0, lane_y - 2.0)
	proj.setup(muzzle, target, seed_speed, _lane_manager.spawn_x)
	_projectile_container.add_child(proj)

	if is_node_ready():
		if _recoil_tween != null and _recoil_tween.is_valid():
			_recoil_tween.kill()
		_sprite.scale = Vector2(1.18, 0.88)
		_recoil_tween = create_tween()
		_recoil_tween.tween_property(_sprite, "scale", Vector2.ONE, 0.07)


func _process(delta: float) -> void:
	if _wilt_remaining > 0.0:
		_wilt_remaining = maxf(0.0, _wilt_remaining - delta)
		_shiver_phase += delta * 55.0
		var decay := clampf(_wilt_remaining / _wilt_duration, 0.0, 1.0)
		if is_node_ready():
			_sprite.position.x = sin(_shiver_phase) * 2.0 * decay
		queue_redraw()
	elif is_node_ready() and _sprite.position.x != 0.0:
		_sprite.position.x = 0.0


func _draw() -> void:
	if _wilt_remaining <= 0.0 or _wilt_duration <= 0.0:
		return
	# Crisp wilt-jam meter directly beneath the Guardian so recovery timing reads at a glance.
	var ratio := clampf(_wilt_remaining / _wilt_duration, 0.0, 1.0)
	var bar_w := 24.0
	var bar_rect := Rect2(-bar_w * 0.5, 13.0, bar_w, 4.0)
	draw_rect(bar_rect, Color("#1a1010"))
	draw_rect(Rect2(bar_rect.position.x + 1.0, bar_rect.position.y + 1.0, (bar_w - 2.0) * ratio, 2.0), Color("#ff6b6b"))


func _kill_tweens() -> void:
	if _hop_tween != null and _hop_tween.is_valid():
		_hop_tween.kill()
	if _recoil_tween != null and _recoil_tween.is_valid():
		_recoil_tween.kill()
