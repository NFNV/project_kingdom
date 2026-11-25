extends SceneTree
## Actual terrain renderer, fixed camera/time, temporary before/after captures.
var world: Node2D
func _initialize() -> void: run.call_deferred()
func run() -> void:
	world = load("res://experiments/overworld_2d_v01/world.tscn").instantiate()
	root.add_child(world)
	world.automated = true
	world.auto_clock = false
	world.set_physics_process(false)
	world.clock = 20
	world.notice_left = 0
	var prefix := "stone" if "--stone" in OS.get_cmdline_user_args() else ("before" if "--before" in OS.get_cmdline_user_args() else "after")
	for sample in [["meadow",Vector2(0,-6),1.0],["junction",Vector2(14,93),1.0],["bend",Vector2(-65,111),1.0],["forest",Vector2(-105,220),1.0],["coast",Vector2(147,320),1.0],["night",Vector2(14,93),3.0]]:
		world.player = sample[1]
		world.day_phase = sample[2]
		world.update_camera()
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/kingdom_roads_"+prefix+"_"+sample[0]+".png")
	print("ROAD CAPTURES ",prefix," · meadow, junction, bend, forest, coast, night")
	world.queue_free()
	await process_frame
	quit()
