@tool
extends Node2D
signal collected(asset_id: String)
signal activated_changed(is_active: bool)
signal opened_container
signal unlocked
signal locked_attempted
signal state_changed
@export var placement_id := ""
@export var collision_enabled := true
@export var asset: Resource:
	set(value):
		if asset and asset.changed.is_connected(refresh): asset.changed.disconnect(refresh)
		asset=value
		if asset and not asset.changed.is_connected(refresh): asset.changed.connect(refresh)
		refresh()
@export_range(0,1000,1) var width_override := 0.0:
	set(value):
		width_override=value
		refresh()
@export var locked := false
@export var claimed := false:
	set(value):
		claimed=value
		refresh()
@export var activated := false:
	set(value):
		activated=value
		refresh()
@export var opened := false:
	set(value):
		opened=value
		refresh()
var body: StaticBody2D

func current_asset() -> Resource:
	if asset and (activated or opened) and asset.alternate_state: return asset.alternate_state
	return asset

func painted_width() -> float:
	return width_override if width_override>0 else (asset.display_width if asset else 0.0)

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	refresh()

func refresh() -> void:
	queue_redraw()
	if is_inside_tree(): rebuild.call_deferred()

func rebuild() -> void:
	if not is_inside_tree(): return
	if is_instance_valid(body):
		remove_child(body)
		body.queue_free()
	body=null
	if not collision_enabled or not asset or claimed or not asset.footprint.has_area(): return
	body=StaticBody2D.new()
	body.name="GroundCollision"
	body.collision_mask=0
	var shape := RectangleShape2D.new()
	shape.size=asset.footprint.size*painted_width()
	var collider := CollisionShape2D.new()
	collider.shape=shape
	collider.position=(asset.footprint.position+asset.footprint.size*.5)*painted_width()
	body.add_child(collider)
	add_child(body)

func interact() -> String:
	if not asset: return "unavailable"
	if claimed or opened: return "spent"
	if locked:
		locked_attempted.emit()
		return "locked"
	if asset.category=="switch":
		activated=not activated
		activated_changed.emit(activated)
		state_changed.emit()
		return "activated" if activated else "deactivated"
	if asset.category=="container":
		opened=true
		opened_container.emit()
		state_changed.emit()
		return "opened"
	claimed=true
	collected.emit(asset.asset_id)
	state_changed.emit()
	return "collected"

func unlock() -> bool:
	if not locked: return false
	locked=false
	unlocked.emit()
	state_changed.emit()
	return true

func action_text() -> String:
	if claimed: return "Collected"
	if opened: return "Empty"
	if locked: return "Locked"
	if activated: return "Reset lever"
	return asset.action_label if asset else "Unavailable"

func snapshot_state() -> Dictionary:
	return {"locked":locked,"claimed":claimed,"activated":activated,"opened":opened}

func restore_state(value: Dictionary) -> bool:
	if not asset or value.size()!=4: return false
	for key in ["locked","claimed","activated","opened"]:
		if not value.get(key) is bool: return false
	if value.opened and value.locked: return false
	if asset.category=="switch":
		if value.claimed or value.opened: return false
	elif asset.category=="container":
		if value.claimed or value.activated: return false
	elif value.locked or value.activated or value.opened: return false
	# Restore visuals without replaying collection, unlock or opening events.
	locked=value.locked
	claimed=value.claimed
	activated=value.activated
	opened=value.opened
	refresh()
	return true

func _draw() -> void:
	var data := current_asset()
	if not data or not data.texture or claimed: return
	var factor: float=painted_width()/data.reference_width
	var size: Vector2=Vector2(data.source_rect.size)*factor
	var offset: Vector2=(Vector2(data.source_rect.position)-data.contact_pixel)*factor
	draw_texture_rect_region(data.texture,Rect2(offset,size),Rect2(data.source_rect))
