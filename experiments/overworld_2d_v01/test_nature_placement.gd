extends SceneTree
const ROOT := "res://experiments/overworld_2d_v01/"
var world: Node2D
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		push_error(label)
func slow_road_clear(point: Vector2, margin: float) -> bool:
	if world.region_layout.reserved(point): return false
	for route in world.region_layout.routes:
		for i in range(1,route.points.size()):
			if world.Map.segment_distance(point,route.points[i-1],route.points[i])<route.width*.5+margin: return false
	return true
func photograph(name: String, point: Vector2, night := false) -> void:
	if not world.can_stand(point):
		var found := false
		for ring in range(1,9):
			for step in 16:
				var candidate := point+Vector2.from_angle(step*TAU/16)*ring
				if world.can_stand(candidate):
					point = candidate
					found = true
					break
			if found: break
	world.player = point
	world.world_party.reset()
	world.day_phase = 3 if night else 1
	world.update_camera()
	world.update_lighting()
	world.update_shader()
	world.update_visible()
	world.scenery.queue_redraw()
	world.celestial_layer.queue_redraw()
	world.hud.queue_redraw()
	for i in 3: await process_frame
	if DisplayServer.get_name()!="headless" and "--capture" in OS.get_cmdline_user_args():
		world.scenery.queue_redraw()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/kingdom_nature_world_"+name+".png")
func run() -> void:
	world = load(ROOT+"world.tscn").instantiate()
	root.add_child(world)
	world.automated = true
	world.auto_clock = false
	world.set_physics_process(false)
	world.set_process(false)
	world.notice_left = 0
	var items: Array[Dictionary] = world.nature_details.items
	check(world.nature_details.placement_errors.is_empty(),"Every authored detail passes its habitat and access checks: "+str(world.nature_details.placement_errors))
	check(items.size()>400,"The region includes clustered details beyond a small showcase")
	var road_grid_matches := true
	for route in world.region_layout.routes:
		for sample in [1,route.points.size()/2,route.points.size()-1]:
			var at := int(sample)
			var edge: Vector2 = (route.points[at]-route.points[at-1]).orthogonal().normalized()
			for side in [-1,1]:
				for extra in [.3,2.5,5.0]:
					var point: Vector2 = route.points[at]+edge*side*(route.width*.5+extra)
					road_grid_matches = road_grid_matches and world.nature_details.road_clear(world,point,1.5)==slow_road_clear(point,1.5)
	check(road_grid_matches,"Fast placement grid agrees with an independent scan on both road shoulders")
	var counts := {}
	var markers := 0
	for group in world.region_layout.get_node("NatureDetails").get_children(): markers+=group.get_child_count()
	check(items.size()==markers+world.Map.NATURE_CROSSINGS.sites.size(),"No saved marker disappears through placement filters")
	for item in items:
		counts[item.kind] = counts.get(item.kind,0)+1
		var asset: Resource = world.Dressing.NatureCatalog.find(item.kind)
		check(world.textures.has(item.kind) and world.foot_uv(item).distance_to(asset.anchor_uv())<.0001,item.placement_name+": uses the kit's original art and contact")
		if item.get("crossing",false): continue
		if item.flat_ground:
			check(not world.can_stand(item.p),item.placement_name+": floating leaves do not open water navigation")
			for corner in [Vector2.ZERO,Vector2(1,0),Vector2.ONE,Vector2(0,1)]:
				check(world.nature_details.water_distance(world.nature_details.ground_point(item,corner))<0,item.placement_name+": entire floating card stays in the pool")
		else:
			var margin: float = item.height*maxf(1.0,float(asset.source_rect.size.x)/asset.source_rect.size.y)*.5+.4
			check(world.nature_details.road_clear(world,item.p,maxf(.8,margin)),item.placement_name+": painted extent leaves roads and entrances clear")
			if asset.category=="forest": check(world.Map.coastal_grass(item.p,maxf(.8,item.height*.5)),item.placement_name+": forest plants stay off the beach")
			if item.blocking: check(not world.can_stand(item.p),item.placement_name+": larger prop has collision")
			else: check(world.can_stand(item.p),item.placement_name+": decorative cover does not block walking")
	for id in world.Dressing.NatureCatalog.IDS: check(counts.has(id),id+": appears in the actual region")
	for site in world.Map.NATURE_CROSSINGS.sites:
		var path: PackedVector2Array = site.path
		var clear := true
		for at in range(1,path.size()):
			for step in 25:
				var point := path[at-1].lerp(path[at],step/24.0)
				clear = clear and world.can_stand(point)
		check(clear,site.name+": party can walk its full authored route")
		check(world.Map.WATERWAYS.signed_distance(path[0])>.75 and world.Map.WATERWAYS.signed_distance(path[-1])>.75,site.name+": both ends meet dry banks")
		check(not world.can_stand(site.center+Vector2(0,2.0)),site.name+": adjacent channel remains blocked")
		world.player = path[0]
		var arrived := true
		for at in range(1,path.size()):
			for tick in 180:
				if world.player.distance_to(path[at])<.18: break
				world.move_player((path[at]-world.player).normalized(),1.0/60)
			arrived = arrived and world.player.distance_to(path[at])<.25
		check(arrived,site.name+": real movement crosses the water without getting stuck")
	check(world.daytime_wildlife.placement_errors.is_empty(),"Existing wildlife shelters remain accessible")
	for view in [["meadow",Vector2(-12,0)],["pond",Vector2(68,28)],["bridge",Vector2(76,54)],["westwood",Vector2(-197,233)],["fernpool",Vector2(-48,216)],["stones",Vector2(-57,213)],["coast",Vector2(189,416)],["briarwood",Vector2(9,154)],["on_bridge",Vector2(76,60)],["on_stones",Vector2(-50.56,219.36)]]:
		await photograph(view[0],view[1])
	await photograph("pond_night",Vector2(68,28),true)
	print("NATURE PLACEMENT CHECKS ",checks-failures.size(),"/",checks," FAILURES ",failures," COUNTS ",JSON.stringify(counts))
	FileAccess.open("/tmp/kingdom_nature_placement_results.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"passed":checks-failures.size(),"failures":failures,"counts":counts},"  "))
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
