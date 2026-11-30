extends RefCounted
## Bakes architectural details into a surface per material for each building.
const Kit = preload("res://scripts/world/cosart_kit.gd")
const ARCH_SHADER = preload("res://shaders/cinematic/ancient_pixel_arch.gdshader")
enum { STONE, PLASTER, WOOD, TILE, CHAR, CUT_STONE, DARK_STONE, DAMP_STONE, RED_WOOD, LAMP_PAPER, IRON }

const GATE_HALF_WIDTH := 2.27
const GATE_SPRING := 1.82
const GATE_RISE := 1.70
const GATE_FACE := 0.28
const GATE_BACK := -3.36
const LEAF_WIDTH := 4.70
const LEAF_DEPTH := 0.09
const TILE_SPACING := 0.245

var surfaces: Dictionary = {}
var roof_pose := Transform3D.IDENTITY


func begin(parent: Node3D, label: String, at: Vector3) -> Node3D:
	surfaces.clear()
	var building := Node3D.new()
	building.name = label
	building.position = at
	parent.add_child(building)
	return building


func finish(building: Node3D) -> void:
	var palette := [
		["59666a", "334b3e", STONE], ["8b9291", "5e6765", PLASTER],
		["514036", "3c352e", WOOD], ["3e474e", "333c45", TILE],
		["373337", "211d21", CHAR], ["697478", "405345", STONE],
		["444e51", "35443c", STONE], ["414f4d", "253c31", STONE],
		["644035", "3d3029", WOOD], ["62452d", "583621", WOOD],
		["423e3b", "2c2929", CHAR],
	]
	var mesh := ArrayMesh.new()
	for finish_id: int in surfaces:
		var tool: SurfaceTool = surfaces[finish_id]
		var entry: Array = palette[finish_id]
		var material := ShaderMaterial.new()
		material.shader = ARCH_SHADER
		material.set_shader_parameter("base_color", Color(entry[0]))
		material.set_shader_parameter("accent_color", Color(entry[1]))
		material.set_shader_parameter("mat_mode", entry[2])
		if finish_id == CUT_STONE:
			material.set_shader_parameter("mortar_strength", 0.10)
		material.set_shader_parameter("wet_origin", building.position.y + (0.62 if finish_id == DAMP_STONE else 0.0))
		if finish_id == LAMP_PAPER:
			var paper := StandardMaterial3D.new()
			paper.albedo_color = Color(entry[0])
			paper.emission_enabled = true
			paper.emission = Color("b67a40")
			paper.emission_energy_multiplier = 0.43
			paper.roughness = 0.91
			tool.set_material(paper)
		else:
			tool.set_material(material)
		tool.index()
		tool.commit(mesh)
	var model := MeshInstance3D.new()
	model.name = "ArchitecturalMasonryAndTimber"
	model.mesh = mesh
	building.add_child(model)
	surfaces.clear()


func face(kind: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3) -> void:
	var tool: SurfaceTool = surfaces.get(kind)
	if tool == null:
		tool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		surfaces[kind] = tool
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 0.00000001:
		return
	normal = normal.normalized()
	var vertices := [a, c, b, a, d, c]
	if normal.dot(outward) < 0.0:
		normal = -normal
		vertices = [a, b, c, a, c, d]
	if roof_pose == Transform3D.IDENTITY:
		tool.set_normal(normal)
		for vertex: Vector3 in vertices:
			tool.add_vertex(vertex)
	else:
		tool.set_normal(roof_pose.basis * normal)
		for vertex: Vector3 in vertices:
			tool.add_vertex(roof_pose * vertex)


func taper_block(kind: int, lower: Vector4, upper: Vector4, low_y: float, high_y: float, pose := Transform3D.IDENTITY) -> void:
	var a := pose * Vector3(lower.x, low_y, lower.z)
	var b := pose * Vector3(lower.y, low_y, lower.z)
	var c := pose * Vector3(lower.y, low_y, lower.w)
	var d := pose * Vector3(lower.x, low_y, lower.w)
	var e := pose * Vector3(upper.x, high_y, upper.z)
	var f := pose * Vector3(upper.y, high_y, upper.z)
	var g := pose * Vector3(upper.y, high_y, upper.w)
	var h := pose * Vector3(upper.x, high_y, upper.w)
	face(kind, a,b,c,d, pose.basis * Vector3.DOWN)
	face(kind, e,f,g,h, pose.basis * Vector3.UP)
	face(kind, a,b,f,e, pose.basis * Vector3.FORWARD)
	face(kind, d,c,g,h, pose.basis * Vector3.BACK)
	face(kind, a,d,h,e, pose.basis * Vector3.LEFT)
	face(kind, b,c,g,f, pose.basis * Vector3.RIGHT)


func block(kind: int, center: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	var half := size * 0.5
	var rect := Vector4(-half.x, half.x, -half.z, half.z)
	taper_block(kind, rect, rect, -half.y, half.y, Transform3D(basis, center))


func timber(kind: int, from: Vector3, to: Vector3, width: float, height: float) -> void:
	var direction := to - from
	var up := Vector3.UP if absf(direction.normalized().y) < 0.98 else Vector3.BACK
	block(kind, (from + to) * 0.5, Vector3(width, height, direction.length()), Basis.looking_at(direction, up))


func plinth(width: float, front: float, back: float, center_x := 0.0) -> void:
	var depth := front - back
	var z := (front + back) * 0.5
	block(DARK_STONE, Vector3(center_x, 0.07, z), Vector3(width + 0.10, 0.26, depth + 0.10))
	var count := ceili(width / 0.83)
	var span := (width + 0.10) / count
	for i in count:
		var x := center_x - (width + 0.10) * 0.5 + (i + 0.5) * span
		block(CUT_STONE, Vector3(x, 0.23, front + 0.008 * (i % 3)), Vector3(span - 0.015, 0.06, 0.16))
	block(STONE, Vector3(center_x, 0.23, back), Vector3(width + 0.10, 0.06, 0.12))
	for x: float in [center_x - width * 0.5, center_x + width * 0.5]:
		block(STONE, Vector3(x, 0.23, z), Vector3(0.10, 0.06, depth - 0.06))


func tile_course(x: float, span: float, from: Vector3, to: Vector3) -> void:
	var crown := PackedFloat32Array([0.0, 0.031, 0.048, 0.029, 0.0])
	for i in 4:
		var a := Vector3(x + span * i / 4.0, crown[i], 0.0)
		var b := Vector3(x + span * (i + 1) / 4.0, crown[i+1], 0.0)
		face(TILE, from + a, from + b, to + b, to + a, Vector3.UP)
		face(TILE, from + a - Vector3.UP * 0.045, from + b - Vector3.UP * 0.045, from + b, from + a,
			Vector3(0.0, 0.0, signf(from.z - to.z)))


func tiled_slope(left: float, right: float, eave: Vector3, ridge: Vector3, damaged := false) -> void:
	var runs := ceili((right - left) / TILE_SPACING)
	var spacing := (right - left) / runs
	var courses := ceili(eave.distance_to(ridge) / 0.43)
	for i in runs:
		var x := left + spacing * i
		var broken := damaged and x > 0.95 + 0.18 * sin(i * 2.17)
		var first_course := 0 if not broken else mini(courses - 1, 2 + i % 3)
		for j in range(first_course, courses):
			var start := eave.lerp(ridge, float(j) / courses) + Vector3.UP * (0.012 * (i % 3))
			var end := eave.lerp(ridge, minf(1.0, float(j + 1) / courses + 0.035))
			tile_course(x, spacing - 0.014, start, end)
		if i % 2 == 0:
			var tail := eave.lerp(ridge, 0.24 + (i % 5) * 0.09) if broken else eave
			tail += Vector3(x + spacing * 0.50, -0.09, 0.0)
			var head := ridge + Vector3(x + spacing * 0.50, -0.11, 0.0)
			timber(CHAR if broken else WOOD, tail, head, 0.086, 0.095)
			if broken:
				timber(CHAR, tail, tail + Vector3(0.043, -0.16 - 0.05 * (i % 3), 0.20), 0.035, 0.045)
	# A continuous roof deck under intact areas seals joints between individual tile runs.
	var deck_end := minf(right, 0.86) if damaged else right
	if deck_end > left:
		var front := eave - Vector3.UP * 0.042
		var top := ridge - Vector3.UP * 0.042
		face(DARK_STONE, front + Vector3.RIGHT * left, front + Vector3.RIGHT * deck_end,
			top + Vector3.RIGHT * deck_end, top + Vector3.RIGHT * left, Vector3.UP)
		face(WOOD, front + Vector3.RIGHT * left, front + Vector3.RIGHT * deck_end,
			top + Vector3.RIGHT * deck_end, top + Vector3.RIGHT * left, Vector3.DOWN)


func ridge_trim(left: float, right: float, y: float, z: float) -> void:
	block(TILE, Vector3((left + right) * 0.5, y + 0.045, z), Vector3(right - left, 0.15, 0.24))
	block(DARK_STONE, Vector3((left + right) * 0.5, y - 0.022, z), Vector3(right - left + 0.06, 0.045, 0.31))
	for side: float in [-1.0, 1.0]:
		var x := left if side < 0.0 else right
		timber(TILE, Vector3(x - side * 0.31, y + 0.07, z), Vector3(x + side * 0.07, y + 0.17, z), 0.18, 0.10)
		timber(TILE, Vector3(x + side * 0.06, y + 0.16, z), Vector3(x + side * 0.21, y + 0.31, z), 0.135, 0.09)


func roof(left: float, right: float, eave_y: float, front: float, back: float, damaged := false, overhang := 0.54) -> void:
	var middle := (front + back) * 0.5
	var peak := eave_y + (front + overhang - middle) * tan(deg_to_rad(29.0))
	var ridge := Vector3(0.0, peak, middle)
	tiled_slope(left - 0.12, right + 0.12, Vector3(0.0, eave_y, front + overhang), ridge, damaged)
	tiled_slope(left - 0.12, right + 0.12, Vector3(0.0, eave_y, back - overhang), ridge)
	ridge_trim(left - 0.15, right + 0.15, peak, middle)
	var end := minf(right, 0.94) if damaged else right
	block(WOOD, Vector3((left + end) * 0.5, eave_y - 0.11, front + overhang - 0.03),
		Vector3(end - left + 0.20, 0.12, 0.14))
	if damaged:
		for fraction: float in [0.45, 0.70]:
			var z := lerpf(front + overhang, middle, fraction)
			var y := lerpf(eave_y, peak, fraction) - 0.13
			timber(CHAR, Vector3(0.62,y,z), Vector3(right - fraction,y - 0.05,z), 0.10, 0.095)


func horse_head(x: float, front: float, back: float, eave_y: float, damaged := false, base_y := 0.24) -> void:
	var y_steps := [0.27, 0.72, 1.46, 0.72, 0.27] if not damaged else [-0.42, 0.22, 0.78, 0.72, 0.27]
	var stops := [0.0, 0.18, 0.36, 0.64, 0.82, 1.0]
	for i in 5:
		var a := lerpf(front + 0.14, back - 0.14, stops[i])
		var b := lerpf(front + 0.14, back - 0.14, stops[i+1])
		var top: float = eave_y + y_steps[i]
		var burned := damaged and i < 3
		block(CHAR if burned else PLASTER, Vector3(x, (base_y + top) * 0.5, (a + b) * 0.5),
			Vector3(0.23, top - base_y, a - b))
		block(DARK_STONE, Vector3(x, base_y + 0.26, (a + b) * 0.5), Vector3(0.25, 0.20, a - b))
		block(TILE if not burned else CHAR, Vector3(x, top + 0.031, (a + b) * 0.5),
			Vector3(0.40, 0.09, a - b + 0.12))
		for tile in ceili((a - b) / 0.16):
			var z := a - (tile + 0.5) * 0.16
			block(TILE, Vector3(x, top + 0.084, z), Vector3(0.43, 0.055, 0.10))
		if i != 2:
			block(WOOD if not burned else CHAR, Vector3(x, top - 0.21, (a + b) * 0.5), Vector3(0.34, 0.115, 0.12))


func posts(left: float, right: float, y: float, front: float) -> void:
	for x: float in [left + 0.11, right - 0.11]:
		block(CUT_STONE, Vector3(x,0.34,front), Vector3(0.30,0.19,0.30))
		block(WOOD, Vector3(x,(y + 0.40) * 0.5,front), Vector3(0.19,y - 0.40,0.22))
		timber(WOOD, Vector3(x,y - 0.53,front), Vector3(x,y - 0.10,front + 0.36), 0.14, 0.13)
		block(WOOD, Vector3(x,y - 0.13,front + 0.23), Vector3(0.24,0.13,0.44))
	block(WOOD, Vector3((left + right) * 0.5,y - 0.18,front), Vector3(right - left,0.18,0.24))


func shop(parent: Node3D, label: String, at: Vector3, tint: Color,
		uv: Vector4, mirrored: bool, bays: Array, depth: float, sign_position := Vector3.ZERO) -> Node3D:
	var building := begin(parent, label, at)
	var frontage := Kit.card(building,"PaintedFrontage","env_01_ancient_shops","frontage",Vector3.ZERO,
		tint,1.0,1.0,false,false,uv,mirrored)
	var card_mesh := frontage.mesh as QuadMesh
	var width := card_mesh.size.x
	var front := -0.045
	var back := -depth
	plinth(width, front + 0.05, back)
	for i in range(bays.size() - 1):
		var left: float = (bays[i] - 0.5) * width
		var right: float = (bays[i+1] - 0.5) * width
		var mid := (left + right) * 0.5
		var eave: float = card_mesh.size.y - 0.44 - 0.10 * (i % 2)
		# The opaque panels sit directly behind the painted doors and windows.
		block(WOOD, Vector3(mid,eave * 0.5,-0.19), Vector3(right-left-0.10,eave,0.23))
		block(PLASTER, Vector3(mid,eave * 0.51,back), Vector3(right-left,eave,0.22))
		horse_head(left, front, back, eave)
		if i == bays.size() - 2:
			horse_head(right, front, back, eave)
		posts(left, right, eave, front + 0.13)
		roof(left + 0.10,right - 0.10,eave,front,back)
		var belt_y: float = card_mesh.size.y * 0.56
		block(WOOD, Vector3(mid,belt_y - 0.05,front + 0.035), Vector3(right-left,0.09,0.16))
		tiled_slope(left + 0.09,right - 0.09,Vector3(0,belt_y,front + 0.24),Vector3(0,belt_y + 0.10,front))
	if sign_position != Vector3.ZERO:
		block(WOOD,sign_position-Vector3(0,0,0.094),Vector3(2.24,0.42,0.16))
		for x: float in [-0.87,0.87]:
			var end := sign_position+Vector3(x,0.14,-0.13)
			timber(WOOD,end-Vector3(0,0.11,0.39),end,0.11,0.105)
	finish(building)
	return building


func workshop(parent: Node3D, damaged: bool) -> Node3D:
	var label := "Damaged" if damaged else "Intact"
	var building := begin(parent, label, Vector3.ZERO)
	# The front painting keeps its native texel density. The long roof is built above it.
	Kit.card(building,"PaintedDoorAndWalls","env_01_ancient_workshop_ext",label.to_lower(),Vector3.ZERO,
		Color("c8bfb0") if damaged else Color("d4cbb8"),1.0,1.0,false,false,Vector4(0,15.0/53.0,1,38.0/53.0))
	var front := -0.02
	var back := -4.0
	plinth(7.10,front + 0.06,back)
	for span: Vector2 in [Vector2(-3.53,-2.02),Vector2(-0.73,3.53)]:
		block(PLASTER, Vector3((span.x + span.y) * 0.5,1.64,-0.23), Vector3(span.y-span.x,2.81,0.36))
	# Keep the art's asymmetric doorway; open recess, inner lintel, jambs and threshold.
	for x: float in [-2.03,-0.74]:
		block(CUT_STONE,Vector3(x,0.31,0.08),Vector3(0.30,0.25,0.38))
		block(WOOD,Vector3(x,1.36,0.04),Vector3(0.16,2.10,0.47))
	block(WOOD,Vector3(-1.385,2.49,0.07),Vector3(1.48,0.23,0.37))
	block(DARK_STONE,Vector3(-1.385,0.27,-0.01),Vector3(1.10,0.065,0.43))
	block(WOOD,Vector3(0,3.06,0.03),Vector3(2.13,0.27,0.33))
	block(WOOD,Vector3(0,2.99,0.56),Vector3(2.06,0.45,0.23))
	for x: float in [-0.76,0.76]:
		timber(WOOD,Vector3(x,3.05,0.15),Vector3(x,3.10,0.61),0.095,0.10)
	block(WOOD,Vector3(-1.46,2.46,0.18),Vector3(0.33,0.10,0.58))
	block(WOOD,Vector3(0,1.65,back),Vector3(7.14,2.85,0.21))
	posts(-3.54,3.54,3.24,0.10)
	if damaged:
		for i in 8:
			var x := 1.23 + i * 0.29
			var top := 3.16 + 0.17 * sin(i * 2.36)
			block(CHAR,Vector3(x,top - 0.28,-0.51 - 0.12 * (i % 3)),Vector3(0.29,0.61,0.32))
			timber(CHAR,Vector3(x,top - 0.18,-0.44),Vector3(x + 0.12*cos(i*3.6),top - 0.42,0.12),
				0.06 + i % 2 * 0.028,0.075)
		for i in 7:
			var x := 1.0 + i * 0.32
			var z := 0.26 + 0.24 * sin(i * 3.85)
			block(CHAR if i % 3 != 0 else TILE,Vector3(x,0.29 + 0.035 * (i % 3),z),
				Vector3(0.26,0.10,0.16),Basis(Vector3.UP, i * 1.53))
	# Front gate roof and a higher, slightly recessed main hall.
	tiled_slope(-3.68,3.68,Vector3(0,3.21,0.57),Vector3(0,3.91,-0.67),damaged)
	tiled_slope(-3.68,3.68,Vector3(0,3.21,-1.91),Vector3(0,3.91,-0.67))
	ridge_trim(-3.64,3.64,3.91,-0.67)
	for x: float in [-2.93,2.93]:
		horse_head(x,-1.35,back,4.16,damaged and x > 0)
	block(PLASTER,Vector3(0,2.2,-1.53),Vector3(5.72,3.74,0.25))
	block(PLASTER,Vector3(0,2.19,back + 0.04),Vector3(5.72,3.68,0.24))
	roof(-2.82,2.82,4.16,-1.38,back,damaged,0.48)
	finish(building)
	building.visible = not damaged
	return building

func arch_profile(angle: float, radius: float) -> Vector2:
	return Vector2(cos(angle) * (GATE_HALF_WIDTH + radius), GATE_SPRING + sin(angle) * (GATE_RISE + radius))


func extrude_profile(kind: int, outline: PackedVector2Array, front: float, back: float) -> void:
	var a := Vector3(outline[0].x,outline[0].y,front)
	var b := Vector3(outline[1].x,outline[1].y,front)
	var c := Vector3(outline[2].x,outline[2].y,front)
	var d := Vector3(outline[3].x,outline[3].y,front)
	var depth := Vector3(0,0,back - front)
	face(kind,a,b,c,d,Vector3.BACK)
	face(kind,a+depth,b+depth,c+depth,d+depth,Vector3.FORWARD)
	var points := [a,b,c,d]
	var center := (a+b+c+d) * 0.25
	for i in 4:
		var p: Vector3 = points[i]
		var q: Vector3 = points[(i+1)%4]
		face(kind,p,q,q+depth,p+depth,(p+q)*0.5-center)


func barrel(front: float, back: float, interior := false) -> void:
	const ROOF_Y := 4.65
	const COUNT := 28
	# The arch is an opening in the wall profile, extruded through both faces.
	for i in COUNT:
		var a := arch_profile(PI * i / COUNT,0.0)
		var b := arch_profile(PI * (i+1) / COUNT,0.0)
		extrude_profile(STONE,PackedVector2Array([a,b,Vector2(b.x,ROOF_Y),Vector2(a.x,ROOF_Y)]),front,back)
	for side: float in [-1.0,1.0]:
		var x := side * (GATE_HALF_WIDTH + 0.115)
		block(DAMP_STONE if interior else DARK_STONE,Vector3(x,(GATE_SPRING - 0.58) * 0.5,(front+back)*0.5),
			Vector3(0.23,GATE_SPRING + 0.58,front-back))


func arch_collars() -> void:
	const STONES := 15
	for front_face: bool in [true,false]:
		var face_z := GATE_FACE + 0.081 if front_face else GATE_BACK - 0.063
		var rear_z := 0.236 if front_face else GATE_BACK + 0.12
		for i in STONES:
			var from := PI * i / STONES + 0.009
			var to := PI * (i+1) / STONES - 0.009
			var extent := 0.38 + 0.027 * (i % 3)
			var key := i * 2 == STONES - 1
			var profile := PackedVector2Array([
				arch_profile(from,0.025),arch_profile(to,0.025),
				arch_profile(to,extent + (0.12 if key else 0.0)),arch_profile(from,extent + (0.12 if key else 0.0))])
			extrude_profile(CUT_STONE if i % 3 != 0 else STONE,profile,
				face_z + (0.043 if key else 0.006 * (i % 3)) * (1.0 if front_face else -1.0),rear_z)
		for side: float in [-1.0,1.0]:
			for i in 5:
				var x := side * (GATE_HALF_WIDTH + 0.21)
				var outer := face_z + (0.018 if i == 4 and front_face else 0.0)
				block(CUT_STONE if i % 2 == 0 else STONE,Vector3(x,0.175+i*0.365,(outer+rear_z)*0.5),
					Vector3(0.37 + 0.025 * (i % 2),0.355,absf(outer-rear_z)))


func wall_pier(side: float) -> void:
	var low := Vector4(2.43,5.20,GATE_BACK,GATE_FACE-0.035)
	var high := Vector4(2.43,4.94,GATE_BACK+0.12,GATE_FACE-0.13)
	if side < 0:
		low = Vector4(-low.y,-low.x,low.z,low.w)
		high = Vector4(-high.y,-high.x,high.z,high.w)
	taper_block(STONE,low,high,-0.56,4.65)
	for course in 12:
		var y := -0.36 + 0.416 * course
		var edge := 5.17 - (y+0.40)*0.055
		var start := 2.52
		var i := 0
		while start < edge - 0.045:
			var width := minf(edge - start, [0.81,1.13,0.96,1.27][(course + i) % 4])
			var z := 0.29 - (y + 0.35) * 0.02
			block(CUT_STONE if (course + i) % 5 == 0 else STONE,
				Vector3(side*(start+width/2.0),y,z+0.008*((course+i)%3)),Vector3(width-0.026,0.391,0.17))
			start += width
			i += 1
		for i2 in 4:
			# Wider quoins bind the front masonry into the battered wing wall.
			var z := lerpf(GATE_FACE-0.23,GATE_BACK+0.24,(float(i2)+0.5)/4.0)
			block(CUT_STONE if (i2+course)%5==0 else STONE,
				Vector3(side*(edge-0.08),y,z),Vector3(0.22,0.390,0.85))


func gate_walkway() -> void:
	for i in 13:
		var x := (i - 6) * 0.77
		# Split the deck and its cap at the mortise. The leaf rises above the walkway.
		block(CUT_STONE,Vector3(x,4.63,-1.625),Vector3(0.75,0.19,3.42))
		block(CUT_STONE,Vector3(x,4.63,0.291),Vector3(0.75,0.19,0.104))
		for j in 4:
			block(STONE if (i+j)%3==0 else CUT_STONE,Vector3(x,4.745,-0.405-j*0.84),
				Vector3(0.75,0.047,0.82))
	for z: float in [0.392,GATE_BACK+0.25]:
		var front := z > 0.0
		var depth := 0.26 if front else 0.52
		block(STONE,Vector3(0,4.96,z),Vector3(10.10,0.44,depth))
		block(CUT_STONE,Vector3(0,4.76,z),Vector3(10.27,0.12,depth+0.04))
		for i in 9:
			var x := (i - 4) * 1.16
			block(STONE,Vector3(x,5.43,z),Vector3(0.66,0.57,depth-0.02))
			block(CUT_STONE,Vector3(x,5.74,z),Vector3(0.75,0.13,depth+0.036))
			block(DARK_STONE,Vector3(x,5.34,z+depth*0.5-0.008),Vector3(0.093,0.21,0.020))
	for x: float in [-4.76,4.76]:
		block(STONE,Vector3(x,4.98,-1.44),Vector3(0.49,0.47,3.18))
		for z: float in [-0.87,-2.07]:
			block(STONE,Vector3(x,5.43,z),Vector3(0.48,0.57,0.62))
			block(CUT_STONE,Vector3(x,5.74,z),Vector3(0.58,0.13,0.72))


func watergate(parent: Node3D, at: Vector3) -> Node3D:
	var building := begin(parent,"WatergateStone",at)
	# GateLeaf runs at local z=0.17. Leave 0.09..0.236 as a continuous mortise
	# between the rear barrel and the front voussoirs throughout its y travel.
	barrel(0.09,GATE_BACK,true)
	barrel(GATE_FACE,0.237)
	for side: float in [-1.0,1.0]:
		wall_pier(side)
		block(STONE,Vector3(side*2.384,2.045,-1.636),Vector3(0.234,5.21,3.448))
		block(STONE,Vector3(side*2.384,2.045,0.259),Vector3(0.234,5.21,0.043))
		block(DARK_STONE,Vector3(side*2.391,1.76,0.178),Vector3(0.052,4.62,0.121))
		block(CUT_STONE,Vector3(side*2.41,-0.43,-1.53),Vector3(0.30,0.20,3.70))
		# Projecting ironwood lamp brackets reach from the stone into the existing lamp art.
		timber(WOOD,Vector3(side*2.69,2.63,0.30),Vector3(side*2.44,2.63,0.48),0.105,0.10)
		block(CUT_STONE,Vector3(side*2.69,2.60,0.316),Vector3(0.19,0.31,0.074))
	arch_collars()
	block(DARK_STONE,Vector3(0,4.20,0.328),Vector3(2.73,0.72,0.15))
	block(CUT_STONE,Vector3(0,3.83,0.357),Vector3(2.80,0.11,0.22))
	gate_walkway()
	gate_crest_and_fittings()
	finish(building)
	gate_wings(building)
	gate_tower(building)
	return building


func gate_leaf(leaf: Node3D) -> void:
	surfaces.clear()
	var plank_width := LEAF_WIDTH / 12.0
	for i in 12:
		var x := -LEAF_WIDTH*0.5+(i+0.5)*plank_width
		block(WOOD,Vector3(x,0.285,-0.008*(i%3)),Vector3(plank_width-0.009,3.77,LEAF_DEPTH-0.025))
		for y: float in [-1.38,0.15,1.83]:
			block(DARK_STONE,Vector3(x,y,0.049),Vector3(0.053,0.053,0.025),Basis(Vector3.BACK,PI/4))
	for y: float in [-1.38,0.15,1.83]:
		block(WOOD,Vector3(0,y,0.010),Vector3(LEAF_WIDTH,0.115,LEAF_DEPTH))
	for x: float in [-2.27,2.27]:
		block(DARK_STONE,Vector3(x,0.285,0.018),Vector3(0.15,3.76,0.083))
	finish(leaf)

## Adds construction immediately behind and around a painted elevation. The supplied
## span is the visible width of the artwork; the artwork keeps its own material.
func fronted_hall(building: Node3D, width: float, depth: float, eave: float, bays: Array,
		masonry := false, upper_gallery := false) -> void:
	surfaces.clear()
	var front := -0.075
	var back := front - depth
	var half := width * 0.5
	plinth(width, front, back)
	block(STONE if masonry else WOOD, Vector3(0,eave*0.49,-0.23), Vector3(width-0.08,eave*0.88,0.29))
	block(STONE if masonry else PLASTER, Vector3(0,eave*0.51,back), Vector3(width,eave,0.23))
	horse_head(-half,front,back,eave)
	horse_head(half,front,back,eave)
	roof(-half+0.08,half-0.08,eave,front,back)
	for i in range(bays.size()-1):
		var left: float = (float(bays[i])-0.5)*width
		var right: float = (float(bays[i+1])-0.5)*width
		posts(left,right,eave,front+0.12)
		var panel := (left+right)*0.5
		block(WOOD,Vector3(panel,eave-0.32,front+0.10),Vector3(right-left-0.26,0.071,0.14))
		if upper_gallery:
			var y := eave*0.48
			block(WOOD,Vector3(panel,y-0.10,front+0.01),Vector3(right-left,0.14,0.33))
			tiled_slope(left+0.10,right-0.10,Vector3(0,y,front+0.21),Vector3(0,y+0.09,front-0.025))
	for x: float in [-half,half]:
		for i in 3:
			block(WOOD,Vector3(x,eave-0.16,lerpf(front,back,(i+1)/4.0)),
				Vector3(0.40,0.10,0.13))
	finish(building)


## The rice hall faces the street with its gable. The right-hand hoist sits
## outside the stone shell, under a beam continuous with the front frame.
func rice_warehouse(building: Node3D) -> void:
	surfaces.clear()
	var center := -0.48
	var width := 8.78
	var left := center-width*0.5
	var right := center+width*0.5
	var eave := 3.64
	var depth := 4.05
	var peak := eave+(width*0.5+0.32)*tan(deg_to_rad(29.0))
	plinth(width,-0.04,-depth,center)
	for half: Vector2 in [Vector2(left,center),Vector2(center,right)]:
		extrude_profile(PLASTER,PackedVector2Array([
			Vector2(half.x,0.22),Vector2(half.y,0.22),
			Vector2(half.y,peak-0.10 if half.y==center else eave-0.09),
			Vector2(half.x,peak-0.10 if half.x==center else eave-0.09)
		]),-0.11,-depth)
	roof_pose=Transform3D(Basis(Vector3.UP,PI*0.5),Vector3(center,0,0))
	roof(-0.28,depth,eave,width*0.5,-width*0.5,false,0.32)
	roof_pose=Transform3D.IDENTITY
	posts(left+0.08,right-0.08,eave,0.05)
	for side: float in [-1.0,1.0]:
		var x := center+side*2.13
		block(CUT_STONE,Vector3(x,0.33,0.12),Vector3(0.26,0.19,0.30))
		block(WOOD,Vector3(x,1.86,0.08),Vector3(0.16,2.94,0.28))
	tiled_slope(center-2.55,center+2.55,Vector3(0,3.48,0.55),Vector3(0,3.69,0.01))
	block(WOOD,Vector3(right+0.04,1.89,0.10),Vector3(0.21,3.56,0.23))
	timber(WOOD,Vector3(right,3.67,0.16),Vector3(5.20,3.67,0.16),0.21,0.24)
	timber(WOOD,Vector3(right,3.07,0.14),Vector3(right+0.73,3.65,0.16),0.15,0.16)
	finish(building)


## An open roadside shelter, or the covered work bay in the bamboo courtyard.
func open_shed(building: Node3D, width: float, depth: float, eave: float, platform := true) -> void:
	surfaces.clear()
	var half := width*0.5
	if platform:
		plinth(width,0.14,-depth)
	for z: float in [0.03,-depth+0.14]:
		posts(-half,half,eave,z)
		for x: float in [-half+0.11,half-0.11]:
			timber(WOOD,Vector3(x,eave-0.49,z),Vector3(x*0.81,eave-0.14,z),0.105,0.13)
	for x: float in [-half+0.11,half-0.11]:
		timber(WOOD,Vector3(x,eave-0.15,0.03),Vector3(x,eave-0.15,-depth+0.14),0.16,0.20)
	roof(-half,half,eave,0.03,-depth,false,0.48)
	finish(building)


func screen_wall(building: Node3D, width: float, height: float, depth: float) -> void:
	surfaces.clear()
	plinth(width,0.02,-depth)
	block(PLASTER,Vector3(0,height*0.5,-depth*0.5),Vector3(width-0.13,height,depth))
	for x: float in [-width*0.5,width*0.5]:
		block(STONE,Vector3(x,height*0.49,-depth*0.5),Vector3(0.36,height,depth+0.12))
	block(DARK_STONE,Vector3(0,height-0.06,-depth*0.5),Vector3(width+0.15,0.14,depth+0.22))
	roof(-width*0.5,width*0.5,height,0.02,-depth,false,0.32)
	finish(building)


## Stepped alley wall returns and lintel leave the doorway clear of masonry.
func alley_gable(building: Node3D, width: float, height: float, mirrored: bool) -> void:
	surfaces.clear()
	var half := width*0.5
	var flank := 1.0 if mirrored else -1.0
	var door := width*0.115
	var depth := 1.0
	for i in 5:
		var a := -half+width*i/5.0
		var b := -half+width*(i+1)/5.0
		var step_height: float = [0.92,0.84,0.72,0.61,0.51][4-i if mirrored else i]*height
		var foot := height*0.31 if i==2 else 0.0
		block(PLASTER,Vector3((a+b)*0.5,(step_height+foot)*0.5,-0.10-depth*0.5),Vector3(b-a,step_height-foot,depth))
		block(TILE,Vector3((a+b)*0.5,step_height+0.05,-0.10-depth*0.5),Vector3(b-a+0.10,0.11,depth+0.33))
		for j in ceili((b-a)/0.18):
			block(TILE,Vector3(a+(j+0.5)*0.18,step_height+0.12,-depth*0.5),Vector3(0.095,0.055,depth+0.38))
	for side: float in [-1.0,1.0]:
		var x := side*door
		block(STONE,Vector3(x,height*0.147,-0.10),Vector3(0.22,height*0.30,0.52))
		var edge := side*half
		var pier_width := absf(edge-x)-0.10
		plinth(pier_width,0.01,-depth,(edge+x)*0.5)
	block(WOOD,Vector3(0,height*0.32,-0.02),Vector3(door*2.34,0.15,0.38))
	block(PLASTER,Vector3(flank*(half-0.12),height*0.28,-1.36),Vector3(0.24,height*0.55,1.60))
	finish(building)


func covered_corridor(building: Node3D, width: float, depth: float, eave: float) -> void:
	surfaces.clear()
	var half := width*0.5
	var opening := width*0.19
	for side: float in [-1.0,1.0]:
		var x := side*(half+opening)*0.5
		plinth(half-opening,0.12,-depth,x)
		block(PLASTER,Vector3(x,eave*0.43,-depth),Vector3(half-opening,eave*0.82,0.22))
		block(WOOD,Vector3(x,eave*0.77,-0.23),Vector3(half-opening,eave*0.42,0.30))
	for z: float in [0.00,-depth*0.5,-depth+0.13]:
		for x: float in [-half+0.15,-opening,opening,half-0.15]:
			block(CUT_STONE,Vector3(x,0.18,z),Vector3(0.31,0.37,0.30))
			block(WOOD,Vector3(x,eave*0.51,z),Vector3(0.18,eave*0.93,0.21))
			timber(WOOD,Vector3(x,eave-0.62,z),Vector3(x+signf(-x)*0.45,eave-0.18,z),0.14,0.14)
		block(WOOD,Vector3(0,eave-0.13,z),Vector3(width,0.20,0.22))
	roof(-half,half,eave,-0.02,-depth,false,0.42)
	for x: float in [-opening-0.03,opening+0.03]:
		horse_head(x,-0.02,-depth,eave,false,eave*0.65)
	finish(building)


## Fit the barrel to the side elevation and expose a real stone soffit at either end.
func stone_bridge(building: Node3D, width: float, depth: float, rise: float, radius: float, crown: float) -> void:
	surfaces.clear()
	const SEGMENTS := 24
	var half := width*0.5
	var front := -0.075
	var back := -depth
	var foot := -0.08
	for i in SEGMENTS:
		var a := PI*i/SEGMENTS
		var b := PI*(i+1)/SEGMENTS
		var point_a := Vector2(cos(a)*radius,foot+sin(a)*rise)
		var point_b := Vector2(cos(b)*radius,foot+sin(b)*rise)
		extrude_profile(STONE,PackedVector2Array([point_a,point_b,
			Vector2(point_b.x,crown),Vector2(point_a.x,crown)]),front,back)
	for side: float in [-1.0,1.0]:
		block(STONE,Vector3(side*(half+radius)*0.5,(crown+foot)*0.5,(front+back)*0.5),
			Vector3(half-radius,crown-foot,front-back))
	for i in ceili(width/0.58):
		var x := -half+(i+0.5)*width/ceili(width/0.58)
		block(CUT_STONE,Vector3(x,crown+0.02,(back+front)*0.5),Vector3(width/ceili(width/0.58)-0.015,0.11,depth+0.16))
	for i in 13:
		var a := PI*(i+0.05)/13.0
		var b := PI*(i+0.95)/13.0
		extrude_profile(CUT_STONE,PackedVector2Array([
			Vector2(cos(a)*radius,foot+sin(a)*rise),Vector2(cos(b)*radius,foot+sin(b)*rise),
			Vector2(cos(b)*(radius+0.17),foot+sin(b)*(rise+0.17)),Vector2(cos(a)*(radius+0.17),foot+sin(a)*(rise+0.17))]),
			front+0.022,front-0.14)
	finish(building)


func dock_steps(building: Node3D, width: float) -> void:
	surfaces.clear()
	for i in 4:
		var z := 0.53-i*0.42
		var y := -0.10+i*0.18
		for j in 8:
			var n := width/8.0
			block(CUT_STONE,Vector3(-width/2+(j+0.5)*n,y-0.11,z),Vector3(n-0.018,0.24,0.44))
	finish(building)


func jetty(building: Node3D, width: float, depth: float) -> void:
	surfaces.clear()
	var half := width*0.5
	var count := ceili(width/0.24)
	for i in count:
		var x := -half+(i+0.5)*width/count
		block(WOOD,Vector3(x,0.18,-depth*0.5),Vector3(width/count-0.014,0.10,depth+0.05))
	for side: float in [0.0,-depth]:
		timber(WOOD,Vector3(-half,0.075,side),Vector3(half,0.075,side),0.15,0.19)
		for i in 5:
			block(WOOD,Vector3(lerpf(-half+0.20,half-0.20,i/4.0),-0.14,side),Vector3(0.22,0.75,0.24))
	finish(building)

func ring(kind: int, center: Vector3, radius: float, gauge: float) -> void:
	const LINKS := 12
	for i in LINKS:
		var a := TAU*i/LINKS
		var b := TAU*(i+1)/LINKS
		var from := center+Vector3(cos(a),sin(a),0)*radius
		var to := center+Vector3(cos(b),sin(b),0)*radius
		timber(kind,from,to,gauge,gauge)


func gate_crest_and_fittings() -> void:
	# The raised eyebrow sits outside the projecting voussoirs and stops at their shoulders.
	const STONES := 13
	for i in STONES:
		var a := lerpf(0.36,PI-0.36,float(i)/STONES)+0.005
		var b := lerpf(0.36,PI-0.36,float(i+1)/STONES)-0.005
		var profile := PackedVector2Array([arch_profile(a,0.46),arch_profile(b,0.46),
			arch_profile(b,0.56),arch_profile(a,0.56)])
		extrude_profile(CUT_STONE,profile,0.405,0.297)
	# An oak cradle carries the plaque. The gilt painting sits just beyond the moulding.
	block(WOOD,Vector3(0,4.23,0.443),Vector3(2.70,0.61,0.19))
	for y: float in [3.92,4.54]:
		block(RED_WOOD,Vector3(0,y,0.509),Vector3(2.91,0.095,0.16))
	for side: float in [-1.0,1.0]:
		block(RED_WOOD,Vector3(side*1.382,4.23,0.505),Vector3(0.14,0.59,0.15))
		block(CUT_STONE,Vector3(side*1.56,4.23,0.371),Vector3(0.20,0.51,0.14))
		var guard_x := side*3.49
		taper_block(DAMP_STONE,Vector4(guard_x-0.40,guard_x+0.40,0.15,0.91),
			Vector4(guard_x-0.32,guard_x+0.32,0.17,0.76),-0.12,0.68)
		block(CUT_STONE,Vector3(guard_x,0.69,0.465),Vector3(0.69,0.16,0.64))
		block(IRON,Vector3(guard_x,0.46,0.817),Vector3(0.14,0.16,0.054))
		ring(IRON,Vector3(guard_x,0.42,0.865),0.105,0.033)
		# Connect each existing oil-lamp hanger to a stone backplate.
		block(CUT_STONE,Vector3(side*2.64,2.62,0.383),Vector3(0.21,0.40,0.14))
		timber(IRON,Vector3(side*2.65,2.64,0.386),Vector3(side*2.47,2.68,0.545),0.075,0.081)
		timber(WOOD,Vector3(side*2.64,2.54,0.407),Vector3(side*2.47,2.66,0.535),0.052,0.06)


# The wings are built as solid battered sections. Each outer end follows the
# riverbank away from the camera; the raised fighting walk has front/rear merlons.
func gate_wings(gate: Node3D) -> void:
	var wings := begin(gate,"SeaWallWings",Vector3.ZERO)
	wing_section(Vector3(-4.87,4.14,0.11),Vector3(-11.05,3.76,-2.96),2.65)
	wing_section(Vector3(-11.05,3.76,-2.96),Vector3(-24.4,2.94,-7.12),2.65)
	wing_section(Vector3(4.87,4.22,0.11),Vector3(10.72,3.88,-2.40),2.72)
	wing_section(Vector3(10.72,3.88,-2.40),Vector3(15.10,3.13,-5.0),2.72)
	finish(wings)


func wing_point(from: Vector3, to: Vector3, t: float, y: float, setback: float) -> Vector3:
	var p := from.lerp(to,t)
	return Vector3(p.x,y,p.z-setback-(y+0.38)*0.072)


func wing_section(from: Vector3, to: Vector3, depth: float) -> void:
	var low := -0.40
	var fa := wing_point(from,to,0.0,low,0.0)
	var fb := wing_point(from,to,1.0,low,0.0)
	var ta := wing_point(from,to,0.0,from.y,0.0)
	var tb := wing_point(from,to,1.0,to.y,0.0)
	var back := Vector3(0,0,-depth)
	face(STONE,fa,fb,tb,ta,Vector3.BACK)
	face(STONE,fa+back,fb+back,tb+back,ta+back,Vector3.FORWARD)
	face(STONE,ta,tb,tb+back,ta+back,Vector3.UP)
	face(STONE,fa,fa+back,ta+back,ta,-signf(to.x-from.x)*Vector3.RIGHT)
	face(STONE,fb,fb+back,tb+back,tb,signf(to.x-from.x)*Vector3.RIGHT)
	var length := Vector2(to.x-from.x,to.z-from.z).length()
	var courses := ceili(length/0.99)
	for row in 12:
		var y := low+row*0.38+0.01
		if y>=maxf(from.y,to.y):
			break
		var stagger := 0.50 if row%2==1 else 0.0
		for i in range(courses+1):
			var t0 := clampf((i-stagger)/courses,0,1)
			var t1 := clampf((i+1-stagger)/courses,0,1)
			if t1-t0<0.01:
				continue
			var joint := 0.01/length
			var top_a := minf(y+0.363,lerpf(from.y,to.y,t0+joint))
			var top_b := minf(y+0.363,lerpf(from.y,to.y,t1-joint))
			if minf(top_a,top_b)<=y+0.025:
				continue
			var reveal := -0.042-float((i*7+row*13)%5)*0.013
			face(CUT_STONE if (i*5+row*3)%9==0 else STONE,
				wing_point(from,to,t0+joint,y,reveal),wing_point(from,to,t1-joint,y,reveal),
				wing_point(from,to,t1-joint,top_b,reveal),wing_point(from,to,t0+joint,top_a,reveal),Vector3.BACK)
	var heading := atan2(-(to.z-from.z),to.x-from.x)
	var pose := Basis(Vector3.UP,heading)
	var teeth := ceili(length/1.12)
	for i in teeth:
		var t := (i+0.5)/teeth
		var y := lerpf(from.y,to.y,t)
		for offset: float in [0.13,depth-0.22]:
			var p := wing_point(from,to,t,y,offset)
			block(STONE,p+Vector3.UP*0.10,Vector3(length/teeth+0.025,0.30,0.28),pose)
			block(CUT_STONE,p+Vector3.UP*0.245,Vector3(length/teeth+0.026,0.09,0.38),pose)
			block(STONE,p+Vector3.UP*0.435,Vector3(0.56,0.35,0.26),pose)
			block(CUT_STONE,p+Vector3.UP*0.635,Vector3(0.63,0.095,0.34),pose)
		block(CUT_STONE,wing_point(from,to,t,y,depth*0.49)+Vector3.UP*0.018,
			Vector3(length/teeth-0.016,0.085,depth-0.58),pose)
	# Outboard pilasters bind the coping to the battered wall.
	var pier := wing_point(from,to,0.56,0,-0.17)
	var pier_top := lerpf(from.y,to.y,0.56)-0.12
	var pier_pose := Transform3D(pose,pier)
	taper_block(DARK_STONE,Vector4(-0.38,0.38,-0.21,0.27),
		Vector4(-0.25,0.25,-0.32,0.02),low,pier_top,pier_pose)
	block(CUT_STONE,pier+Vector3(0,pier_top,-0.14),Vector3(0.63,0.16,0.51),pose)

func roof_corners(half_span: float, y: float, front: float, back: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-half_span,y,front),Vector3(half_span,y,front),
		Vector3(half_span,y,back),Vector3(-half_span,y,back)])


func hip_sample(low_a: Vector3, low_b: Vector3, high_a: Vector3, high_b: Vector3,
		u: float, v: float, curl: float) -> Vector3:
	var p := low_a.lerp(low_b,u).lerp(high_a.lerp(high_b,u),v)
	var corner := pow(absf(u*2.0-1.0),8.0)
	p.y += curl*corner*pow(1.0-v,2.0)-0.048*sin(v*PI)
	return p


func hip_field(low_a: Vector3, low_b: Vector3, high_a: Vector3, high_b: Vector3, curl: float) -> void:
	var runs := maxi(3,ceili(low_a.distance_to(low_b)/0.205))
	var rise := (low_a+low_b).distance_to(high_a+high_b)*0.5
	var courses := maxi(2,ceili(rise/0.27))
	var eave_normal := ((low_a+low_b)-(high_a+high_b))*Vector3(1,0,1)
	const ROLL := [0.0,0.026,0.041,0.025,0.0]
	for run in runs:
		for course in courses:
			var v0 := float(course)/courses
			var v1 := minf(1.0,float(course+1)/courses+0.027)
			for ridge_piece in 4:
				var u0 := (run+ridge_piece*0.232+0.033)/runs
				var u1 := (run+(ridge_piece+1)*0.232+0.033)/runs
				var crown_a: float = ROLL[ridge_piece]
				var crown_b: float = ROLL[ridge_piece+1]
				var a := hip_sample(low_a,low_b,high_a,high_b,u0,v0,curl)+Vector3.UP*crown_a
				var b := hip_sample(low_a,low_b,high_a,high_b,u1,v0,curl)+Vector3.UP*crown_b
				var c := hip_sample(low_a,low_b,high_a,high_b,u1,v1,curl)+Vector3.UP*crown_b*0.71
				var d := hip_sample(low_a,low_b,high_a,high_b,u0,v1,curl)+Vector3.UP*crown_a*0.71
				face(TILE,a,b,c,d,Vector3.UP)
				if course == 0:
					face(TILE,a-Vector3.UP*0.05,b-Vector3.UP*0.05,b,a,eave_normal)
		if run%2 == 0:
			var u := (run+0.5)/runs
			var tail := hip_sample(low_a,low_b,high_a,high_b,u,0,curl)-Vector3.UP*0.067
			var head := hip_sample(low_a,low_b,high_a,high_b,u,0.57,curl)-Vector3.UP*0.076
			timber(WOOD,tail,head,0.069,0.079)
	# A dark board roof closes the gaps between tiles. Short fascia beams carry the curled edge.
	for i in runs:
		var u0 := float(i)/runs
		var u1 := float(i+1)/runs
		for v in 3:
			var a := hip_sample(low_a,low_b,high_a,high_b,u0,float(v)/3,curl)-Vector3.UP*0.036
			var b := hip_sample(low_a,low_b,high_a,high_b,u1,float(v)/3,curl)-Vector3.UP*0.036
			var c := hip_sample(low_a,low_b,high_a,high_b,u1,float(v+1)/3,curl)-Vector3.UP*0.036
			var d := hip_sample(low_a,low_b,high_a,high_b,u0,float(v+1)/3,curl)-Vector3.UP*0.036
			face(DARK_STONE,a,b,c,d,Vector3.UP)
			face(WOOD,a,b,c,d,Vector3.DOWN)
			if v==0 and curl>0.01:
				timber(RED_WOOD,a-Vector3.UP*0.075,b-Vector3.UP*0.075,0.118,0.115)


func hip_band(eave: PackedVector3Array, shoulder: PackedVector3Array, curl: float) -> void:
	for i in 4:
		var next := (i+1)%4
		hip_field(eave[i],eave[next],shoulder[i],shoulder[next],curl)
		var corner := eave[i]+Vector3.UP*(curl+0.033)
		var peak := shoulder[i]+Vector3.UP*0.053
		var middle := corner.lerp(peak,0.37)-Vector3.UP*0.101
		timber(TILE,corner,middle,0.121,0.103)
		timber(TILE,middle,peak,0.113,0.092)
		var kick := Vector3(signf(corner.x)*0.12,curl*0.43,signf(corner.z+1.75)*0.069)
		timber(TILE,corner.lerp(middle,0.24),corner+kick,0.107,0.092)


func lattice(x: float, y: float, z: float, width: float, height: float, lit: bool) -> void:
	block(WOOD,Vector3(x,y,z-0.055),Vector3(width+0.16,height+0.16,0.15))
	block(LAMP_PAPER if lit else IRON,Vector3(x,y,z+0.023),Vector3(width,height,0.045))
	for side: float in [-1.0,1.0]:
		block(RED_WOOD,Vector3(x+side*width*0.5,y,z+0.067),Vector3(0.061,height+0.11,0.096))
		block(RED_WOOD,Vector3(x,y+side*height*0.5,z+0.067),Vector3(width+0.10,0.061,0.095))
	for i in 5:
		var u := (i-2)*width/6.0
		block(WOOD,Vector3(x+u,y,z+0.063),Vector3(0.041,height,0.063))
	for v: float in [-0.25,0.16]:
		block(WOOD,Vector3(x,y+height*v,z+0.067),Vector3(width,0.047,0.066))
	block(RED_WOOD,Vector3(x,y-height*0.5-0.07,z+0.062),Vector3(width+0.17,0.055,0.134))


func gallery_railing(left: float, right: float, z: float, y: float) -> void:
	for height: float in [0.06,0.35]:
		block(RED_WOOD if height>0.1 else WOOD,Vector3((left+right)*0.5,y+height,z),
			Vector3(right-left,0.082,0.102))
	var count := ceili((right-left)/0.25)
	for i in range(1,count):
		var x := lerpf(left,right,float(i)/count)
		block(WOOD,Vector3(x,y+0.20,z),Vector3(0.055,0.28,0.063))
		if i%2==0:
			block(RED_WOOD,Vector3(x,y+0.22,z+0.016),Vector3(0.10,0.10,0.042),Basis(Vector3.BACK,PI*0.25))


func lift_winch() -> void:
	var y := 5.93
	var z := -0.41
	for x: float in [-1.01,1.01]:
		block(RED_WOOD,Vector3(x,5.53,z),Vector3(0.21,1.37,0.26))
		timber(WOOD,Vector3(x,5.54,z-0.42),Vector3(x,5.91,z),0.12,0.13)
	timber(WOOD,Vector3(-1.33,y,z),Vector3(1.33,y,z),0.13,0.13)
	for x: float in [-0.64,0.64]:
		for i in 10:
			var a := TAU*i/10.0
			var from := Vector3(x-0.26,y+cos(a)*0.153,z+sin(a)*0.153)
			var to := from+Vector3.RIGHT*0.52
			timber(RED_WOOD,from,to,0.11,0.085)
			if i%2==0:
				timber(IRON,from,to,0.043,0.124)
		timber(IRON,Vector3(x,y+0.21,z),Vector3(x,y-0.21,z),0.055,0.073)
	# The forward header clears the upper end of the moving leaf at y=5.97.
	block(WOOD,Vector3(0,6.095,-0.35),Vector3(2.67,0.124,0.19))


func gate_tower(gate: Node3D) -> void:
	var tower := begin(gate,"DoubleEavedTower",Vector3.ZERO)
	const FLOOR := 4.782
	const BEAM := 6.08
	var columns := [-3.82,-2.47,-1.29,1.29,2.47,3.82]
	for z: float in [-0.69,-2.87]:
		block(WOOD,Vector3(0,FLOOR+0.055,z),Vector3(7.80,0.105,0.26))
		for x: float in columns:
			block(CUT_STONE,Vector3(x,FLOOR+0.062,z),Vector3(0.265,0.139,0.261))
			block(RED_WOOD,Vector3(x,5.47,z),Vector3(0.175,1.205,0.176))
			block(WOOD,Vector3(x,5.97,z),Vector3(0.23,0.15,0.255))
			block(RED_WOOD,Vector3(x,6.04,z),Vector3(0.31,0.125,0.32))
			if z>-1.0:
				timber(WOOD,Vector3(x,5.79,z),Vector3(x,6.05,z+0.41),0.109,0.108)
				block(WOOD,Vector3(x,6.075,z+0.267),Vector3(0.19,0.09,0.49))
		block(WOOD,Vector3(0,BEAM,z),Vector3(7.94,0.155,0.24))
	for x: float in [-3.78,3.78]:
		timber(RED_WOOD,Vector3(x,5.99,-2.87),Vector3(x,5.99,-0.69),0.20,0.19)
		block(WOOD,Vector3(x,5.52,-1.79),Vector3(0.17,1.27,0.14))
	for side: float in [-1.0,1.0]:
		gallery_railing(minf(1.32*side,3.78*side),maxf(1.32*side,3.78*side),-0.525,4.91)
		for x: float in [1.91,3.11]:
			lattice(side*x,5.62,-0.94,0.78,0.54,x<2.2)
		block(WOOD,Vector3(side*2.56,5.36,-1.03),Vector3(2.54,0.22,0.19))
		block(WOOD,Vector3(side*2.55,5.60,-2.93),Vector3(2.55,0.85,0.19))
		# Angled brackets and short chain meet the existing warm lamp asset.
		timber(RED_WOOD,Vector3(side*3.80,5.88,-0.68),Vector3(side*4.04,5.92,-0.27),0.078,0.099)
		timber(WOOD,Vector3(side*3.80,5.62,-0.69),Vector3(side*4.00,5.9,-0.31),0.067,0.079)
		timber(IRON,Vector3(side*4.04,5.91,-0.26),Vector3(side*4.04,5.75,-0.26),0.034,0.034)
	lift_winch()

	# Even the fascia stays behind the gate mortise while the leaf is fully raised.
	var lower_eaves := roof_corners(4.27,6.12,-0.12,-3.45)
	var lower_crest := roof_corners(2.99,6.47,-0.92,-2.71)
	hip_band(lower_eaves,lower_crest,0.17)
	block(RED_WOOD,Vector3(0,6.575,-2.02),Vector3(5.98,0.27,1.78))
	for x: float in [-2.36,-1.18,0.0,1.18,2.36]:
		lattice(x,6.615,-1.079,0.89,0.229,absf(x)<2.0)
	for x: float in [-2.94,2.94]:
		block(WOOD,Vector3(x,6.64,-2.025),Vector3(0.16,0.31,1.72))
		for z: float in [-1.58,-2.44]:
			block(RED_WOOD,Vector3(x,6.62,z),Vector3(0.19,0.27,0.11))

	var upper_eaves := roof_corners(3.52,6.69,-0.87,-3.58)
	var shoulder := roof_corners(2.68,6.88,-1.50,-2.99)
	var ridge_a := Vector3(-2.67,7.075,-2.36)
	var ridge_b := Vector3(2.67,7.075,-2.36)
	hip_band(upper_eaves,shoulder,0.103)
	hip_field(shoulder[0],shoulder[1],ridge_a,ridge_b,0.0)
	hip_field(shoulder[2],shoulder[3],ridge_b,ridge_a,0.0)
	face(WOOD,shoulder[0],shoulder[3],ridge_a,ridge_a,Vector3.LEFT)
	face(WOOD,shoulder[2],shoulder[1],ridge_b,ridge_b,Vector3.RIGHT)
	block(TILE,Vector3(0,7.096,-2.36),Vector3(5.42,0.111,0.173))
	for side: float in [-1.0,1.0]:
		var x := side*2.67
		timber(TILE,Vector3(x-side*0.22,7.101,-2.36),Vector3(x+side*0.14,7.204,-2.36),0.129,0.103)
		var gable_corners := [0,3] if side<0 else [1,2]
		var crest := ridge_a if side<0 else ridge_b
		for index: int in gable_corners:
			timber(TILE,shoulder[index]+Vector3.UP*0.029,crest+Vector3.UP*0.037,0.104,0.086)
	finish(tower)
