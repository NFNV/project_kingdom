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
	# This preview freezes normal processing; request a render after the wait.
	world.scenery.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/kingdom_coastal_wildlife_"+label+".png")
	var visible := []
	for item in world.visible_props:
		if item.kind=="wildlife" and item.animal.species in ["gull","crab"]:
			visible.append(str(item.animal.name)+":"+item.animal.state+" height="+str(item.animal.elevation))
	print(label," coastal wildlife: ",visible)

func run() -> void:
	world = load(ROOT+"world.tscn").instantiate()
	root.add_child(world)
	world.automated = true
	world.auto_clock = false
	world.set_physics_process(false)
	world.set_process(false)
	world.clock = 20
	world.notice_left = 0
	world.player = Vector2(185,350)
	world.update_camera()
	await capture("overview")
	world.player = Vector2(186,353)
	world.update_camera()
	await capture("perch")
	world.player = Vector2(190,358)
	for i in 5: world.daytime_wildlife.tick(.05)
	await capture("takeoff")
	world.player = Vector2(194,350)
	world.update_camera()
	await capture("sand")
	world.player = Vector2(196,352)
	for i in 6: world.daytime_wildlife.tick(.05)
	await capture("scuttle")
	world.player = Vector2(193,373)
	world.update_camera()
	await capture("north_shore")
	world.day_phase = 3
	world.daytime_wildlife.tick(.016)
	world.night_fireflies.show()
	await capture("night")
	world.queue_free()
	await process_frame
	quit()
