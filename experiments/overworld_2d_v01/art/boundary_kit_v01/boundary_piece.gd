@tool
extends Node2D
## Origin and End are ground contacts. Art stays upright on sloping segments.
signal gate_changed(is_open: bool)
@export var asset: Resource:
	set(value):
		if asset and asset.changed.is_connected(refresh): asset.changed.disconnect(refresh)
		asset=value
		if asset and not asset.changed.is_connected(refresh): asset.changed.connect(refresh)
		refresh()
@export var end_point := Vector2(192,0):
	set(value):
		end_point=value
		refresh()
@export var gate_open := false:
	set(value):
		if gate_open==value: return
		gate_open=value
		refresh()
		gate_changed.emit(gate_open)
var body: StaticBody2D

func current_asset() -> Resource:
	if asset and gate_open and asset.open_variant: return asset.open_variant
	return asset

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	refresh()

func refresh() -> void:
	queue_redraw()
	if is_inside_tree(): rebuild.call_deferred()

func rebuild() -> void:
	if not is_inside_tree(): return
	for socket_name in ["Start","End"]:
		var socket := get_node_or_null(socket_name) as Marker2D
		if not socket:
			socket=Marker2D.new()
			socket.name=socket_name
			add_child(socket)
		socket.position=Vector2.ZERO if socket_name=="Start" else end_point
	if is_instance_valid(body):
		remove_child(body)
		body.queue_free()
	body=StaticBody2D.new()
	body.name="GroundCollision"
	add_child(body)
	var data := current_asset()
	if not data: return
	for span in data.solid_spans:
		var shape := CapsuleShape2D.new()
		shape.radius=data.ground_depth*.5
		shape.height=end_point.length()*(span.y-span.x)+data.ground_depth
		var collider := CollisionShape2D.new()
		collider.shape=shape
		collider.position=end_point*(span.x+span.y)*.5
		collider.rotation=end_point.angle()+PI*.5
		body.add_child(collider)

func _draw() -> void:
	var data := current_asset()
	if not data or not data.texture or data.source_rect.size.x<=0: return
	var art_size: Vector2=Vector2(data.source_rect.size)
	# Horizontal compression gives depth-facing runs a narrow silhouette;
	# posts and hedge endcaps remain separate pieces at junctions.
	var x_axis: Vector2=end_point*data.painted_fraction/art_size.x
	var y_axis := Vector2(0,data.display_height/art_size.y)
	draw_set_transform_matrix(Transform2D(x_axis,y_axis,Vector2(0,-data.display_height-data.base_lift)))
	draw_texture_rect_region(data.texture,Rect2(Vector2.ZERO,art_size),Rect2(data.source_rect))
	draw_set_transform_matrix(Transform2D.IDENTITY)
