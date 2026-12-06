extends "res://scripts/world/ancient_arch_3d.gd"
## Shares the river city's masonry profiles and mesh batching with the ancient chapter.
const MODERN_SHADER = preload("res://shaders/cinematic/modern_pixel_arch.gdshader")
enum { GRIT, TILE_CLAD, CEMENT, SHEET, GLASS, WARM_GLASS, BRICK, ENAMEL, DECK, CLEAR, DARK_STEEL }

func finish(building: Node3D) -> void:
	var palette := [
		["87857b","515a53",0,0.0], ["8f877a","5e6259",1,0.0],
		["5e6666","495650",2,0.0], ["4e6064","3b433f",3,0.0],
		["557278","303d4b",4,0.045], ["b48150","735248",4,0.37],
		["795144","4c423b",1,0.0], ["b2a58a","52594d",3,0.0],
		["676a62","3e4b47",5,0.0], ["6c8c91","536463",4,0.0],
		["394750","2f383b",3,0.0],
	]
	var mesh := ArrayMesh.new()
	for id: int in surfaces:
		var tool: SurfaceTool = surfaces[id]
		var entry: Array = palette[id]
		var material: Material
		if id == CLEAR:
			var glass := StandardMaterial3D.new()
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.albedo_color = Color(0.49,0.62,0.66,0.16)
			glass.roughness = 0.22
			glass.metallic = 0.14
			glass.cull_mode = BaseMaterial3D.CULL_DISABLED
			material = glass
		else:
			var painted := ShaderMaterial.new()
			painted.shader = MODERN_SHADER
			painted.set_shader_parameter("base_tint",Color(entry[0]))
			painted.set_shader_parameter("patina_tint",Color(entry[1]))
			painted.set_shader_parameter("finish_mode",entry[2])
			painted.set_shader_parameter("light_leak",entry[3])
			painted.set_shader_parameter("foot_level",building.position.y)
			if id == TILE_CLAD: painted.set_shader_parameter("brick_pitch",4.0)
			material = painted
		tool.set_material(material)
		tool.index()
		tool.commit(mesh)
	var instance := MeshInstance3D.new()
	instance.name = "Architecture"
	instance.mesh = mesh
	building.add_child(instance)
	surfaces.clear()


func window_bank(mid: Vector3, width: float, height: float, panes: int, warm: bool) -> void:
	block(DARK_STEEL,mid-Vector3(0,0,0.07),Vector3(width+0.10,height+0.11,0.17))
	block(WARM_GLASS if warm else GLASS,mid+Vector3(0,0,0.031),Vector3(width,height,0.045))
	for i in range(panes+1):
		var x := mid.x+lerpf(-width*0.5,width*0.5,float(i)/panes)
		block(SHEET,Vector3(x,mid.y,mid.z+0.056),Vector3(0.058,height+0.12,0.092))
	for y: float in [-height*0.5,0.14*height,height*0.5]:
		block(SHEET,mid+Vector3(0,y,0.056),Vector3(width,0.050,0.091))
	block(CEMENT,mid+Vector3(0,-height*0.5-0.072,0.085),Vector3(width+0.13,0.088,0.23))


func rain_shed(width: float, y: float, z: float, reach: float, posts_y: float = 0.0) -> void:
	var front := z+reach
	var slope := reach*0.125
	var count := ceili(width/0.23)
	var spacing := width/count
	for i in count:
		var x := -width*0.5+(i+0.5)*spacing
		timber(SHEET,Vector3(x,y,z),Vector3(x,y-slope,front),spacing-0.007,0.075)
		if i%2==0:
			timber(DARK_STEEL,Vector3(x,y-0.08,z),Vector3(x,y-slope-0.08,front),0.032,0.043)
	block(SHEET,Vector3(0,y-slope-0.051,front),Vector3(width+0.12,0.097,0.11))
	for x: float in [-width*0.5+0.15,width*0.5-0.15]:
		if posts_y > 0.0:
			timber(DARK_STEEL,Vector3(x,posts_y,front-0.12),Vector3(x,y-slope,front-0.12),0.075,0.075)
		else:
			timber(DARK_STEEL,Vector3(x,y-0.49,z),Vector3(x,y-slope-0.08,front-0.16),0.054,0.069)


func roof_services(width: float, y: float, depth: float) -> void:
	block(CEMENT,Vector3(0,y-0.09,-depth*0.5),Vector3(width+0.12,0.20,depth+0.10))
	for z: float in [-0.055,-depth+0.03]:
		block(GRIT,Vector3(0,y+0.12,z),Vector3(width+0.12,0.27,0.19))
		block(CEMENT,Vector3(0,y+0.28,z),Vector3(width+0.27,0.083,0.27))
	for x: float in [-width*0.5,width*0.5]:
		block(TILE_CLAD,Vector3(x,y+0.11,-depth*0.5),Vector3(0.18,0.27,depth))
		block(CEMENT,Vector3(x,y+0.28,-depth*0.5),Vector3(0.24,0.083,depth))
	var side := width*0.23
	block(CEMENT,Vector3(side,y+0.36,-depth*0.65),Vector3(1.50,0.70,1.18))
	block(ENAMEL,Vector3(side,y+0.74,-depth*0.65),Vector3(1.65,0.13,1.34))
	block(CEMENT,Vector3(-side,y+0.14,-depth*0.42),Vector3(0.95,0.22,0.67))
	var tank := Vector3(-side,y+0.27,-depth*0.42)
	for i in 12:
		var a := TAU*i/12.0
		var b := TAU*(i+1)/12.0
		var p := tank+Vector3(cos(a)*0.48,0,sin(a)*0.37)
		var q := tank+Vector3(cos(b)*0.48,0,sin(b)*0.37)
		face(ENAMEL,p,q,q+Vector3.UP*0.56,p+Vector3.UP*0.56,(p+q)*0.5-tank)
		face(SHEET,p+Vector3.UP*0.56,q+Vector3.UP*0.56,tank+Vector3.UP*0.61,tank+Vector3.UP*0.61,Vector3.UP)
	timber(SHEET,tank+Vector3(0,0.34,0.34),Vector3(-side,y+0.64,-0.20),0.058,0.06)
	timber(SHEET,Vector3(-side,y+0.64,-0.20),Vector3(-side,y+0.54,-0.09),0.058,0.06)


func arcade(building: Node3D, width: float, y: float, depth: float, bays: int, tile: int, pier: bool = false) -> void:
	surfaces.clear()
	block(GRIT,Vector3(0,y*0.47,-depth*0.5-0.08),Vector3(width-0.07,y*0.94,depth-0.15))
	block(CEMENT,Vector3(0,0.09,-0.02),Vector3(width+0.16,0.19,0.38))
	for side: float in [-1.0,1.0]:
		var x := side*width*0.49
		block(tile,Vector3(x,y*0.50,-depth*0.53),Vector3(0.27,y,depth-0.04))
		block(CEMENT,Vector3(x,0.22,-depth*0.55),Vector3(0.32,0.37,depth))
		if y>3.0:
			for z: float in [-depth*0.29,-depth*0.74]:
				block(DARK_STEEL,Vector3(x+side*0.15,y*0.54,z),Vector3(0.09,1.20,0.77))
				block(WARM_GLASS if z>-depth*0.4 else GLASS,Vector3(x+side*0.20,y*0.54,z),Vector3(0.035,0.88,0.63))
				block(CEMENT,Vector3(x+side*0.18,y*0.54-0.52,z),Vector3(0.19,0.09,0.80))
		timber(SHEET,Vector3(x+side*0.14,0.23,-0.43),Vector3(x+side*0.14,y,-0.43),0.067,0.065)
	for i in range(bays+1):
		var x := lerpf(-width*0.5+0.08,width*0.5-0.08,float(i)/bays)
		var column := minf(2.63,y-0.22)
		block(tile,Vector3(x,column*0.5,0.01),Vector3(0.19,column,0.26))
		block(CEMENT,Vector3(x,0.16,0.03),Vector3(0.27,0.31,0.29))
	if pier:
		block(CEMENT,Vector3(0,3.64,0.07),Vector3(width+0.14,0.19,0.29))
		block(SHEET,Vector3(1.0,4.68,0.21),Vector3(3.20,0.70,0.20))
	else:
		rain_shed(width+0.14,minf(2.93,y-0.25),-0.14,0.49)
	roof_services(width,y,depth)
	finish(building)


func rail(length: float, y: float, z: float, height: float, glazed := false) -> void:
	var count := ceili(length/1.42)
	var pitch := length/count
	if glazed:
		for i in count:
			var x := -length*0.5+(i+0.5)*pitch
			face(CLEAR,Vector3(x-pitch*0.5+0.055,y+0.09,z),Vector3(x+pitch*0.5-0.055,y+0.09,z),
				Vector3(x+pitch*0.5-0.055,y+height-0.055,z),Vector3(x-pitch*0.5+0.055,y+height-0.055,z),Vector3.BACK)
	for level: float in [0.09,height]:
		block(SHEET,Vector3(0,y+level,z),Vector3(length+0.05,0.066,0.10))
	for i in range(count+1):
		var x := -length*0.5+i*pitch
		block(DARK_STEEL,Vector3(x,y+height*0.49,z),Vector3(0.078,height,0.091))
		block(CEMENT,Vector3(x,y+0.035,z),Vector3(0.142,0.071,0.153))
		if not glazed and i<count:
			for k in range(1,5):
				block(SHEET,Vector3(x+pitch*k/5.0,y+height*0.54,z),Vector3(0.042,height*0.82,0.046))


func terrace_shell(building: Node3D, width: float, depth: float, is_market: bool) -> void:
	surfaces.clear()
	const DECK_Y := 3.85
	const EAVE := 6.60
	var front := -1.86 if is_market else -2.15
	var kind := BRICK if is_market else TILE_CLAD
	block(kind,Vector3(0,3.25,front-depth*0.61),Vector3(width-0.17,6.50,depth*0.79))
	if is_market:
		# This exposed right-hand bay has a tiled sill, real glass and a lit room behind the mullions.
		var x := width*0.428
		window_bank(Vector3(x,1.63,front-0.71),1.65,2.40,3,true)
		block(BRICK,Vector3(x-0.87,1.61,front-0.39),Vector3(0.14,3.20,0.80))
		block(BRICK,Vector3(x+0.87,1.61,front-0.39),Vector3(0.14,3.20,0.80))
		block(TILE_CLAD,Vector3(x,0.17,front-0.40),Vector3(1.71,0.34,0.90))
		block(CEMENT,Vector3(x,3.01,front-0.32),Vector3(1.88,0.24,1.18))
		roof_pose=Transform3D(Basis.IDENTITY,Vector3(x,0,0))
		rail(1.72,0.22,front+0.05,2.59,true)
		roof_pose=Transform3D.IDENTITY
	for side: float in [-1.0,1.0]:
		var x := side*width*0.5
		block(GRIT,Vector3(x,3.3,front-depth*0.5),Vector3(0.21,6.60,depth))
		for row: float in [1.40,5.00]:
			for k in 3:
				var z := front-0.55-k*1.29
				block(DARK_STEEL,Vector3(x+side*0.117,row,z),Vector3(0.049,1.29,0.87))
				block(WARM_GLASS if k%2==0 else GLASS,Vector3(x+side*0.143,row,z),Vector3(0.021,1.10,0.72))
				block(SHEET,Vector3(x+side*0.158,row,z),Vector3(0.042,1.04,0.038))
		block(CEMENT,Vector3(x,1.80,-0.62),Vector3(0.32,3.60,0.38))
		block(TILE_CLAD,Vector3(x,0.18,-0.62),Vector3(0.51,0.31,0.52))
		timber(SHEET,Vector3(x+side*0.13,0.26,front-0.26),Vector3(x+side*0.13,6.52,front-0.26),0.074,0.073)
	block(GRIT,Vector3(0,DECK_Y-0.13,-2.49),Vector3(width+0.24,0.26,5.89))
	block(CEMENT,Vector3(0,DECK_Y-0.17,0.47),Vector3(width+0.28,0.15,0.23))
	rail(width-0.24,DECK_Y,-0.62,0.74)
	rail(width-0.24,DECK_Y,0.42,0.74)
	for i in 9:
		var x := lerpf(-width*0.5,width*0.5,float(i)/8.0)
		block(DARK_STEEL,Vector3(x,1.62,front+0.115),Vector3(0.068,3.14,0.12))
		if is_market:
			block(SHEET,Vector3(x,5.20,front-0.19),Vector3(0.080,2.31,0.13))
	block(CEMENT,Vector3(0,3.44,front+0.24),Vector3(width+0.28,0.12,0.48))
	block(GRIT,Vector3(0,0.08,front+0.06),Vector3(width+0.08,0.16,0.31))
	roof_pose = Transform3D(Basis.IDENTITY,Vector3(0,0,front+0.30))
	roof_services(width,EAVE,depth+0.52)
	roof_pose = Transform3D.IDENTITY
	finish(building)


func corridor(building: Node3D, length: float, forward_z: float) -> void:
	surfaces.clear()
	block(CEMENT,Vector3(0,-0.126,forward_z-1.12),Vector3(length,0.253,2.47))
	block(SHEET,Vector3(0,-0.14,forward_z+0.11),Vector3(length,0.10,0.12))
	rail(length-0.13,0,forward_z-0.85,0.72)
	rail(length-0.13,0,forward_z-0.06,0.72)
	finish(building)


func stair(building: Node3D, run: float, rise: float) -> void:
	surfaces.clear()
	var z := 0.0
	const STEPS := 19
	var pitch := run/STEPS
	for i in STEPS:
		var x := -run*0.5+(i+0.5)*pitch
		var y := (i+1)*rise/STEPS
		block(CEMENT,Vector3(x,y-0.065,z),Vector3(pitch+0.045,0.13,1.28))
		block(SHEET,Vector3(x-pitch*0.5+0.045,y+0.018,z),Vector3(0.072,0.041,1.24))
		if i%3 == 0:
			block(DARK_STEEL,Vector3(x,y+0.31,0.66),Vector3(0.073,0.64,0.078))
	for side: float in [-1.0,1.0]:
		var z_edge := side*0.67
		for y in [-0.13,0.68]:
			timber(SHEET,Vector3(-run*0.5,y,z_edge),Vector3(run*0.5,rise+y,z_edge),0.105,0.131)
	block(CEMENT,Vector3(run*0.5,1.86,-0.18),Vector3(0.25,3.72,0.25))
	finish(building)


func approach(building: Node3D, run: float, rise: float) -> void:
	surfaces.clear()
	for i in 8:
		var x := -run*0.5+(i+0.5)*run/8.0
		var y := rise*(i+0.5)/8.0
		timber(CEMENT,Vector3(x-run/16.0,y-rise/16.0,-0.66),
			Vector3(x+run/16.0,y+rise/16.0,-0.66),2.36,0.20)
		for z:float in [-0.86,0.46]:
			block(SHEET,Vector3(x,y+0.29,z),Vector3(0.07,0.58,0.073))
	for z:float in [-0.86,0.46]:
		timber(SHEET,Vector3(-run*0.5,0.59,z),Vector3(run*0.5,rise+0.59,z),0.065,0.074)
	finish(building)


func bridge_platform(building: Node3D, length: float) -> void:
	surfaces.clear()
	block(CEMENT,Vector3(0,-0.115,-1.22),Vector3(length,0.23,3.44))
	for x: float in [-length*0.39,length*0.39]:
		for z: float in [-0.69,-2.86]:
			block(CEMENT,Vector3(x,-1.26,z),Vector3(0.43,2.42,0.50))
			block(GRIT,Vector3(x,-2.31,z),Vector3(0.68,0.28,0.68))
	for z: float in [0.43,-2.91]:
		for h: float in [-0.37,0.56]:
			block(SHEET,Vector3(0,h,z),Vector3(length+0.08,0.105,0.14))
		for i in 6:
			var a := (-0.5+i/6.0)*length
			var b := a+length/6.0
			timber(SHEET,Vector3(a,-0.34,z),Vector3(b,0.55,z),0.106,0.111)
			timber(DARK_STEEL,Vector3(a,-0.35,z),Vector3(a,0.57,z),0.118,0.121)
	finish(building)


func ruin(parent: Node3D, at: Vector3) -> Node3D:
	var gate := begin(parent,"WatergateRuin",at)
	# The ancient arch profile, 28-segment barrel and battered wing piers are shared.
	barrel(GATE_FACE,GATE_BACK,true)
	for side: float in [-1.0,1.0]:
		wall_pier(side)
		block(STONE,Vector3(side*2.38,2.04,-1.54),Vector3(0.23,5.18,3.55))
	arch_collars()
	for i in 15:
		var x := (i-7)*0.68
		block(CUT_STONE,Vector3(x,4.655,-1.55),Vector3(0.658,0.18,3.65))
		for z: float in [0.22,-3.17]:
			var h: float = [0.28,0.35,0.12,0.23,0.02,0.06,0.19][i%7]
			taper_block(DARK_STONE,Vector4(x-0.33,x+0.33,z-0.21,z+0.23),
				Vector4(x-0.26,x+0.29,z-0.16,z+0.18),4.72,4.78+h)
	# The repair joints and the stone bed for the eroded waterline sit outside the passage.
	block(DAMP_STONE,Vector3(2.84,0.65,0.311),Vector3(1.10,0.50,0.21))
	for z: float in [-0.52,-1.91]:
		block(CUT_STONE,Vector3(-4.84,4.59,z),Vector3(0.42,0.24,0.77))
	super.finish(gate)
	return gate


func preservation_glass(building: Node3D, width: float) -> void:
	surfaces.clear()
	rail(width,0,0,0.74,true)
	finish(building)


func vessel_hull(building: Node3D) -> void:
	surfaces.clear()
	taper_block(SHEET,Vector4(-10.18,10.18,-3.58,1.67),Vector4(-11.23,11.23,-4.24,2.19),-0.76,-0.12)
	block(ENAMEL,Vector3(0,-0.205,2.18),Vector3(22.18,0.063,0.12))
	for i in 96:
		var x := -11.21+(i+0.5)*22.42/96.0
		block(DECK,Vector3(x,-0.060,-1.03),Vector3(22.42/96.0-0.008,0.12,6.38))
	for z: float in [-4.21,2.16]:
		block(ENAMEL,Vector3(0,0.016,z),Vector3(22.5,0.107,0.16))
		block(DARK_STEEL,Vector3(0,-0.085,z),Vector3(22.51,0.095,0.18))
	for offset: float in [-8.92,8.92]:
		roof_pose=Transform3D(Basis.IDENTITY,Vector3(offset,0,0))
		rail(3.65,0,1.92,0.84)
	roof_pose=Transform3D.IDENTITY
	rail(21.83,0,-4.13,0.89)
	finish(building)


func ferry_cabin(building: Node3D, width: float, height: float, depth: float, wheelhouse: bool) -> void:
	surfaces.clear()
	var hull := CEMENT if wheelhouse else ENAMEL
	block(hull,Vector3(0,height*0.46,-depth*0.5-0.09),Vector3(width-0.08,height*0.92,depth))
	for side: float in [-1.0,1.0]:
		var x := side*width*0.5
		block(ENAMEL,Vector3(x,height*0.50,-depth*0.53),Vector3(0.16,height,depth))
		for i in 2:
			var z := -0.54-i*(depth-0.8)
			block(DARK_STEEL,Vector3(x+side*0.083,height*0.59,z),Vector3(0.059,height*0.32,0.77))
			block(WARM_GLASS if i==0 else GLASS,Vector3(x+side*0.123,height*0.59,z),Vector3(0.032,height*0.25,0.64))
			block(SHEET,Vector3(x+side*0.142,height*0.59,z),Vector3(0.048,height*0.25,0.046))
	var bay := (width-0.32)/3.0
	for i in 3:
		var x := (i-1)*bay
		window_bank(Vector3(x,height*0.56,-0.092),bay-0.10,height*0.38,2,i!=1 or wheelhouse)
	block(DARK_STEEL,Vector3(0,0.095,-0.15),Vector3(width+0.07,0.16,0.45))
	rain_shed(width+0.45,height-0.07,-0.41,0.87)
	block(ENAMEL,Vector3(0,height+0.025,-depth*0.50),Vector3(width+0.28,0.14,depth+0.17))
	if wheelhouse:
		var x := -width*0.17
		block(ENAMEL,Vector3(x,height+0.38,-depth*0.50),Vector3(0.12,0.66,0.12))
		block(WARM_GLASS,Vector3(x,height+0.69,-depth*0.50),Vector3(0.18,0.153,0.18))
		timber(SHEET,Vector3(x-0.78,height+0.67,-depth*0.5),Vector3(x+0.78,height+0.67,-depth*0.5),0.055,0.07)
	finish(building)

func market_canopy(building: Node3D, width: float) -> void:
	surfaces.clear()
	rain_shed(width,2.29,-0.42,1.04,0.07)
	for x: float in [-width*0.5+0.16,0.0,width*0.5-0.16]:
		timber(DARK_STEEL,Vector3(x,0.08,-0.42),Vector3(x,2.24,-0.42),0.09,0.08)
		block(CEMENT,Vector3(x,0.055,-0.42),Vector3(0.20,0.11,0.20))
		timber(SHEET,Vector3(x,1.97,-0.40),Vector3(x,2.19,0.44),0.056,0.064)
	finish(building)
