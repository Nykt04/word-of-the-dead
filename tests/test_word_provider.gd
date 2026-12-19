extends SceneTree

# Unit tests for WordProvider (6.2): loading, normalization, exclusion, collisions, history, determinism.
const DataLoaderScript := preload("res://scripts/core/data_loader.gd")
const WordProviderScript := preload("res://scripts/typing/word_provider.gd")


func _init() -> void:
	var failures: Array[String] = []
	var loader: Node = DataLoaderScript.new()

	# 1. File loading: 200+ words per bucket and helper words excluded.
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var wp = WordProviderScript.new(rng)
	wp.load_from_files(loader)

	for bucket in ["easy", "medium", "hard"]:
		var count: int = wp.get_pool_size(bucket)
		_check(failures, count >= 200, "bucket %s has < 200 words (%d)" % [bucket, count])

	# Verify helper words are excluded even when present in raw input.
	var wp_norm = WordProviderScript.new(rng)
	wp_norm.set_excluded_words(["stump", "thorn", "dew", "puff", "berry"])
	wp_norm.load_bucket("test", PackedStringArray(["  Moss ", "moss", "STUMP", "Dew", "thorn", "Fern", ""]))
	_check(failures, wp_norm.get_pool_size("test") == 2, "normalize/dedupe/exclude failed (got %d)" % wp_norm.get_pool_size("test"))

	# 2. Length filtering.
	for _i in range(30):
		var w: String = wp.get_word("easy", 3, 5)
		_check(failures, w.length() >= 3 and w.length() <= 5, "word out of length range [3,5]: %s" % w)
		_check(failures, not ["stump", "thorn", "dew", "puff", "berry"].has(w), "helper word leaked: %s" % w)

	# 3. No repeats within last 20 picks.
	wp.reset_history()
	var seen20: Dictionary = {}
	for _i in range(20):
		var w: String = wp.get_word("easy", 3, 5)
		_check(failures, not seen20.has(w), "repeated word within 20 picks: %s" % w)
		seen20[w] = true

	# 4. First-letter collision avoidance (and graceful accept when all letters collide).
	var col_rng := RandomNumberGenerator.new()
	col_rng.seed = 99
	var wp_col = WordProviderScript.new(col_rng)
	wp_col.load_bucket("easy", PackedStringArray(["ant", "ash", "bat", "bog", "cat", "cod"]))
	var picked: String = wp_col.get_word("easy", 3, 5, ["a", "b"])
	_check(failures, picked.begins_with("c"), "expected collision avoidance to pick 'c*' word, got: %s" % picked)
	var forced: String = wp_col.get_word("easy", 3, 5, ["a", "b", "c"])
	_check(failures, not forced.is_empty(), "expected word even when all first letters collide")

	# 5. Determinism: identical seed produces identical sequence.
	var r1 := RandomNumberGenerator.new()
	r1.seed = 777
	var wp1 = WordProviderScript.new(r1)
	wp1.load_from_files(loader)

	var r2 := RandomNumberGenerator.new()
	r2.seed = 777
	var wp2 = WordProviderScript.new(r2)
	wp2.load_from_files(loader)

	for i in range(15):
		var a: String = wp1.get_word("easy", 3, 5, ["a", "m"])
		var b: String = wp2.get_word("easy", 3, 5, ["a", "m"])
		_check(failures, a == b, "determinism mismatch at step %d: %s vs %s" % [i, a, b])

	loader.free()

	if failures.is_empty():
		print("PASS: test_word_provider (%d easy, %d medium, %d hard)." % [wp.get_pool_size("easy"), wp.get_pool_size("medium"), wp.get_pool_size("hard")])
		quit(0)
	else:
		for f in failures:
			push_error("FAIL: " + f)
		quit(1)


func _check(failures: Array[String], cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
