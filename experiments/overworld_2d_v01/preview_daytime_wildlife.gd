extends SceneTree
const ROOT := "res://experiments/overworld_2d_v01/"
var world: Node2D

func _initialize() -> void: run.call_deferred()

func capture(label: String) -> void:
	world.update_lighting()
	world.update_shader()
	world.update_visible()
	world.scenery.queue_redraw()
	world.celestial_layer.queue_redraw()
	world.hud.queue_redraw()
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/kingdom_wildlife_"+label+".png")
	var visible := []
	for item in world.visible_props:
		if item.kind=="wildlife": visible.append(str(item.animal.name)+":"+item.animal.state)
	print(label," visible wildlife: ",visible)

func run() -> void:
	world = load(ROOT+"world.tscn").instantiate()
	root.add_child(world)
	world.automated = true
	world.auto_clock = false
	world.set_physics_process(false)
	world.set_process(false)
	world.notice_left = 0
	world.clock = 20
	world.player = Vector2(-129,35)
	world.update_camera()
	await capture("garden")
	# Same camera as the resting shot: only the animals advance.
	world.player = Vector2(-130,41)
	for i in 7: world.daytime_wildlife.tick(.05)
	await capture("hopping")
	world.player = Vector2(-121,60)
	world.update_camera()
	await capture("field")
	world.player = Vector2(-121,65)
	for i in 5: world.daytime_wildlife.tick(.05)
	await capture("flight")
	world.player = Vector2(8,7)
	world.update_camera()
	await capture("meadow")
	world.day_phase = 3
	for i in 240: world.daytime_wildlife.tick(.05)
	world.night_fireflies.show()
	await capture("night")
	world.queue_free()
	await process_frame
	quit()
