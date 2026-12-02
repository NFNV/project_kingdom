extends SceneTree
## Export live geometry before commissioning painted atlas pages.
var data := {}
func _initialize() -> void: run.call_deferred()
func points(values: Variant) -> Array:
	var out := []
	for p in values: out.append([p.x,p.y])
	return out
func run() -> void:
	await process_frame
	if is_instance_valid(current_scene):
		var boot := current_scene
		current_scene=null
		root.remove_child(boot)
		boot.queue_free()
	var game: Node2D=load("res://experiments/anime_hub_demo_v07/demo.tscn").instantiate()
	game.save_path="/tmp/kingdom-map-art-export.json"
	root.add_child(game)
	game.autosave_enabled=false
	game.auto_clock=false
	for zone in game.Map.NAMES:
		game._load_zone(zone,"start")
		var bounds := Rect2(game.FLOOR[0],Vector2.ZERO)
		for p in game.FLOOR: bounds=bounds.expand(p)
		var exits := []
		for exit in game.exits.values():
			bounds=bounds.expand(exit.at)
			exits.append({"at":[exit.at.x,exit.at.y],"name":exit.get("sign",exit.label)})
		bounds=bounds.grow(100)
		var dimensions := bounds.size
		if dimensions.x/dimensions.y<1.5: dimensions.x=dimensions.y*1.5
		else: dimensions.y=dimensions.x/1.5
		bounds=Rect2(bounds.get_center()-dimensions*.5,dimensions)
		var blockers := []
		for polygon in game.blockers:
			var box := Rect2(polygon[0],Vector2.ZERO)
			for p in polygon: box=box.expand(p)
			if box.size.x*box.size.y>15000: blockers.append(points(polygon))
		var landmarks := []
		for id in game.interactables:
			if id.begins_with("loot:") or id.begins_with("explore:"): continue
			var item: Dictionary=game.interactables[id]
			landmarks.append({"at":[item.at.x,item.at.y],"name":item.name})
		data[zone]={"title":game.zone_title(),"bounds":[bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y],"floor":points(game.FLOOR),"blockers":blockers,"exits":exits,"landmarks":landmarks}
		if zone=="town": data[zone].fountain=[game.PLAZA_FOUNTAIN.x,game.PLAZA_FOUNTAIN.y]
		if zone=="wilds": data[zone].route=points(game.Map.Wilds.ROUTE)
	game.process_mode=Node.PROCESS_MODE_DISABLED
	game.hide()
	game.ui.hide()
	var world: Node2D=load("res://experiments/overworld_2d_v01/world.tscn").instantiate()
	root.add_child(world)
	world.auto_clock=false
	world.set_physics_process(false)
	var routes := []
	for route in world.region_layout.routes: routes.append({"points":points(route.points),"width":route.width})
	var ponds := []
	for i in world.Map.WATERWAYS.ponds.size(): ponds.append(points(world.Map.WATERWAYS.pond_outline(i)))
	var streams := []
	for i in world.Map.WATERWAYS.streams.size(): streams.append(points(world.Map.WATERWAYS.stream_path(i)))
	var markers := []
	for marker in world.Map.landmarks(world.bridge_center.x):
		var p: Vector2=marker.get("location",marker.p)
		markers.append({"at":[p.x,p.y],"name":marker.short})
	var trees := []
	for prop in world.props:
		if prop.kind in world.Dressing.TREE_KINDS: trees.append([prop.p.x,prop.p.y])
	data.region={"bounds":[-240,-80,480,560],"routes":routes,"ponds":ponds,"streams":streams,"markers":markers,"trees":trees}
	FileAccess.open("/tmp/kingdom_map_geometry.json",FileAccess.WRITE).store_string(JSON.stringify(data))
	print("EXPORTED PAINT GUIDES ",data.size())
	world.queue_free()
	game.queue_free()
	await process_frame
	quit()
