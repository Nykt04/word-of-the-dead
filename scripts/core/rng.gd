extends Node

# Deterministic RNG for gameplay; cosmetic effects may use global RNG.
var _rng := RandomNumberGenerator.new()
var current_seed: int = 0


func set_seed(seed_value: int) -> void:
	current_seed = seed_value
	_rng.seed = seed_value


func randi_range(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


func randf() -> float:
	return _rng.randf()
