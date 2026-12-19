extends Node

# Phase 1 continuous shambler spawner using Rng and WordProvider.
const ZombieScene := preload("res://scenes/enemies/zombie.tscn")

var _lane_manager: Node2D = null
var _word_provider: RefCounted = null
var _enemy_container: Node = null
var _gate: Node2D = null
var _enemies_data: Dictionary = {}

var _enemy_id: String = "shambler"
var _initial_delay: float = 0.8
var _base_interval: float = 2.4
var _min_interval: float = 1.35
var _interval_ramp: float = 0.03

var _timer: float = 0.8
var _spawned_count: int = 0
var _active: bool = false


func setup(
	lane_manager: Node2D,
	word_provider: RefCounted,
	enemy_container: Node,
	gate: Node2D,
	config: Dictionary,
	enemies_data: Dictionary
) -> void:
	_lane_manager = lane_manager
	_word_provider = word_provider
	_enemy_container = enemy_container
	_gate = gate
	_enemies_data = enemies_data

	var sp_cfg: Dictionary = config.get("phase1_spawner", {})
	_enemy_id = str(sp_cfg.get("enemy_id", "shambler"))
	_initial_delay = float(sp_cfg.get("initial_delay", 0.8))
	_base_interval = float(sp_cfg.get("spawn_interval", 2.4))
	_min_interval = float(sp_cfg.get("min_interval", 1.35))
	_interval_ramp = float(sp_cfg.get("interval_ramp_per_spawn", 0.03))

	if not EventBus.run_ended.is_connected(_on_run_ended):
		EventBus.run_ended.connect(_on_run_ended)


func start() -> void:
	_spawned_count = 0
	_timer = _initial_delay
	_active = true


func stop() -> void:
	_active = false


func _process(delta: float) -> void:
	if not _active:
		return
	tick(delta)


func tick(delta: float) -> void:
	if not _active:
		return
	_timer -= delta
	if _timer <= 0.0:
		spawn_enemy(_enemy_id)
		var next_interval := maxf(_min_interval, _base_interval - float(_spawned_count) * _interval_ramp)
		_timer = next_interval


func get_active_zombies() -> Array[Node]:
	var result: Array[Node] = []
	if _enemy_container == null:
		return result
	for child in _enemy_container.get_children():
		if is_instance_valid(child) and "is_dead" in child and not child.is_dead:
			result.append(child)
	return result


func spawn_enemy(enemy_id: String, lane_override: int = -1) -> Node2D:
	if _lane_manager == null or _word_provider == null or _enemy_container == null:
		return null
	var stats: Dictionary = _enemies_data.get(enemy_id, {})
	if stats.is_empty():
		push_error("ZombieSpawner: unknown enemy id '%s'" % enemy_id)
		return null

	var lane: int = lane_override if _lane_manager.is_valid_lane(lane_override) else Rng.randi_range(0, _lane_manager.lane_count - 1)
	var word := _pick_word_for_stats(stats)

	var zombie: Node2D = ZombieScene.instantiate()
	zombie.setup(
		enemy_id,
		stats,
		lane,
		word,
		_lane_manager.gate_x,
		_lane_manager.get_lane_center_y(lane),
		_lane_manager.spawn_x
	)
	zombie.reached_gate.connect(_on_zombie_reached_gate)
	zombie.word_needed.connect(_on_zombie_word_needed)
	_enemy_container.add_child(zombie)
	_spawned_count += 1
	return zombie


func _pick_word_for_stats(stats: Dictionary) -> String:
	var active_firsts: Array[String] = []
	for z in get_active_zombies():
		var w: String = str(z.word)
		if not w.is_empty():
			active_firsts.append(w[0])
	var diff := str(stats.get("word_difficulty", "easy"))
	var len_arr: Array = stats.get("word_len", [3, 5])
	var min_l := int(len_arr[0]) if len_arr.size() >= 1 else 3
	var max_l := int(len_arr[1]) if len_arr.size() >= 2 else 5
	return _word_provider.get_word(diff, min_l, max_l, active_firsts)


func _on_zombie_reached_gate(zombie: Node) -> void:
	if _gate != null and zombie != null and "gate_damage" in zombie:
		_gate.take_damage(int(zombie.gate_damage))


func _on_zombie_word_needed(zombie: Node) -> void:
	if zombie == null or not is_instance_valid(zombie) or zombie.is_dead:
		return
	var stats: Dictionary = _enemies_data.get(zombie.enemy_id, {})
	zombie.assign_word(_pick_word_for_stats(stats))


func _on_run_ended(_summary: Dictionary) -> void:
	_active = false
