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

func advance(seconds: float, step := .05) -> void:
	for i in ceili(seconds/step): world.daytime_wildlife.tick(step)

func run() -> void:
	world = load(ROOT+"world.tscn").instantiate()
	root.add_child(world)
	world.automated = true
	world.auto_clock = false
	world.set_physics_process(false)
	world.set_process(false)
	var wildlife: Node2D = world.daytime_wildlife
	check(wildlife.placement_errors.is_empty(),"All authored habitats have clear shelter and feeding ground: "+str(wildlife.placement_errors))
	check(wildlife.animals.size()==24,"Eleven saved habitats contain six rabbits, nine finches, four gulls and five crabs")
	check(wildlife.animals.filter(func(a: Node2D): return a.name.begins_with("MillGardenRabbits")).size()==2,"Two rabbits live beside the mill garden")
	check(wildlife.animals.filter(func(a: Node2D): return a.name.begins_with("WheatFieldFinches")).size()==3,"Three birds feed beside the wheat field")
	for animal in wildlife.animals:
		check(animal.ground_valid(animal.ground) and animal.ground_valid(animal.home),"Safe species-appropriate starting point and shelter: "+animal.name)
		check(animal.frames.size()==6 and animal.sheet.get_size()==Vector2(1536,1024),"Six full-resolution, fixed-size atlas frames: "+animal.name)
		check(animal.activity(3.0)==0 and animal.activity(1.0)==1,"Clock uses full daylight / no night activity: "+animal.name)
	# Run real ground collision queries at every step, including fence edges.
	world.player = Vector2(200,0)
	var safe := true
	var inside := true
	for i in 1200:
		wildlife.tick(.05)
		for animal in wildlife.animals:
			if animal.state!="flight": safe = safe and animal.ground_valid(animal.ground)
			inside = inside and animal.ground.distance_to(animal.center)<=animal.radius+.01
	check(safe,"One minute of roaming respects ground obstacles, elevated perches and the crab sand strip")
	check(inside,"Undisturbed wildlife stays in its own habitat")
	for species in ["bunny","bird","gull","crab"]:
		var animal: Node2D = wildlife.animals.filter(func(a: Node2D): return a.species==species)[0]
		animal.ground = animal.home
		animal.rest()
		world.player = animal.ground+Vector2(1,0)
		animal.tick(.01,1.0)
		check(animal.state==("flight" if animal.is_bird() else "flee"),species+" reacts to the approaching player")
		check(animal.target.distance_to(world.player)>animal.ground.distance_to(world.player),species+" chooses an escape away from the player")
		if not animal.is_bird(): check(animal.safe_path(animal.ground,animal.target),species+" escape is swept against the actual navigation geometry")
		else:
			animal.tick(animal.travel_duration*.4,1.0)
			check(animal.elevation>1 and animal.frame_index()>=3,"Startled bird rises and uses wingbeat poses")
	var gulls: Array = wildlife.animals.filter(func(a: Node2D): return a.species=="gull")
	var crabs: Array = wildlife.animals.filter(func(a: Node2D): return a.species=="crab")
	check(gulls.size()==4 and crabs.size()==5,"Palestone has a modest coastal population")
	world.player = Vector2.ZERO
	for gull in gulls:
		if gull.perch_height<=0: continue
		gull.ground = gull.home
		gull.rest()
		check(not world.can_stand(gull.home) and gull.ground_valid(gull.home),"Painted gull perch stays solid for the rider: "+gull.name)
		check(is_equal_approx(gull.elevation,gull.perch_height),"Gull feet rest above the rock rather than at ground level: "+gull.name)
		var landing: Vector2 = gull.goal_around(gull.ground)
		check(landing!=gull.home and gull.ground_valid(landing),"Perched gull can choose a safe feeding spot: "+gull.name)
		gull.begin_move(landing,"step")
		check(gull.state=="flight","Leaving a rock uses flight rather than walking through it")
		gull.tick(gull.travel_duration+0.01,1.0)
		check(gull.state=="rest" and is_zero_approx(gull.elevation),"Gull lands cleanly at sand level")
		gull.begin_move(gull.home,"step")
		gull.tick(gull.travel_duration+0.01,1.0)
		check(gull.state=="rest" and is_equal_approx(gull.elevation,gull.perch_height),"Gull can return to its elevated perch")
	for crab in crabs:
		var coast: float = world.Map.coast_x(crab.home.y)
		check(not crab.ground_valid(Vector2(coast+.5,crab.home.y)) and not crab.ground_valid(Vector2(coast-15,crab.home.y)),"Crab cannot leave the dry sand for sea or inland grass: "+crab.name)
		check(not crab.ground_valid(world.Map.COAST),"Crab stays off the village promenade")
		crab.ground = crab.home
		crab.rest()
		var destination: Vector2 = crab.goal_around(crab.ground)
		crab.begin_move(destination,"scuttle")
		crab.tick(.1,1.0)
		check(is_zero_approx(crab.elevation) and crab.frame_index() in [2,3,4],"Crab scuttles with leg poses and no rabbit hop")
	# A camera move cannot teleport or respawn a population.
	var animal: Node2D = wildlife.animals[0]
	var before: Vector2 = animal.ground
	world.camera_ground += Vector2(80,40)
	world.update_visible()
	check(animal.ground==before,"Camera culling never changes world-space animal positions")
	for mode in ["paused","region_map","transitioning"]:
		world.set(mode,true)
		var timer: float = animal.elapsed
		advance(1)
		check(animal.elapsed==timer,"Wildlife freezes while "+mode)
		world.set(mode,false)
	world.arena = world.IvykeepArena.new()
	var timer: float = animal.elapsed
	advance(1)
	check(animal.elapsed==timer,"Wildlife freezes during the combat arena")
	world.arena.free()
	world.arena = null
	world.player = Vector2(200,0)
	world.day_phase = 1.9
	advance(.1)
	check(wildlife.animals.all(func(a: Node2D): return a.retiring),"All animals return toward shelter at dusk")
	advance(10)
	check(wildlife.animals.all(func(a: Node2D): return a.state=="sleep" and a.opacity==0),"Dusk retirement completes without wandering back out")
	world.day_phase = 3
	advance(10)
	check(wildlife.animals.all(func(a: Node2D): return a.state=="sleep"),"Wildlife remains asleep at midnight")
	var night_items: Array[Dictionary] = []
	wildlife.append_visible(night_items,355)
	check(night_items.is_empty(),"No daytime animal is rendered at night")
	world.day_phase = .1
	advance(6)
	check(wildlife.animals.all(func(a: Node2D): return a.state!="sleep" and a.opacity>0 and a.opacity<1),"Animals emerge gradually at dawn")
	world.day_phase = 1
	advance(3)
	check(wildlife.animals.all(func(a: Node2D): return is_equal_approx(a.opacity,1)),"Full daylight restores all habitat populations")
	world.player = animal.center-Vector2(0,4)
	world.update_camera()
	world.update_visible()
	check(world.visible_props.any(func(p: Dictionary): return p.kind=="wildlife"),"Animals participate in the live scenery depth sort")
	var sorted := true
	for i in range(1,world.visible_props.size()):
		sorted = sorted and world.view_point(world.visible_props[i-1].p).y>=world.view_point(world.visible_props[i].p).y
	check(sorted,"Wildlife, fences, vegetation and rider share the same depth ordering")
	world.day_phase = 3
	wildlife.tick(.016)
	check(wildlife.animals.all(func(a: Node2D): return a.state=="sleep" and a.opacity==0),"A journey clock jump to midnight cannot flash daytime animals")
	print("DAYTIME WILDLIFE CHECKS ",checks-failures.size(),"/",checks," FAILURES ",failures)
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
