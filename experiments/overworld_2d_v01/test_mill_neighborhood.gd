extends SceneTree
const ROOT := "res://experiments/overworld_2d_v01/"
var world: Node2D
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures.append(message)
		push_error(message)
func ground(node: Node2D) -> Vector2:
	var p: Vector2 = world.region_layout.to_local(node.global_position)
	return Vector2(p.x,-p.y)
func obstruction(p: Vector2) -> String:
	for run in world.mill_neighborhood.runs:
		if world.Map.segment_distance(p,run.a,run.b)<run.half_depth+.65: return run.id
	for item in world.dressed_props:
		if item.has("footprint"):
			if Rect2(item.p+item.footprint_offset-item.footprint*.5,item.footprint).grow(.65).has_point(p): return item.placement_name
		elif p.distance_to(item.p)<item.radius+.65: return item.placement_name
	return "other scenery"
func run() -> void:
	world = load(ROOT+"world.tscn").instantiate()
	root.add_child(world)
	world.automated = true
	world.auto_clock = false
	world.set_physics_process(false)
	await process_frame
	var district: Node2D = world.mill_neighborhood
	check(district!=null,"Mill neighborhood is part of the live overworld")
	for kind in world.Dressing.MILL_KINDS:
		check(world.dressed_props.any(func(p: Dictionary): return p.kind==kind),"New painted prop is placed: "+kind)
	check(world.textures.mill_well!=world.textures.grain_cart and world.textures.grain_cart.get_width()>world.textures.grain_cart.get_height(),"Separate atlas objects have independent correctly cropped runtime textures")
	check(district.get_node("Scenery/Cottages").get_child_count()==3,"Three individually editable cottages surround the courtyard")
	check(world.dressed_props.filter(func(p: Dictionary): return p.kind=="watermill").size()==1,"Existing mill is reused exactly once")
	for marker in district.get_node("AccessPoints").get_children():
		check(world.can_stand(ground(marker)),"Accessible door/gate/arrival: "+marker.name)
	for path in district.get_node("Roads").get_children():
		var blocked: Dictionary = {}
		for point in path.curve.get_baked_points():
			var local: Vector2 = world.region_layout.to_local(path.to_global(point))
			var p := Vector2(local.x,-local.y)
			if not world.can_stand(p):
				blocked[obstruction(p)] = p
		check(blocked.is_empty(),"Entire walking path is unobstructed: "+path.name+" / "+str(blocked))
	# Flood the real collision space, including diagonal corner constraints.
	var area := Rect2i(-280,56,128,104)
	var reached: Dictionary = {}
	var queue: Array[Vector2i] = [Vector2i(ground(district.get_node("AccessPoints/Arrival"))*2)]
	reached[queue[0]] = true
	var cursor := 0
	while cursor<queue.size():
		var p := queue[cursor]
		cursor += 1
		for direction in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i = p+direction
			if area.has_point(next) and not reached.has(next) and world.can_stand(Vector2(next)*.5):
				reached[next] = true
				queue.append(next)
	for marker in district.get_node("AccessPoints").get_children():
		check(reached.has(Vector2i(ground(marker)*2)),"Connected to the main lane through real collisions: "+marker.name+" / "+obstruction(Vector2(Vector2i(ground(marker)*2))*.5))
	var boundaries_match := true
	for boundary in district.runs:
		boundaries_match = boundaries_match and not world.can_stand((boundary.a+boundary.b)*.5)
	check(boundaries_match,"Every visible property boundary blocks at its actual ground position")
	check(world.can_stand(world.Map.WATERMILL-Vector2(0,3)),"Mill approach stays open in front of its footprint")
	var race: Dictionary = district.water_runs[0]
	check(not world.can_stand(race.a.lerp(race.b,.65)),"The visible millrace blocks walking at its actual position")
	check(absf(race.b.y-world.Map.river_z(race.b.x))<.2,"Millrace reaches the real river beside the waterwheel")
	var scenery_clear := true
	var clearing: PackedVector2Array = world.region_layout.world_polygon(district.get_node("Clearings/NeighborhoodClearing"))
	for prop in world.props:
		if prop.get("dressed",false) or prop.get("city_geometry",false): continue
		if Geometry2D.is_point_in_polygon(prop.p,clearing): scenery_clear = false
	check(scenery_clear,"Old random woodland is cleared from the authored neighborhood")
	world.player = Vector2(-114,42)
	world.update_camera()
	world.update_visible()
	check(world.visible_props.any(func(p: Dictionary): return p.kind=="property_boundary"),"Ground-projected fences participate in actual scene depth sorting")
	print("MILL NEIGHBORHOOD CHECKS ",checks-failures.size(),"/",checks," FAILURES ",failures)
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
