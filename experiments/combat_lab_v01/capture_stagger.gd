extends "res://experiments/combat_lab_v01/capture.gd"
## Native evidence from real attacks: no forced meter values or new actor art.
const STAGGER_OUT := "/tmp/kingdom_stagger"
var evidence: Array = []

func wait_frames(count: int) -> void:
	for i in count: await physics_frame

func photo(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(STAGGER_OUT+"/"+name+".png")
	var target: Node2D = lab.dogs[0]
	evidence.append({"image":name,"health":target.health,"pressure":target.poise_meter,"maximum":target.poise_max,"opening":target.poise_break_left,"guard":target.guard_meter})

func run() -> void:
	DirAccess.make_dir_recursive_absolute(STAGGER_OUT)
	lab = load("res://experiments/combat_lab_v01/arena.tscn").instantiate()
	root.add_child(lab)
	setup("swordsman",75)
	await wait_frames(4)
	await photo("empty")
	lab.player.try_attack()
	var partial := false
	for i in 110:
		await physics_frame
		var p: Node2D = lab.player
		var target: Node2D = lab.dogs[0]
		if target.poise_meter>0 and not partial:
			await photo("building")
			partial = true
		if target.poise_break_left>0:
			await wait_frames(30)
			await photo("staggered")
			break
		if p.swing>0 and p.move!=null and p.move.next_combo>0 and not p.queued and p.attack_duration-p.swing>p.move.contact+.03: p.try_attack()
	setup("swordsman",75)
	await wait_frames(3)
	lab.player.try_attack()
	for i in 80:
		await physics_frame
		var p: Node2D = lab.player
		if lab.dogs[0].poise_meter>=34: break
		if p.swing>0 and p.move==p.MOVES[0] and not p.queued and p.attack_duration-p.swing>p.move.contact+.03: p.try_attack()
	await wait_frames(110)
	await photo("recovering")
	setup("shieldbearer",85)
	await wait_frames(3)
	lab.player.try_attack()
	await wait_frames(22)
	await photo("guard_and_stagger")
	var file := FileAccess.open(STAGGER_OUT+"/evidence.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(evidence,"  "))
	file.close()
	print("Native stagger evidence: ",evidence)
	lab.queue_free()
	await process_frame
	quit()
