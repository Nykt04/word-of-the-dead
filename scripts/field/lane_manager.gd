class_name LaneManager
extends Node2D

# Computes lane geometry from data/config.json and renders the 5-lane twilight garden field.
var viewport_width: int = 640
var viewport_height: int = 360
var hud_height: int = 32
var lane_count: int = 5
var lane_height: int = 48
var lanes_start_y: int = 40
var gate_x: float = 96.0
var guardian_x: float = 72.0
var spawn_x: float = 664.0

var _active_lane: int = -1
var _tile_specks: Array[Dictionary] = []


func _ready() -> void:
	load_config(DataLoader.get_config())
	_generate_cosmetic_specks()
	EventBus.word_started.connect(_on_word_started)
	EventBus.lock_cleared.connect(_on_lock_cleared)
	queue_redraw()


func load_config(config: Dictionary) -> void:
	var field: Dictionary = config.get("field", {})
	viewport_width = int(field.get("viewport_width", 640))
	viewport_height = int(field.get("viewport_height", 360))
	hud_height = int(field.get("hud_height", 32))
	lane_count = int(field.get("lane_count", 5))
	lane_height = int(field.get("lane_height", 48))
	lanes_start_y = int(field.get("lanes_start_y", 40))
	gate_x = float(field.get("gate_x", 96.0))
	guardian_x = float(field.get("guardian_x", 72.0))
	spawn_x = float(field.get("spawn_x", 664.0))


func get_lane_top_y(lane: int) -> float:
	return float(lanes_start_y + lane * lane_height)


func get_lane_center_y(lane: int) -> float:
	return float(lanes_start_y + lane * lane_height) + float(lane_height) * 0.5


func is_valid_lane(lane: int) -> bool:
	return lane >= 0 and lane < lane_count


func _on_word_started(zombie: Node) -> void:
	if zombie != null and "lane" in zombie:
		_active_lane = int(zombie.lane)
		queue_redraw()


func _on_lock_cleared() -> void:
	if _active_lane != -1:
		_active_lane = -1
		queue_redraw()


func _generate_cosmetic_specks() -> void:
	# Fixed cosmetic seed so garden moss/pebble flecks stay steady across frames.
	_tile_specks.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 202604
	var lanes_bottom := lanes_start_y + lane_count * lane_height
	for lane in range(lane_count):
		var top_y := int(get_lane_top_y(lane))
		for _i in range(18):
			var px := rng.randi_range(int(gate_x) + 12, viewport_width - 8)
			var py := rng.randi_range(top_y + 4, top_y + lane_height - 6)
			var bright := rng.randf() > 0.55
			_tile_specks.append({
				"rect": Rect2(px, py, 2, 2),
				"color": Color("#2a3d33") if bright else Color("#121a17"),
			})
	# Subtle courtyard flagstone pebbles on sanctuary side
	for _j in range(14):
		var sx := rng.randi_range(6, int(gate_x) - 12)
		var sy := rng.randi_range(lanes_start_y + 4, lanes_bottom - 6)
		_tile_specks.append({
			"rect": Rect2(sx, sy, 2, 1),
			"color": Color("#2d333f"),
		})


func _draw() -> void:
	var lanes_bottom := float(lanes_start_y + lane_count * lane_height)

	# 1. Top HUD backing and stone coping strip
	draw_rect(Rect2(0, 0, viewport_width, hud_height), Color("#101518"))
	draw_line(Vector2(0, hud_height - 0.5), Vector2(viewport_width, hud_height - 0.5), Color("#28363a"), 1.0)
	draw_rect(Rect2(0, hud_height, viewport_width, lanes_start_y - hud_height), Color("#1f2825"))
	draw_line(Vector2(0, lanes_start_y - 0.5), Vector2(viewport_width, lanes_start_y - 0.5), Color("#30403a"), 1.0)

	# 2. Five alternating twilight moss lanes
	for lane in range(lane_count):
		var y := get_lane_top_y(lane)
		var lane_color := Color("#1b2621") if lane % 2 == 0 else Color("#16201c")
		draw_rect(Rect2(gate_x, y, viewport_width - gate_x, lane_height), lane_color)

		# Faint 16px-grid stepping guides along each lane
		var grid_col := Color(0.24, 0.34, 0.29, 0.16)
		var gx := gate_x + 32.0
		while gx < viewport_width:
			draw_line(Vector2(gx, y + 6.0), Vector2(gx, y + lane_height - 6.0), grid_col, 1.0)
			gx += 48.0

		# Sanctuary stone pad left of the gate
		var stone_color := Color("#21262e") if lane % 2 == 0 else Color("#1d222a")
		draw_rect(Rect2(0, y, gate_x, lane_height), stone_color)

		# Active locked lane highlight (subtle wash + crisp 1px horizontal rails)
		if lane == _active_lane:
			draw_rect(Rect2(gate_x, y, viewport_width - gate_x, lane_height), Color(0.43, 0.83, 0.56, 0.08))
			draw_rect(Rect2(0, y, gate_x, lane_height), Color(0.43, 0.83, 0.56, 0.06))
			draw_line(Vector2(0, y + 0.5), Vector2(viewport_width, y + 0.5), Color(0.49, 0.88, 0.60, 0.45), 1.0)
			draw_line(Vector2(0, y + lane_height - 0.5), Vector2(viewport_width, y + lane_height - 0.5), Color(0.49, 0.88, 0.60, 0.45), 1.0)

		# Subtle etched lane numeral on the sanctuary courtyard stone
		var lane_num_color := Color("#7ce098") if lane == _active_lane else Color("#4a5566")
		var font := ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(14.0, y + lane_height * 0.5 + 4.0), str(lane + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, lane_num_color)

		# Subtle lane divider line
		if lane > 0:
			draw_line(Vector2(0, y), Vector2(viewport_width, y), Color("#25332d"), 1.0)

	# 3. Cosmetic moss specks and sanctuary flagstone detail
	for speck in _tile_specks:
		draw_rect(speck["rect"], speck["color"])

	# Soft shadow immediately east of the gate line
	draw_rect(Rect2(gate_x + 4.0, lanes_start_y, 6.0, lanes_bottom - lanes_start_y), Color(0.03, 0.05, 0.05, 0.35))

	# 4. Bottom garden terrace border (keeps 640x360 framed cleanly, ready for Phase 3 dock)
	draw_rect(Rect2(0, lanes_bottom, viewport_width, viewport_height - lanes_bottom), Color("#111716"))
	draw_line(Vector2(0, lanes_bottom + 0.5), Vector2(viewport_width, lanes_bottom + 0.5), Color("#2c3b35"), 1.0)
	draw_rect(Rect2(0, lanes_bottom + 2.0, viewport_width, 4.0), Color("#18211f"))
