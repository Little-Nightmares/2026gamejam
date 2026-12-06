extends RefCounted

const Life = preload("res://scripts/ancient/life_loop.gd")

const CYCLE := 7.0
const WARNING := 3.0
const HAZARD := 4.5
const ALLEY_CROSS := Vector2(741, 937)
const DOCK_CROSS := Vector2(606, 888)
const ALLEY_BAYS := [Vector2(368,491), Vector2(655,749), Vector2(971,1104), Vector2(1254,1450)]
const DOCK_BAYS := [Vector2(426,611),Vector2(886,1049),Vector2(1144,1307)]

var game
var alley: bool
var age := 0.0
var previous := 0
var steadiness := 1.0
var scared := false
var soothe := 0.0
var seen := false
var crossed := false
var wet_push := 0.0
var look := 0.0
var wind: AudioStreamPlayer
var status: Label
var places: Label

func _init(chapter) -> void:
	game = chapter
	alley = game.state.map_id == "alley"
	var saved: Dictionary = game.state.ancient_trace("escort_progress", {})
	if saved.get("route") == game.state.map_id:
		seen = saved.get("saw_stones",false)
		crossed = saved.get("crossed",false)
	if game.follower_x >= _cross().y:
		seen = true
		crossed = true
	status = _label(Vector2(33,85),16)
	places = _label(Vector2.ZERO,14)

func _label(at: Vector2, size: int) -> Label:
	var label := Label.new()
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color",Color("f4e1aa"))
	label.add_theme_color_override("font_shadow_color",Color("151f24"))
	label.add_theme_constant_override("shadow_offset_x",2)
	label.add_theme_constant_override("shadow_offset_y",2)
	game.hud.add_child(label)
	return label

func close() -> void:
	status.queue_free()
	places.queue_free()
	if is_instance_valid(wind):
		wind.queue_free()

func visible(value: bool) -> void:
	status.visible = value
	places.visible = value

func _cross() -> Vector2:
	return ALLEY_CROSS if alley else DOCK_CROSS

func _shelters() -> Array:
	return ALLEY_BAYS if alley else DOCK_BAYS

func _inside(x: float, limits: Vector2) -> bool:
	return x >= limits.x and x <= limits.y

func phase() -> int:
	var time := fposmod(age,CYCLE)
	return 2 if time >= HAZARD else (1 if time >= WARNING else 0)

func can_leave() -> bool:
	return crossed or game.follower_x >= _cross().y

func tick(delta: float) -> bool:
	age += delta
	var current := phase()
	var x: float = game.state.x
	var lee := _shelters().any(func(bay): return _inside(x,bay))
	var near := absf(x-game.follower_x) < 185.0
	var exposed := _inside(x,_cross()) or _inside(game.follower_x,_cross())
	var shielded:=alley and Life.owned(game.state,"shade")
	if current == 2 and previous != 2:
		if alley:
			_play_wind()
		else:
			game.sound.cue("splash",0.03,200)
	previous = current
	if alley:
		if game.state.facts.get("alley.lamp",false) and absf(game.follower_x-1080.0)<94.0 and near and scared:
			scared=false
			soothe=0.0
		if game.player.lantern_requested and current == 2 and not lee:
			steadiness = maxf(0,steadiness-delta*(0.285 if shielded else 0.57))
			game.renderer.add_shake(delta*0.18)
			game.player.carried_lantern.position.y = game.player.lantern_offset.y + sin(age*26)*8.0
			if steadiness <= 0.0:
				game.player.toggle_lantern()
				game.sound.cue("off")
				scared = true
				soothe = 0.0
				steadiness = 0.76
		else:
			steadiness = minf(1,steadiness+delta*0.65)
		if scared and game.player.lantern_requested and near and (lee or current != 2):
			soothe += delta
			if soothe >= 0.60:
				scared = false
				game.activity_reaction("阿囡：我看得见了。咱们慢慢走。",Vector3(game.follower_x/40.0,0,0))
		if not seen and absf(x-_cross().x) < 104 and game.player.lantern_requested and (lee or current != 2):
			look += delta
			if look >= 0.62:
				seen = true
				_save()
	else:
		if current == 2 and exposed and not lee:
			wet_push += delta
			if wet_push >= 0.33:
				wet_push = 0.0
				game.player.teleport_to(Vector2(maxf(37,x-21),game.player.position.y))
				if _inside(game.follower_x,_cross()):
					game.follower_x -= 11.0
				game.renderer.add_shake(0.13)
		else:
			wet_push = 0.0
	if not crossed and game.follower_x >= _cross().y:
		crossed = true
		_save()
	var message := ""
	if alley and scared:
		message = "阿囡受惊了 · 近身按 L 复燃，等她跟上"
	elif shielded and current==2 and not lee and game.player.lantern_requested:
		message = "灯罩护住了火苗，阿囡紧跟着没掉队"
	elif alley and not seen:
		message = "举灯照清中段积水里的踏石"
	elif not alley and exposed and current == 2:
		message = "高浪拍岸 · 退到高埠石墩"
	elif not crossed:
		message = "踏石已照清 · 慢走带阿囡通过" if alley else "等退浪再带老人过低阶"
	else:
		message = "继续带人去东侧高处"
	_draw(current,lee,message)
	if alley:
		return not scared and (seen or game.follower_x < _cross().x - 27 or x < game.follower_x)
	return current != 2 or not exposed or x < game.follower_x

func _save() -> void:
	game.state.set_ancient_trace("escort_progress",{"route":game.state.map_id,"saw_stones":seen,"crossed":crossed})
	game.save_pending = true

func _draw(current: int, lee: bool, message: String) -> void:
	var names := ["巷风稍歇","穿巷风将至","穿巷阵风"] if alley else ["退浪 · 可以通过","涨浪拍岸预警","高浪 · 暂避"]
	var info := String(names[current])
	var time := fposmod(age,CYCLE)
	if game.state.ancient_trace("hydrology_deduced",false):
		var stop := [WARNING,HAZARD,CYCLE]
		info += "　%.1f 秒%s" % [float(stop[current])-time, "后转潮" if not alley else "后转风"]
	if lee:
		info += "　◆ " + ("屋檐避风位" if alley else "高埠石墩")
	elif alley:
		info += ("　灯焰 %d%%" % int(steadiness*100)) if game.player.lantern_requested else "　灯已熄"
	status.text = info + "\n" + message
	var nearest_x := -999.0
	var x: float = game.state.x
	for bay in _shelters():
		var mid: float = (bay.x+bay.y)*0.5
		if absf(mid-x)<absf(nearest_x-x):
			nearest_x = mid
	places.visible = absf(nearest_x-x) < 310
	var at: Vector2 = game.project_to_hud(Vector3(nearest_x/40,0.65,0.12))
	places.position = at - Vector2(40,20)
	places.text = "◆ 屋檐墙垛" if alley else "◆ 高埠石墩"

func _play_wind() -> void:
	if not is_instance_valid(wind):
		var samples := PackedByteArray()
		const RATE := 12000
		const LENGTH := 30000
		samples.resize(LENGTH*2)
		var rand := RandomNumberGenerator.new()
		rand.seed = 624203
		var low := 0.0
		var mid := 0.0
		for i in range(LENGTH):
			var sample := rand.randf_range(-1,1)
			low = lerpf(low,sample,0.038)
			mid = lerpf(mid,sample,0.13)
			var u := float(i)/LENGTH
			var envelope := pow(sin(PI*u),0.8)*(0.77+0.23*sin(i*0.0019))
			samples.encode_s16(i*2,int((low*2.8 + (mid-low)*1.0)*envelope*17500.0))
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = RATE
		wav.data = samples
		wind = AudioStreamPlayer.new()
		wind.stream = wav
		wind.bus = &"SFX"
		wind.volume_db = -8.0
		wind.process_mode = Node.PROCESS_MODE_PAUSABLE
		game.add_child(wind)
	wind.play()
