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
	check(wildlife.animals.size()==15,"Six saved habitats contain six rabbits and nine finches")
	check(wildlife.animals.filter(func(a: Node2D): return a.name.begins_with("MillGardenRabbits")).size()==2,"Two rabbits live beside the mill garden")
	check(wildlife.animals.filter(func(a: Node2D): return a.name.begins_with("WheatFieldFinches")).size()==3,"Three birds feed beside the wheat field")
	for animal in wildlife.animals:
		check(world.can_stand(animal.ground) and world.can_stand(animal.home),"Safe starting point and shelter: "+animal.name)
		check(animal.frames.size()==6 and animal.sheet.get_size()==Vector2(1536,1024),"Six full-resolution, fixed-size atlas frames: "+animal.name)
		check(animal.activity(3.0)==0 and animal.activity(1.0)==1,"Clock uses full daylight / no night activity: "+animal.name)
	# Run real ground collision queries at every step, including fence edges.
	world.player = Vector2(200,0)
	var safe := true
	var inside := true
	for i in 1200:
		wildlife.tick(.05)
		for animal in wildlife.animals:
			if animal.state!="flight": safe = safe and world.can_stand(animal.ground)
			inside = inside and animal.ground.distance_to(animal.center)<=animal.radius+.01
	check(safe,"One minute of roaming never crosses water, fences, houses or trees")
	check(inside,"Undisturbed wildlife stays in its own habitat")
	for species in ["bunny","bird"]:
		var animal: Node2D = wildlife.animals.filter(func(a: Node2D): return a.species==species)[0]
		animal.ground = animal.home
		animal.rest()
		world.player = animal.ground+Vector2(1,0)
		animal.tick(.01,1.0)
		check(animal.state==("flee" if species=="bunny" else "flight"),species+" reacts to the approaching player")
		check(animal.target.distance_to(world.player)>animal.ground.distance_to(world.player),species+" chooses an escape away from the player")
		if species=="bunny": check(animal.safe_path(animal.ground,animal.target),"Rabbit escape is swept against the actual navigation geometry")
		else:
			animal.tick(animal.travel_duration*.4,1.0)
			check(animal.elevation>1 and animal.frame_index()>=3,"Startled bird rises and uses wingbeat poses")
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
