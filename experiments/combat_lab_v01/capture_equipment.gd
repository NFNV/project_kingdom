extends SceneTree
## Native view review: registered gear on both species, all eight facings.
const OUT := "/tmp/kingdom_equipment"
var lab: Node2D

func _initialize() -> void: run.call_deferred()

func caption(layer: CanvasLayer, words: String, at: Vector2) -> void:
	var label := Label.new()
	label.text = words
	label.position = at
	label.add_theme_font_size_override("font_size",24)
	layer.add_child(label)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	lab = load("res://experiments/combat_lab_v01/arena.tscn").instantiate()
	root.add_child(lab)
	await physics_frame
	lab.hide()
	lab.process_mode = Node.PROCESS_MODE_DISABLED
	for species in ["cat","dog"]:
		lab.state.appearance.species = species
		var canvas := CanvasLayer.new()
		canvas.layer = 100
		root.add_child(canvas)
		var background := ColorRect.new()
		background.color = Color("33433e")
		background.size = Vector2(2560,1440)
		canvas.add_child(background)
		for row in 4:
			var gait: String = ["idle","walk","run","idle"][row]
			for column in 8:
				var view: String = ["e","se","s","sw","w","nw","n","ne"][column]
				var p: CharacterBody2D = lab.Player.new()
				p.hub = lab
				p.process_mode = Node.PROCESS_MODE_DISABLED
				canvas.add_child(p)
				p.position = Vector2(160+320*column,330+350*row)
				p.scale = Vector2.ONE*2.2
				p.enter_combat()
				p.sprite.set_pose(gait,view,0 if row in [0,3] else (2 if row==1 else 5))
				p.sprite.modulate = Color.WHITE
				p.guarding = row==3
				p.shield.guard_blend = 1 if p.guarding else 0
				p.weapon.sync_pose()
				p.shield.sync_pose()
				p.reset_physics_interpolation()
				caption(canvas,species+" "+("guard" if row==3 else gait)+" · "+view,Vector2(20+320*column,12+350*row))
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT+"/"+species+".png")
		canvas.queue_free()
		await process_frame
	lab.queue_free()
	await process_frame
	print("Equipment review saved: ",OUT)
	quit()
