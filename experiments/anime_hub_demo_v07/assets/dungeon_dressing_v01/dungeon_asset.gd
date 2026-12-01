@tool
extends Resource
## Original source art, ground contact and collision independent of preview scale.
@export var asset_id := ""
@export var display_name := ""
@export_enum("passages", "undercroft", "chapel", "shared") var area := "shared"
@export_enum("floor", "wall", "frame", "door") var placement := "floor"
@export var texture: Texture2D
@export var source_rect := Rect2i()
@export var contact_uv := Vector2(.5,.97)
@export var display_height := 180.0
## Rectangles use fractions of painted width/height relative to the ground origin.
@export var footprints: Array[Rect2]=[]
@export var candle := false
@export var flame_uv := Vector2(.5,.12)
