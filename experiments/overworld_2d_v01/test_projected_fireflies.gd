extends SceneTree
var world: Node2D
var checks := 0
var failures: Array[String] = []
var rendered := false
func _initialize() -> void: run.call_deferred()
func check(ok: bool, words: String) -> void:
	checks += 1
	if not ok:
		failures.append(words)
		push_error(words)
func run() -> void:
	rendered = DisplayServer.get_name()!="headless"
	# Dummy rendering returns identity for MultiMesh readback. Exercise its six
	# GPU assertions in native Godot; headless still covers habitat/lifecycle rules.
	world = load("res://experiments/overworld_2d_v01/world.tscn").instantiate()
	root.add_child(world)
	world.automated = true
	world.auto_clock = false
	world.set_physics_process(false)
	world.player = Vector2.ZERO
	world.update_camera()
	world.day_phase = 3
	world.update_lighting()
	var field: Node2D = world.night_fireflies
	field.set_process(false)
	field.elapsed = 12
	field.update_motes()
	check(field.motes.size()>1000 and field.cells.size()>500,"Fireflies have persistent map-space habitats, not a screen rectangle")
	check(field.motes.all(func(mote): return world.Map.safe_ground(mote.at,world.bridge_center.x)),"Habitats avoid rivers, lake and sea")
	check(field.visible_ids.size()>10 and field.visible_ids.size()<=256,"Nearby fireflies are culled into a bounded visible batch")
	var target := -1
	for index in field.visible_ids:
		var depth: float = world.view_point(field.ground_position(index)).y
		var screen: Vector2 = world.project(field.ground_position(index),field.hover_height(index))
		if depth>25 and depth<60 and Rect2(250,400,1420,600).has_point(screen):
			target = index
			break
	check(target>=0,"A nearby insect can be tracked across camera movement")
	if target<0: quit(1); return
	var anchors: Array = field.motes.duplicate(true)
	var at: Vector2 = field.ground_position(target)
	var slot: int = field.visible_ids.find(target)
	var before: Transform2D = field.batch.multimesh.get_instance_transform_2d(slot)
	var phase: Color = field.batch.multimesh.get_instance_custom_data(slot)
	if rendered: check(before.origin.distance_to(world.project(at,field.hover_height(target)))<.001,"Drawn insect uses the scenery projection, including its hover height")
	var depth: float = world.view_point(at).y
	world.player.x += 2
	world.update_camera()
	field.update_motes()
	slot = field.visible_ids.find(target)
	check(slot>=0 and field.ground_position(target)==at and field.motes==anchors,"Moving the camera never relocates or regenerates insect anchors")
	var after: Transform2D = field.batch.multimesh.get_instance_transform_2d(slot)
	if rendered:
		check(absf(before.origin.x-after.origin.x-world.FOCAL*2/depth)<.001,"A tracked insect moves with landscape parallax instead of following the camera")
		check(after.origin.distance_to(world.project(at,field.hover_height(target)))<.001,"Shifted draw position still matches the same world point")
	var shifted_phase: Color = field.batch.multimesh.get_instance_custom_data(slot)
	if rendered: check(is_equal_approx(phase.r,shifted_phase.r) and is_equal_approx(phase.g,shifted_phase.g),"Compacting visible instances preserves each insect's flutter identity")
	world.player.y += 3
	world.update_camera()
	field.update_motes()
	slot = field.visible_ids.find(target)
	var approached: Transform2D = field.batch.multimesh.get_instance_transform_2d(slot)
	if rendered: check(approached.x.length()>after.x.length(),"Approaching an insect increases its apparent size with perspective")
	world.player = Vector2(170,330)
	world.update_camera()
	field.update_motes()
	check(field.motes==anchors,"Travelling to a distant region preserves original habitats")
	world.player = Vector2.ZERO
	world.update_camera()
	field.update_motes()
	slot = field.visible_ids.find(target)
	if rendered: check(field.batch.multimesh.get_instance_transform_2d(slot).is_equal_approx(before),"Returning with the same clock restores the same projected insect")
	var over_horizon := false
	for index in field.visible_ids:
		over_horizon = over_horizon or world.camera_ground.distance_to(field.ground_position(index))>world.horizon_radius()
	check(not over_horizon,"Insects beyond the curved landscape horizon are culled")
	world.paused = true
	var elapsed: float = field.elapsed
	field._process(2)
	check(field.elapsed==elapsed,"Pause freezes local insect drift")
	world.paused = false
	world.region_map = true
	world._process(0)
	check(not field.visible,"Regional map hides the ambient field")
	world.region_map = false
	world.day_phase = 1
	world.update_lighting()
	check(not field.visible and field.night_weight==0,"Daylight hides the field")
	world.day_phase = 3
	world.update_lighting()
	check(field.visible and field.night_weight>.99,"Night restores the field without reseeding")
	field.rebuild()
	check(field.motes==anchors,"Rebuilding deterministically restores every map anchor and flutter phase")
	if rendered and "--capture-fireflies" in OS.get_cmdline_user_args():
		for sample in [["meadow",Vector2.ZERO],["east",Vector2(8,0)],["forward",Vector2(8,10)],["palestone",Vector2(155,310)]]:
			world.player = sample[1]
			world.update_camera()
			world._process(0)
			field.update_motes()
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/projected_fireflies_"+sample[0]+".png")
	world.queue_free()
	await process_frame
	print("PROJECTED FIREFLY CHECKS ",checks," FAILURES ",failures)
	quit(0 if failures.is_empty() else 1)
