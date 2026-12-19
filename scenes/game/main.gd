extends Node2D

# Phase 1 scene coordinator: wires field, Guardian, spawner, typing loop, minimal top strip, and R restart.
const WordProviderScript := preload("res://scripts/typing/word_provider.gd")

var word_provider: RefCounted = null
var is_run_over: bool = false
var kills: int = 0
var _run_seed: int = 0

@onready var lane_manager: Node2D = $LaneManager
@onready var gate: Node2D = $Gate
@onready var guardian: Node2D = $Guardian
@onready var enemies_container: Node2D = $Enemies
@onready var projectiles_container: Node2D = $Projectiles
@onready var spawner: Node = $ZombieSpawner
@onready var typing_controller: Node = $TypingController

@onready var _gate_hp_bar: ColorRect = $Overlay/TopBar/GateHpTrack/GateHpFill
@onready var _gate_hp_label: Label = $Overlay/TopBar/GateHpLabel
@onready var _wilt_badge: PanelContainer = $Overlay/TopBar/WiltBadge
@onready var _kills_label: Label = $Overlay/TopBar/KillsLabel
@onready var _game_over_panel: ColorRect = $Overlay/GameOverOverlay
@onready var _game_over_stats: Label = $Overlay/GameOverOverlay/Card/VBox/StatsLabel


func _ready() -> void:
	var config: Dictionary = DataLoader.get_config()
	var enemies_data: Dictionary = DataLoader.get_enemies()

	_run_seed = int(Time.get_unix_time_from_system())
	Rng.set_seed(_run_seed)

	word_provider = WordProviderScript.new(Rng)
	word_provider.load_from_files(DataLoader)

	lane_manager.load_config(config)
	gate.setup(lane_manager, config)
	guardian.setup(lane_manager, projectiles_container, config)
	spawner.setup(lane_manager, word_provider, enemies_container, gate, config, enemies_data)
	typing_controller.setup(spawner.get_active_zombies, config)

	_style_minimal_ui()

	EventBus.gate_damaged.connect(_on_gate_damaged)
	EventBus.zombie_killed.connect(_on_zombie_killed)
	EventBus.wilt_started.connect(_on_wilt_started)
	EventBus.wilt_ended.connect(_on_wilt_ended)
	EventBus.run_ended.connect(_on_run_ended)

	start_run(_run_seed)


func start_run(seed_value: int) -> void:
	_run_seed = seed_value
	Rng.set_seed(_run_seed)
	GameState.input_mode = GameState.InputMode.COMBAT
	GameState.set_time_scale(1.0)

	is_run_over = false
	kills = 0
	word_provider.reset_history()

	_clear_children(enemies_container)
	_clear_children(projectiles_container)

	gate.reset()
	guardian.reset()
	typing_controller.reset()
	spawner.start()

	_game_over_panel.visible = false
	_wilt_badge.visible = false
	_update_gate_hud()
	_update_kills_hud()


func _unhandled_input(event: InputEvent) -> void:
	if not is_run_over:
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_R:
			start_run(_run_seed + 1)
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()


func _on_gate_damaged(_amount: int) -> void:
	_update_gate_hud()


func _on_zombie_killed(_zombie: Node) -> void:
	kills += 1
	_update_kills_hud()


func _on_wilt_started(_duration: float) -> void:
	_wilt_badge.visible = true


func _on_wilt_ended() -> void:
	_wilt_badge.visible = false


func _on_run_ended(summary: Dictionary) -> void:
	is_run_over = true
	_wilt_badge.visible = false
	_update_gate_hud()
	var total_kills := int(summary.get("kills", kills))
	_game_over_stats.text = "Zombies felled: %d" % total_kills
	_game_over_panel.visible = true


func _update_gate_hud() -> void:
	var ratio := clampf(float(gate.hp) / float(maxi(1, gate.max_hp)), 0.0, 1.0)
	_gate_hp_bar.size.x = 84.0 * ratio
	var state: int = gate.get_damage_state()
	if state == 0:
		_gate_hp_bar.color = Color("#6ee787")
	elif state == 1:
		_gate_hp_bar.color = Color("#f5cf64")
	else:
		_gate_hp_bar.color = Color("#ff6b6b")
	_gate_hp_label.text = "GATE %d/%d" % [gate.hp, gate.max_hp]


func _update_kills_hud() -> void:
	_kills_label.text = "KILLS %d" % kills


func _style_minimal_ui() -> void:
	var wilt_style := StyleBoxFlat.new()
	wilt_style.bg_color = Color("#3a1719")
	wilt_style.border_color = Color("#ff6b6b")
	wilt_style.set_border_width_all(1)
	wilt_style.set_corner_radius_all(2)
	wilt_style.content_margin_left = 6.0
	wilt_style.content_margin_right = 6.0
	wilt_style.content_margin_top = 1.0
	wilt_style.content_margin_bottom = 1.0
	_wilt_badge.add_theme_stylebox_override("panel", wilt_style)

	var card := $Overlay/GameOverOverlay/Card as PanelContainer
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("#131a18")
	card_style.border_color = Color("#a68c70")
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(3)
	card_style.content_margin_left = 20.0
	card_style.content_margin_right = 20.0
	card_style.content_margin_top = 14.0
	card_style.content_margin_bottom = 14.0
	card.add_theme_stylebox_override("panel", card_style)


func _clear_children(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.free()
