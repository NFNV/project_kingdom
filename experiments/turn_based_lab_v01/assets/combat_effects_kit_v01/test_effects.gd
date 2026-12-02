extends SceneTree
const ROOT := "res://experiments/turn_based_lab_v01/assets/combat_effects_kit_v01/"
const Catalog := preload(ROOT+"effect_catalog.gd")
const Player := preload(ROOT+"effect_player.gd")
var checks := 0
var failures: Array[String]=[]
var contacts := 0
var finishes := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		push_error(label)
func run() -> void:
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	check(Catalog.IDS.size()==20,"Twenty reusable effects")
	var fresh := 0
	var reused := 0
	var categories := {}
	for record in manifest.assets:
		var data: Resource=Catalog.find(record.id)
		categories[data.category]=true
		if record.new_art: fresh+=1
		else: reused+=1
		check(FileAccess.get_sha256(record.texture)==record.sha256,record.id+": source painting unchanged")
		var img: Image=data.texture.get_image()
		check(img.get_pixel(0,0).a<.05,record.id+": transparent background")
		check(data.grid==Vector2i(2,2) and data.frame_durations.size()==4,record.id+": four chronological cels")
		var cels := {}
		var cursor := 0.0
		for i in 4:
			var rect: Rect2=data.frame_rect(i)
			check(Rect2(Vector2.ZERO,data.texture.get_size()).encloses(rect),record.id+": cel stays in atlas bounds")
			var image: Image=img.get_region(Rect2i(rect))
			cels[hash(image.get_data())]=true
			check(image.get_used_rect().has_area(),record.id+": cel has visible artwork")
			var span: float=data.frame_durations[i]
			check(span>0 and data.sample(cursor+span*.5).frame==i,record.id+": timeline selects the intended cel")
			cursor+=span
		check(cels.size()==4,record.id+": all four cels are distinct")
		check(is_equal_approx(data.lifetime(),cursor),record.id+": lifetime matches its frame durations")
		check(data.sample(cursor,true).frame==0,record.id+": wrapped timeline returns to first cel")
		check(data.sample(cursor,false).alpha<.001,record.id+": one-shot timeline fades out")
		var scene: PackedScene=load(ROOT+"effects/"+record.id+".tscn")
		var effect: Node2D=scene.instantiate()
		check(effect.asset==data,record.id+": reusable scene uses shared art")
		effect.free()
	check(fresh==8 and reused==12,"Eight new sheets complement twelve existing paintings")
	check(categories.has_all(["slash","impact","elemental","healing","buff","status"]),"All six requested effect categories are covered")
	var effect := Node2D.new()
	effect.set_script(Player)
	effect.asset=Catalog.find("slash")
	effect.autoplay=false
	effect.auto_free=false
	root.add_child(effect)
	effect.set_process(false)
	effect.contact.connect(func(): contacts+=1)
	effect.finished.connect(func(): finishes+=1)
	effect.play()
	effect._process(.05)
	check(is_equal_approx(effect.elapsed,.05),"Effect advances on its own presentation clock")
	effect.paused=true
	effect._process(.2)
	check(is_equal_approx(effect.elapsed,.05),"Pause freezes the cel timeline")
	effect.paused=false
	effect.playback_speed=2
	effect._process(.05)
	check(is_equal_approx(effect.elapsed,.15),"Playback speed scales the presentation clock")
	effect.hold(.1)
	effect._process(.05)
	check(is_equal_approx(effect.elapsed,.15),"Impact hold freezes art without advancing it")
	effect.playback_speed=1
	effect._process(5)
	effect._process(5)
	check(contacts==1 and finishes==1 and not effect.playing,"Large frame step completes and emits contact/finish exactly once")
	effect.seek(.2)
	check(contacts==1 and finishes==1,"Seeking cannot replay contact or completion")
	effect.stop()
	check(not effect.visible and effect.elapsed==0,"Stopping hides and resets the effect")
	effect.play()
	check(effect.visible and effect.playing,"Replay restores visibility and playback")
	effect._process(5)
	check(contacts==2 and finishes==2,"Explicit replay produces a fresh presentation")
	var target := Marker2D.new()
	target.position=Vector2(320,240)
	root.add_child(target)
	effect.follow_target=target
	effect._process(0)
	check(effect.global_position==target.global_position,"Effect tracks its target's ground origin")
	var status := Node2D.new()
	status.set_script(Player)
	status.asset=Catalog.find("poison_status")
	status.auto_free=false
	root.add_child(status)
	status.set_process(false)
	status._process(status.asset.lifetime()*2.25)
	check(status.playing and status.elapsed<status.asset.lifetime(),"Status animation loops without finishing")
	check(status.asset.contact_time()<0,"Persistent status artwork emits no impact marker")
	var disposable := Node2D.new()
	disposable.set_script(Player)
	disposable.asset=Catalog.find("impact_spark")
	root.add_child(disposable)
	disposable.set_process(false)
	disposable._process(5)
	check(disposable.is_queued_for_deletion(),"One-shot scene cleans itself up after playback")
	print("COMBAT EFFECT KIT CHECKS ",checks-failures.size(),"/",checks," FAILURES ",failures)
	FileAccess.open(ROOT+"test_results.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"passed":checks-failures.size(),"failures":failures},"  "))
	for node in [effect,status,target]: node.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
