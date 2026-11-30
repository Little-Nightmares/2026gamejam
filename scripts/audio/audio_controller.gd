extends Node

const BGM_TRACKS := [
	{"path": "res://audio/bgm/ancient_watergate_night.wav", "label": "1 · 大提琴+毛毡钢琴版"},
	{"path": "res://audio/bgm/ancient_watergate_night_piano.wav", "label": "2 · 纯钢琴版"},
	{"path": "res://audio/bgm/ancient_watergate_night_guqin.wav", "label": "3 · 七弦古琴版"},
]
const DEFAULT_BGM_INDEX := 2

const RIVER_AMBIENCE_PATH := "res://audio/ambience/ancient_river_night.wav"
const FOOTSTEP_PATHS := [
	"res://audio/sfx/footstep_stone_01.wav",
	"res://audio/sfx/footstep_stone_02.wav",
	"res://audio/sfx/footstep_stone_03.wav",
	"res://audio/sfx/footstep_stone_04.wav",
]
const FOOTSTEP_BRAKE_PATH := "res://audio/sfx/footstep_brake.wav"
const LANTERN_ON_PATH := "res://audio/sfx/lantern_on.wav"
const LANTERN_OFF_PATH := "res://audio/sfx/lantern_off.wav"
const DOOR_TRANSITION_PATH := "res://audio/sfx/door_transition.wav"
const UI_INTERACT_PATH := "res://audio/sfx/ui_interact.wav"

const FOOTSTEP_COOLDOWN_MS := 65

var music_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var footstep_player: AudioStreamPlayer
var brake_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer

var current_bgm_index: int = DEFAULT_BGM_INDEX
var current_map_id: String = "ancient"
var current_era: String = "ancient"
var dialogue_ducking: bool = false

var _music_base_db: float = -6.0
var _music_duck_db: float = 0.0
var _music_lpf_hz: float = 18000.0
var _ambience_base_db: float = -10.5
var _ambience_lpf_hz: float = 16000.0
var _last_footstep_ms: int = 0

var _mix_tween: Tween
var _duck_tween: Tween

var _sfx_lantern_on: AudioStream
var _sfx_lantern_off: AudioStream
var _sfx_door: AudioStream
var _sfx_ui_interact: AudioStream


func _ready() -> void:
	_setup_players()
	select_bgm(DEFAULT_BGM_INDEX, true)
	apply_map_state("ancient", "ancient", true)


func _setup_players() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	music_player.bus = &"Music"
	add_child(music_player)

	ambience_player = AudioStreamPlayer.new()
	ambience_player.name = "AmbiencePlayer"
	ambience_player.bus = &"Ambience"
	var amb_stream := load(RIVER_AMBIENCE_PATH) as AudioStream
	if amb_stream != null:
		ambience_player.stream = amb_stream
	add_child(ambience_player)
	if ambience_player.stream != null:
		ambience_player.play()

	footstep_player = AudioStreamPlayer.new()
	footstep_player.name = "FootstepPlayer"
	footstep_player.bus = &"SFX"
	var randomizer := AudioStreamRandomizer.new()
	randomizer.random_pitch = 1.07
	randomizer.random_volume_offset_db = 1.5
	for path in FOOTSTEP_PATHS:
		var stream := load(path) as AudioStream
		if stream != null:
			randomizer.add_stream(-1, stream)
	footstep_player.stream = randomizer
	add_child(footstep_player)

	brake_player = AudioStreamPlayer.new()
	brake_player.name = "BrakePlayer"
	brake_player.bus = &"SFX"
	brake_player.stream = load(FOOTSTEP_BRAKE_PATH) as AudioStream
	add_child(brake_player)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SfxPlayer"
	sfx_player.bus = &"SFX"
	add_child(sfx_player)

	_sfx_lantern_on = load(LANTERN_ON_PATH) as AudioStream
	_sfx_lantern_off = load(LANTERN_OFF_PATH) as AudioStream
	_sfx_door = load(DOOR_TRANSITION_PATH) as AudioStream
	_sfx_ui_interact = load(UI_INTERACT_PATH) as AudioStream


func select_bgm(index: int, silent: bool = false) -> String:
	if index < 0 or index >= BGM_TRACKS.size():
		return ""
	var entry: Dictionary = BGM_TRACKS[index]
	var stream := load(entry["path"]) as AudioStream
	if stream == null:
		return ""
	current_bgm_index = index
	if music_player.stream != stream or not music_player.playing:
		music_player.stream = stream
		music_player.play()
	return "" if silent else str(entry["label"])


func apply_map_state(map_id: String, era: String, immediate: bool = false) -> void:
	current_map_id = map_id
	current_era = era

	if map_id == "workshop":
		_music_base_db = -9.0
		_music_lpf_hz = 2600.0
		_ambience_base_db = -24.0
		_ambience_lpf_hz = 900.0
	elif map_id == "ancient":
		_music_base_db = -6.0
		_music_lpf_hz = 18000.0
		_ambience_base_db = -10.5
		_ambience_lpf_hz = 16000.0
	else:
		_music_base_db = -7.5
		_music_lpf_hz = 14000.0
		_ambience_base_db = -20.0
		_ambience_lpf_hz = 4000.0

	var target_music_db := _music_base_db + _music_duck_db
	if immediate:
		_set_bus_db(&"Music", target_music_db)
		_set_bus_lpf(&"Music", 1, _music_lpf_hz)
		_set_bus_db(&"Ambience", _ambience_base_db)
		_set_bus_lpf(&"Ambience", 0, _ambience_lpf_hz)
		return

	if _mix_tween != null and _mix_tween.is_valid():
		_mix_tween.kill()
	_mix_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_bus_db(_mix_tween, &"Music", target_music_db, 0.9)
	_tween_bus_lpf(_mix_tween, &"Music", 1, _music_lpf_hz, 0.9)
	_tween_bus_db(_mix_tween, &"Ambience", _ambience_base_db, 0.9)
	_tween_bus_lpf(_mix_tween, &"Ambience", 0, _ambience_lpf_hz, 0.9)


func set_dialogue_ducking(active: bool) -> void:
	if dialogue_ducking == active:
		return
	dialogue_ducking = active
	_music_duck_db = -3.5 if active else 0.0
	var target_db := _music_base_db + _music_duck_db
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_bus_db(_duck_tween, &"Music", target_db, 0.45)


func update_riverbank_presence(player_x: float, map_width: float) -> void:
	if ambience_player == null:
		return
	if current_map_id != "ancient" or map_width <= 1.0:
		ambience_player.volume_db = move_toward(ambience_player.volume_db, 0.0, 0.1)
		return
	var norm_x := clampf(player_x / map_width, 0.0, 1.0)
	# Subtle +/-1.5 dB swell near open watergate/river stretches
	var offset_db := lerpf(-1.2, 1.5, smoothstep(0.25, 0.85, norm_x))
	ambience_player.volume_db = move_toward(ambience_player.volume_db, offset_db, 0.08)


func play_footstep(kind: StringName) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_footstep_ms < FOOTSTEP_COOLDOWN_MS:
		return
	_last_footstep_ms = now
	var indoor_offset := -2.5 if current_map_id == "workshop" else 0.0
	if kind == &"brake":
		if brake_player != null and brake_player.stream != null:
			brake_player.volume_db = -13.5 + indoor_offset
			brake_player.pitch_scale = randf_range(0.94, 1.06)
			brake_player.play()
		return
	if footstep_player != null and footstep_player.stream != null:
		footstep_player.volume_db = (-10.5 if kind == &"sprint" else -14.0) + indoor_offset
		footstep_player.play()


func play_lantern(enabled: bool) -> void:
	_play_sfx(_sfx_lantern_on if enabled else _sfx_lantern_off, -10.0)


func play_door_transition() -> void:
	_play_sfx(_sfx_door, -8.5)


func play_ui_interact() -> void:
	_play_sfx(_sfx_ui_interact, -12.0)


func _play_sfx(stream: AudioStream, volume_db: float) -> void:
	if sfx_player == null or stream == null:
		return
	sfx_player.stream = stream
	sfx_player.volume_db = volume_db
	sfx_player.pitch_scale = randf_range(0.97, 1.03)
	sfx_player.play()


func _set_bus_db(bus_name: StringName, db: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, db)


func _set_bus_lpf(bus_name: StringName, effect_idx: int, cutoff_hz: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0 and effect_idx < AudioServer.get_bus_effect_count(idx):
		var effect := AudioServer.get_bus_effect(idx, effect_idx) as AudioEffectLowPassFilter
		if effect != null:
			effect.cutoff_hz = cutoff_hz


func _tween_bus_db(tween: Tween, bus_name: StringName, target_db: float, duration: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var start_db := AudioServer.get_bus_volume_db(idx)
	tween.tween_method(func(val: float) -> void: AudioServer.set_bus_volume_db(idx, val), start_db, target_db, duration)


func _tween_bus_lpf(tween: Tween, bus_name: StringName, effect_idx: int, target_hz: float, duration: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0 or effect_idx >= AudioServer.get_bus_effect_count(idx):
		return
	var effect := AudioServer.get_bus_effect(idx, effect_idx) as AudioEffectLowPassFilter
	if effect == null:
		return
	tween.tween_property(effect, "cutoff_hz", target_hz, duration)

func _exit_tree() -> void:
	for p in [music_player, ambience_player, footstep_player, brake_player, sfx_player]:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
