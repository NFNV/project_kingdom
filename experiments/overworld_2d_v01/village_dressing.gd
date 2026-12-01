extends RefCounted
## Saved household and shop arrangements, validated against actual world access.
const Catalog := preload("res://experiments/overworld_2d_v01/art/village_life_kit_v01/village_catalog.gd")
const Map := preload("res://experiments/overworld_2d_v01/layout.gd")
const Nature := preload("res://experiments/overworld_2d_v01/nature_dressing.gd")
var items: Array[Dictionary] = []
var placement_errors: Array[String] = []

static func footprint_for(asset: Resource, height: float) -> Vector2:
	if asset.asset_id.begins_with("washing_line") or asset.asset_id.begins_with("handcart"):
		return asset.footprint*height/asset.map_height
	return Vector2.ZERO

static func allowed(world: Node2D, asset: Resource, point: Vector2, height: float, radius: float, footprint_override := Vector2.ZERO, offset := Vector2.ZERO) -> bool:
	if not world.can_stand(point) or not Map.coastal_grass(point,.4): return false
	# The mill's shared fountain court and connecting apron are public space.
	# Household storage and deliveries belong at cottage sides or in the work yard.
	for area in world.region_layout.get_node("MillNeighborhood/Squares").get_children():
		if not area is Polygon2D: continue
		var local: Vector2 = area.to_local(world.region_layout.to_global(world.region_layout.world_point(point)))
		if Geometry2D.is_point_in_polygon(local,area.polygon): return false
	for name in ["GardenSoil","WheatFieldSoil"]:
		var area: Polygon2D = world.region_layout.get_node("MillNeighborhood/Grounds/"+name)
		var local: Vector2 = area.to_local(world.region_layout.to_global(world.region_layout.world_point(point)))
		if Geometry2D.is_point_in_polygon(local,area.polygon): return false
	var anchor: Vector2 = asset.anchor_uv()
	var extent: float = height*asset.source_rect.size.x/asset.source_rect.size.y*maxf(anchor.x,1-anchor.x)
	# Square paving is suitable for goods; road lanes and door paths remain clear.
	if not Nature.road_clear(world,point,maxf(.7,extent+.25),false): return false
	var footprint := footprint_override if footprint_override!=Vector2.ZERO else footprint_for(asset,height)
	if footprint!=Vector2.ZERO:
		for corner in [Vector2(-.5,-.5),Vector2(.5,-.5),Vector2(.5,.5),Vector2(-.5,.5)]:
			var at: Vector2 = point+offset+corner*footprint
			if not world.can_stand(at) or not Nature.road_clear(world,at,.65,false): return false
	var near_home := false
	for prop in world.props:
		if prop.kind in world.Dressing.HOUSE_KINDS+["windmill","watermill","produce_stall","bakery_stall"]:
			near_home = near_home or point.distance_to(prop.p)<15
		var gap: float = radius+prop.radius+.75
		if prop.has("footprint"):
			var other := Rect2(prop.p+prop.footprint_offset-prop.footprint*.5,prop.footprint)
			if footprint!=Vector2.ZERO:
				if Rect2(point+offset-footprint*.5,footprint).grow(.65).intersects(other): return false
			elif other.grow(radius+.75).has_point(point): return false
			continue
		if footprint!=Vector2.ZERO: gap=maxf(gap,footprint.length()*.5+prop.radius+.65)
		if prop.get("village_detail",false): gap=maxf(gap,height*.4+prop.height*.4)
		if point.distance_to(prop.p)<gap: return false
	if not near_home: return false
	if world.fortifications.blocks(point,maxf(radius,footprint.length()*.5)+.65) or world.mill_neighborhood.blocks(point,maxf(radius,footprint.length()*.5)+.65): return false
	for site in Map.landmarks(world.bridge_center.x):
		if point.distance_to(site.p)<maxf(2.2,radius+1.2): return false
	for folder in ["Palestone/AccessPoints","MillNeighborhood/AccessPoints"]:
		var access: Node = world.region_layout.get_node_or_null(folder)
		if not access: continue
		for marker in access.get_children():
			if not marker is Node2D: continue
			var at: Vector2 = world.region_layout.world_point(world.region_layout.to_local(marker.global_position))
			if point.distance_to(at)<maxf(2.0,footprint.length()*.5+1): return false
	for habitat in world.region_layout.get_node("Wildlife").get_children():
		var home: Vector2 = world.region_layout.world_point(world.region_layout.to_local(habitat.to_global(habitat.shelter_offset)))
		if point.distance_to(home)<maxf(radius,footprint.length()*.5)+2: return false
	return true

func collect(world: Node2D, folder: Node) -> void:
	for marker in folder.get_children():
		if marker is Marker2D and "kind" in marker and marker.kind in Catalog.IDS:
			var at: Vector2 = world.region_layout.world_point(world.region_layout.to_local(marker.global_position))
			var asset: Resource = Catalog.find(marker.kind)
			if not allowed(world,asset,at,marker.height,marker.radius,marker.footprint,marker.footprint_offset):
				placement_errors.append(str(folder.name)+"/"+str(marker.name))
				continue
			var prop: Dictionary = world.Dressing.make_prop(marker.kind,at,marker.height,marker.radius,marker.modulate)
			prop.placement_name = str(marker.name)
			prop.village_group = str(folder.name)
			if marker.footprint!=Vector2.ZERO:
				prop.footprint = marker.footprint
				prop.footprint_offset = marker.footprint_offset
				prop.blocking = true
			items.append(prop)
		else: collect(world,marker)

func build(world: Node2D) -> Array[Dictionary]:
	items.clear()
	placement_errors.clear()
	collect(world,world.region_layout.get_node("VillageDetails"))
	return items
