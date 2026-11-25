extends Node2D
## Persistent habitat populations. Culling affects drawing, never simulation.
const Bunny := preload("res://experiments/overworld_2d_v01/wildlife_bunny.tscn")
const Bird := preload("res://experiments/overworld_2d_v01/wildlife_bird.tscn")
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
		if not world.can_stand(home):
			placement_errors.append(str(habitat.name)+": blocked shelter")
			continue
		for index in habitat.amount:
			var animal: Node2D = (Bunny if habitat.species=="bunny" else Bird).instantiate()
			add_child(animal)
			animal.configure(world,home,home,center,habitat.radius,habitat.pattern_seed+index*7919)
			var found := false
			for attempt in 40:
				var candidate: Vector2 = center+Vector2.from_angle(animal.random.randf()*TAU)*animal.random.randf_range(.5,habitat.radius*.85)
				if not world.can_stand(candidate): continue
				if animal.species=="bunny" and not animal.safe_path(home,candidate): continue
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
