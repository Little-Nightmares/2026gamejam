extends "res://scripts/cinematic/opening_street.gd"

# Reuse existing painted wall/woodwork and props. This is the old room's
# interaction layout in the same renderer, pending dedicated interior artwork.
func configure() -> void:
	# Use an opaque plaster crop, not the outdoor wall's broken silhouette.
	for x in [-6.0,-1.5,3.0,7.5,12.0,16.5,21.0]:
		for y in [0.875,2.625,4.375,6.125]:
			card("RoomWall",WORKSHOP,null,Vector3(x,y,-2.8),Vector2(4.5,1.75),
				Rect2(8,22,18,7),Color("#b7aa91"),0)
	prop("LetterBench","bench",Vector3(3.9,0,-0.5),0.95,Color("#d0b697"))
	prop("RoomTools","crates",Vector3(8.8,0,-1.55),0.85,Color("#c5b59d"))
	prop("RoomJars","jars",Vector3(10.3,0,-1.25),0.72,Color("#c5b59d"))
	card("ExitDoor",WORKSHOP,null,Vector3(13,1.5,-2.75),Vector2(3.0*19/37,3.0),
		Rect2(35,30,19,37),Color("#ceb58d"),0)
	lantern("RoomLantern",Vector3(4.8,2.6,-1.0),0.4)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("#e0d3a4")
	paper.roughness = 0.95
	quad("Letter",Vector3(3.9,0.87,-0.35),Vector2(0.28,0.13),paper)

func bind_landmarks(map: Node2D, origin: float, units: float) -> void:
	var bench_x: float = (map.get_node("Interactions/Letter").position.x-origin)/units
	get_node("LetterBench").position.x = bench_x
	get_node("Letter").position.x = bench_x
	get_node("ExitDoor").position.x = (map.get_node("Interactions/Exit").position.x-origin)/units
