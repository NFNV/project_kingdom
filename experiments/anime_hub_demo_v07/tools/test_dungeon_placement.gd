extends SceneTree
const Moon := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_forest.gd")
var game: Node2D
var checks := 0
var failures: Array[String]=[]
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		push_error(label)
func settle() -> void:
	await process_frame
	await physics_frame
	await physics_frame
func reachable(from: Vector2, to: Vector2, label: String) -> void:
	check(not game.find_path(from,to).is_empty(),label)
func run() -> void:
	game=load("res://experiments/anime_hub_demo_v07/demo.tscn").instantiate()
	game.save_path="/tmp/kingdom-dungeon-placement-test-unused.json"
	root.add_child(game)
	game.auto_clock=false
	game.autosave_enabled=false
	var progress: String=JSON.stringify(game.state.moonlight)
	for zone in [Moon.PASSAGE,Moon.CISTERN,Moon.CHAPEL]:
		game._load_zone(zone,"start")
		for dog in game.dogs: dog.process_mode=Node.PROCESS_MODE_DISABLED
		game.player.grace=999
		await settle()
		var props: Array[Node2D]=game.moonlight_area.dungeon_props
		check(props.size()==4,zone+": exactly the authored small group appears")
		for prop in props:
			check(prop.occlusion_target==game.player,str(prop.name)+": foreground fade follows the live player")
			check(prop.get_parent().y_sort_enabled,str(prop.name)+": uses the world depth order")
			var size: Vector2=prop.painted_size()
			for foot in prop.asset.footprints:
				var center: Vector2=prop.position+(foot.position+foot.size*.5)*size
				check(not game.is_walkable(center,0),str(prop.name)+": navigation blocks occupied ground")
				var query := PhysicsPointQueryParameters2D.new()
				query.position=center
				query.collision_mask=1
				var hits: Array[Dictionary]=game.get_world_2d().direct_space_state.intersect_point(query)
				check(hits.any(func(hit): return hit.collider==prop.body),str(prop.name)+": physical collider matches its navigation footprint")
		var start: Vector2=game.player.position
		check(game.is_walkable(start,14),zone+": arrival remains clear")
		for exit in game.exits.values():
			if zone==Moon.CISTERN and exit.to==Moon.CHAPEL: continue # Winch-locked gate.
			reachable(start,exit.at,zone+": exit remains reachable: "+exit.sign)
		for interaction in game.interactables.values():
			reachable(start,interaction.at,zone+": interaction remains reachable: "+interaction.name)
		if zone==Moon.PASSAGE:
			reachable(Vector2(570,1100),Vector2(2400,1280),"Both stair landings remain connected")
		elif zone==Moon.CISTERN:
			reachable(start,Vector2(660,580),"Western aisle past the burial niche stays open")
			reachable(Vector2(660,580),Vector2(2350,580),"Northern water-edge aisle stays open")
			check(not game.is_walkable(Vector2(1536,900)),"Cistern water retains its collision")
		else:
			reachable(start,Vector2(1536,720),"Entrance remains connected to the chapel encounter")
			check(game.is_walkable(Vector2(1536,1480),14),"Candles and roots leave the return threshold clear")
	check(JSON.stringify(game.state.moonlight)==progress,"Scenery does not change quest, door or reward state")
	game._load_zone(Moon.FOREST,"start")
	await settle()
	check(game.moonlight_area.dungeon_props.is_empty(),"Dungeon dressing does not leak into the forest")
	print("DUNGEON PLACEMENT CHECKS ",checks-failures.size(),"/",checks," FAILURES ",failures)
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
