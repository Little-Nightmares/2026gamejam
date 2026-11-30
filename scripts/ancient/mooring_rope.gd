extends Node3D

@export var boat_path: NodePath
var tension: Array[float] = [0.25, 0.25]
var sag: Array[float] = [0.40, 0.40]
var tied: Array[bool] = [false, false]
var selected := -1
var boat: Node3D
var mesh := ImmediateMesh.new()
var material := StandardMaterial3D.new()
var knots: Array[MeshInstance3D] = []

func _ready() -> void:
	boat = get_node_or_null(boat_path)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	$Line.material_override = material
	$Line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	$Line.mesh = mesh
	_add_bollards()
	draw_rope()

func anchors() -> Array[Vector3]:
	var from: Vector3 = $Anchor.position
	return [from + Vector3(-3.07, 0.16, 0.03), from + Vector3(3.94, 0.16, 0.05)]

func boat_ends() -> Array[Vector3]:
	return [to_local(boat.to_global(Vector3(-2.15, 0.84, 0.17))),
		to_local(boat.to_global(Vector3(2.22, 0.80, 0.17)))]

func draw_rope() -> void:
	if not is_instance_valid(boat):
		return
	for i in range(knots.size()):
		knots[i].visible = tied[i]
	var starts := anchors()
	var ends := boat_ends()
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for end in range(2):
		var color := Color("edd19a") if end == selected else Color("b99b71")
		if tied[end]:
			color = Color("dfba77")
		color = color.lerp(Color("ed6246"), smoothstep(0.59, 0.94, tension[end]))
		var previous := starts[end]
		for i in range(1, 21):
			var weight := i / 20.0
			var next := starts[end].lerp(ends[end], weight) - Vector3.UP * sin(PI * weight) * sag[end]
			var half_width := 0.027 if end == selected else 0.020
			var tangent := next - previous
			var width := Vector3(-tangent.y, tangent.x, 0).normalized() * half_width
			for vertex in [previous - width, previous + width, next + width, previous - width, next + width, next - width]:
				mesh.surface_set_color(color)
				mesh.surface_add_vertex(vertex)
			previous = next
	mesh.surface_end()


func _add_bollards() -> void:
	var oak := StandardMaterial3D.new()
	oak.albedo_color = Color("68503a")
	oak.roughness = 0.96
	var post := CylinderMesh.new()
	post.height = 0.61
	post.top_radius = 0.09
	post.bottom_radius = 0.115
	post.radial_segments = 10
	var jute := StandardMaterial3D.new()
	jute.albedo_color = Color("d5b57f")
	var coil := TorusMesh.new()
	coil.inner_radius = 0.078
	coil.outer_radius = 0.129
	coil.rings = 12
	coil.ring_segments = 8
	for at in anchors():
		var bollard := MeshInstance3D.new()
		bollard.mesh = post
		bollard.material_override = oak
		bollard.position = at - Vector3(0, 0.13, 0)
		add_child(bollard)
		var knot := MeshInstance3D.new()
		knot.mesh = coil
		knot.material_override = jute
		knot.position = at
		add_child(knot)
		knots.append(knot)
