extends Node2D

const PixelSprites := preload("res://scripts/core/pixel_sprites.gd")

signal reached_gate(zombie: Node)
signal word_needed(zombie: Node)

var enemy_id: String = "shambler"
var lane: int = 0
var word: String = ""
var hp: int = 1
var max_hp: int = 1
var speed: float = 20.0
var gate_damage: int = 2
var dew_reward: int = 4
var score_reward: int = 10
var word_difficulty: String = "easy"
var word_len_min: int = 3
var word_len_max: int = 5
var eats_plants: bool = true

var is_dead: bool = false
var is_locked: bool = false
var typed_count: int = 0

var _gate_x: float = 96.0
var _walk_timer: float = 0.0
var _walk_frame: int = 0
var _hit_flash_timer: float = 0.0
var _typo_flash_timer: float = 0.0
var _death_timer: float = 0.0
var _pill_style: StyleBoxFlat = null

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _word_panel: PanelContainer = $WordPanel
@onready var _word_label: RichTextLabel = $WordPanel/WordLabel


func _ready() -> void:
	_setup_word_panel_style()
	_sprite.texture = PixelSprites.get_texture("shambler_0")
	_refresh_word_display()


func setup(
	p_enemy_id: String,
	stats: Dictionary,
	p_lane: int,
	p_word: String,
	p_gate_x: float,
	lane_center_y: float,
	spawn_x: float
) -> void:
	enemy_id = p_enemy_id
	lane = p_lane
	_gate_x = p_gate_x
	max_hp = maxi(1, int(stats.get("hp", 1)))
	hp = max_hp
	speed = float(stats.get("speed", 20.0))
	gate_damage = int(stats.get("gate_damage", 2))
	dew_reward = int(stats.get("dew", 4))
	score_reward = int(stats.get("score", 10))
	word_difficulty = str(stats.get("word_difficulty", "easy"))
	var len_arr: Array = stats.get("word_len", [3, 5])
	word_len_min = int(len_arr[0]) if len_arr.size() >= 1 else 3
	word_len_max = int(len_arr[1]) if len_arr.size() >= 2 else 5
	eats_plants = bool(stats.get("eats_plants", true))
	position = Vector2(spawn_x, lane_center_y)
	assign_word(p_word)


func assign_word(new_word: String) -> void:
	word = new_word.strip_edges().to_lower()
	typed_count = 0
	is_locked = false
	_typo_flash_timer = 0.0
	if is_node_ready():
		_refresh_word_display()


func set_lock_state(locked: bool, progress: int) -> void:
	is_locked = locked
	typed_count = clampi(progress, 0, word.length())
	if is_node_ready():
		_refresh_word_display()


func flash_typo() -> void:
	_typo_flash_timer = 0.24
	if is_node_ready():
		_refresh_word_display()


func flash_hit() -> void:
	if is_dead:
		return
	_hit_flash_timer = 0.09
	if is_node_ready():
		_sprite.modulate = Color(1.4, 1.4, 1.2)


func take_word_damage(_was_perfect: bool) -> bool:
	if is_dead:
		return false
	hp -= 1
	is_locked = false
	typed_count = 0
	if hp <= 0:
		is_dead = true
		_death_timer = 0.14
		if is_node_ready():
			_word_panel.visible = false
			_sprite.modulate = Color(1.5, 1.5, 1.3)
		EventBus.zombie_killed.emit(self)
		return true
	flash_hit()
	word_needed.emit(self)
	return false


func _process(delta: float) -> void:
	if is_dead:
		_death_timer -= delta
		if is_node_ready():
			var t := clampf(_death_timer / 0.14, 0.0, 1.0)
			_sprite.modulate.a = t
			_sprite.scale = Vector2(1.0 + (1.0 - t) * 0.25, t)
		if _death_timer <= 0.0:
			queue_free()
		return

	position.x -= speed * delta

	_walk_timer += delta
	if _walk_timer >= 0.28:
		_walk_timer -= 0.28
		_walk_frame = 1 - _walk_frame
		_sprite.texture = PixelSprites.get_texture("shambler_0" if _walk_frame == 0 else "shambler_1")

	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if _hit_flash_timer <= 0.0:
			_sprite.modulate = Color.WHITE

	if _typo_flash_timer > 0.0:
		_typo_flash_timer = maxf(0.0, _typo_flash_timer - delta)
		if _typo_flash_timer <= 0.0:
			_refresh_word_display()

	if position.x <= _gate_x + 8.0:
		is_dead = true
		is_locked = false
		if is_node_ready():
			_word_panel.visible = false
		reached_gate.emit(self)
		queue_free()


func _setup_word_panel_style() -> void:
	_pill_style = StyleBoxFlat.new()
	_pill_style.bg_color = Color(0.05, 0.08, 0.07, 0.90)
	_pill_style.border_color = Color("#2e3e37")
	_pill_style.set_border_width_all(1)
	_pill_style.set_corner_radius_all(2)
	_pill_style.content_margin_left = 4.0
	_pill_style.content_margin_right = 4.0
	_pill_style.content_margin_top = 0.0
	_pill_style.content_margin_bottom = 1.0
	_word_panel.add_theme_stylebox_override("panel", _pill_style)

	_word_label.add_theme_font_size_override("normal_font_size", 10)
	_word_label.add_theme_constant_override("outline_size", 2)
	_word_label.add_theme_color_override("font_outline_color", Color("#070b09"))


func _refresh_word_display() -> void:
	if word.is_empty():
		_word_panel.visible = false
		return
	_word_panel.visible = not is_dead

	if _pill_style != null:
		if _typo_flash_timer > 0.0:
			_pill_style.border_color = Color("#ff6b6b")
		elif is_locked:
			_pill_style.border_color = Color("#f5cf64")
		else:
			_pill_style.border_color = Color("#2e3e37")

	var typed_part := word.substr(0, typed_count)
	var next_char := word.substr(typed_count, 1) if typed_count < word.length() else ""
	var rest_part := word.substr(typed_count + 1) if typed_count + 1 < word.length() else ""

	var next_color := "#ff6b6b" if _typo_flash_timer > 0.0 else ("#ffd166" if is_locked else "#f2e39c")
	var bb := ""
	if not typed_part.is_empty():
		bb += "[color=#6ee787]%s[/color]" % typed_part
	if not next_char.is_empty():
		bb += "[color=%s]%s[/color]" % [next_color, next_char]
	if not rest_part.is_empty():
		bb += "[color=#f2efe4]%s[/color]" % rest_part

	_word_label.text = "[center]%s[/center]" % bb
	# Fit pill tightly to actual glyph metrics so padding is symmetric on both sides.
	var font: Font = _word_label.get_theme_default_font()
	var text_w: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x if font != null else float(word.length() * 6)
	var pill_w := ceilf(text_w) + 12.0
	_word_panel.position = Vector2(-pill_w * 0.5, -21.0)
	_word_panel.size = Vector2(pill_w, 15.0)
