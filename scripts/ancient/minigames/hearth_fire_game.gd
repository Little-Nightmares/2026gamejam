extends RefCounted

const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const Closeups = preload("res://scripts/ancient/minigames/ancient_closeups.gd")
var stage: Stage
const SITE := Vector3(22.02, 0, -0.42)
const STEADY_SECONDS := 2.75

var game
var advice := "阿秀：从灶底的火星吹起。"
var zones: Array[Dictionary] = []
var selected := 1
var key_down := false
var mouse_down := false
var breath := 0.0
var steady := 0.0
var elapsed := 0.0
var coughing := false

func _init(chapter) -> void:
	game = chapter
	stage = Stage.open(chapter, self, "吹旺湿柴", "从底火吹起")
	for i in range(3):
		zones.append({"dry": 0.28 if i == 1 else 0.16, "heat": 0.27 if i == 1 else 0.07,
			"smoke": 0.11 if i == 1 else 0.04})

func input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			key_down = event.pressed
		elif event.pressed:
			match event.physical_keycode:
				KEY_A, KEY_LEFT: selected = maxi(0, selected - 1)
				KEY_D, KEY_RIGHT: selected = mini(2, selected + 1)
				KEY_1: selected = 0
				KEY_2: selected = 1
				KEY_3: selected = 2
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		var hovered: int = Closeups.nearest(stage.local_point(event), Closeups.FIRE_ZONES, 99)
		if hovered >= 0:
			selected = hovered
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			mouse_down = event.pressed and hovered >= 0

func tick(delta: float) -> bool:
	elapsed += delta
	var blowing := key_down or mouse_down
	if blowing and breath == 0.0:
		game.sound.cue("stove_blow", 0.04, 330)
	breath = breath + delta if blowing else 0.0
	var wind := lerpf(0.45, 1.15, smoothstep(0.35, 1.15, breath)) if blowing else 0.0
	var heat_before := [zones[0].heat, zones[1].heat, zones[2].heat]
	var starved := false
	for i in range(3):
		var zone := zones[i]
		var gust := wind if i == selected else 0.0
		var neighbour: float = maxf(heat_before[maxi(0, i - 1)], heat_before[mini(2, i + 1)])
		var spread_heat := smoothstep(0.43, 0.86, neighbour)
		var choked: bool = gust > 0.0 and zone.smoke > 0.62
		starved = starved or choked
		zone.dry = clampf(zone.dry + delta * (gust * (0.19 if choked else 0.32) + spread_heat * 0.33), 0, 1)
		var airflow := -gust * 0.28 if choked else gust * lerpf(0.13, 0.63, zone.dry)
		var embers := 0.16 if i == 1 else 0.045
		var burning := 0.52 if zone.dry > 0.65 and zone.heat > 0.48 and not choked else 0.0
		zone.heat = clampf(zone.heat + delta * (airflow + spread_heat * 0.32 + burning - 0.12), embers, 1)
		var smoke_gain: float = gust * (1.0 - zone.dry) * 1.31 + (0.18 * zone.heat * (1.0 - zone.dry))
		var vent := 0.0 if choked else (0.10 if gust > 0 else 0.42)
		zone.smoke = clampf(zone.smoke + delta * (smoke_gain - vent), 0, 1)
	if starved and not coughing:
		game.sound.cue("stove_blow", 0.22, 380)
	coughing = starved
	var center: Dictionary = zones[1]
	var text := "阿秀：咳，先停一停，等烟散了。"
	if not coughing:
		if zones[selected].smoke > 0.56:
			text = "阿秀：烟浓了，先松口气。"
		elif center.heat < 0.55:
			text = "阿秀：从灶底的火星吹起。"
		elif minf(zones[0].heat, zones[2].heat) < 0.55:
			text = "阿秀：灶底着了，让火引到两边。"
		else:
			text = "阿秀：柴接上火了，让它烧稳。"
	advice = text
	var burning_all: bool = center.heat >= 0.76 and minf(zones[0].heat, zones[2].heat) >= 0.63
	var vented := maxf(center.smoke, maxf(zones[0].smoke, zones[2].smoke)) < 0.56
	steady = steady + delta if burning_all and vented else 0.0
	if steady < STEADY_SECONDS:
		return false
	game.state.set_ancient_trace("hearth_fire_lit", true)
	return true

func draw_stage(view: Stage) -> void:
	Closeups.stove(view, self)

func cancel() -> void:
	if is_instance_valid(stage):
		stage.close()
