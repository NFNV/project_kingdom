extends Node2D
## Repaint native body regions over held equipment without moving the grip.
const Pose := preload("res://experiments/anime_hub_demo_v07/tools/equipment_pose.gd")
var actor: CharacterBody2D
var show_paw := false
var hand := Vector2.ZERO
static var paw_shapes: Dictionary = {}
static var source_images: Dictionary = {}

func sync(character: CharacterBody2D, holding_paw: bool, anchor: Vector2) -> void:
	actor = character
	show_paw = holding_paw
	hand = anchor
	# Native atlas UVs use the same palette shader as the body. Raw texture
	# copies would subtly change fur colour at the overlap boundary.
	material = actor.sprite.material
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(actor): return
	if show_paw: paw(self,actor,hand)
	head(self,actor)

static func head(item: Node2D, actor: CharacterBody2D) -> void:
	var sprite: AnimatedSprite2D = actor.sprite
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame) as AtlasTexture
	var bottom: float = (sprite.transform.affine_inverse()*Vector2(0,Pose.face_bottom(actor))).y-texture.margin.position.y-sprite.offset.y
	region(item,sprite,texture,Rect2(0,0,texture.region.size.x,clampf(bottom,0,texture.region.size.y)))

static func paw(item: Node2D, actor: CharacterBody2D, anchor: Vector2) -> void:
	var sprite: AnimatedSprite2D = actor.sprite
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame) as AtlasTexture
	var point: Vector2 = sprite.transform.affine_inverse()*anchor-texture.margin.position-sprite.offset
	if sprite.flip_h: point.x = texture.region.size.x-point.x
	var key := str(texture.atlas.get_instance_id())+str(texture.region)+str(point.round())
	if not paw_shapes.has(key):
		# Recover the painted fur silhouette, including its ink outline. A square
		# texture patch would put an obvious orange rectangle over the handle.
		var source_id := texture.atlas.get_instance_id()
		if not source_images.has(source_id): source_images[source_id] = texture.atlas.get_image()
		var pixels: Image = source_images[source_id]
		var radius := ceili(5/sprite.scale.x)
		var origin := Vector2i(point)-Vector2i.ONE*radius
		var size := Vector2i.ONE*(radius*2+1)
		var mask := BitMap.new()
		mask.create(size)
		for y in size.y:
			for x in size.x:
				var at := origin+Vector2i(x,y)
				if not Rect2i(Vector2i.ZERO,Vector2i(texture.region.size)).has_point(at): continue
				var color := pixels.get_pixelv(Vector2i(texture.region.position)+at)
				if color.a>.5 and color.r>.42 and color.r>color.g*1.12 and color.g>color.b*1.15: mask.set_bit(x,y,true)
		var chosen := PackedVector2Array()
		var distance := INF
		var center := point-Vector2(origin)
		for polygon in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO,size),1):
			var score := 0.0 if Geometry2D.is_point_in_polygon(center,polygon) else INF
			for vertex in polygon: score = minf(score,vertex.distance_to(center))
			if score<distance:
				distance = score
				chosen = polygon
		var expanded := Geometry2D.offset_polygon(chosen,1.5) if chosen.size()>2 else []
		if not expanded.is_empty(): chosen = expanded[0]
		for i in chosen.size(): chosen[i] += Vector2(origin)
		paw_shapes[key] = chosen
	var polygon: PackedVector2Array = paw_shapes[key]
	if polygon.size()<3: return
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for vertex in polygon:
		points.append(vertex+texture.margin.position+sprite.offset)
		uv.append((vertex+texture.region.position)/texture.atlas.get_size())
	item.draw_set_transform_matrix(mapping_for(item,sprite,texture))
	item.draw_polygon(points,PackedColorArray([sprite.modulate]),uv,texture.atlas)
	item.draw_set_transform_matrix(Transform2D.IDENTITY)

static func region(item: Node2D, sprite: AnimatedSprite2D, texture: AtlasTexture, area: Rect2) -> void:
	if not area.has_area(): return
	item.draw_set_transform_matrix(mapping_for(item,sprite,texture))
	item.draw_texture_rect_region(texture.atlas,Rect2(area.position+texture.margin.position+sprite.offset,area.size),Rect2(texture.region.position+area.position,area.size),sprite.modulate)
	item.draw_set_transform_matrix(Transform2D.IDENTITY)

static func mapping_for(item: Node2D, sprite: AnimatedSprite2D, texture: AtlasTexture) -> Transform2D:
	var mapping := item.global_transform.affine_inverse()*sprite.global_transform
	if sprite.flip_h:
		mapping *= Transform2D(Vector2(-1,0),Vector2(0,1),Vector2(texture.region.size.x+2*sprite.offset.x,0))
	return mapping
