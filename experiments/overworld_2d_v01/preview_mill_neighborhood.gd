extends SceneTree
const ROOT := "res://experiments/overworld_2d_v01/"
var world: Node2D
var plan: Node2D
func plan_point(p: Vector2) -> Vector2:
	return Vector2(220+(p.x+134)*23,95+(82-p.y)*19)
func plan_polygon(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in points: result.append(plan_point(p))
	return result
func draw_plan() -> void:
	plan.draw_rect(Rect2(0,0,1920,1080),Color("526d4e"))
	var font := ThemeDB.fallback_font
	var river := PackedVector2Array()
	for x in range(-140,-69): river.append(plan_point(Vector2(x,world.Map.river_z(x))))
	plan.draw_polyline(river,Color("5795a0"),world.Map.RIVER_HALF*38,true)
	var district: Node2D = world.mill_neighborhood
	for folder in ["Grounds","Squares"]:
		for polygon in district.get_node(folder).get_children():
			plan.draw_colored_polygon(plan_polygon(world.region_layout.world_polygon(polygon)),polygon.color)
	for route in world.region_layout.routes:
		if route.points[0].distance_to(world.Map.WATERMILL)>120: continue
		var color := Color("c4b98c") if route.surface==2 else Color("b08a54")
		plan.draw_polyline(plan_polygon(route.points),color,route.width*19,true)
	for run in district.runs:
		plan.draw_line(plan_point(run.a),plan_point(run.b),Color("ba9660") if run.style==0 else Color("e0d3ac"),4,true)
	for race in district.water_runs:
		plan.draw_line(plan_point(race.a),plan_point(race.b),Color("e0d3ac"),race.half_width*38+9,true)
		plan.draw_line(plan_point(race.a),plan_point(race.b),Color("5795a0"),race.half_width*38,true)
	var placed: Array = world.dressed_props.filter(func(item: Dictionary): return item.p.x<-77 and item.p.x>-135 and item.p.y>33 and item.p.y<78)
	placed.sort_custom(func(a: Dictionary,b: Dictionary): return a.p.y>b.p.y)
	for item in placed:
		var texture: Texture2D = world.textures[item.kind]
		var factor: float = item.height*19/texture.get_height()
		var at := plan_point(item.p)
		plan.draw_texture_rect(texture,Rect2(at-world.foot_uv(item)*texture.get_size()*factor,texture.get_size()*factor),false)
	for marker in district.get_node("AccessPoints").get_children():
		var local: Vector2 = world.region_layout.to_local(marker.global_position)
		var at := plan_point(Vector2(local.x,-local.y))
		plan.draw_circle(at,3.5,Color("fff2ad"))
	var labels := ["Three cottage door paths","Fountain courtyard and seating","Cottage-side well and short lane","Separate mill-door approach","Open garden and orchard gates","Field access behind the cottages","Yellow dots: tested access points"]
	for i in labels.size(): plan.draw_string(font,Vector2(1570,150+i*40),labels[i],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("fff1ce"))
	plan.draw_string(font,Vector2(50,1045),"Same saved scene nodes used by the game. Open MillNeighborhood in the region layout to edit.",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("fff1ce"))
	plan.draw_rect(Rect2(30,14,1860,48),Color("334e3c"))
	plan.draw_string(font,Vector2(50,48),"WATERMILL NEIGHBORHOOD · SAVED PLACEMENT PLAN",HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("fff1ce"))
func _initialize() -> void: run.call_deferred()
func run() -> void:
	world = load(ROOT+"world.tscn").instantiate()
	root.add_child(world)
	world.automated = true
	world.auto_clock = false
	world.set_physics_process(false)
	world.clock = 20
	world.notice_left = 0
	for sample in [["arrival",Vector2(-105,38),1.0],["courtyard",Vector2(-108,50),1.0],["yard",Vector2(-94,60),1.0],["gardens",Vector2(-121,38),1.0],["night",Vector2(-109,47),3.0]]:
		world.player = sample[1]
		world.day_phase = sample[2]
		world.update_camera()
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/kingdom_mill_"+sample[0]+".png")
	print("MILL NEIGHBORHOOD CAPTURES arrival, courtyard, yard, gardens, night")
	world.hide()
	plan = Node2D.new()
	plan.scale = world.scale
	plan.draw.connect(draw_plan)
	root.add_child(plan)
	for i in 3: await process_frame
	plan.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/kingdom_mill_plan.png")
	plan.queue_free()
	world.queue_free()
	await process_frame
	quit()
