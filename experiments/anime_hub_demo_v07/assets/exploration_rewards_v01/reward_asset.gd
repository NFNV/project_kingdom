@tool
extends Resource
## Artwork and interaction role; inventory and quest grants belong to the caller.
@export var asset_id := ""
@export var display_name := ""
@export_enum("herb", "ore", "loot", "relic", "switch", "container") var category := "herb"
@export var action_label := "Gather"
@export var texture: Texture2D
@export var source_rect := Rect2i()
@export var contact_pixel := Vector2.ZERO
## Shared between state paintings so the lever/chest base does not change scale.
@export var reference_width := 1.0
@export var display_width := 120.0
## Fractions of canonical display width, relative to the ground contact.
@export var footprint := Rect2()
@export var alternate_state: Resource
