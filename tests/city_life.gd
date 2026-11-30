extends SceneTree

const MAPS := {
	"res://scenes/ancient/levels/ancient.tscn": ["MarketWalk1", "PlaqueChasi", "临水茶肆"],
	"res://scenes/modern/modern.tscn": ["ModWalk2F", "FoodhallBox1", "永昌新食集"],
	"res://scenes/future/future.tscn": ["FutWalk3F_A", "CabinetEnamel", "明代鱼灯复原展"],
}
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func run() -> void:
	for path in MAPS:
		var level := (load(path) as PackedScene).instantiate()
		root.add_child(level)
		var crew := level.get_node("CityLife")
		crew.set_process(false)
		var actor: MeshInstance3D = crew.get_node(MAPS[path][0])
		var sign_node := level.get_node("Scenery/" + MAPS[path][1])
		var sign_text := ""
		if sign_node.has_meta("sign_text") and sign_node.has_node("SignArt"):
			sign_text = str(sign_node.get_meta("sign_text"))
		elif sign_node.has_node("Text"):
			sign_text = (sign_node.get_node("Text") as Label3D).text
		check(sign_text == MAPS[path][2], "The intended storefront legend is authored in " + path)
		var material := actor.material_override as ShaderMaterial
		var floor_height := float(actor.get_meta("ground_y"))
		var initial_x := actor.position.x
		var frames := {}
		var stops := 0
		for tick in range(60 * 14):
			crew._process(1.0 / 60.0)
			var region: Vector4 = material.get_shader_parameter("uv_rect")
			if region.z < 0.99:
				frames[region] = true
				var sole := actor.position.y - (actor.mesh as QuadMesh).size.y * 0.375
				check(absf(sole - floor_height) < 0.002, "Moving feet stay on the authored floor in " + path)
			else:
				stops += 1
		check(frames.size() >= 9 and stops > 20, "The route plays real gait frames and pauses in " + path)
		check(absf(actor.position.x - initial_x) > 0.25, "The citizen travels along the sidewalk in " + path)
		root.remove_child(level)
		level.free()
	print("CITY_LIFE_RESULT failures=%d" % failures)
	quit(1 if failures else 0)
