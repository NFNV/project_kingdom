extends SceneTree
## Capture the actual six-frame evasion and its collision-driven movement.
const OUT := "/tmp/kingdom_quickstep_frames"
var lab: Node2D
var index := 0

func _initialize() -> void: run.call_deferred()

func setup(species: String, rear: bool, retreat: bool) -> void:
	lab.state.appearance.species = species
	lab.reset_round(false)
	lab.passive = true
	lab.player.read_input = false
	lab.player.position = Vector2(1450,1160)
	lab.player.facing = Vector2(1,-1).normalized() if rear else Vector2.RIGHT
	lab.dogs[0].position = lab.player.position+Vector2(140,-91 if rear else 0)
	lab.dogs[0].home = lab.dogs[0].position
	lab.dogs[0].facing = -lab.player.facing
	lab.player.toggle_lock()
	lab.player.reset_physics_interpolation()
	lab.dogs[0].reset_physics_interpolation()
	for i in 8: await physics_frame
	lab.player.intent = Vector2.ZERO if retreat else Vector2.DOWN

func record(count: int, name: String) -> void:
	for i in count:
		await physics_frame
		if i%2: continue
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().get_region(Rect2i(850,500,1130,800)).save_png(OUT+"/%s_%04d.png" % [name,index])
		index += 1

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	lab = load("res://experiments/combat_lab_v01/arena.tscn").instantiate()
	root.add_child(lab)
	lab.camera.position.x = 1430
	for spec in [["cat",false,false,"cat_side"],["cat",false,true,"cat_backstep"],["cat",true,false,"cat_rear"],["dog",false,false,"dog_side"],["dog",true,true,"dog_backstep"]]:
		await setup(spec[0],spec[1],spec[2])
		await record(6,spec[3])
		lab.player.try_roll()
		await record(30,spec[3])
		lab.player.intent = Vector2.ZERO
		await record(8,spec[3])
	print("Quickstep capture complete: ",index," native frames")
	lab.queue_free()
	await process_frame
	quit()
