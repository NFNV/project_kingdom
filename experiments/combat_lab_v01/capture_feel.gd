extends SceneTree
## Optional native-renderer A/B capture. Outputs only to /tmp.
const OUT := "/tmp/kingdom_feel_frames"
var lab: Node2D
var frame_index := 0

func _initialize() -> void: run.call_deferred()

func setup(tuned: bool, shielded := false, distance := 85.0) -> void:
	lab.tuned = tuned
	lab.reset_round(shielded)
	lab.passive = true
	lab.player.read_input = false
	lab.player.position = Vector2(1450,1150)
	lab.player.facing = Vector2.RIGHT
	lab.dogs[0].position = Vector2(1450+distance,1150)
	lab.dogs[0].home = lab.dogs[0].position
	lab.dogs[0].facing = Vector2.LEFT
	lab.player.reset_physics_interpolation()
	lab.dogs[0].reset_physics_interpolation()
	lab.player.toggle_lock()

func record(count: int, name: String, combo := false) -> void:
	for i in count:
		await physics_frame
		var p: Node2D = lab.player
		if combo and p.swing>0 and p.move.next_combo>0 and not p.queued and p.attack_duration-p.swing>p.move.contact+.02:
			p.try_attack()
		if i%3: continue
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT+"/%s_%04d.png" % [name,frame_index])
		frame_index += 1

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	lab = load("res://experiments/combat_lab_v01/arena.tscn").instantiate()
	root.add_child(lab)
	for tuned in [false,true]:
		var name := "tuned" if tuned else "current"
		frame_index = 0
		setup(tuned)
		await record(18,name)
		lab.player.try_attack()
		await record(120,name,true)
		if "--quick-feel" in OS.get_cmdline_user_args(): continue
		setup(tuned,true,45)
		await record(12,name)
		lab.player.try_attack()
		await record(54,name)
		setup(tuned,true)
		await record(12,name)
		lab.player.begin_heavy()
		await record(40,name)
		lab.player.release_heavy()
		await record(65,name)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/kingdom_feel_"+name+".png")
	print("Combat feel A/B capture complete")
	lab.queue_free()
	await process_frame
	quit()
