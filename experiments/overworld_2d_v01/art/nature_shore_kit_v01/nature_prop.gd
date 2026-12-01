@tool
extends Node2D
## Origin is the calibrated contact. Shadows remain separate from source art.
@export var asset: Resource:
	set(value):
		if asset and asset.changed.is_connected(queue_redraw): asset.changed.disconnect(queue_redraw)
		asset = value
		if asset and not asset.changed.is_connected(queue_redraw): asset.changed.connect(queue_redraw)
		queue_redraw()
@export_range(8,1024,1) var display_height := 96.0:
	set(value):
		display_height = value
		queue_redraw()
@export var show_shadow := false:
	set(value):
		show_shadow = value
		queue_redraw()

func _draw() -> void:
	if not asset or not asset.texture or asset.source_rect.size.y<=0: return
	var size: Vector2 = Vector2(asset.source_rect.size)*display_height/asset.source_rect.size.y
	var anchor: Vector2 = asset.anchor_uv()
	if show_shadow and asset.placement=="ground":
		draw_set_transform(Vector2.ZERO,0,Vector2(1,.24))
		draw_circle(Vector2.ZERO,minf(size.x*.33,display_height*.55),Color(.10,.17,.10,.16))
		draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(asset.texture,Rect2(-anchor*size,size),Rect2(asset.source_rect))

