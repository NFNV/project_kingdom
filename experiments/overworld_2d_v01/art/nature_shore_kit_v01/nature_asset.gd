@tool
extends Resource
## Original art plus shared placement guidance; world adapters choose navigation.
@export var asset_id := ""
@export var display_name := ""
@export_enum("forest", "shore", "village") var category := "forest"
@export var texture: Texture2D:
	set(value):
		texture = value
		emit_changed()
@export var source_rect := Rect2i():
	set(value):
		source_rect = value
		emit_changed()
@export var contact_pixel := Vector2.ZERO:
	set(value):
		contact_pixel = value
		emit_changed()
@export var map_height := 1.0
@export var collision_radius := 0.0
@export var permitted_surfaces := PackedStringArray()
@export_enum("ground", "floating", "crossing") var placement := "ground"
@export var footprint := Vector2.ONE

func accepts_surface(surface: String) -> bool:
	return surface in permitted_surfaces

func anchor_uv() -> Vector2:
	return (contact_pixel-Vector2(source_rect.position))/Vector2(source_rect.size)

