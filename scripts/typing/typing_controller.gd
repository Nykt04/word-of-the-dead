class_name TypingController
extends Node

# COMBAT typing state machine (6.1): IDLE -> LOCKED(zombie, index) -> IDLE, with wilt jam.
enum State { IDLE, LOCKED }

var state: State = State.IDLE
var locked_zombie: Node = null
var char_index: int = 0
var word_had_typo: bool = false

var base_wilt_duration: float = 0.6
var wilt_duration_mult: float = 1.0
var wilt_timer: float = 0.0

var _zombies_provider: Callable = Callable()
var _run_ended: bool = false


func _ready() -> void:
	if not EventBus.run_ended.is_connected(_on_run_ended):
		EventBus.run_ended.connect(_on_run_ended)


func setup(zombies_provider: Callable, config: Dictionary) -> void:
	_zombies_provider = zombies_provider
	var t_cfg: Dictionary = config.get("typing", {})
	base_wilt_duration = float(t_cfg.get("base_wilt_duration", 0.6))
	reset()


func reset() -> void:
	var was_wilting := wilt_timer > 0.0
	_clear_lock(true)
	wilt_timer = 0.0
	wilt_duration_mult = 1.0
	_run_ended = false
	if was_wilting:
		EventBus.wilt_ended.emit()


func is_wilting() -> bool:
	return wilt_timer > 0.0


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if state == State.LOCKED and not _is_locked_target_valid():
		_clear_lock(true)

	if wilt_timer > 0.0:
		wilt_timer = maxf(0.0, wilt_timer - delta)
		if wilt_timer <= 0.0:
			EventBus.wilt_ended.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _run_ended or GameState.input_mode != GameState.InputMode.COMBAT:
		return
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.ctrl_pressed or key_event.alt_pressed or key_event.meta_pressed:
		return

	if key_event.keycode == KEY_BACKSPACE:
		return
	if key_event.keycode == KEY_TAB:
		cancel_lock()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		return
	if key_event.keycode == KEY_SPACE:
		# Phase 3 hooks Space from IDLE into PlantMenuController; ignored in Phase 1.
		return

	var ch := extract_typable_char(key_event)
	if ch.is_empty():
		return
	handle_typed_char(ch)
	var vp2 := get_viewport()
	if vp2 != null:
		vp2.set_input_as_handled()


func cancel_lock() -> void:
	if state == State.LOCKED:
		_clear_lock(true)


func handle_typed_char(raw_ch: String) -> void:
	if _run_ended:
		return
	var ch := raw_ch.to_lower()
	if ch.is_empty():
		return

	if state == State.LOCKED and not _is_locked_target_valid():
		_clear_lock(true)

	# Keys pressed during a wilt are ignored (lock kept) but counted as errors.
	if wilt_timer > 0.0:
		if state == State.LOCKED:
			word_had_typo = true
		EventBus.key_wrong.emit(ch)
		return

	if state == State.IDLE:
		_handle_idle_char(ch)
	else:
		_handle_locked_char(ch)


static func extract_typable_char(key_event: InputEventKey) -> String:
	var code := key_event.unicode
	if code <= 0:
		return ""
	var ch := String.chr(code).to_lower()
	if is_typable_char(ch):
		return ch
	return ""


static func is_typable_char(ch: String) -> bool:
	if ch.length() != 1:
		return false
	var c := ch.unicode_at(0)
	var is_alpha := c >= 97 and c <= 122 # 'a'..'z'
	return is_alpha or ch == "'" or ch == "-"


static func match_char(typed: String, expected: String) -> bool:
	# Isolated matching helper for future language support.
	return typed.to_lower() == expected.to_lower()


func _handle_idle_char(ch: String) -> void:
	var zombies: Array = _get_active_zombies()
	if zombies.is_empty():
		return

	var best: Node = null
	var best_x: float = INF
	for z in zombies:
		if not is_instance_valid(z) or z.is_dead:
			continue
		var w: String = str(z.word)
		if w.is_empty():
			continue
		if match_char(ch, w[0]) and z.position.x < best_x:
			best = z
			best_x = z.position.x

	if best == null:
		_start_wilt()
		EventBus.key_wrong.emit(ch)
		return

	state = State.LOCKED
	locked_zombie = best
	char_index = 1
	word_had_typo = false
	locked_zombie.set_lock_state(true, char_index)
	EventBus.word_started.emit(locked_zombie)
	EventBus.key_correct.emit(ch)

	if char_index >= str(locked_zombie.word).length():
		_complete_locked_word()


func _handle_locked_char(ch: String) -> void:
	var target_word: String = str(locked_zombie.word)
	if char_index >= target_word.length():
		_complete_locked_word()
		return

	var expected := target_word[char_index]
	if match_char(ch, expected):
		char_index += 1
		locked_zombie.set_lock_state(true, char_index)
		EventBus.key_correct.emit(ch)
		if char_index >= target_word.length():
			_complete_locked_word()
	else:
		word_had_typo = true
		locked_zombie.flash_typo()
		_start_wilt()
		EventBus.key_wrong.emit(ch)


func _complete_locked_word() -> void:
	var target := locked_zombie
	var was_perfect := not word_had_typo
	_clear_lock(true)
	if target != null and is_instance_valid(target) and not target.is_dead:
		target.take_word_damage(was_perfect)
		EventBus.word_completed.emit(target)


func _start_wilt() -> void:
	var duration := maxf(0.05, base_wilt_duration * wilt_duration_mult)
	wilt_timer = duration
	EventBus.wilt_started.emit(duration)


func _clear_lock(emit_signal: bool) -> void:
	var had_lock := state == State.LOCKED or locked_zombie != null
	if locked_zombie != null and is_instance_valid(locked_zombie) and not locked_zombie.is_dead:
		locked_zombie.set_lock_state(false, 0)
	state = State.IDLE
	locked_zombie = null
	char_index = 0
	word_had_typo = false
	if emit_signal and had_lock:
		EventBus.lock_cleared.emit()


func _is_locked_target_valid() -> bool:
	return locked_zombie != null and is_instance_valid(locked_zombie) and not locked_zombie.is_dead


func _get_active_zombies() -> Array:
	if _zombies_provider.is_valid():
		return _zombies_provider.call()
	return []


func _on_run_ended(_summary: Dictionary) -> void:
	_run_ended = true
	_clear_lock(true)
	if wilt_timer > 0.0:
		wilt_timer = 0.0
		EventBus.wilt_ended.emit()
