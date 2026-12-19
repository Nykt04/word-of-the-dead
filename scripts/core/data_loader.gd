extends Node

# Loads JSON configs and text word lists from res://data/.
var _cache: Dictionary = {}


func load_json(path: String) -> Variant:
	if _cache.has(path):
		return _cache[path]
	if not FileAccess.file_exists(path):
		push_error("DataLoader: missing file %s" % path)
		return {}
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	var err := json.parse(text)
	if err != OK:
		push_error("DataLoader: JSON parse error in %s (line %d): %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	_cache[path] = json.data
	return json.data


func load_lines(path: String) -> PackedStringArray:
	if not FileAccess.file_exists(path):
		push_error("DataLoader: missing file %s" % path)
		return PackedStringArray()
	var text := FileAccess.get_file_as_string(path)
	return text.split("\n", false)


func get_config() -> Dictionary:
	var data: Variant = load_json("res://data/config.json")
	return data if data is Dictionary else {}


func get_enemies() -> Dictionary:
	var data: Variant = load_json("res://data/enemies.json")
	return data if data is Dictionary else {}


func get_helpers() -> Dictionary:
	var data: Variant = load_json("res://data/helpers.json")
	return data if data is Dictionary else {}
