extends Node

# Phase 1 integration + state-machine + 5-minute (300s) stability soak test.
# Run as a real scene so Godot mounts project autoloads:
#   godot_console --headless --path . res://tests/test_phase1_runner.tscn
const TypingControllerScript := preload("res://scripts/typing/typing_controller.gd")
const MainScene := preload("res://scenes/game/main.tscn")

var _failures: Array[String] = []


func _ready() -> void:
	var main: Node2D = MainScene.instantiate()
	add_child(main)

	var spawner: Node = main.spawner
	var typing: Node = main.typing_controller
	var guardian: Node2D = main.guardian
	var gate: Node2D = main.gate

	var counts := {"correct": 0, "wrong": 0, "completed": 0, "killed": 0, "wilt_start": 0, "wilt_end": 0, "run_ended": 0}
	EventBus.key_correct.connect(func(_c): counts["correct"] += 1)
	EventBus.key_wrong.connect(func(_c): counts["wrong"] += 1)
	EventBus.word_completed.connect(func(_z): counts["completed"] += 1)
	EventBus.zombie_killed.connect(func(_z): counts["killed"] += 1)
	EventBus.wilt_started.connect(func(_d): counts["wilt_start"] += 1)
	EventBus.wilt_ended.connect(func(): counts["wilt_end"] += 1)
	EventBus.run_ended.connect(func(_s): counts["run_ended"] += 1)

	# --- Test 1: Closest-to-gate lock-on across lanes + Guardian hop ---
	main.start_run(1001)
	spawner.stop()
	var z_far: Node2D = spawner.spawn_enemy("shambler", 0)
	z_far.assign_word("acorn")
	z_far.position.x = 520.0
	var z_near: Node2D = spawner.spawn_enemy("shambler", 3)
	z_near.assign_word("amber")
	z_near.position.x = 300.0

	typing.handle_typed_char("a")
	_check(typing.locked_zombie == z_near, "did not lock onto closest zombie sharing first letter")
	_check(typing.char_index == 1, "first letter did not advance char_index to 1")
	_check(guardian.current_lane == 3, "guardian did not hop to locked zombie lane 3 (at %d)" % guardian.current_lane)

	# Tab cancels lock cleanly
	typing.cancel_lock()
	_check(typing.state == TypingControllerScript.State.IDLE, "cancel_lock did not return to IDLE")
	_check(not z_near.is_locked, "zombie remained visually locked after cancel")

	# --- Test 2: Exact 1 HP damage per completed word (multi-HP check) ---
	main.start_run(1002)
	spawner.stop()
	counts["correct"] = 0
	counts["completed"] = 0
	counts["killed"] = 0
	var z_tough: Node2D = spawner.spawn_enemy("shambler", 1)
	z_tough.hp = 2
	z_tough.max_hp = 2
	z_tough.assign_word("moss")
	for ch in ["m", "o", "s", "s"]:
		typing.handle_typed_char(ch)
	_check(counts["correct"] == 4, "expected 4 key_correct for 'moss', got %d" % counts["correct"])
	_check(counts["completed"] == 1, "expected 1 word_completed, got %d" % counts["completed"])
	_check(z_tough.hp == 1 and not z_tough.is_dead, "expected exact 1 hp damage leaving hp=1, got hp=%d" % z_tough.hp)
	_check(counts["killed"] == 0, "2-hp zombie should not die on 1st word")
	_check(typing.state == TypingControllerScript.State.IDLE, "state should return to IDLE after word completion")
	var second_word: String = z_tough.word
	_check(not second_word.is_empty(), "multi-hp zombie did not receive new word after 1st hit")
	for i in range(second_word.length()):
		typing.handle_typed_char(second_word[i])
	_check(z_tough.is_dead and counts["killed"] == 1, "zombie should die after 2nd completed word")

	# --- Test 3: Wilt mid-word keeps lock, ignores keys during wilt (counting errors), recovers ---
	main.start_run(1003)
	spawner.stop()
	counts["wrong"] = 0
	counts["wilt_start"] = 0
	counts["wilt_end"] = 0
	var z_wilt: Node2D = spawner.spawn_enemy("shambler", 2)
	z_wilt.assign_word("bark")
	typing.handle_typed_char("b")
	typing.handle_typed_char("z")
	_check(typing.is_wilting(), "typo mid-word did not trigger wilt")
	_check(typing.state == TypingControllerScript.State.LOCKED and typing.locked_zombie == z_wilt, "typo dropped lock")
	_check(typing.char_index == 1, "typo altered char_index")
	_check(counts["wrong"] == 1 and counts["wilt_start"] == 1, "expected 1 wrong + 1 wilt_start")

	typing.handle_typed_char("a")
	_check(typing.char_index == 1, "key during wilt should be ignored")
	_check(counts["wrong"] == 2, "key during wilt should still count as error")

	typing.tick(0.65)
	_check(not typing.is_wilting() and counts["wilt_end"] == 1, "wilt did not recover after duration")
	for ch in ["a", "r", "k"]:
		typing.handle_typed_char(ch)
	_check(z_wilt.is_dead, "word should complete cleanly after wilt ends")

	# --- Test 4: Backspace does nothing, echo ignored, 'r' in combat does not restart ---
	main.start_run(1004)
	spawner.stop()
	var z_r: Node2D = spawner.spawn_enemy("shambler", 4)
	z_r.assign_word("root")
	typing.handle_typed_char("r")
	_check(not main.is_run_over and typing.locked_zombie == z_r and typing.char_index == 1, "'r' in combat broke lock or restarted")
	var bs := InputEventKey.new()
	bs.pressed = true
	bs.keycode = KEY_BACKSPACE
	typing._unhandled_input(bs)
	_check(typing.char_index == 1 and not typing.is_wilting(), "Backspace should do nothing")
	var echo_ev := InputEventKey.new()
	echo_ev.pressed = true
	echo_ev.echo = true
	echo_ev.unicode = "o".unicode_at(0)
	typing._unhandled_input(echo_ev)
	_check(typing.char_index == 1, "held key echo should be ignored")

	# --- Test 5: Gate damage states (66% / 33%), lose condition, and leak-free restart ---
	main.start_run(1005)
	spawner.stop()
	counts["run_ended"] = 0
	_check(gate.get_damage_state() == 0, "full gate should be state 0")
	gate.take_damage(4)
	_check(gate.get_damage_state() == 1, "gate at 60% should be state 1")
	gate.take_damage(3)
	_check(gate.get_damage_state() == 2, "gate at 30% should be state 2")
	gate.take_damage(3)
	_check(gate.hp == 0 and main.is_run_over and counts["run_ended"] == 1, "gate at 0 hp should end run")

	var r_key := InputEventKey.new()
	r_key.pressed = true
	r_key.keycode = KEY_R
	main._unhandled_input(r_key)
	_check(not main.is_run_over and gate.hp == gate.max_hp, "R restart did not reset gate/run state")
	_check(main.kills == 0 and main.enemies_container.get_child_count() == 0, "R restart leaked kills or enemies")
	_check(main.projectiles_container.get_child_count() == 0, "R restart leaked projectiles")

	# --- Test 6: Determinism (same seed -> identical spawn order & words) ---
	var seq_a: Array[String] = _sample_spawn_sequence(main, spawner, 2026)
	var seq_b: Array[String] = _sample_spawn_sequence(main, spawner, 2026)
	_check(seq_a == seq_b and seq_a.size() == 8, "same seed produced different spawns: %s vs %s" % [str(seq_a), str(seq_b)])

	# --- Test 7: 5-minute (300s) continuous play soak test ---
	main.start_run(4242)
	var dt := 0.05
	var total_steps := 6000 # 6000 * 0.05s = 300.0s (5 minutes)
	var type_cooldown := 0.0
	var type_ticks := 0
	var soak_kills := 0
	var soak_wilts := 0
	for step in range(total_steps):
		if main.is_run_over:
			main.start_run(4242 + step)
		spawner.tick(dt)
		typing.tick(dt)
		guardian._process(dt)
		gate._process(dt)
		for z in main.enemies_container.get_children():
			if is_instance_valid(z) and not z.is_queued_for_deletion():
				z._process(dt)
		for p in main.projectiles_container.get_children():
			if is_instance_valid(p) and not p.is_queued_for_deletion():
				p._process(dt)

		# Flush queue_free() every simulated 10 seconds just like real play.
		if step % 200 == 199:
			await get_tree().process_frame

		type_cooldown -= dt
		if type_cooldown <= 0.0:
			type_cooldown = 0.14
			type_ticks += 1
			if typing.state == TypingControllerScript.State.LOCKED and is_instance_valid(typing.locked_zombie) and not typing.locked_zombie.is_dead:
				if type_ticks % 40 == 0 and not typing.is_wilting():
					typing.handle_typed_char("'")
					soak_wilts += 1
				elif type_ticks % 95 == 0:
					typing.cancel_lock()
				elif not typing.is_wilting():
					var w: String = str(typing.locked_zombie.word)
					if typing.char_index < w.length():
						var pre_kills: int = main.kills
						typing.handle_typed_char(w[typing.char_index])
						if main.kills > pre_kills:
							soak_kills += 1
			else:
				var actives: Array = spawner.get_active_zombies()
				if not actives.is_empty() and not typing.is_wilting():
					var closest: Node = actives[0]
					for az in actives:
						if az.position.x < closest.position.x:
							closest = az
					if not str(closest.word).is_empty():
						typing.handle_typed_char(str(closest.word)[0])

	await get_tree().process_frame
	_check(soak_kills >= 80, "5-minute soak expected >= 80 kills, got %d" % soak_kills)
	_check(soak_wilts >= 5, "5-minute soak expected >= 5 wilt recoveries, got %d" % soak_wilts)
	_check(main.enemies_container.get_child_count() < 25, "enemy node leak suspected: %d live" % main.enemies_container.get_child_count())
	_check(main.projectiles_container.get_child_count() < 30, "projectile node leak suspected: %d live" % main.projectiles_container.get_child_count())

	if _failures.is_empty():
		print("PASS: test_phase1_vertical_slice (all checklist invariants + 300s soak: %d kills, %d wilts)." % [soak_kills, soak_wilts])
		get_tree().quit(0)
	else:
		for f in _failures:
			push_error("FAIL: " + f)
		get_tree().quit(1)


func _sample_spawn_sequence(main: Node2D, spawner: Node, seed_val: int) -> Array[String]:
	main.start_run(seed_val)
	spawner.stop()
	var out: Array[String] = []
	for _i in range(8):
		var z: Node2D = spawner.spawn_enemy("shambler")
		out.append("%d:%s" % [z.lane, z.word])
	return out


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
