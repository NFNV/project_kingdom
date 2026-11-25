extends Node2D
## Persistent habitat populations. Culling affects drawing, never simulation.
const Bunny := preload("res://experiments/overworld_2d_v01/wildlife_bunny.tscn")
const Bird := preload("res://experiments/overworld_2d_v01/wildlife_bird.tscn")
const Gull := preload("res://experiments/overworld_2d_v01/wildlife_gull.tscn")
const Crab := preload("res://experiments/overworld_2d_v01/wildlife_crab.tscn")
const SPECIES := {"bunny":Bunny,"bird":Bird,"gull":Gull,"crab":Crab}
var world: Node2D
var animals: Array[Node2D] = []
var placement_errors: Array[String] = []

func setup(owner_world: Node2D) -> void:
	world = owner_world
	for habitat in world.region_layout.get_node("Wildlife").get_children():
		var local: Vector2 = world.region_layout.to_local(habitat.global_position)
		var center := Vector2(local.x,-local.y)
		local = world.region_layout.to_local(habitat.to_global(habitat.shelter_offset))
		var home := Vector2(local.x,-local.y)
		if not SPECIES.has(habitat.species):
			placement_errors.append(str(habitat.name)+": unknown species")
			continue
		for index in habitat.amount:
			var animal: Node2D = SPECIES[habitat.species].instantiate()
			add_child(animal)
			if animal.species=="gull": animal.perch_height = habitat.perch_height
			animal.configure(world,home,home,center,habitat.radius,habitat.pattern_seed+index*7919)
			if not animal.ground_valid(home):
				placement_errors.append(str(habitat.name)+": blocked or unsuitable shelter")
				animal.queue_free()
				continue
			var found: bool = animal.ground_height(home)>0
			for attempt in 40:
				if found: break
				var candidate: Vector2 = center+Vector2.from_angle(animal.random.randf()*TAU)*animal.random.randf_range(.5,habitat.radius*.85)
				if not animal.ground_valid(candidate): continue
				if not animal.is_bird() and not animal.safe_path(home,candidate): continue
				animal.ground = candidate if animal.state!="sleep" else home
				found = true
				break
			if not found:
				placement_errors.append(str(habitat.name)+": no clear feeding ground")
				animal.queue_free()
				continue
			animal.name = str(habitat.name)+"_"+str(index+1)
			animals.append(animal)
	for error in placement_errors: push_warning("Wildlife habitat: "+error)

func tick(delta: float) -> void:
	if world.paused or world.region_map or world.transitioning or is_instance_valid(world.arena): return
	for animal in animals: animal.tick(delta,world.day_phase)

func append_visible(items: Array[Dictionary], limit: float) -> void:
	for animal in animals:
		if animal.state=="sleep" or animal.opacity<.005: continue
		var depth: float = world.view_point(animal.ground).y
		if depth<4 or depth>355 or animal.ground.distance_to(world.camera_ground)>limit-.5: continue
		var at: Vector2 = world.project(animal.ground,animal.elevation)
		if not Rect2(-100,-100,2120,1280).has_point(at): continue
		items.append({"kind":"wildlife","p":animal.ground,"animal":animal})
