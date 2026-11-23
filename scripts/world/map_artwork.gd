extends Resource
## Optional Node2D scenes in map design coordinates. Empty slots use prototype art.

@export var sky: PackedScene
@export var distant_hills: PackedScene
@export var woodland: PackedScene
@export var far_shore: PackedScene
@export var ground: PackedScene
@export var foreground: PackedScene

## Partial riverside artwork. Unlisted positions keep their procedural trees.
@export var ground_details: PackedScene
@export var replaced_tree_positions: PackedInt32Array
@export var lantern_texture: Texture2D
@export_range(0.0, 160.0, 1.0) var lamp_height := 0.0
@export var shadowed_lamp_x := -1
@export var fog_enabled_default := true
