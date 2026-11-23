extends SceneTree
## Records actual rendered physics, without loading a journey save.
const OUT := "/tmp/kingdom_lab_v2_frames"
var lab: Node2D
var index := 0
var parry_raised := false
var counter_started := false
var parry_photo := false
var spear_photo := false

func _initialize() -> void: run.call_deferred()

func setup(role: String, distance := 85.0) -> void:
	lab.reset_encounter(role)
	lab.passive = true
	lab.player.read_input = false
	lab.player.position = Vector2(1450,1100)
	lab.player.facing = Vector2.RIGHT
	lab.dogs[0].position = Vector2(1450+distance,1100)
	lab.dogs[0].home = lab.dogs[0].position
	lab.dogs[0].facing = Vector2.LEFT
	lab.player.reset_physics_interpolation()
	lab.dogs[0].reset_physics_interpolation()
	lab.player.toggle_lock()

func photo(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/kingdom_lab_v2_"+name+".png")

func record(count: int, mode := "") -> void:
	for i in count:
		await physics_frame
		var player: Node2D = lab.player
		var target: Node2D = lab.dogs[0]
		if mode=="combo" and player.move!=null and player.swing>0 and player.move.next_combo>0 and not player.queued and player.attack_duration-player.swing>.22:
			player.try_attack()
		if mode=="counter":
			if target.swing>0 and target.attack_duration-target.swing>.02 and not parry_raised:
				player.try_parry()
				parry_raised = true
			if player.parries>0 and not counter_started:
				player.try_attack()
				counter_started = true
				lab.passive = true
			if counter_started and player.swing>0 and player.attack_duration-player.swing>.16 and not parry_photo:
				await photo("counter")
				parry_photo = true
		if mode=="spear":
			if target.windup>.35 and not spear_photo:
				await photo("spear")
				spear_photo = true
			if target.windup>0 and target.windup<.20: player.intent = Vector2.DOWN
		if i%4!=0: continue
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT+"/%04d.png" % index)
		index += 1

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	lab = load("res://experiments/combat_lab_v01/arena.tscn").instantiate()
	root.add_child(lab)
	setup("swordsman",200)
	lab.player.intent = Vector2.DOWN
	await record(24)
	await photo("lock")
	lab.player.intent = Vector2.UP
	await record(24)
	setup("swordsman")
	await record(8)
	lab.player.try_attack()
	await record(110,"combo")
	setup("swordsman",65)
	lab.dogs[0].cooldown = .1
	lab.passive = false
	await record(135,"counter")
	setup("shieldbearer")
	await record(8)
	lab.player.begin_heavy()
	await record(40)
	lab.player.release_heavy()
	await record(22)
	await photo("guard_break")
	await record(36)
	setup("spearman",150)
	lab.dogs[0].cooldown = .1
	lab.passive = false
	await record(85,"spear")
	lab.reset_encounter("skirmish")
	lab.passive = true
	lab.player.read_input = false
	lab.player.toggle_lock()
	await record(12)
	await photo("skirmish")
	lab.player.use_tool("projectile")
	await record(45)
	lab.player.position = Vector2(1530,1170)
	lab.player.reset_physics_interpolation()
	await record(3)
	lab.player.use_tool("wind")
	await record(8)
	await photo("wind")
	await record(20)
	lab.player.locked_target = lab.dogs[1]
	lab.player.use_tool("bomb")
	await record(85)
	print("COMBAT STUDY II recorded ",index," frames; real parry-counter: ",counter_started)
	lab.queue_free()
	await process_frame
	quit(0 if counter_started else 1)
