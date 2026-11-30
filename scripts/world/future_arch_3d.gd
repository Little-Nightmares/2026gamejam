extends "res://scripts/world/ancient_arch_3d.gd"
## Future-era finishes on the shared polygon builder. Walking slabs use the game floor datums.
const FUTURE_SHADER = preload("res://shaders/cinematic/future_pixel_arch.gdshader")
enum { ECO_STONE, COMPOSITE, TITANIUM, TINTED, GUIDE, WARM, SHADE, CLEAR, PLANTED, WHITE_GUIDE }


func finish(building: Node3D) -> void:
	var palette := [
		["939e92","586b63",0,0.0], ["a28458","635447",1,0.0], ["526470","263945",2,0.0],
		["60847f","344e51",3,0.024], ["8bcbd0","477a80",4,0.30], ["d8b079","8b7759",4,0.32],
		["516a66","3c504e",5,0.0], ["8abfc3","476470",3,0.0], ["627c61","43584b",5,0.0],
		["ceccb2","8d9e8e",4,0.28],
	]
	var mesh := ArrayMesh.new()
	for id: int in surfaces:
		var tool: SurfaceTool = surfaces[id]
		var entry: Array = palette[id]
		var material: Material
		if id == CLEAR:
			var glass := StandardMaterial3D.new()
			glass.albedo_color=Color(0.48,0.70,0.73,0.13)
			glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.cull_mode=BaseMaterial3D.CULL_DISABLED
			glass.roughness=0.37
			glass.metallic=0.04
			material=glass
		else:
			var finish_material := ShaderMaterial.new()
			finish_material.shader=FUTURE_SHADER
			finish_material.set_shader_parameter("finish_mode",entry[2])
			finish_material.set_shader_parameter("base_tint",Color(entry[0]))
			finish_material.set_shader_parameter("aged_tint",Color(entry[1]))
			finish_material.set_shader_parameter("emission_gain",entry[3])
			finish_material.set_shader_parameter("footing",building.position.y)
			material=finish_material
		tool.set_material(material)
		tool.index()
		tool.commit(mesh)
	var model := MeshInstance3D.new()
	model.name="Architecture"
	model.mesh=mesh
	building.add_child(model)
	surfaces.clear()


func glass_z(left: float, right: float, low: float, high: float, z: float) -> void:
	face(CLEAR,Vector3(left,low,z),Vector3(right,low,z),Vector3(right,high,z),
		Vector3(left,high,z),Vector3.BACK)


func glass_x(x: float, front: float, back: float, low: float, high: float) -> void:
	face(CLEAR,Vector3(x,low,front),Vector3(x,low,back),Vector3(x,high,back),
		Vector3(x,high,front),Vector3.RIGHT)


func rail(left: float, right: float, y: float, z: float) -> void:
	var bays := ceili((right-left)/1.44)
	for i in range(bays+1):
		var x := lerpf(left,right,float(i)/bays)
		block(TITANIUM,Vector3(x,y+0.40,z),Vector3(0.051,0.81,0.063))
		if i<bays:
			glass_z(x+0.031,lerpf(left,right,float(i+1)/bays)-0.031,y+0.085,y+0.75,z)
	block(COMPOSITE,Vector3((left+right)*0.5,y+0.79,z),Vector3(right-left+0.045,0.071,0.094))


func street_deck(building: Node3D) -> void:
	surfaces.clear()
	# One main slab under the whole playable 2F span. Its rear bay steps away from the arch.
	block(ECO_STONE,Vector3(0,-0.115,0.02),Vector3(79.80,0.23,1.72))
	for bay: Vector2 in [Vector2(2.72,20.69),Vector2(23.31,62.55),Vector2(72.83,80.69)]:
		var x := (bay.x+bay.y)*0.5-building.position.x
		block(ECO_STONE,Vector3(x,-0.122,-1.63),Vector3(bay.y-bay.x,0.244,1.60))
		block(TITANIUM,Vector3(x,-0.245,-0.68),Vector3(bay.y-bay.x,0.19,0.20))
	var count := 18
	for i in range(count):
		var x := lerpf(-39.9,39.9,(i+0.5)/count)
		block(TITANIUM,Vector3(x,-0.199,0.806),Vector3(79.80/count-0.023,0.165,0.18))
		block(COMPOSITE,Vector3(x,-0.117,0.897),Vector3(79.80/count-0.02,0.054,0.058))
		if i%3 != 1:
			block(WHITE_GUIDE,Vector3(x,-0.142,0.926),Vector3(1.24,0.028,0.023))
	for world_x: float in [6.9,16.6,27.3,37.0,47.25,57.61,62.40,74.9,80.52]:
		var x := world_x-building.position.x
		block(ECO_STONE,Vector3(x,-3.77,-1.11),Vector3(0.64,0.16,0.68))
		block(TITANIUM,Vector3(x,-2.025,-1.11),Vector3(0.25,3.51,0.29))
		block(SHADE,Vector3(x,-0.44,-1.10),Vector3(0.43,0.28,0.48))
		for side: float in [-1.0,1.0]:
			timber(TITANIUM,Vector3(x,-0.82,-1.12),
				Vector3(x+side*0.70,-0.29,-0.72),0.098,0.11)
	finish(building)


func commercial_shell(building: Node3D, width: float, height: float, depth: float, warm_front: bool) -> void:
	surfaces.clear()
	var half := width*0.5
	block(ECO_STONE,Vector3(0,height*0.47,-depth+0.14),Vector3(width,0.94*height,0.27))
	block(SHADE,Vector3(0,0.052,-depth*0.5),Vector3(width,0.105,depth))
	block(ECO_STONE,Vector3(0,height,-depth*0.46),Vector3(width+0.22,0.18,depth+0.20))
	block(COMPOSITE,Vector3(0,height-0.066,0.35),Vector3(width+0.35,0.20,0.13))
	block(SHADE,Vector3(0,height-0.055,-0.18),Vector3(width+0.42,0.126,1.11))
	var bays := maxi(2,ceili(width/1.83))
	for i in range(bays+1):
		var x := lerpf(-half,half,float(i)/bays)
		block(TITANIUM,Vector3(x,height*0.5,0.065),Vector3(0.092,height,0.14))
		if i < bays:
			block(WARM if warm_front else WHITE_GUIDE,Vector3(x+(width/bays)*0.5,height-0.15,0.333),Vector3(0.73,0.028,0.060))
	for s: float in [-1.0,1.0]:
		var x := half*s
		block(ECO_STONE,Vector3(x,0.21,-depth*0.5),Vector3(0.28,0.42,depth))
		block(COMPOSITE,Vector3(x,height-0.23,-depth*0.5),Vector3(0.23,0.47,depth))
		glass_x(x,-0.17,-depth+0.21,0.43,height-0.47)
		for j in 4:
			var z := lerpf(-0.12,-depth+0.11,float(j)/3)
			block(TITANIUM,Vector3(x,height*0.49,z),Vector3(0.092,height*0.91,0.105))
		# Rear display glow and fins remain visible through the side glazing.
		block(TINTED,Vector3(x-s*0.45,height*0.55,-depth*0.67),Vector3(0.042,height*0.50,depth*0.42))
		block(COMPOSITE,Vector3(x-s*0.46,0.74,-depth*0.64),Vector3(0.18,0.16,depth*0.47))
	for i in 8:
		block(SHADE,Vector3(lerpf(-half*0.77,half*0.77,(i+0.5)/8),height+0.123,-depth*0.57),
			Vector3(width*0.085,0.12,depth*0.55))
	finish(building)


func public_canopy(building: Node3D, width: float, height: float, depth: float, solar: bool) -> void:
	surfaces.clear()
	var half := width*0.5
	for x: float in [-half+0.13,half-0.13]:
		block(ECO_STONE,Vector3(x,0.091,0.012),Vector3(0.36,0.18,0.37))
		timber(TITANIUM,Vector3(x,0.14,0.0),Vector3(x,height-0.33,0.0),0.12,0.12)
		timber(COMPOSITE,Vector3(x,height-0.52,0.0),Vector3(x,height-0.05,0.55),0.10,0.12)
		timber(TITANIUM,Vector3(x,height-0.37,0.50),Vector3(x,height,-depth),0.10,0.17)
		block(TITANIUM,Vector3(x,(height-0.1)*0.5,-depth),Vector3(0.12,height-0.1,0.13))
	for i in 9:
		var x := -half+(i+0.5)*width/9.0
		timber(TINTED if solar else SHADE,Vector3(x,height-0.36,0.52),Vector3(x,height,-depth),
			width/9.0-0.012,0.075)
		if i%2==0:
			timber(TITANIUM,Vector3(x,height-0.41,0.55),Vector3(x,height-0.037,-depth),0.050,0.071)
	block(COMPOSITE,Vector3(0,height-0.36,0.565),Vector3(width+0.12,0.10,0.12))
	block(WHITE_GUIDE,Vector3(0,height-0.453,0.285),Vector3(width-0.36,0.025,0.048))
	if solar:
		var hub := Vector3(half-0.20,height+0.48,-depth+0.19)
		timber(TITANIUM,Vector3(hub.x,0.08,hub.z),hub,0.079,0.085)
		block(SHADE,hub,Vector3(0.16,0.14,0.22))
		for i in 3:
			var angle := TAU*i/3+0.37
			var tip := hub+Vector3(cos(angle),sin(angle),0)*0.50
			timber(ECO_STONE,hub+Vector3(0,0,0.11),tip+Vector3(0.0,0,0.12),0.087,0.045)
	finish(building)


func shaft(building: Node3D) -> void:
	surfaces.clear()
	const TOP := 10.08
	const FRONT := 0.46
	const BACK := -2.30
	const HALF := 1.25
	for x: float in [-HALF,HALF]:
		for z: float in [FRONT,BACK]:
			block(TITANIUM,Vector3(x,TOP*0.5,z),Vector3(0.112,TOP,0.108))
			block(ECO_STONE,Vector3(x,0.102,z),Vector3(0.26,0.20,0.26))
		glass_x(x,FRONT-0.03,BACK+0.06,0.20,TOP-0.17)
		block(GUIDE,Vector3(x,TOP*0.5,FRONT+0.058),Vector3(0.032,TOP-0.32,0.033))
		block(TITANIUM,Vector3(x*0.66,TOP*0.5,BACK+0.22),Vector3(0.085,TOP-0.27,0.09))
	glass_z(-HALF+0.06,HALF-0.06,0.17,TOP-0.12,FRONT-0.012)
	glass_z(-HALF+0.06,HALF-0.06,0.17,TOP-0.12,BACK+0.015)
	for y: float in [0.12,3.85,7.35,TOP-0.09]:
		for z: float in [FRONT,BACK]:
			block(TITANIUM,Vector3(0,y,z),Vector3(2.56,0.105,0.105))
		for x: float in [-HALF,HALF]:
			block(TITANIUM,Vector3(x,y,(FRONT+BACK)*0.5),Vector3(0.11,0.103,FRONT-BACK))
	block(SHADE,Vector3(0,TOP,-0.92),Vector3(2.63,0.154,2.93))
	finish(building)


func cabin_volume(building: Node3D) -> void:
	surfaces.clear()
	block(ECO_STONE,Vector3(0,0.029,-0.50),Vector3(1.78,0.079,1.38))
	block(SHADE,Vector3(0,2.0,-0.50),Vector3(1.83,0.099,1.45))
	for x: float in [-0.87,0.87]:
		for z: float in [-1.19,0.15]:
			block(TITANIUM,Vector3(x,1.03,z),Vector3(0.061,2.05,0.067))
		glass_x(x,0.15,-1.19,0.17,1.92)
	finish(building)


func skybridge(building: Node3D, length: float, central: bool) -> void:
	surfaces.clear()
	var half := length*0.5
	var rear_left := maxf(-half,23.31-building.position.x)
	var rear_right := minf(half,80.69-building.position.x)
	var rear_width := rear_right-rear_left
	var rear_mid := (rear_left+rear_right)*0.5
	# Keep the exposed pedestrian strip continuous and trim rear slabs to the lift wells.
	block(ECO_STONE,Vector3(0,-0.128,-0.067),Vector3(length,0.256,1.634))
	block(ECO_STONE,Vector3(rear_mid,-0.128,-2.256),Vector3(rear_width,0.256,2.748))
	block(COMPOSITE,Vector3(0,-0.151,0.794),Vector3(length,0.11,0.135))
	for z: float in [-0.78,-3.53]:
		var left := -half if z>-1.0 else rear_left
		var right := half if z>-1.0 else rear_right
		var width := right-left
		var center := (left+right)*0.5
		block(TITANIUM,Vector3(center,0.035,z),Vector3(width,0.125,0.137))
		block(TITANIUM,Vector3(center,2.47,z),Vector3(width,0.12,0.14))
		var bays := maxi(2,ceili(width/1.75))
		for i in bays:
			var x0 := lerpf(left,right,float(i)/bays)
			var x1 := lerpf(left,right,float(i+1)/bays)
			block(TITANIUM,Vector3(x0,1.23,z),Vector3(0.086,2.46,0.111))
			timber(TITANIUM,Vector3(x0,0.16 if i%2==0 else 2.39,z),
				Vector3(x1,2.39 if i%2==0 else 0.16,z),0.066,0.090)
			glass_z(x0+0.049,x1-0.049,0.17,2.38,z-0.026)
			if i%2==0:
				block(GUIDE,Vector3((x0+x1)*0.5,0.059,z+0.088),Vector3(0.89,0.025,0.026))
	for i in 12:
		var x := lerpf(rear_left,rear_right,(i+0.5)/12)
		block(TINTED,Vector3(x,2.5,-2.175),Vector3(rear_width/12-0.013,0.07,2.91))
		timber(TITANIUM,Vector3(x,2.48,-3.60),Vector3(x,2.48,-0.67),0.053,0.071)
	block(WHITE_GUIDE,Vector3(0,2.389,-0.690),Vector3(length-0.026,0.031,0.055))
	block(GUIDE,Vector3(0,0.004,0.427),Vector3(length-0.019,0.017,0.045))
	for i in 3:
		var x := lerpf(rear_left,rear_right,(i+0.52)/3.0)
		block(COMPOSITE,Vector3(x,0.126,-1.16),Vector3(0.84,0.24,0.43))
		block(PLANTED,Vector3(x,0.289,-1.16),Vector3(0.71,0.196,0.341))
	if central:
		block(ECO_STONE,Vector3(0,2.402,-4.80),Vector3(length,0.276,3.14))
		rail(-half,half,2.54,-6.33)
		for x: float in [-half*0.81,-half*0.25,half*0.34,half*0.81]:
			timber(TITANIUM,Vector3(x,0.08,-3.51),Vector3(x,2.34,-6.20),0.13,0.15)
	finish(building)


func greenhouse(building: Node3D, width: float) -> void:
	surfaces.clear()
	var half := width*0.5
	var depth := 2.23
	for x: float in [-half,half]:
		block(ECO_STONE,Vector3(x,0.36,-depth*0.5),Vector3(0.12,0.70,depth))
		glass_x(x,0.0,-depth,0.70,2.33)
	for z: float in [0.0,-depth]:
		block(ECO_STONE,Vector3(0,0.37,z),Vector3(width,0.73,0.17))
		glass_z(-half,half,0.74,2.38,z)
	for i in 7:
		var x := lerpf(-half,half,float(i)/6)
		for j in 6:
			var a := PI*float(j)/6
			var b := PI*float(j+1)/6
			var p := Vector3(x,2.11+sin(a)*0.81,(cos(a)-1.0)*depth*0.5)
			var q := Vector3(x,2.11+sin(b)*0.81,(cos(b)-1.0)*depth*0.5)
			timber(TITANIUM,p,q,0.065,0.064)
			if i<6:
				face(CLEAR,p,q,q+Vector3.RIGHT*width/6,p+Vector3.RIGHT*width/6,Vector3.UP)
		for z: float in [0.0,-depth]:
			block(TITANIUM,Vector3(x,1.43,z),Vector3(0.055,1.44,0.07))
	block(PLANTED,Vector3(0,0.86,-depth*0.52),Vector3(width-0.29,0.22,1.13))
	block(COMPOSITE,Vector3(0,0.71,-depth*0.52),Vector3(width-0.15,0.12,1.29))
	finish(building)


func waterfront_steps(building: Node3D, width: float, levels: int, inset_lights := false) -> void:
	surfaces.clear()
	for step in levels:
		var top := -step*0.16
		var z := step*0.47
		block(ECO_STONE,Vector3(0,top-0.18,z),Vector3(width,0.32,0.49))
		var boards := ceili(width/0.22)
		for i in boards:
			var x := -width*0.5+(i+0.5)*width/boards
			block(COMPOSITE,Vector3(x,top-0.045,z),Vector3(width/boards-0.009,0.09,0.47))
		block(TITANIUM,Vector3(0,top-0.065,z+0.226),Vector3(width,0.075,0.07))
	for x: float in [-width*0.42,width*0.42]:
		block(ECO_STONE,Vector3(x,-0.42,0.47),Vector3(0.27,0.69,0.29))
	if inset_lights:
		for x: float in [-width*0.35,-width*0.11,width*0.16,width*0.37]:
			block(TITANIUM,Vector3(x,-0.016,0.164),Vector3(0.32,0.045,0.19))
			block(WHITE_GUIDE,Vector3(x,0.008,0.164),Vector3(0.24,0.012,0.072))
	finish(building)


func exhibit_wash(building: Node3D) -> void:
	surfaces.clear()
	for x: float in [-3.60,3.56]:
		block(ECO_STONE,Vector3(x,0.12,0.67),Vector3(1.58,0.24,0.56))
		block(TITANIUM,Vector3(x,0.251,0.72),Vector3(1.29,0.071,0.21))
		block(WHITE_GUIDE,Vector3(x,0.291,0.70),Vector3(1.22,0.022,0.088))
	finish(building)

func corridor_detail(building: Node3D, width: float) -> void:
	surfaces.clear()
	block(ECO_STONE,Vector3(0,-0.100,-0.55),Vector3(width,0.20,1.04))
	rail(-width*0.5,width*0.5,0.0,0.014)
	block(TITANIUM,Vector3(0,-0.105,0.012),Vector3(width,0.14,0.16))
	finish(building)


func exhibit_sign_mount(building: Node3D) -> void:
	surfaces.clear()
	block(COMPOSITE,Vector3(0,0.015,0.036),Vector3(4.47,0.53,0.18))
	for x: float in [-1.47,1.47]:
		timber(TITANIUM,Vector3(x,0.13,-1.27),Vector3(x,0.13,0.06),0.09,0.10)
	finish(building)

## Boardwalk entrance and western undercroft are built around the existing floor and lift datum.
func west_colonnade(building: Node3D) -> void:
	surfaces.clear()
	var west := 2.76
	var east := 20.62
	for x: float in [2.99,7.22,11.48,15.78,20.34]:
		for z: float in [-0.69,-3.69]:
			block(ECO_STONE,Vector3(x,0.14,z),Vector3(0.65,0.28,0.61))
			taper_block(ECO_STONE,Vector4(x-0.21,x+0.21,z-0.205,z+0.205),
				Vector4(x-0.168,x+0.168,z-0.16,z+0.16),0.26,3.48)
			block(COMPOSITE,Vector3(x,3.48,z+0.018),Vector3(0.49,0.36,0.47))
			timber(TITANIUM,Vector3(x,2.98,z),Vector3(x+0.55,3.38,z+0.30),0.102,0.103)
	for z: float in [-0.57,-3.64]:
		block(ECO_STONE,Vector3((east+west)*0.5,3.43,z),Vector3(east-west,0.55,0.46))
		block(COMPOSITE,Vector3((east+west)*0.5,3.30,z+0.233),Vector3(east-west,0.22,0.08))
	block(ECO_STONE,Vector3(2.99,3.44,-2.13),Vector3(0.47,0.53,3.20))
	block(COMPOSITE,Vector3(2.76,3.44,-2.13),Vector3(0.084,0.31,3.19))
	for c in 4:
		var x := 5.02+4.32*c
		block(ECO_STONE,Vector3(x,0.38,-4.28),Vector3(4.26,0.76,0.28))
		block(TINTED,Vector3(x,1.92,-4.32),Vector3(3.92,2.21,0.24))
		block(COMPOSITE,Vector3(x,2.92,-4.15),Vector3(4.11,0.18,0.18))
		block(WARM,Vector3(x,2.78,-4.15),Vector3(3.10,0.031,0.071))
		for i in 8:
			var u := x+(i-3.5)*0.49
			block(COMPOSITE,Vector3(u,1.87,-4.153),Vector3(0.073,1.99,0.14))
	for x: float in [4.64,12.32,17.46]:
		eco_seat(x,0.0,-2.36,1.78)
	# End return protects the edge from behind the playable x/z line.
	for z: float in [-0.46,-1.57,-2.67]:
		block(TITANIUM,Vector3(2.84,4.20,z),Vector3(0.059,0.73,0.065))
	glass_x(2.84,-0.46,-2.67,3.97,4.53)
	block(COMPOSITE,Vector3(2.84,4.57,-1.57),Vector3(0.094,0.082,2.23))
	block(ECO_STONE,Vector3(3.37,4.04,-2.93),Vector3(1.19,0.38,1.02))
	block(PLANTED,Vector3(3.37,4.18,-2.93),Vector3(1.02,0.14,0.86))
	# A single rear wall ties the pickup counter, shop and sitting bay into one block.
	block(ECO_STONE,Vector3(11.64,5.29,-4.76),Vector3(16.87,2.88,0.30))
	block(COMPOSITE,Vector3(11.64,6.66,-3.60),Vector3(17.06,0.21,2.62))
	for i in 28:
		var x := 3.58+i*0.59
		block(COMPOSITE,Vector3(x,5.19,-4.55),Vector3(0.102,2.49,0.16))
		if i%5==0:
			block(WARM,Vector3(x+0.16,6.44,-4.40),Vector3(0.45,0.026,0.054))
	finish(building)


func eco_seat(x: float, y: float, z: float, width: float) -> void:
	for side: float in [-1.0,1.0]:
		block(ECO_STONE,Vector3(x+side*width*0.35,y+0.19,z),Vector3(0.23,0.36,0.62))
	for i in 4:
		block(COMPOSITE,Vector3(x,y+0.411,z+(i-1.5)*0.141),Vector3(width,0.073,0.132))
	block(COMPOSITE,Vector3(x,y+0.66,z-0.247),Vector3(width,0.15,0.087))
	for side: float in [-1.0,1.0]:
		timber(TITANIUM,Vector3(x+side*width*0.34,y+0.40,z-0.247),
			Vector3(x+side*width*0.34,y+0.72,z-0.247),0.065,0.065)


func pickup_frame(building: Node3D, width: float, height: float) -> void:
	surfaces.clear()
	block(COMPOSITE,Vector3(0,height*0.5,-0.33),Vector3(width+0.11,height,0.46))
	block(WARM,Vector3(0,height-0.095,-0.071),Vector3(width-0.12,0.041,0.044))
	var pitch := width/4.0
	for i in 5:
		block(TITANIUM,Vector3(-width/2+i*pitch,height*0.5,-0.018),Vector3(0.031,height,0.063))
	for i in 3:
		var y := height*(i+0.43)/3.1
		block(COMPOSITE,Vector3(0,y,-0.022),Vector3(width,0.047,0.076))
		for c in 4:
			var x := -width*0.5+(c+0.5)*pitch
			block(SHADE,Vector3(x,y+0.13,-0.092),Vector3(pitch-0.044,0.21,0.083))
			if (i+c)%3!=0:
				block(WARM,Vector3(x,y+0.055,-0.032),Vector3(0.095,0.025,0.030))
	finish(building)


func gallery_back(building: Node3D, width: float) -> void:
	surfaces.clear()
	var half := width*0.5
	block(ECO_STONE,Vector3(0,0.195,-0.16),Vector3(width,0.39,0.24))
	block(COMPOSITE,Vector3(0,2.74,-0.15),Vector3(width+0.31,0.21,0.35))
	block(TINTED,Vector3(0,1.51,-0.67),Vector3(width,2.36,0.09))
	for i in 5:
		var left := -half+i*width/5.0
		var right := left+width/5.0
		glass_z(left+0.039,right-0.054,0.39,2.61,0.0)
		block(TITANIUM,Vector3(left,1.49,0.0),Vector3(0.08,2.57,0.12))
		block(WARM,Vector3((left+right)*0.5,2.54,-0.22),Vector3((right-left)*0.61,0.027,0.10))
		for k in 5:
			var x := right-0.04-k*0.106
			block(COMPOSITE,Vector3(x,1.54,0.056),Vector3(0.036,1.93,0.105))
		if i%2==0:
			block(PLANTED,Vector3((left+right)*0.5,0.54,0.08),Vector3((right-left)*0.70,0.285,0.27))
	block(TITANIUM,Vector3(half,1.49,0),Vector3(0.08,2.57,0.12))
	finish(building)


func hanging_bracket(building: Node3D) -> void:
	surfaces.clear()
	block(SHADE,Vector3(0,0.0,-0.12),Vector3(3.27,0.52,0.14))
	for x: float in [-1.30,1.30]:
		timber(TITANIUM,Vector3(x,0.20,-0.11),Vector3(x,0.46,-0.69),0.058,0.079)
		block(COMPOSITE,Vector3(x,0.17,-0.058),Vector3(0.11,0.12,0.094))
	finish(building)


func riverside_loggia(building: Node3D, width: float) -> void:
	surfaces.clear()
	var half := width*0.5
	block(ECO_STONE,Vector3(0,0.045,-1.49),Vector3(width,0.13,3.34))
	rail(-half,half,0.09,-2.98)
	for z: float in [-0.21,-2.82]:
		for i in 7:
			var x := lerpf(-half+0.18,half-0.18,i/6.0)
			block(ECO_STONE,Vector3(x,0.25,z),Vector3(0.40,0.38,0.41))
			block(TITANIUM,Vector3(x,1.68,z),Vector3(0.112,2.85,0.123))
			timber(COMPOSITE,Vector3(x,2.60,z),Vector3(x+0.48,2.97,z-0.055),0.082,0.103)
	block(COMPOSITE,Vector3(0,3.03,-0.23),Vector3(width+0.26,0.17,0.19))
	block(ECO_STONE,Vector3(0,3.12,-1.53),Vector3(width+0.20,0.16,3.14))
	for i in 6:
		var x := lerpf(-half,half,(i+0.5)/6.0)
		var slab_width := width/6.0
		block(WARM,Vector3(x,2.946,-0.33),Vector3(slab_width*0.70,0.030,0.065))
		if i%2==0:
			block(TINTED,Vector3(x,3.23,-1.73),Vector3(slab_width-0.43,0.054,1.87))
		eco_seat(x,0.11,-1.68,1.60)
		if i%3==0:
			for row in 4:
				var y:=0.38+row*0.49
				block(COMPOSITE,Vector3(x,y,-2.67),Vector3(1.20,0.18,0.33))
				block(PLANTED,Vector3(x,y+0.142,-2.68),Vector3(1.11,0.18,0.28))
	finish(building)


func circuit_station(building: Node3D, cuttable: bool) -> void:
	surfaces.clear()
	# Seats keep the same y=0.20 datum used by the lamp cards and safe-state slots.
	taper_block(ECO_STONE,Vector4(-1.32,1.32,-0.81,0.93),
		Vector4(-1.14,1.14,-0.73,0.80),-0.036,0.17)
	block(COMPOSITE,Vector3(0,0.170,-0.01),Vector3(2.31,0.061,1.58))
	block(WHITE_GUIDE,Vector3(0,0.127,0.80),Vector3(2.03,0.022,0.045))
	for x: float in [-0.79,0.79]:
		block(TITANIUM,Vector3(x,0.225,-0.20),Vector3(0.21,0.059,0.22))
	var case_center := Vector3(-1.23,0.09,0.99)
	block(ECO_STONE,case_center,Vector3(0.74,0.18,0.45))
	block(TITANIUM,case_center+Vector3(0,0.116,-0.126),Vector3(0.67,0.076,0.24))
	for x: float in [-1.65,-0.82]:
		block(COMPOSITE,Vector3(x,0.34,0.54),Vector3(0.075,0.59,0.082))
	block(TITANIUM,Vector3(-1.22,0.60,0.54),Vector3(0.90,0.071,0.10))
	block(SHADE,Vector3(-1.22,0.171,1.29),Vector3(0.52,0.163,0.105))
	for x: float in [-1.48,-0.96]:
		block(WARM if cuttable else GUIDE,Vector3(x,0.170,1.348),Vector3(0.023,0.134,0.02))
	finish(building)


func distant_lived_in_blocks(building: Node3D) -> void:
	surfaces.clear()
	var heights := [3.09,4.18,4.88,3.73,2.93,4.54,3.53,4.23,3.27]
	for i in heights.size():
		var height: float = heights[i]
		var x := (i-4)*3.04
		var z := float((i*7)%4)*0.79
		var span := 2.42+float((i*5)%4)*0.17
		block(SHADE,Vector3(x,height*0.5,z),Vector3(span,height,2.6))
		block(TINTED,Vector3(x+span*0.065,height*0.68,z+1.19),Vector3(span*0.61,height*0.56,0.24))
		block(COMPOSITE,Vector3(x,height-0.12,z),Vector3(span+0.16,0.14,2.72))
		for floor_index in range(1,floori(height/0.64)):
			var y := floor_index*0.64+0.07
			for column in 4:
				var state := (i*19+floor_index*13+column*11)%9
				if state>4:continue
				var wx := x+(column-1.5)*span*0.20
				block(WARM if state<3 else GUIDE,Vector3(wx,y,z+1.316),
					Vector3(0.21+0.026*state,0.11+0.012*state,0.044))
	finish(building)
	(building.get_node("Architecture") as MeshInstance3D).layers=8
