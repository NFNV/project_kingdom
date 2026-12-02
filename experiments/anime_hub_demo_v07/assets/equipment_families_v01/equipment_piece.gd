@tool
extends Node2D
## Place the origin at the paw/neck attachment and parent to the pose rig.
@export var asset: Resource:
	set(value):
		asset=value
		queue_redraw()
@export var length_override := 0.0:
	set(value):
		length_override=value
		queue_redraw()

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _draw() -> void:
	if asset==null: return
	var image: Texture2D=asset.icon()
	if image==null: return
	draw_set_transform_matrix(asset.equipped_transform(length_override))
	draw_texture(image,Vector2.ZERO)
	draw_set_transform_matrix(Transform2D.IDENTITY)
