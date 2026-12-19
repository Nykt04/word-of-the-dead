extends Node

enum InputMode { COMBAT, PLANT_MENU }

var input_mode: InputMode = InputMode.COMBAT


func set_time_scale(scale: float) -> void:
	Engine.time_scale = maxf(scale, 0.0)
