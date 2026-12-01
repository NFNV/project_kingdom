@tool
extends Resource
## Calibrated original painting and the portions of its ground span that block.
@export var asset_id := ""
@export var display_name := ""
@export_enum("timber", "hedge", "stone") var material := "timber"
@export var texture: Texture2D
@export var source_rect := Rect2i()
@export var nominal_span := 192.0
@export var display_height := 72.0
@export var base_lift := 0.0
@export var painted_fraction := 1.0
@export var ground_depth := 10.0
@export var solid_spans := PackedVector2Array([Vector2(0,1)])
@export var open_variant: Resource
