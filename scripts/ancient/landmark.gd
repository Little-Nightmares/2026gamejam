@tool
extends Marker3D
# Stable IDs connect authored scenery to story. Move the node to edit its location.
@export var id=""
@export var label=""
@export var action=""
@export var destination=""
@export var destination_spawn="entry"
@export var spawn=false
@export var enabled=true
