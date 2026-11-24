extends SceneTree
## Capture the actual painted shield: guard, impact, swipe and rear views.
const OUT := "/tmp/kingdom_painted_shield_frames"
var lab: Node2D
var index := 0

func _initialize() -> void: run.call_deferred()

func setup(species: String, view: String) -> void:
	lab.state.appearance.species = species
	lab.reset_round(false)
	lab.passive = true
	lab.player.read_input = false
	lab.player.position = Vector2(1450,1160)
	var headings := {"e":Vector2.RIGHT,"se":Vector2(1,1).normalized(),"ne":Vector2(1,-1).normalized(),"nw":Vector2(-1,-1).normalized(),"s":Vector2.DOWN}
	lab.player.facing = headings[view]
	lab.player.sprite.heading_angle = lab.player.facing.angle()
	lab.player.sprite.set_pose("idle",view,0)
	lab.dogs[0].position = Vector2(1770,1120)
	lab.dogs[0].home = lab.dogs[0].position
	lab.player.reset_physics_interpolation()
	lab.dogs[0].reset_physics_interpolation()
	for i in 4: await physics_frame

func record(count: int, name: String) -> void:
	for i in count:
		await physics_frame
		if i%2: continue
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().get_region(Rect2i(860,600,720,560)).save_png(OUT+"/%s_%04d.png" % [name,index])
		index += 1

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	lab = load("res://experiments/combat_lab_v01/arena.tscn").instantiate()
	root.add_child(lab)
	for species in ["cat","dog"]:
		await setup(species,"e")
		await record(8,species+"_guard")
		lab.player.set_guard(true)
		await record(18,species+"_guard")
		lab.player.receive_hit(Vector2.LEFT,1,150)
		await record(24,species+"_block")
		lab.player.set_guard(false)
		await record(12,species+"_lower")
		await setup(species,"se")
		lab.player.try_parry()
		await record(30,species+"_swipe")
		await setup(species,"e")
		lab.player.try_parry()
		await record(8,species+"_perfect")
		lab.player.receive_hit(Vector2.LEFT,1,0)
		await record(24,species+"_perfect")
		await setup(species,"nw")
		lab.player.set_guard(true)
		await record(16,species+"_rear")
	print("Painted shield capture complete: ",index," native frames")
	lab.queue_free()
	await process_frame
	quit()
