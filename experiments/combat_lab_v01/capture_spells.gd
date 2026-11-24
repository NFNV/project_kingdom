extends SceneTree
## Captures actual cast animation at native 2560 x 1440, cropped for review.
const OUT := "/tmp/kingdom_spell_casts"
var lab: Node2D
var index := 0

func _initialize() -> void: run.call_deferred()

func setup(distance: float) -> void:
	lab.reset_round(false)
	lab.passive = true
	lab.player.read_input = false
	lab.player.position = Vector2(1450,1160)
	lab.player.facing = Vector2.RIGHT
	lab.dogs[0].position = Vector2(1450+distance,1160)
	lab.dogs[0].home = lab.dogs[0].position
	lab.dogs[0].facing = Vector2.LEFT
	lab.player.reset_physics_interpolation()
	lab.dogs[0].reset_physics_interpolation()
	lab.player.toggle_lock()

func record(count: int, name: String) -> void:
	for i in count:
		await physics_frame
		if i%3: continue
		await RenderingServer.frame_post_draw
		var rendered := root.get_texture().get_image()
		rendered.get_region(Rect2i(860,540,1120,570)).save_png(OUT+"/%s_%04d.png" % [name,index])
		index += 1

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	lab = load("res://experiments/combat_lab_v01/arena.tscn").instantiate()
	root.add_child(lab)
	setup(250)
	await record(9,"dart")
	lab.player.use_tool("projectile")
	await record(65,"dart")
	setup(140)
	await record(9,"wind")
	lab.player.use_tool("wind")
	await record(42,"wind")
	setup(170)
	await record(9,"moonfire")
	lab.player.use_tool("bomb")
	await record(112,"moonfire")
	print("Painted cast capture complete: ",index," rendered frames")
	lab.queue_free()
	await process_frame
	quit()
