class_name WordProvider
extends RefCounted

# Selects non-repeating, collision-avoiding words per difficulty bucket.
const BUCKET_PATHS := {
	"easy": "res://data/words/en_easy.txt",
	"medium": "res://data/words/en_medium.txt",
	"hard": "res://data/words/en_hard.txt",
}
const MAX_COLLISION_ATTEMPTS := 10
const RECENT_HISTORY_LIMIT := 20

var _rng: Variant = null
var _pools: Dictionary = {}
var _excluded: Dictionary = {}
var _recent: Array[String] = []


func _init(rng_source: Variant = null) -> void:
	_rng = rng_source if rng_source != null else RandomNumberGenerator.new()


func load_from_files(data_loader: Node, extra_excluded: Array[String] = []) -> void:
	_excluded.clear()
	var helpers: Dictionary = data_loader.get_helpers()
	for helper_data in helpers.values():
		if helper_data is Dictionary and helper_data.has("word"):
			_excluded[str(helper_data["word"]).strip_edges().to_lower()] = true
	for w in extra_excluded:
		_excluded[w.strip_edges().to_lower()] = true

	for difficulty in BUCKET_PATHS.keys():
		var lines: PackedStringArray = data_loader.load_lines(BUCKET_PATHS[difficulty])
		load_bucket(difficulty, lines)


func set_excluded_words(words: Array[String]) -> void:
	_excluded.clear()
	for w in words:
		var clean := w.strip_edges().to_lower()
		if not clean.is_empty():
			_excluded[clean] = true


func load_bucket(difficulty: String, raw_lines: PackedStringArray) -> void:
	var seen: Dictionary = {}
	var cleaned: Array[String] = []
	for raw in raw_lines:
		var word := raw.strip_edges().to_lower()
		if word.is_empty() or seen.has(word) or _excluded.has(word):
			continue
		seen[word] = true
		cleaned.append(word)
	_pools[difficulty] = cleaned


func get_pool_size(difficulty: String) -> int:
	if not _pools.has(difficulty):
		return 0
	return (_pools[difficulty] as Array).size()


func reset_history() -> void:
	_recent.clear()


func get_word(difficulty: String, min_len: int, max_len: int, active_first_letters: Array[String] = []) -> String:
	var pool: Array = _pools.get(difficulty, [])
	if pool.is_empty():
		return "rot"

	var by_len: Array[String] = []
	for w in pool:
		var s: String = str(w)
		if s.length() >= min_len and s.length() <= max_len:
			by_len.append(s)
	if by_len.is_empty():
		for w in pool:
			by_len.append(str(w))

	var candidates: Array[String] = []
	for w in by_len:
		if not _recent.has(w):
			candidates.append(w)
	if candidates.is_empty():
		candidates = by_len

	var active_set: Dictionary = {}
	for ch in active_first_letters:
		if not ch.is_empty():
			active_set[ch[0].to_lower()] = true

	var chosen := candidates[0]
	for _attempt in range(MAX_COLLISION_ATTEMPTS):
		var idx: int = _rng.randi_range(0, candidates.size() - 1)
		chosen = candidates[idx]
		if not active_set.has(chosen[0]):
			break

	_recent.append(chosen)
	if _recent.size() > RECENT_HISTORY_LIMIT:
		_recent.pop_front()
	return chosen
