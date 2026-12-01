@tool
extends Node2D
signal door_changed(is_open: bool)
@export var asset: Resource:
	set(value):
		if asset and asset.changed.is_connected(refresh): asset.changed.disconnect(refresh)
		asset=value
		if asset and not asset.changed.is_connected(refresh): asset.changed.connect(refresh)
		refresh()
@export_range(0,1000,1) var height_override := 0.0:
	set(value):
		height_override=value
		refresh()
@export var door_open := false:
	set(value):
		if door_open==value: return
		door_open=value
		refresh()
		door_changed.emit(door_open)
@export var candlelight := true:
	set(value):
		candlelight=value
		refresh()
## Assign the player to fade tall foreground props while they stand behind them.
@export var occlusion_target: Node2D
@export_range(.15,1,.05) var behind_alpha := .4
var body: StaticBody2D
var glow: Sprite2D
var age := 0.0
static var glow_texture: GradientTexture2D

func painted_size() -> Vector2:
	if not asset or asset.source_rect.size.y<=0: return Vector2.ZERO
	var height: float=height_override if height_override>0 else asset.display_height
	return Vector2(asset.source_rect.size)*height/asset.source_rect.size.y

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	refresh()

func refresh() -> void:
	queue_redraw()
	if is_inside_tree(): rebuild.call_deferred()

func rebuild() -> void:
	if not is_inside_tree(): return
	for node in [body,glow]:
		if is_instance_valid(node):
			remove_child(node)
			node.queue_free()
	body=null
	glow=null
	if not asset: return
	var size := painted_size()
	if not (asset.placement=="door" and door_open):
		body=StaticBody2D.new()
		body.name="GroundCollision"
		add_child(body)
		for footprint in asset.footprints:
			var shape := RectangleShape2D.new()
			shape.size=footprint.size*size
			var collider := CollisionShape2D.new()
			collider.shape=shape
			collider.position=(footprint.position+footprint.size*.5)*size
			body.add_child(collider)
	if asset.candle and candlelight:
		if not glow_texture:
			glow_texture=GradientTexture2D.new()
			var gradient := Gradient.new()
			gradient.colors=PackedColorArray([Color(1,.69,.25,.27),Color(1,.54,.14,0)])
			glow_texture.gradient=gradient
			glow_texture.width=128
			glow_texture.height=128
			glow_texture.fill=GradientTexture2D.FILL_RADIAL
			glow_texture.fill_from=Vector2(.5,.5)
			glow_texture.fill_to=Vector2(1,.5)
		glow=Sprite2D.new()
		glow.name="Candlelight"
		glow.texture=glow_texture
		glow.position=(asset.flame_uv-asset.contact_uv)*size
		glow.z_index=1
		add_child(glow)

func _process(delta: float) -> void:
	age+=delta
	if is_instance_valid(glow):
		glow.scale=Vector2.ONE*(.82+sin(age*4.3+position.x)*.035+sin(age*7.1)*.018)
	if Engine.is_editor_hint(): return
	var alpha := 1.0
	if is_instance_valid(occlusion_target) and asset and painted_size().y>100:
		var at := to_local(occlusion_target.global_position)
		if at.y<-8 and Rect2(-asset.contact_uv*painted_size(),painted_size()).has_point(at): alpha=behind_alpha
	self_modulate.a=move_toward(self_modulate.a,alpha,delta*4)

func _draw() -> void:
	if not asset or not asset.texture or (asset.placement=="door" and door_open): return
	var size := painted_size()
	draw_texture_rect_region(asset.texture,Rect2(-asset.contact_uv*size,size),Rect2(asset.source_rect))
