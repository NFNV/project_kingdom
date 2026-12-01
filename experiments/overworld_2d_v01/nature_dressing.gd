extends RefCounted
## Authored clusters share art, anchors and habitat guidance with the reusable kit.
const Catalog := preload("res://experiments/overworld_2d_v01/art/nature_shore_kit_v01/nature_catalog.gd")
const Map := preload("res://experiments/overworld_2d_v01/layout.gd")
static var road_owner := 0
static var road_cells := {}
var placement_errors: Array[String] = []
var items: Array[Dictionary] = []

static func water_distance(point: Vector2) -> float:
	return minf(Map.WATERWAYS.signed_distance(point),(Map.lake_distance(point)-1.0)*30.0)

static func road_clear(world: Node2D, point: Vector2, margin: float, respect_reserved := true) -> bool:
	if respect_reserved and world.region_layout.reserved(point): return false
	if road_owner!=world.region_layout.get_instance_id():
		road_cells.clear()
		road_owner = world.region_layout.get_instance_id()
		for route in world.region_layout.routes:
			for i in range(1,route.points.size()):
				var a: Vector2 = route.points[i-1]
				var b: Vector2 = route.points[i]
				var bounds := Rect2(a,Vector2.ZERO).expand(b).grow(route.width*.5)
				for x in range(floori(bounds.position.x/16),floori(bounds.end.x/16)+1):
					for y in range(floori(bounds.position.y/16),floori(bounds.end.y/16)+1):
						var key := Vector2i(x,y)
						if not road_cells.has(key): road_cells[key] = []
						road_cells[key].append({"a":a,"b":b,"half":route.width*.5})
	var cell := Vector2i((point/16).floor())
	var reach := ceili(margin/16)
	for x in range(cell.x-reach,cell.x+reach+1):
		for y in range(cell.y-reach,cell.y+reach+1):
			for edge in road_cells.get(Vector2i(x,y),[]):
				if Map.segment_distance(point,edge.a,edge.b)<edge.half+margin: return false
	return true

static func allowed(world: Node2D, asset: Resource, point: Vector2, height: float, radius: float) -> bool:
	if not Map.BOUNDS.grow(-2).has_point(point): return false
	var distance := water_distance(point)
	var sand: bool = point.y>116 and point.x>Map.coast_x(point.y)-20
	if asset.placement=="floating":
		if distance>-.9 or (Map.WATERWAYS.signed_distance(point)>-.9 and Map.lake_distance(point)>.92): return false
		var card := {"kind":asset.asset_id,"p":point,"ground_footprint":asset.footprint*height/asset.map_height,"ground_anchor":asset.anchor_uv()}
		for corner in [Vector2.ZERO,Vector2(1,0),Vector2.ONE,Vector2(0,1)]:
			if water_distance(ground_point(card,corner))>-.15: return false
	else:
		if not world.can_stand(point): return false
		var art_radius: float = height*maxf(1.0,float(asset.source_rect.size.x)/asset.source_rect.size.y)*.5
		if not road_clear(world,point,maxf(.8,art_radius+.4)): return false
		if asset.category=="forest" and (not Map.coastal_grass(point,maxf(.8,height*.5)) or distance<1.5): return false
		if asset.category=="shore":
			if sand:
				if not asset.accepts_surface("sand"): return false
			elif not asset.accepts_surface("grass") and not asset.accepts_surface("bank"): return false
			elif not asset.accepts_surface("grass") and distance>4: return false
		if world.fortifications.blocks(point,radius+.7) or world.mill_neighborhood.blocks(point): return false
	# Roots, paths and party travel stay clear; small ground cover is nonblocking.
	for prop in world.props:
		var clear: float = prop.radius+radius+.75
		if prop.kind in world.Dressing.BUILDING_KINDS: clear += 3.0
		if prop.get("nature_detail",false): clear = maxf(clear,height*.35+prop.height*.35)
		if point.distance_to(prop.p)<clear: return false
	for site in Map.NATURE_CROSSINGS.sites:
		for at in range(1,site.path.size()):
			if Map.segment_distance(point,site.path[at-1],site.path[at])<site.half_width+height*.45+.8: return false
	# Keep authored wildlife shelter points free of new solid props.
	if radius>0:
		for habitat in world.region_layout.get_node("Wildlife").get_children():
			var home: Vector2 = world.region_layout.world_point(world.region_layout.to_local(habitat.to_global(habitat.shelter_offset)))
			if point.distance_to(home)<radius+2: return false
	return true

func collect(world: Node2D, node: Node) -> void:
	for child in node.get_children():
		if child is Marker2D and "kind" in child and child.kind in Catalog.IDS:
			var at: Vector2 = world.region_layout.world_point(world.region_layout.to_local(child.global_position))
			var asset: Resource = Catalog.find(child.kind)
			if not allowed(world,asset,at,child.height,child.radius):
				placement_errors.append(str(node.name)+"/"+str(child.name))
				continue
			var item: Dictionary = world.Dressing.make_prop(child.kind,at,child.height,child.radius,child.modulate)
			item.placement_name = String(child.name)
			items.append(item)
		else: collect(world,child)

func build(world: Node2D) -> Array[Dictionary]:
	items.clear()
	placement_errors.clear()
	road_owner = 0
	collect(world,world.region_layout.get_node("NatureDetails"))
	for site in Map.NATURE_CROSSINGS.sites:
		var item: Dictionary = world.Dressing.make_prop(site.kind,site.center,site.height,0)
		item.placement_name = site.name
		item.crossing = true
		item.blocking = false
		item.flat_ground = site.flat
		item.ground_footprint = site.footprint
		item.ground_radius = site.footprint.length()*.5
		items.append(item)
	return items

static func ground_point(item: Dictionary, uv: Vector2) -> Vector2:
	var anchor: Vector2 = item.ground_anchor if item.has("ground_anchor") else Catalog.find(item.kind).anchor_uv()
	return item.p+Vector2((uv.x-anchor.x)*item.ground_footprint.x,(anchor.y-uv.y)*item.ground_footprint.y)

func draw_ground(world: Node2D, canvas: CanvasItem, item: Dictionary) -> void:
	var texture: Texture2D = world.textures[item.kind]
	var corners := PackedVector2Array()
	var uv := PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)])
	for point in uv: corners.append(world.project(ground_point(item,point),.025))
	var shade: Color = world.bridge_shade(item)*item.tint
	shade.a *= 1.0-smoothstep(60,100,world.view_point(item.p).y)
	canvas.draw_polygon(corners,PackedColorArray([shade,shade,shade,shade]),uv,texture)
