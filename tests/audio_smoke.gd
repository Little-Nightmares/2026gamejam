extends SceneTree

var failures := 0


func check(condition: bool, label: String) -> void:
	if condition:
		print("PASS " + label)
	else:
		failures += 1
		push_error("FAIL " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# 1. Verify AudioBusLayout
	check(AudioServer.get_bus_index(&"Master") == 0, "Master bus exists at index 0")
	var music_idx := AudioServer.get_bus_index(&"Music")
	var amb_idx := AudioServer.get_bus_index(&"Ambience")
	var sfx_idx := AudioServer.get_bus_index(&"SFX")
	check(music_idx >= 1, "Music bus exists")
	check(amb_idx >= 1, "Ambience bus exists")
	check(sfx_idx >= 1, "SFX bus exists")
	check(AudioServer.get_bus_effect_count(0) >= 1 and AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter, "Master bus has HardLimiter")
	check(AudioServer.get_bus_effect_count(music_idx) >= 3 and AudioServer.get_bus_effect(music_idx, 1) is AudioEffectLowPassFilter, "Music bus has EQ6 + LowPassFilter + Reverb")
	check(AudioServer.get_bus_effect_count(amb_idx) >= 1 and AudioServer.get_bus_effect(amb_idx, 0) is AudioEffectLowPassFilter, "Ambience bus has LowPassFilter")

	# 2. Verify loop flags on BGM and river ambience
	var guqin := load("res://audio/bgm/ancient_watergate_night_guqin.wav") as AudioStreamWAV
	var river := load("res://audio/ambience/ancient_river_night.wav") as AudioStreamWAV
	check(guqin != null and guqin.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Guqin BGM uses LOOP_FORWARD")
	check(river != null and river.loop_mode == AudioStreamWAV.LOOP_FORWARD, "River ambience uses LOOP_FORWARD")

	# 3. Verify AudioController state transitions
	var script := load("res://scripts/audio/audio_controller.gd") as Script
	var ctrl: Node = script.new()
	root.add_child(ctrl)
	await process_frame

	check(ctrl.current_bgm_index == 2, "Default BGM is track 3 (guqin)")
	check(ctrl.music_player.bus == &"Music", "MusicPlayer routed to Music bus")
	check(ctrl.ambience_player.bus == &"Ambience", "AmbiencePlayer routed to Ambience bus")
	check(ctrl.footstep_player.bus == &"SFX", "FootstepPlayer routed to SFX bus")
	check(ctrl.footstep_player.stream is AudioStreamRandomizer, "FootstepPlayer uses AudioStreamRandomizer")

	ctrl.apply_map_state("workshop", "ancient", true)
	var music_lpf := AudioServer.get_bus_effect(music_idx, 1) as AudioEffectLowPassFilter
	var amb_lpf := AudioServer.get_bus_effect(amb_idx, 0) as AudioEffectLowPassFilter
	check(is_equal_approx(music_lpf.cutoff_hz, 2600.0), "Workshop indoor muffles Music LPF to 2600 Hz")
	check(is_equal_approx(amb_lpf.cutoff_hz, 900.0), "Workshop indoor muffles Ambience LPF to 900 Hz")
	check(is_equal_approx(AudioServer.get_bus_volume_db(amb_idx), -24.0), "Workshop attenuates Ambience bus to -24 dB")

	ctrl.apply_map_state("ancient", "ancient", true)
	check(is_equal_approx(music_lpf.cutoff_hz, 18000.0), "Ancient outdoor opens Music LPF to 18000 Hz")
	check(is_equal_approx(AudioServer.get_bus_volume_db(music_idx), -6.0), "Ancient outdoor sets Music bus to -6 dB")

	ctrl.set_dialogue_ducking(true)
	await create_timer(0.55).timeout
	check(absf(AudioServer.get_bus_volume_db(music_idx) - (-9.5)) < 0.25, "Dialogue ducking lowers Music bus by 3.5 dB")

	ctrl.set_dialogue_ducking(false)
	await create_timer(0.55).timeout
	check(absf(AudioServer.get_bus_volume_db(music_idx) - (-6.0)) < 0.25, "Ending dialogue restores Music bus to -6 dB")

	ctrl.queue_free()
	await process_frame
	print("AUDIO SMOKE RESULT failures=%d" % failures)
	quit(0 if failures == 0 else 1)
