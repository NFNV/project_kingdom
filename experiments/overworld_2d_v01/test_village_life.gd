extends SceneTree
const ROOT := "res://experiments/overworld_2d_v01/"
const KIT := ROOT+"art/village_life_kit_v01/"
const Catalog := preload(KIT+"village_catalog.gd")
var world: Node2D
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		push_error(label)
func photograph(name: String, point: Vector2, night := false) -> void:
	if not world.can_stand(point):
		var found := false
		for ring in range(1,9):
			for angle in 16:
				var candidate := point+Vector2.from_angle(angle*TAU/16)*ring
				if world.can_stand(candidate):
					point=candidate
					found=true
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
	world.hud.queue_redraw()
	world.celestial_layer.queue_redraw()
	for i in 3: await process_frame
	if DisplayServer.get_name()!="headless" and "--capture" in OS.get_cmdline_user_args():
		world.scenery.queue_redraw()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/kingdom_village_"+name+".png")
func run() -> void:
	var entries: Array[Resource] = Catalog.all()
	check(entries.size()==16,"Sixteen reusable village-life paintings")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KIT+"manifest.json"))
	for asset in entries:
		var id: String = asset.asset_id
		check(asset.texture!=null and asset.texture.get_image().has_mipmaps(),id+": texture has mipmaps")
		var image: Image = asset.texture.get_image()
		check(image.get_pixel(0,0).a==0 and image.get_pixel(image.get_width()-1,image.get_height()-1).a==0,id+": transparent padding")
		var source: Dictionary = manifest.assets.filter(func(a): return a.id==id)[0]
		check(FileAccess.get_sha256(KIT+source.file)==source.sha256,id+": original generated PNG is preserved")
		var scene: PackedScene = load(KIT+"props/"+id+".tscn")
		var prop: Node2D = scene.instantiate()
		check(prop.asset==asset and prop.position==Vector2.ZERO,id+": reusable scene shares its calibrated asset")
		prop.free()
	world=load(ROOT+"world.tscn").instantiate()
	root.add_child(world)
	world.automated=true
	world.auto_clock=false
	world.set_physics_process(false)
	world.set_process(false)
	world.notice_left=0
	var items: Array[Dictionary] = world.village_details.items
	check(world.village_details.placement_errors.is_empty(),"All saved village placements have room and access: "+str(world.village_details.placement_errors))
	var saved:=0
	for group in world.region_layout.get_node("VillageDetails").get_children(): saved+=group.get_child_count()
	check(items.size()==saved and saved>45,"All authored village props appear in the actual region")
	var counts: Dictionary = {}
	var districts: Dictionary = {}
	for item in items:
		counts[item.kind]=counts.get(item.kind,0)+1
		districts[item.village_group.get_slice("_",0)]=true
		var asset: Resource = Catalog.find(item.kind)
		var anchor: Vector2 = asset.anchor_uv()
		var extent: float = item.height*asset.source_rect.size.x/asset.source_rect.size.y*maxf(anchor.x,1-anchor.x)
		check(world.foot_uv(item).distance_to(anchor)<.0001,item.placement_name+": correct ground contact")
		check(world.Map.safe_ground(item.p) and world.Map.coastal_grass(item.p,.4),item.placement_name+": settled dry ground")
		check(world.nature_details.road_clear(world,item.p,maxf(.7,extent+.25),false),item.placement_name+": full painted width leaves road lanes clear")
		check(not world.can_stand(item.p),item.placement_name+": appropriate collision blocks its occupied ground")
		if item.has("footprint"):
			check(item.footprint.x>item.footprint.y and item.blocking,item.placement_name+": wide prop uses its rectangular footprint")
	var work_yard: Polygon2D = world.region_layout.get_node("MillNeighborhood/Grounds/WorkingYard")
	for item in items:
		if not item.village_group.begins_with("MillGarden_"): continue
		var editor_point: Vector2 = world.region_layout.to_global(world.region_layout.world_point(item.p))
		for square in world.region_layout.get_node("MillNeighborhood/Squares").get_children():
			if square is Polygon2D:
				check(not Geometry2D.is_point_in_polygon(square.to_local(editor_point),square.polygon),item.placement_name+": mill public courtyard stays clear")
		if item.kind in ["sacks_flour","barrel_closed"]:
			check(Geometry2D.is_point_in_polygon(work_yard.to_local(editor_point),work_yard.polygon),item.placement_name+": mill supplies belong inside the fenced work yard")
	check(not items.any(func(p): return p.village_group.begins_with("MillGarden_") and p.kind.begins_with("handcart")),"The mill reuses its existing delivery cart")
	check(districts.has_all(["Greenshire","Windsong","MillGarden","Palestone"]),"Village props are distributed across settlements")
	for folder in ["Palestone/AccessPoints","MillNeighborhood/AccessPoints"]:
		for marker in world.region_layout.get_node(folder).get_children():
			var at: Vector2 = world.region_layout.world_point(world.region_layout.to_local(marker.global_position))
			check(world.can_stand(at),folder+"/"+str(marker.name)+": door, gate or seating approach remains clear")
	check(world.nature_details.placement_errors.is_empty() and world.nature_details.items.size()==460,"Existing forest and shoreline dressing is retained")
	check(world.daytime_wildlife.placement_errors.is_empty(),"Wildlife shelters remain clear")
	for view in [["shops",Vector2(-15,43)],["bookshop",Vector2(-10,20)],["mill_courtyard",Vector2(-108,50)],["mill_yard",Vector2(-94,60)],["windsong",Vector2(-137,140)],["palestone",Vector2(159,337)]]:
		await photograph(view[0],view[1])
	await photograph("mill_night",Vector2(-108,41),true)
	print("VILLAGE LIFE CHECKS ",checks-failures.size(),"/",checks," FAILURES ",failures," COUNTS ",JSON.stringify(counts))
	FileAccess.open("/tmp/kingdom_village_results.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"passed":checks-failures.size(),"failures":failures,"counts":counts},"  "))
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
