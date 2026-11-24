extends Node3D

const Surfaces = preload("res://scripts/cinematic/surface_library.gd")
const STONE = preload("res://art/environment/ancient_riverbank/stone_facing_v01.png")
const STONE_NORMAL = preload("res://art/environment/ancient_riverbank/stone_facing_normal_v01.png")
const PAVING = preload("res://shaders/cinematic/street_paving.gdshader")
const AUTHORED_LAYER := 1
const WATER_LAYER := 4
const QUAY_EDGE := 4.12

var gray_material := Surfaces.gray()
var paving_material: ShaderMaterial
var authored_surfaces: Array[MeshInstance3D] = []

func build(route := false) -> void:
	var towpath := ShaderMaterial.new()
	towpath.shader = PAVING
	paving_material = towpath
	var width := 160.0 if route else 96.0
	var center := 20.0 if route else 0.0
	var deck := PlaneMesh.new()
	deck.size = Vector2(width, 10.5)
	mount("WalkablePlane", deck, towpath, Vector3(center, 0, QUAY_EDGE - deck.size.y * 0.5))

	var curb := PlaneMesh.new()
	curb.size = Vector2(3.2, 0.36)
	var wall := QuadMesh.new()
	wall.size = Vector2(3.2, 0.44)
	var lip := stone_surface(Color("#6f766f"), 0.88)
	var wet_facing := stone_surface(Color("#4c5960"), 0.48)
	var count := int(width / 3.2)
	for index in range(count):
		var x := center + (float(index) - (count - 1) * 0.5) * 3.2
		mount("ShoreTop", curb, lip, Vector3(x, 0.013, QUAY_EDGE - curb.size.y * 0.5))
		mount("ShoreFacing", wall, wet_facing, Vector3(x, -0.214, QUAY_EDGE))

func stone_surface(tint: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = STONE
	material.albedo_color = tint
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.normal_enabled = true
	material.normal_scale = 0.44
	material.normal_texture = STONE_NORMAL
	material.roughness = roughness
	return material

func mount(title: String, mesh: Mesh, surface: Material, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	node.position = at
	node.material_override = surface
	authored_surfaces.append(node)
	add_child(node, true)
