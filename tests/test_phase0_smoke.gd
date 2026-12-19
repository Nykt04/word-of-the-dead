extends SceneTree

# Phase 0 smoke check: verifies pixel-perfect config, main scene, and autoload contracts.
const REQUIRED_AUTOLOADS := [
	"EventBus",
	"Rng",
	"SaveManager",
	"DataLoader",
	"AudioManager",
	"GameState",
]

const REQUIRED_SIGNALS := [
	"word_started",
	"key_correct",
	"key_wrong",
	"word_completed",
	"zombie_killed",
	"gate_damaged",
	"bloom_changed",
	"dew_changed",
	"helper_planted",
	"wave_started",
	"wave_cleared",
	"augment_picked",
	"run_ended",
]


func _init() -> void:
	var failures: Array[String] = []

	_check(failures, ProjectSettings.get_setting("display/window/size/viewport_width") == 640, "viewport_width != 640")
	_check(failures, ProjectSettings.get_setting("display/window/size/viewport_height") == 360, "viewport_height != 360")
	_check(failures, ProjectSettings.get_setting("display/window/stretch/mode") == "canvas_items", "stretch/mode != canvas_items")
	_check(failures, ProjectSettings.get_setting("display/window/stretch/aspect") == "keep", "stretch/aspect != keep")
	_check(failures, ProjectSettings.get_setting("display/window/stretch/scale_mode") == "integer", "stretch/scale_mode != integer")
	_check(failures, ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter") == 0, "default_texture_filter != Nearest(0)")

	var main_scene_path: String = str(ProjectSettings.get_setting("application/run/main_scene", ""))
	var packed: PackedScene = load(main_scene_path)
	_check(failures, packed != null, "main_scene failed to load: %s" % main_scene_path)
	if packed != null:
		var inst := packed.instantiate()
		_check(failures, inst != null, "main_scene failed to instantiate")
		if inst != null:
			inst.free()

	for name in REQUIRED_AUTOLOADS:
		var setting_key := "autoload/%s" % name
		var raw: String = str(ProjectSettings.get_setting(setting_key, ""))
		_check(failures, raw.begins_with("*res://"), "autoload missing or inactive: %s" % name)
		var path := raw.trim_prefix("*")
		var script: Script = load(path)
		_check(failures, script != null, "failed to load autoload script: %s" % path)
		if script != null:
			var node: Node = script.new()
			_check(failures, node != null, "failed to instantiate autoload: %s" % name)
			if name == "EventBus":
				for sig in REQUIRED_SIGNALS:
					_check(failures, node.has_signal(sig), "EventBus missing signal: %s" % sig)
			elif name == "Rng":
				node.set_seed(42)
				var a: int = node.randi_range(0, 100000)
				node.set_seed(42)
				var b: int = node.randi_range(0, 100000)
				_check(failures, a == b, "Rng not deterministic for same seed")
			elif name == "GameState":
				node.set_time_scale(0.2)
				_check(failures, is_equal_approx(Engine.time_scale, 0.2), "GameState.set_time_scale(0.2) failed")
				node.set_time_scale(-1.0)
				_check(failures, is_equal_approx(Engine.time_scale, 0.0), "GameState.set_time_scale negative clamp failed")
				node.set_time_scale(1.0)
			if node != null:
				node.free()

	if failures.is_empty():
		print("PASS: Phase 0 smoke checks (%d autoloads, %d signals, pixel-perfect config)." % [REQUIRED_AUTOLOADS.size(), REQUIRED_SIGNALS.size()])
		quit(0)
	else:
		for f in failures:
			push_error("FAIL: " + f)
		quit(1)


func _check(failures: Array[String], cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
