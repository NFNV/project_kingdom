extends SceneTree
## Capture the actual coast layout from its arrival, square, door and lookout.
const ROOT := "res://experiments/overworld_2d_v01/"
var world: Node2D

func _initialize() -> void: run.call_deferred()

func run() -> void:
	world = load(ROOT+"world.tscn").instantiate()
	root.add_child(world)
	world.automated = true
	world.auto_clock = false
	world.set_physics_process(false)
	world.set_process(false)
	world.clock = 20
	world.notice_left = 0
	var prefix := "before" if "--before" in OS.get_cmdline_user_args() else "after"
	for sample in [["arrival",Vector2(156,340),1.0],["junction",Vector2(165,350),1.0],["square",Vector2(151,354),1.0],["lighthouse",Vector2(173,361),1.0],["lookout",Vector2(181,345),1.0],["night",Vector2(165,350),3.0]]:
		world.player = sample[1]
		world.day_phase = sample[2]
		world.update_camera()
		world.update_lighting()
		world.update_shader()
		world.update_visible()
		world.scenery.queue_redraw()
		world.celestial_layer.queue_redraw()
		world.hud.queue_redraw()
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/kingdom_palestone_"+prefix+"_"+sample[0]+".png")
	print("PALESTONE CAPTURES ",prefix," arrival, junction, square, lighthouse, lookout, night")
	world.queue_free()
	await process_frame
	quit()
