extends SceneTree
const ROOT := "res://experiments/anime_hub_demo_v07/"
const Atlas := preload("res://experiments/anime_hub_demo_v07/tools/mini_atlas.gd")
var checks := 0
var failures: Array[String]=[]
var captures := false

func _initialize() -> void: run.call_deferred()
func check(ok: bool, words: String) -> void:
	checks+=1
	if not ok:
		failures.append(words)
		push_error(words)

func shot(id: String) -> void:
	if not captures: return
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/kingdom_minimap_"+id+".png")

func click(control: Control, local := Vector2(45,30)) -> void:
	var at: Vector2=control.get_global_transform_with_canvas()*local
	var motion := InputEventMouseMotion.new()
	motion.position=at
	root.push_input(motion,true)
	await process_frame
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position=at
		event.global_position=at
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=pressed
		root.push_input(event,true)
		await process_frame

func key(code: Key) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode=code
		event.pressed=pressed
		root.push_input(event,true)
		await process_frame

func run() -> void:
	captures="--capture-minimap" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	await process_frame
	if is_instance_valid(current_scene):
		var boot := current_scene
		current_scene=null
		root.remove_child(boot)
		boot.queue_free()
		await process_frame
	var game: Node2D=load(ROOT+"demo.tscn").instantiate()
	game.save_path="/tmp/kingdom-minimap-test-save.json"
	root.add_child(game)
	game.autosave_enabled=false
	game.auto_clock=false
	game.ui.notice_left=0
	game.dialogue_left=0
	game.talk_panel.hide()
	await process_frame
	for zone in game.Map.NAMES:
		var page: Dictionary=game.ui.minimap.Painted.page(zone)
		check(not page.is_empty() and page.texture.atlas!=null,zone+": painted page is loaded")
		var safe: Rect2=page.bounds
		check(game.Map.exits_for(zone).values().all(func(exit: Dictionary): return safe.has_point(exit.at)),zone+": painting covers every live entrance")
	check(game.ui.minimap.atlas.ink!=null and game.ui.minimap.atlas.viewport.clip_contents,"Walking minimap clips live cartography inside its parchment frame")
	check(game.ui.minimap.size.x<=244 and game.ui.journal_panel.position.y>game.ui.minimap.position.y+game.ui.minimap.size.y,"Atlas and journal retain separate compact hit targets")
	check(game.ui.minimap.atlas.map_surface.transparent_bg and game.ui.minimap.atlas.painting.material is ShaderMaterial,"Rounded map window masks the complete live cartography")
	check(not game.ui.minimap.atlas._has_point(Vector2(1,1)) and game.ui.minimap.atlas._has_point(Vector2(122,114)),"Only the painted rounded card accepts clicks")
	await click(game.ui.minimap.atlas,Vector2(1,1))
	check(not game.ui.area_map.visible,"Clicking a transparent corner leaves the atlas closed")
	await shot("town")
	await click(game.ui.minimap.atlas)
	check(game.ui.area_map.visible,"Clicking the walking minimap opens the full area atlas")
	await shot("town_atlas")
	await key(KEY_M)
	check(not game.ui.area_map.visible,"M closes the area atlas after a mouse open")
	for zone in ["trail","wilds","moonlight_cistern","moonlight_chapel"]:
		game._load_zone(zone,"start")
		for enemy in game.dogs: enemy.set_physics_process(false)
		game.dialogue_left=0
		game.talk_panel.hide()
		for i in 3: await process_frame
		check(game.ui.minimap.atlas.title==game.zone_title(),zone+": atlas title follows the current area")
		await shot(zone)
	game.process_mode=Node.PROCESS_MODE_DISABLED
	game.hide()
	game.ui.hide()
	game.camera.enabled=false
	root.canvas_transform=Transform2D.IDENTITY
	var world: Node2D=load("res://experiments/overworld_2d_v01/world.tscn").instantiate()
	world.linked_journey=true
	world.journey_loadout=game.state
	root.add_child(world)
	world.auto_clock=false
	world.automated=true
	world.set_physics_process(false)
	world.notice_left=0
	await process_frame
	check(world.minimap.viewport.clip_contents and world.PaintedMaps.sheet("region.png")!=null,"Regional minimap clips the painted geography and keeps live markers")
	var content := Rect2(Vector2.ZERO,Atlas.VIEW.size)
	for position in [Vector2(-239,-79),Vector2(239,479),world.Map.START,world.Map.RUINS,world.Map.COAST]:
		world.player=position
		check(content.grow(-22).has_point(world.map_point(position)),"Player remains inside the minimap at region edge "+str(position))
		var projection: Vector2=world.map_point(position+Vector2(0,10))-world.map_point(position)
		check(projection.y<0 and is_zero_approx(projection.x),"Regional minimap keeps north up independently of the camera")
	for target in [Vector2(-900,-900),Vector2(900,-900),Vector2(-900,900),Vector2(900,900)]:
		var pin: Vector2=Atlas.clamp_to_window(target,content,10)
		check(pin.distance_to(Atlas.clamp_to_window(pin,content,10))<.01 and content.grow(-9).has_point(pin),"Distant objective stays inside a rounded corner")
	world.player=world.Map.RUINS
	var before: Vector2=world.map_point(world.Map.RUINS)
	world.player+=Vector2(20,0)
	check(world.map_point(world.Map.RUINS).x<before.x,"Local map scrolls as the party travels")
	world.player=world.Map.RUINS
	world.camera_yaw=1.2
	check(world.map_point(world.Map.RUINS).is_equal_approx(before),"Camera rotation does not rotate regional geography")
	world.journey_loadout.accept_stoneback_quest()
	world.player=world.Map.TOWN
	world.update_camera()
	await shot("overworld_town")
	world.player=world.Map.LAKESIDE
	world.update_camera()
	await shot("overworld_lake")
	world.player=world.Map.COAST
	world.update_camera()
	await shot("overworld_coast")
	await click(world.minimap)
	check(world.region_map and not world.minimap.visible,"Click opens the regional atlas and hides the small map")
	await shot("regional_atlas")
	await key(KEY_M)
	check(not world.region_map and world.minimap.visible,"M returns from the regional atlas to the local view")
	await key(KEY_TAB)
	check(not world.show_map and not world.minimap.visible,"Tab still hides the regional minimap")
	await key(KEY_TAB)
	check(world.show_map and world.minimap.visible,"Tab restores the regional minimap")
	var report := {"checks":checks,"passed":checks-failures.size(),"failures":failures}
	FileAccess.open("/tmp/kingdom_minimap_results.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
	print("MINIMAP ",JSON.stringify(report))
	world.queue_free()
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
