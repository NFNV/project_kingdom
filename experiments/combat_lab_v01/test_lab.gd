extends SceneTree
var lab: Node2D
var checks := 0
var failures: Array[String] = []
var capture_frames := false

func _initialize() -> void: run.call_deferred()

func check(ok: bool, words: String) -> void:
	checks += 1
	if not ok:
		failures.append(words)
		push_error(words)

func frames(count: int) -> void:
	for i in count: await physics_frame

func setup(shielded := false, distance := 85.0) -> void:
	lab.reset_round(shielded)
	lab.passive = true
	lab.player.read_input = false
	lab.player.position = Vector2(1450,1100)
	lab.player.facing = Vector2.RIGHT
	lab.dogs[0].position = Vector2(1450+distance,1100)
	lab.dogs[0].home = lab.dogs[0].position
	lab.dogs[0].facing = Vector2.LEFT
	lab.player.reset_physics_interpolation()
	lab.dogs[0].reset_physics_interpolation()

func photo(name: String) -> void:
	if not capture_frames: return
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/kingdom_lab_"+name+".png")

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run() -> void:
	capture_frames = "--capture-combat-lab" in OS.get_cmdline_user_args()
	lab = load("res://experiments/combat_lab_v01/arena.tscn").instantiate()
	root.add_child(lab)
	lab.tuned = false # Preserve the original 127-check regression baseline.
	await frames(2)
	if "--check-quickstep-scale" in OS.get_cmdline_user_args():
		await quickstep_scale_checks()
		await finish("QUICKSTEP SCALE")
		return
	if "--check-equipment" in OS.get_cmdline_user_args():
		await painted_shield_checks()
		await equipment_carry_checks()
		await finish("EQUIPMENT")
		return
	if "--check-stagger" in OS.get_cmdline_user_args():
		await stagger_checks()
		await finish("STAGGER")
		return
	setup(false)
	await frames(2)
	check(lab.state.health==6 and lab.state.maximum_health==6,"The study uses three hearts and half-heart health units")
	check(not lab.has_method("save_game") and not lab.has_method("load_game"),"The study cannot overwrite a campaign save")
	var player: Node2D = lab.player
	var target: Node2D = lab.dogs[0]
	check(player.try_attack(),"A light press begins the opening cut")
	await frames(14)
	check(target.health==target.maximum_health-2,"The first contact deals exactly one two-damage hit")
	check(player.try_attack(),"A second press queues inside the combo window")
	for i in 30:
		await physics_frame
		if player.move==player.MOVES[1]: break
	check(player.move==player.MOVES[1],"The queued press transitions to a distinct return cut")
	await photo("return_cut")
	await frames(15)
	check(player.try_attack(),"A third press queues the finisher")
	for i in 30:
		await physics_frame
		if player.move==player.MOVES[2]: break
	check(player.move==player.MOVES[2],"The chain reaches its final committed attack")
	await frames(21)
	await photo("finisher")
	await frames(35)
	check(target.health==target.maximum_health-7,"The full combo applies 2 + 2 + 3 damage, once per move")
	await frames(50)
	check(player.next_combo==0,"Waiting resets the combo to its opener")
	setup(true)
	await frames(2)
	player = lab.player
	target = lab.dogs[0]
	check(player.try_attack(),"A light attack can test the shield")
	await frames(22)
	check(target.health==target.maximum_health and target.guard_meter==42,"A frontal light is blocked and consumes guard rather than health")
	await photo("blocked")
	await frames(25)
	setup(true)
	await frames(2)
	player = lab.player
	target = lab.dogs[0]
	check(player.begin_heavy(),"Holding heavy begins a charge")
	await frames(39)
	check(player.charge_time>=player.CHARGE_TIME,"The charge completes using the real physics clock")
	await photo("charged")
	check(player.release_heavy() and player.move==player.HEAVY,"Releasing a completed charge starts the heavy move")
	await frames(22)
	check(target.guard_breaks==1 and target.guard_broken>0 and target.stagger>0,"A charged frontal heavy breaks the shield and creates an opening")
	check(target.health==target.maximum_health-1,"Breaking guard applies only the designed chip hit")
	await photo("guard_break")
	await frames(35)
	check(player.try_attack(),"The player can follow up after the heavy recovery")
	await frames(20)
	check(target.health<target.maximum_health-1,"The broken shield leaves the enemy vulnerable to a real follow-up")
	setup(true,65)
	await frames(2)
	player = lab.player
	target = lab.dogs[0]
	target.cooldown = 0
	check(target.try_attack(),"The opponent starts its actual sword attack")
	player.try_parry()
	await frames(9)
	target.swing = target.attack_duration-.18
	target.resolve_hits()
	check(player.health==6 and player.parries==1 and target.vulnerable>0,"A fresh directional guard parries and staggers the attacker")
	check(player.try_attack() and player.move==player.COUNTER,"The next light becomes a distinct parry counter")
	await frames(17)
	check(target.countered==1 and target.health==target.maximum_health-6,"The counter damages the exposed attacker once")
	await photo("counter")
	setup(false,250)
	await frames(2)
	player = lab.player
	player.stamina = 2
	player.stamina = 0
	player.exhausted = true
	check(player.try_attack() and not player.begin_heavy(),"Ordinary sword attacks remain available at zero stamina")
	await frames(35)
	player.stamina = 100
	player.exhausted = false
	check(player.try_attack(),"A fresh move starts after stamina is restored")
	check(not player.try_roll(),"Dodge cannot cancel an attack before its commitment window")
	await frames(19)
	check(player.try_roll() and player.swing==0 and not player.queued,"A late dodge cancels recovery and clears the queued attack")
	await frames(44)
	check(player.begin_heavy(),"Heavy charge can begin after a dodge")
	check(player.try_roll() and not player.charging and not player.release_heavy(),"Dodging out of a charge cannot release a phantom attack")
	setup(false,85)
	await frames(2)
	player = lab.player
	target = lab.dogs[0]
	player.try_attack()
	var swing: float = player.swing
	lab.set_paused(true)
	await frames(15)
	check(is_equal_approx(player.swing,swing) and not player.try_attack(),"Pause freezes attack timing and rejects new attacks")
	lab.set_paused(false)
	await frames(20)
	check(target.health<target.maximum_health,"Resuming continues the original attack")
	setup(true,85)
	await frames(2)
	player = lab.player
	target = lab.dogs[0]
	target.facing = Vector2.RIGHT
	player.try_attack()
	await frames(20)
	check(target.health==target.maximum_health-2 and target.guarded_hits==0,"Attacking behind the shield bypasses frontal guard")
	setup(false,85)
	await frames(2)
	lab.passive = false
	player = lab.player
	target = lab.dogs[0]
	player.grace = 0
	for i in 160:
		await physics_frame
		if player.health<6: break
	check(target.attacks_started>0 and player.health==5,"The live opponent telegraphs, swings and removes half a heart")
	lab.set_paused(false)
	lab.reset_round(true)
	lab.passive = true
	lab.player.read_input = false
	await frames(3)
	check(lab.player.health==6 and lab.dogs[0].health==28 and lab.dogs[0].guard_meter==60,"Reset creates fresh actors and restores health and guard")
	lab.player.read_input = true
	key(KEY_Q,true)
	await frames(3)
	check(lab.player.charging,"The actual Q binding starts a heavy charge")
	key(KEY_Q,false)
	await frames(3)
	check(not lab.player.charging and lab.player.swing>0,"Releasing the physical key reaches the move controller")
	await frames(45)
	key(KEY_F,true)
	await frames(3)
	check(lab.player.guarding,"The actual F binding raises directional guard")
	key(KEY_F,false)
	await frames(3)
	check(not lab.player.guarding,"Releasing F lowers the guard")
	var previous: int = lab.player.get_instance_id()
	key(KEY_1,true)
	await frames(3)
	key(KEY_1,false)
	check(not lab.selected_shield and lab.player.get_instance_id()!=previous,"The opponent hotkey resets into a fresh raider round")
	key(KEY_ESCAPE,true)
	await frames(3)
	key(KEY_ESCAPE,false)
	check(lab.paused,"Escape pauses through the real input handler")
	key(KEY_ESCAPE,true)
	await frames(3)
	key(KEY_ESCAPE,false)
	check(not lab.paused,"Escape resumes through the real input handler")
	await extended_checks()
	await stagger_checks()
	await controller_checks()
	await feel_checks()
	await skill_art_checks()
	await spell_vfx_checks()
	await quickstep_checks()
	await quickstep_scale_checks()
	await painted_shield_checks()
	await equipment_carry_checks()
	lab.reset_round(true)
	lab.passive = true
	lab.player.read_input = false
	await frames(3)
	await photo("overview")
	await finish("COMBAT LAB")

func finish(label: String) -> void:
	lab.queue_free()
	await process_frame
	print(label," CHECKS ",checks," FAILURES ",failures)
	quit(0 if failures.is_empty() else 1)

func stagger_checks() -> void:
	var Readout := preload("res://experiments/combat_lab_v01/stagger_readout.gd")
	check(Readout.fraction(35,70)==.5 and Readout.fraction(-1,70)==0 and Readout.fraction(90,70)==1,"Stagger readouts clamp partial, empty and full buildup")
	for role in ["swordsman","shieldbearer","spearman","archer"]:
		lab.reset_encounter(role)
		lab.passive = true
		lab.player.read_input = false
		await frames(2)
		check(lab.dogs[0].poise_meter==0 and lab.dogs[0].poise_break_left==0 and lab.dogs[0].poise_max==70,"The "+role+" starts with a fresh stagger track")
	setup(false,75)
	await frames(2)
	var p: Node2D = lab.player
	var enemy: Node2D = lab.dogs[0]
	p.try_attack()
	for i in 100:
		await physics_frame
		if enemy.poise_breaks>0: break
		if p.swing>0 and p.move!=null and p.move.next_combo>0 and not p.queued and p.attack_duration-p.swing>p.move.contact+.03: p.try_attack()
	check(p.moves_started.size()==3 and enemy.health==enemy.maximum_health-7,"The real three-hit combo preserves its 2/2/3 damage")
	check(enemy.poise_breaks==1 and enemy.poise_meter==enemy.poise_max and enemy.poise_break_left>1,"The real 14/20/38-pressure combo fills the meter and staggers once")
	check(enemy.windup==0 and enemy.swing==0 and enemy.vulnerable>0 and enemy.state=="hurt","Full stagger cancels attacks and exposes an existing hurt-pose opening")
	setup(false,400)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	check(enemy.receive_strike(p,p.MOVES[0]) and enemy.poise_meter==14,"An accepted light hit builds a small amount of pressure")
	check(not enemy.receive_strike(p,p.MOVES[0]) and enemy.poise_meter==14,"A rejected duplicate hit cannot add stagger pressure")
	await frames(60)
	check(enemy.poise_meter==14,"Stagger buildup persists during its recovery delay")
	enemy.grace = 0
	enemy.receive_strike(p,p.MOVES[0])
	check(enemy.poise_meter==28 and enemy.poise_delay>1,"Another hit adds pressure and refreshes the recovery delay")
	await frames(60)
	check(enemy.poise_meter==28,"Sustained pressure prevents early recovery")
	await frames(45)
	check(enemy.poise_meter>0 and enemy.poise_meter<28,"Backing away lets the partially filled track drain")
	await frames(90)
	check(enemy.poise_meter==0,"An untouched enemy eventually recovers all stagger buildup")
	# Recovery integrates the fraction of a tick after the delay expires.
	for rate in [30,60,120]:
		enemy.poise_meter = 60
		enemy.poise_delay = enemy.POISE_RECOVERY_DELAY
		for i in rate*3: enemy._tick_poise(1.0/rate)
		check(absf(enemy.poise_meter-12)<.001,"Stagger recovery is consistent at "+str(rate)+" physics ticks per second")
	setup(true,400)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	enemy.receive_strike(p,p.MOVES[0])
	check(enemy.guarded_hits==1 and enemy.poise_meter==0 and enemy.guard_meter<enemy.guard_max,"A blocked hit drains gold guard without filling the ivory stagger track")
	enemy.facing = Vector2.RIGHT
	enemy.receive_strike(p,p.MOVES[0])
	check(enemy.poise_meter==14,"A hit around the shield builds stagger normally")
	enemy.grace = 0
	enemy.poise_meter = 60
	enemy.poise_hits = 0
	enemy.stagger = 0
	enemy.windup = .5
	check(enemy.receive_strike(p,p.MOVES[0]) and enemy.windup==0 and enemy.poise_breaks==1,"Filling stagger interrupts even a committed armored windup")
	setup(false,400)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	enemy.receive_strike(p,p.HEAVY)
	check(enemy.poise_breaks==1 and enemy.poise_meter==enemy.poise_max,"A charged heavy can fill an unarmored enemy's stagger track")
	await frames(24)
	lab.hit_stop = 0
	enemy.grace = 0
	var opening: float = enemy.poise_break_left
	var health: int = enemy.health
	enemy.receive_strike(p,p.MOVES[0])
	check(enemy.health==health-2 and is_equal_approx(enemy.stagger,opening),"A follow-up deals damage without shortening or extending the stagger opening")
	check(enemy.poise_breaks==1 and enemy.poise_meter==enemy.poise_max,"Follow-up hits cannot restart stagger while its track is held full")
	lab.hit_stop = 0
	lab.set_paused(true)
	await frames(20)
	check(is_equal_approx(enemy.poise_break_left,opening) and enemy.poise_meter==enemy.poise_max,"Pause freezes the full meter and stagger opening")
	lab.set_paused(false)
	lab.hit_stop = .3
	await frames(8)
	check(is_equal_approx(enemy.poise_break_left,opening),"Hit pause freezes stagger recovery with the actors")
	await frames(95)
	check(enemy.poise_break_left==0 and enemy.poise_meter==0,"The stagger window ends with a fresh empty track")
	enemy.grace = 0
	enemy.receive_strike(p,p.MOVES[0])
	check(enemy.poise_meter==14 and enemy.poise_breaks==1,"New pressure can build after the opening ends")
	enemy.grace = 0
	enemy.receive_strike(p,p.HEAVY)
	await frames(70)
	opening = enemy.poise_break_left
	enemy.grace = 0
	enemy.receive_strike(p,p.MOVES[0])
	check(opening>0 and opening<.27 and is_equal_approx(enemy.stagger,opening),"Even a late follow-up cannot prolong the stagger opening with normal hit recoil")
	setup(true,400)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	enemy.receive_strike(p,p.HEAVY)
	check(enemy.guard_breaks==1 and enemy.health==enemy.maximum_health-1 and enemy.poise_meter==enemy.poise_max,"A shield break keeps its existing damage and shows a full stagger track")
	check(enemy.poise_break_left==2 and enemy.stagger==2,"A shield break retains its existing two-second opening")
	setup(false,85)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	p.try_parry()
	await frames(8)
	p.receive_hit(Vector2.LEFT,1,0,enemy)
	check(p.parries==1 and enemy.poise_meter==enemy.poise_max and enemy.poise_break_left==1.25,"A real parry shows full stagger without changing its existing stun duration")
	setup(false,400)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	lab.tool_hit(p,enemy,"projectile")
	check(enemy.poise_meter==12,"Moon Dart adds a small amount of stagger pressure")
	enemy.grace = 0
	lab.tool_hit(p,enemy,"wind")
	check(enemy.poise_breaks==1 and enemy.poise_meter==enemy.poise_max,"Wind retains its strong stagger role")
	setup(false,400)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	enemy.health = 1
	enemy.poise_meter = 69
	enemy.receive_strike(p,p.MOVES[0])
	check(not enemy.active and enemy.poise_meter==0 and enemy.poise_break_left==0 and enemy.poise_breaks==0,"A lethal hit clears the track without staggering a defeated enemy")
	lab.reset_encounter("skirmish")
	lab.passive = true
	lab.player.read_input = false
	await frames(2)
	lab.tool_hit(lab.player,lab.dogs[0],"projectile")
	check(lab.dogs[0].poise_meter==12 and lab.dogs[1].poise_meter==0 and lab.dogs[2].poise_meter==0,"Each enemy owns an independent stagger track")
	lab.reset_round(false)
	lab.passive = true
	lab.player.read_input = false
	await frames(2)
	check(lab.dogs[0].poise_meter==0 and lab.dogs[0].poise_breaks==0,"Restarting the arena clears all stagger state")

func equipment_carry_checks() -> void:
	var saved: Dictionary = lab.state.appearance.duplicate()
	for species in ["cat","dog"]:
		lab.state.appearance.species = species
		setup(false,400)
		await frames(2)
		var p: Node2D = lab.player
		p.set_physics_process(false)
		var baseline: AnimatedSprite2D = load("res://experiments/anime_hub_demo_v07/tools/motion_sprite.gd").new()
		lab.add_child(baseline)
		baseline.hide()
		baseline.configure("cat",102.0,0)
		baseline.set_appearance(p.sprite.appearance)
		for view in ["e","se","s","sw","w","nw","n","ne"]:
			for gait in ["idle","walk","run"]:
				var body_visible := true
				var original_frames := true
				var original_geometry := true
				var grips := true
				for cel in p.sprite.sprite_frames.get_frame_count(gait+"_"+view):
					p.sprite.set_pose(gait,view,cel)
					baseline.set_pose(gait,view,cel)
					p.weapon.sync_pose()
					p.shield.sync_pose()
					body_visible = body_visible and p.sprite.visible and p.weapon.visible and p.shield.image.visible and not p.combat_art.visible
					original_frames = original_frames and p.sprite.sprite_frames==baseline.sprite_frames and p.sprite.sprite_frames.get_frame_texture(p.sprite.animation,cel)==baseline.sprite_frames.get_frame_texture(baseline.animation,cel)
					original_geometry = original_geometry and p.sprite.transform.is_equal_approx(baseline.transform) and p.sprite.offset.is_equal_approx(baseline.offset) and p.sprite.flip_h==baseline.flip_h
					grips = grips and p.weapon.hand_anchor.distance_to(p.weapon.Pose.hand(p,"weapon"))<.001 and p.shield.hand_anchor.distance_to(p.shield.Pose.hand(p,"shield"))<.001
				check(body_visible,"The original "+species+" body stays visible throughout "+gait+" in "+view)
				check(original_frames,"Every original "+species+" "+gait+" frame is preserved in "+view)
				check(original_geometry,"Original "+species+" scale, registration and mirroring are preserved throughout "+gait+" in "+view)
				check(grips,"Sword and shield keep their original "+species+" hand slots throughout "+gait+" in "+view)
				check(p.sprite.sprite_frames.get_frame_count(gait+"_"+view)==(8 if gait!="idle" else baseline.sprite_frames.get_frame_count(gait+"_"+view)),"The complete original "+species+" "+gait+" cycle remains available in "+view)
		baseline.queue_free()
	lab.state.appearance = saved

func painted_shield_checks() -> void:
	var saved: Dictionary = lab.state.appearance.duplicate()
	for species in ["cat","dog"]:
		lab.state.appearance.species = species
		for view in ["e","se","s","sw","w","nw","n","ne"]:
			setup(false,400)
			await frames(2)
			var p: Node2D = lab.player
			var index: int = p.sprite.DIRECTIONS.find(view)
			p.facing = Vector2.from_angle(index*PI/4)
			p.sprite.heading_angle = p.facing.angle()
			p.sprite.set_pose("idle",view,0)
			p.set_guard(true)
			await frames(10)
			var shield: Node2D = p.shield
			var image: Sprite2D = shield.image
			check(shield.visible and shield.guard_blend>.99 and image.visible and p.sprite.visible,"The shield raises with the original "+species+" body in view "+view)
			var region: Rect2 = image.texture.region
			check(is_equal_approx(region.size.y*image.scale.y,p.sprite.display_height*.30),"Shield proportions remain fixed in view "+view)
			var view_data: Dictionary = shield.views[shield.view_index]
			var handle := Vector2(region.size.x-view_data.grip[0] if image.flip_h else view_data.grip[0],view_data.grip[1])
			var actual: Vector2 = shield.transform*((handle+image.offset)*image.scale)
			check(actual.distance_to(shield.Pose.hand(p,"shield"))<.001,"The shield keeps the original "+species+" hand in view "+view)
			check((shield.view_index==3)==(view in ["n","ne","nw"]),"Shield front and back follow the original "+species+" facing in "+view)
	lab.state.appearance = saved
	setup(false,400)
	await frames(2)
	var p: Node2D = lab.player
	p.set_guard(true)
	await frames(3)
	check(p.shield.guard_blend>0 and p.shield.guard_blend<1,"Guard raise has a short controlled transition")
	await frames(9)
	var angle: float = p.shield.rotation
	p.receive_hit(Vector2.LEFT,1,150)
	var contact: Vector2 = p.shield.contact_point()
	await frames(6)
	check(p.blocks==1 and p.health==6 and p.shield.phase=="block_recoil" and absf(p.shield.rotation-angle)>.01,"A real block recoils the shield while retaining the original body")
	var mark: Node2D = lab.world.get_child(lab.world.get_child_count()-1)
	check(mark.words=="BLOCK" and (mark.position+mark.contact_offset).distance_to(contact)<.01,"Block sparks originate on the painted shield surface at impact")
	lab.set_paused(true)
	var remaining: float = p.shield.reaction_left
	angle = p.shield.rotation
	await frames(12)
	check(is_equal_approx(remaining,p.shield.reaction_left) and is_equal_approx(angle,p.shield.rotation),"Pause freezes shield recoil with the character")
	lab.set_paused(false)
	await frames(22)
	p.set_guard(false)
	await frames(14)
	check(p.shield.guard_blend==0 and p.shield.phase=="carry","Releasing guard settles the shield into its carry pose")
	setup(false,400)
	await frames(2)
	p = lab.player
	p.try_parry()
	await frames(3)
	check(p.shield.phase=="parry_windup" and not p.parry_active(),"Parry windup has its own visible shield preparation")
	await frames(5)
	check(p.shield.phase=="parry_active" and p.parry_active(),"The shield sweep and active parry window agree")
	p.receive_hit(Vector2.LEFT,1,0)
	check(p.parries==1 and p.shield.phase=="parry_success" and p.shield.reaction_left>0,"A successful parry shows the registered shield catch and glint")
	mark = lab.world.get_child(lab.world.get_child_count()-1)
	check(mark.words=="PERFECT PARRY" and (mark.position+mark.contact_offset).distance_to(p.shield.contact_point())<.01,"Perfect-parry sparks originate on the shield rather than the face")
	setup(false,400)
	await frames(2)
	p = lab.player
	p.stamina = 1
	p.set_guard(true)
	p.receive_hit(Vector2.LEFT,1,0)
	check(p.guard_break>0 and p.shield.reaction_kind=="break","A broken guard produces a separate shield reaction")
	setup(false,400)
	await frames(2)
	p = lab.player
	p.try_roll()
	await frames(3)
	check(not p.shield.visible,"The painted shield does not float over a quickstep drawing")
	setup(false,400)
	await frames(2)
	p = lab.player
	p.use_tool("projectile")
	await frames(3)
	check(not p.shield.visible,"The shield does not follow the hidden idle hand during a spell cast")
	setup(false,400)
	await frames(2)
	check(lab.state.unequip_item("shield"),"The shield can still be unequipped normally")
	await frames(3)
	check(not lab.player.shield.visible,"Unequipping hides the painted shield")
	check(lab.state.equip_item("trail_shield"),"The original shield item remains equippable")
	await frames(3)
	check(lab.player.shield.visible,"Re-equipping restores the painted shield")

func quickstep_scale_checks() -> void:
	var saved: Dictionary = lab.state.appearance.duplicate()
	for species in ["cat","dog"]:
		lab.state.appearance.species = species
		setup(false,400)
		await frames(2)
		var p: Node2D = lab.player
		var art: Node2D = p.dodge_art
		for time in [.02,.06,.12,.20,.30,.40]:
			art.present(p.sprite.appearance,p.sprite.display_height,"se",time)
			var reference: Vector2 = art.drawing.scale
			var consistent := true
			for view in ["s","e","w","sw"]:
				art.present(p.sprite.appearance,p.sprite.display_height,view,time)
				consistent = consistent and art.drawing.scale.is_equal_approx(reference)
			check(consistent,"The "+species+" dodge keeps the same size toward south, east and west at time "+str(time))
			var preserved := true
			var rear_scale := Vector2.ZERO
			var body_consistent := true
			for view in ["n","ne","nw"]:
				art.present(p.sprite.appearance,p.sprite.display_height,view,time)
				var pose: Dictionary = art.registration.sheets[art.sheet_key].poses[art.frame_index]
				var reference_view: String = "ne" if species=="dog" else view
				var old_scale: float = art.registration.idle_head_ratio[species][reference_view]*p.sprite.display_height/float(pose.head_width)
				preserved = preserved and is_equal_approx(art.drawing.scale.x,old_scale)
				if rear_scale==Vector2.ZERO: rear_scale = art.drawing.scale
				body_consistent = body_consistent and art.drawing.scale.is_equal_approx(rear_scale) and float(pose.bounds[3])*art.drawing.scale.y<=p.sprite.display_height*1.1
			check(preserved,"The "+species+" rear dodge uses its painted view's registration at time "+str(time))
			if species=="dog":
				check(body_consistent,"The dog rear dodge has no directional size jump or oversized body at time "+str(time))
	lab.state.appearance = saved
	lab.reset_round(false)
	await frames(2)

func quickstep_checks() -> void:
	var look: Dictionary = lab.state.appearance.duplicate()
	for species in ["cat","dog"]:
		lab.state.appearance.species = species
		for face in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
			setup(false,400)
			await frames(2)
			var p: Node2D = lab.player
			if species=="dog":
				check(p.sprite.sprite_frames==p.sprite.DogArt.motion_frames(),"The dog's ready stance uses its own body frames before quickstepping")
			p.facing = face.normalized()
			p.intent = Vector2.ZERO
			p.try_roll()
			var poses := {}
			var upright := true
			for i in 28:
				await physics_frame
				if p.roll_left<=0: continue
				poses[p.dodge_art.frame_index] = true
				upright = upright and p.dodge_art.visible and not p.sprite.visible and not p.combat_art.visible and p.sprite.rotation==0 and p.dodge_art.rotation==0 and p.dodge_art.sheet_key.begins_with(species)
			check(poses.size()==6 and upright,"All six "+species+" poses play upright in facing "+str(face))
			check(not p.dodge_art.visible and p.sprite.visible,"The "+species+" quickstep returns cleanly to its original movement animation")
	lab.state.appearance = look
	for rate in [30,60,120]:
		Engine.physics_ticks_per_second = rate
		for heading in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			setup(false,400)
			await frames(2)
			var p: Node2D = lab.player
			var start: Vector2 = p.position
			p.locked_target = lab.dogs[0]
			p.intent = heading
			p.try_roll()
			p.intent = Vector2.ZERO
			await frames(ceili(.34*rate))
			var landing: Vector2 = p.position
			var faced_during: bool = p.facing.dot(Vector2.RIGHT)>.99
			await frames(ceili(.14*rate)+2)
			var actual: Vector2 = p.ground_vector(p.position-start)
			var toward_target: Vector2 = p.ground_vector(lab.dogs[0].position-p.position).normalized()
			check(actual.distance_to(heading*132)<.1,"Quickstep distance and direction remain consistent at %s Hz: %s" % [rate,heading])
			check(p.position.distance_to(landing)<.05 and faced_during and p.facing.dot(toward_target)>.99,"Recovery is planted, facing stays fixed during evasion, and lock tracking resumes at %s Hz" % rate)
	Engine.physics_ticks_per_second = 60
	setup(false,400)
	await frames(2)
	var p: Node2D = lab.player
	p.facing = Vector2.RIGHT
	p.intent = Vector2.ZERO
	var stamina_before: float = p.stamina
	key(KEY_V,true)
	key(KEY_V,false)
	await frames(2)
	check(p.roll_heading.dot(Vector2.LEFT)>.99 and p.facing.dot(Vector2.RIGHT)>.99,"Neutral dodge input performs a backward step without turning around")
	check(is_equal_approx(p.stamina,stamina_before-28) and not p.try_roll(),"Quickstep keeps its stamina cost and cannot chain immediately")
	lab.set_paused(true)
	var time: float = p.roll_left
	var phase: int = p.dodge_art.frame_index
	var at: Vector2 = p.position
	await frames(10)
	check(is_equal_approx(time,p.roll_left) and p.position==at and p.dodge_art.frame_index==phase,"Pause freezes painted evasion and its movement together")
	lab.set_paused(false)
	setup(false,400)
	await frames(2)
	p = lab.player
	p.intent = Vector2.DOWN
	p.try_roll()
	await frames(8)
	check(p.roll_invulnerable() and not p.receive_hit(Vector2.LEFT,1,0,lab.dogs[0]) and p.health==6,"Quickstep retains protection during its committed evasive movement")
	await frames(14)
	check(not p.roll_invulnerable() and p.receive_hit(Vector2.LEFT,1,0,lab.dogs[0]),"The landing recovery remains vulnerable")
	setup(false,400)
	await frames(2)
	p = lab.player
	p.position = Vector2(2125,1100)
	p.intent = Vector2.RIGHT
	p.reset_physics_interpolation()
	p.try_roll()
	p.intent = Vector2.ZERO
	await frames(32)
	check(lab.is_walkable(p.position) and p.position.x<2137,"The fast quickstep cannot pass through the arena boundary")
	setup(false,400)
	await frames(2)
	p = lab.player
	p.read_input = true
	key(KEY_D,true)
	key(KEY_V,true)
	key(KEY_V,false)
	key(KEY_D,false)
	check(p.roll_left>0 and p.roll_heading.dot(Vector2.RIGHT)>.99,"Direction and dodge pressed in the same input frame produce the intended quickstep")
	for tuned in [false,true]:
		lab.tuned = tuned
		setup(false,400)
		await frames(2)
		p = lab.player
		p.try_roll()
		await frames(8)
		check(p.sprite.rotation==0 and p.dodge_art.visible,"Both Current and Tuned use painted evasion rather than a spinning sprite")
	lab.reset_encounter("swordsman")
	await frames(2)
	check(not lab.player.dodge_art.visible and lab.player.roll_left==0,"Reset clears the evasion pose and movement")
	lab.tuned = false

func spell_vfx_checks() -> void:
	setup(false,400)
	await frames(3)
	var p: Node2D = lab.player
	var dart: Node2D = lab.spawn_projectile(p,p.position,Vector2.RIGHT,false)
	check(is_instance_valid(dart.visual) and dart.visual.drawing.texture is AtlasTexture,"Friendly Moon Dart uses its painted animation sheet")
	var old_frame: int = dart.visual.frame_index
	await frames(7)
	check(dart.visual.frame_index!=old_frame,"Moon Dart's painted tail advances while flying")
	lab.set_paused(true)
	var at: Vector2 = dart.position
	var time: float = dart.visual.elapsed
	await frames(10)
	check(dart.position==at and is_equal_approx(time,dart.visual.elapsed),"Pausing freezes the projectile and its painted animation together")
	lab.set_paused(false)
	lab.hit_stop = .2
	await frames(7)
	check(is_equal_approx(time,dart.visual.elapsed),"Hit pause also freezes painted projectile time")
	setup(false,400)
	await frames(3)
	p = lab.player
	dart = lab.spawn_projectile(p,p.position,Vector2.UP,false)
	check(dart.visual.transform.x.normalized().dot(Vector2.UP)>.99,"The Moon Dart painting points along a northward cast")
	var enemy_dart: Node2D = lab.spawn_projectile(lab.dogs[0],lab.dogs[0].position,Vector2.LEFT,true)
	check(not is_instance_valid(enemy_dart.visual),"Enemy bolts keep their distinct hostile appearance")
	for kind in ["dart","wind","blast"]:
		var effect := preload("res://experiments/combat_lab_v01/spell_vfx.gd").new()
		effect.kind = kind
		lab.world.add_child(effect)
		var sheet: Texture2D = effect.SHEETS[kind]
		var image: Image = sheet.get_image()
		var isolated := true
		for index in 4:
			effect.present((float(index)+.1)/14 if kind=="dart" else (float(index)+.1)/8,Vector2.RIGHT)
			var texture := effect.drawing.texture as AtlasTexture
			isolated = isolated and effect.frame_index==index and texture.filter_clip and texture.region.end.x<=sheet.get_width() and texture.region.end.y<=sheet.get_height()
			for edge in [Vector2(0,.5),Vector2(1,.5),Vector2(.5,0),Vector2(.5,1)]:
				var pixel: Vector2 = texture.region.position+edge*(texture.region.size-Vector2.ONE)
				isolated = isolated and image.get_pixel(int(pixel.x),int(pixel.y)).a<.05
		check(isolated,"All four "+kind+" cells are distinct, filtered and separated by transparent gutters")
		effect.queue_free()
	setup(false,400)
	await frames(3)
	p = lab.player
	p.use_tool("wind")
	var gust: Node2D
	for child in lab.world.get_children():
		if child.get_script()==lab.Field and child.kind=="wind": gust = child
	await frames(10)
	check(is_instance_valid(gust) and gust.visual.frame_index>0,"Casting Wind Burst plays its painted release frames")
	p.facing = Vector2.LEFT
	check(gust.visual.transform.x.normalized().dot(Vector2.RIGHT)>.99,"An already-cast gust keeps its committed direction")
	lab.set_paused(true)
	time = gust.elapsed
	await frames(12)
	check(is_equal_approx(gust.elapsed,time),"Pausing cannot consume the wind animation's lifetime")
	lab.set_paused(false)
	await frames(40)
	check(not is_instance_valid(gust),"A finished painted gust removes itself")
	setup(false,75)
	await frames(3)
	p = lab.player
	var target: Node2D = lab.dogs[0]
	var health_before: int = target.health
	p.locked_target = target
	p.use_tool("bomb")
	var bomb: Node2D
	for child in lab.world.get_children():
		if child.get_script()==lab.Field and child.kind=="bomb": bomb = child
	check(is_instance_valid(bomb) and not bomb.visual.visible,"Moonfire shows its flask and fuse before the explosion art")
	for i in 85:
		await physics_frame
		if bomb.detonated: break
	check(bomb.detonated and bomb.visual.visible and target.health==health_before-5,"Moonfire reveals its painted explosion on the existing single damage event")
	await frames(16)
	check(bomb.visual.frame_index>0 and target.health==health_before-5,"Explosion frames advance without dealing repeated blast damage")
	await frames(45)
	check(not is_instance_valid(bomb),"The painted blast is cleaned up after its final embers")
	setup(false,400)
	await frames(3)
	lab.player.use_tool("wind")
	lab.reset_encounter("spearman")
	await frames(3)
	check(lab.world.get_children().all(func(child): return child.get_script()!=lab.Field and child.get_script()!=lab.Shot),"An encounter reset removes active spell artwork with its gameplay objects")

func click_skill(id: String) -> void:
	var slot: Button = lab.ui.skill_slots[id]
	var at: Vector2 = slot.get_global_transform_with_canvas()*(slot.size*.5)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	root.push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		root.push_input(event,true)
	await frames(3)

func skill_art_checks() -> void:
	setup(false,400)
	lab.controller.using_pad = false
	await frames(3)
	check(lab.ui.skill_slots.size()==3,"The arena shows one painted slot for each existing skill")
	for id in ["projectile","wind","bomb"]:
		var slot: Button = lab.ui.skill_slots[id]
		var image: Image = slot.painting.texture.get_image()
		check(image.get_width()>=1024 and image.get_height()>=1024 and image.get_pixel(0,0).a==0,"Skill art is high-resolution with genuine transparency: "+id)
		check(not slot.disabled and slot.binding.text.contains("Ready"),"A ready skill can be activated from its painted slot: "+id)
	await click_skill("projectile")
	check(lab.player.projectile_cooldown>0 and lab.player.moves_started.is_empty(),"Clicking Moon Dart casts the skill without also swinging the sword")
	check(lab.ui.skill_slots.projectile.disabled and not lab.ui.skill_slots.projectile.binding.text.contains("Ready"),"The dart painting shows its live cooldown and rejects repeat clicks")
	var remaining: float = lab.player.projectile_cooldown
	await click_skill("projectile")
	check(lab.player.projectile_cooldown<remaining,"A disabled cooldown slot cannot restart the cast")
	lab.set_paused(true)
	await frames(3)
	remaining = lab.player.projectile_cooldown
	await frames(8)
	check(lab.ui.skill_slots.wind.disabled and is_equal_approx(remaining,lab.player.projectile_cooldown),"Pause disables skill clicks and freezes displayed cooldowns")
	lab.set_paused(false)
	setup(false,400)
	await frames(3)
	await click_skill("wind")
	check(lab.player.wind_cooldown>0 and lab.player.moves_started.is_empty(),"The Wind Burst drawing activates its own skill")
	setup(false,400)
	await frames(3)
	await click_skill("bomb")
	check(lab.player.bombs==2 and lab.ui.skill_slots.bomb.detail.text.contains("2 throws"),"Moonfire activation updates the remaining-throw count")
	lab.player.bombs = 0
	await frames(3)
	check(lab.ui.skill_slots.bomb.disabled and lab.ui.skill_slots.bomb.binding.text.contains("Empty"),"An empty Moonfire slot is visibly unavailable")
	lab.controller.using_pad = true
	await frames(3)
	check(lab.ui.skill_slots.projectile.binding.text.begins_with("Cross") and lab.ui.skill_slots.wind.binding.text.begins_with("Square") and lab.ui.skill_slots.bomb.binding.text.begins_with("Triangle"),"The illustrated slots follow PlayStation button prompts")
	var previous_id: int = lab.player.get_instance_id()
	setup(false,400)
	await frames(3)
	await click_skill("projectile")
	check(lab.player.get_instance_id()!=previous_id and lab.player.projectile_cooldown>0,"Skill clicks target the fresh actor after an encounter reset")
	lab.controller.using_pad = false

func painted_head_width(sprite: AnimatedSprite2D, view: String) -> float:
	# Independent pixel check: do not validate registration constants against
	# themselves. Measure the connected fur patch in the actual source image.
	var texture := sprite.sprite_frames.get_frame_texture("idle_"+view,0) as AtlasTexture
	var image := Image.load_from_file(ProjectSettings.globalize_path(texture.atlas.resource_path))
	var pose: Dictionary = sprite.metadata[view].body_registration.idle.poses[0]
	var bitmap := BitMap.new()
	var size := Vector2i(int(texture.region.size.x),int(float(pose.head_center[1])*2))
	bitmap.create(size)
	for y in size.y:
		for x in size.x:
			var ink := image.get_pixel(int(texture.region.position.x)+x,int(texture.region.position.y)+y)
			bitmap.set_bit(x,y,ink.a>=220.0/255 and ink.h>.045 and ink.h<.15 and ink.s>.32 and ink.v>.6)
	var greatest_area := 0.0
	var width := 0.0
	for polygon in bitmap.opaque_to_polygons(Rect2i(Vector2i.ZERO,size),.1):
		var area := 0.0
		var bounds := Rect2(polygon[0],Vector2.ZERO)
		for i in polygon.size():
			area += polygon[i].cross(polygon[(i+1)%polygon.size()])
			bounds = bounds.expand(polygon[i])
		if absf(area)>greatest_area:
			greatest_area = absf(area)
			width = bounds.size.x
	return width

func feel_checks() -> void:
	lab.controller.clear_state()
	lab.tuned = true
	# Exercise the actual collision controller at three physics rates, not just
	# the curve formula. Misses must finish at the authored distance exactly.
	for rate in [30,60,120]:
		Engine.physics_ticks_per_second = rate
		for attack in lab.player.MOVES+[lab.player.HEAVY,lab.player.COUNTER]:
			setup(false,400)
			await frames(2)
			var p: Node2D = lab.player
			var start: Vector2 = p.position
			p.start_move(attack)
			await frames(1)
			check(p.position.distance_to(start)<.01,"Tuned windup stays planted at %s Hz: %s" % [rate,attack.title])
			await frames(ceili(attack.duration*rate)+5)
			check(absf(p.position.x-start.x-attack.step_distance)<.05,"Tuned full step has the same distance at %s Hz: %s" % [rate,attack.title])
			check(lab.dogs[0].health==lab.dogs[0].maximum_health,"A tuned miss deals no damage")
	Engine.physics_ticks_per_second = 60
	setup(false,400)
	await frames(2)
	var p: Node2D = lab.player
	for view in ["e","se","s","sw","w","nw","n","ne"]:
		check(absf(painted_head_width(p.sprite,view)-p.Feel.HEAD_WIDTHS[view])<=1,"Registration matches actual painted source pixels: "+view)
	# Every available painted locomotion direction registers onto a four-view
	# combat drawing without scaling its head to a different direction's size.
	for direction_index in 8:
		p.facing = Vector2.from_angle(direction_index*PI/4)
		p.move = p.MOVES[0]
		p.attack_duration = p.move.duration
		p.swing = p.attack_duration-p.move.contact
		p._update_combat_art()
		var reference: Dictionary = p.Feel.view_reference(p.sprite,p.facing)
		check(absf(p.combat_art.display_head_width-reference.width)<.01,"Attack head size matches incoming view %s" % direction_index)
		var lowest := -INF
		for layer in p.combat_art.layers:
			if not layer.visible: continue
			for point in layer.polygon: lowest = maxf(lowest,point.y)
		check(lowest<=1 and lowest>=-2 and p.combat_art.position==Vector2.ZERO and p.combat_art.rotation==0,"Painted attack boots stay on the actor ground anchor in view %s" % direction_index)
	for attack in p.MOVES+[p.HEAVY,p.COUNTER]:
		var power: bool = attack.art=="overhead"
		var duration: float = p.Feel.Timing.WIND_DURATION if power else p.Feel.Timing.LIGHT_DURATION
		var selection: Array = p.Feel.Timing.selection(p.Feel.pose_progress(attack,attack.contact+.0001)*duration,power)
		check(selection[1]=="attack" and selection[2]==1,"The contact drawing starts at the gameplay hit window: "+attack.title)
		check(is_equal_approx(p.Feel.travel(attack,attack.contact_end),p.Feel.travel(attack,attack.duration)),"Recovery adds no forward travel: "+attack.title)
	var raised: Array = p.Feel.Timing.selection(p.Feel.pose_progress(p.HEAVY,0)*p.Feel.Timing.WIND_DURATION,true)
	check(raised[1]=="attack" and raised[2]==0,"Releasing a charged heavy keeps the raised drawing instead of sheathing again")
	setup(false,400)
	await frames(2)
	p = lab.player
	p.hurt_left = .28
	await frames(3)
	check(p.sprite.position==Vector2.ZERO,"Hurt reaction keeps the ground anchor instead of translating the artwork")
	p.hurt_left = 0
	p.exhausted = true
	p.stamina = 0
	p.stamina_delay = 2
	await frames(2)
	check(p.sprite.position.y==0,"Exhaustion does not sink the boots below the ground")
	setup(true,45)
	await frames(2)
	p = lab.player
	p.try_attack()
	await frames(20)
	check(lab.dogs[0].guarded_hits==1 and p.step_stopped,"A shield contact stops the remaining attack step")
	check(p.position.distance_to(lab.dogs[0].position)>=29,"Attack physics preserve separation from a shieldbearer")
	setup(false,400)
	await frames(2)
	p = lab.player
	p.position = Vector2(2125,1100)
	p.reset_physics_interpolation()
	p.start_move(p.HEAVY)
	await frames(60)
	check(lab.is_walkable(p.position) and p.position.x<2137,"Tuned attack steps cannot pass through the arena wall")
	setup(false,75)
	await frames(2)
	p = lab.player
	var target: Node2D = lab.dogs[0]
	p.try_attack()
	for i in 110:
		await physics_frame
		if p.swing>0 and p.move.next_combo>0 and not p.queued and p.attack_duration-p.swing>p.move.contact+.02:
			p.try_attack()
	check(p.moves_started.size()==3 and target.health==target.maximum_health-7,"Tuned combo keeps one hit per swing and the original 2/2/3 damage")
	# Both input paths reset the same duel and keep practice mode. No pending
	# charge / guard / queued input should leak across the comparison switch.
	lab.reset_encounter("spearman")
	lab.passive = true
	lab.player.health = 1
	lab.player.begin_heavy()
	key(KEY_F2,true)
	key(KEY_F2,false)
	await frames(3)
	check(not lab.tuned and lab.encounter=="spearman" and lab.passive,"F2 compares Current with the same encounter and practice setting")
	check(lab.player.health==6 and not lab.player.charging and not lab.player.queued,"Comparison reset restores health and clears pending actions")
	key(KEY_F2,true)
	key(KEY_F2,false)
	await frames(3)
	check(lab.tuned and lab.ui.comparison.text.contains("Tuned"),"F2 restores Tuned with its visible comparison prompt")
	lab.tuned = false

func extended_checks() -> void:
	setup(false,300)
	await frames(3)
	var p: Node2D = lab.player
	var enemy: Node2D = lab.dogs[0]
	p.toggle_lock()
	check(p.locked_target==enemy,"Lock acquires a visible nearby opponent")
	p.intent = Vector2.DOWN
	await frames(20)
	check(p.facing.dot(p.ground_vector(enemy.position-p.position).normalized())>.99,"Strafing retains the target-facing direction")
	check(p.position.y>1100,"Strafing still moves the player across the floor")
	var locked_facing: Vector2 = p.facing
	p.try_attack(Vector2.LEFT*200)
	check(p.facing.dot(locked_facing)>.99,"Mouse attacks respect the locked target rather than the pointer")
	await frames(40)
	enemy.active = false
	await frames(2)
	check(not is_instance_valid(p.locked_target),"Defeated targets release lock automatically")
	setup(false,85)
	await frames(3)
	p = lab.player
	enemy = lab.dogs[0]
	p.set_guard(true)
	check(not p.receive_hit(Vector2.LEFT,1,0,enemy) and p.blocks==1 and p.parries==0,"Raising the shield blocks without granting a free parry")
	check(p.stamina==76 and p.health==6,"A shield block drains defensive stamina and preserves hearts")
	var held: float = p.stamina
	await frames(100)
	check(p.stamina==held,"Holding the shield prevents stamina recovery")
	p.set_guard(false)
	await frames(25)
	check(p.stamina>held,"Lowering the shield allows stamina recovery")
	setup(false,85)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	p.try_parry()
	check(not p.parry_active() and p.receive_hit(Vector2.LEFT,1,0,enemy),"Parry startup leaves a real vulnerability before the active window")
	setup(false,85)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	p.try_parry()
	await frames(20)
	check(not p.parry_active() and p.receive_hit(Vector2.LEFT,1,0,enemy),"A late parry during recovery does not protect the player")
	setup(false,250)
	await frames(2)
	p = lab.player
	p.stamina = 0
	p.exhausted = true
	check(p.try_roll() and p.weak_roll,"A zero-stamina dodge is allowed but marked weak")
	p.roll_left = p.ROLL_DURATION-.20
	check(not p.roll_invulnerable(),"An exhausted dodge has a shorter protected window")
	await frames(50)
	p.intent = Vector2.ZERO
	p.stamina = 0
	p.exhausted = true
	p.roll_left = 0
	p.grace = 0
	check(p.receive_hit(Vector2.LEFT,1,0,lab.dogs[0]) and p.health==4,"Exhaustion makes a normal hit cost one extra half-heart")
	p.stamina_delay = 0
	await frames(55)
	check(not p.exhausted and p.stamina>=25,"Exhaustion clears after a visible quarter-bar recovery")
	setup(false,400)
	await frames(2)
	p = lab.player
	p.stamina = 37
	p.try_attack()
	await frames(10)
	check(p.stamina==37,"Ordinary attacks delay recovery without consuming stamina")
	check(not p.try_roll(),"The player cannot dodge out of the early attack contact phase")
	await frames(10)
	check(p.try_roll(),"The player can dodge after contact has committed")
	# Pattern checks use real AI timing, but a distant player avoids incidental hits.
	setup(false,85)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	lab.passive = false
	enemy.cooldown = 0
	for i in 30:
		await physics_frame
		if enemy.windup>0: break
	p.position = Vector2(1300,1250)
	for i in 150:
		await physics_frame
		if enemy.opening_left>0: break
	check(enemy.attacks_started==2 and enemy.opening_left>0,"The swordsman commits two swings followed by an explicit opening")
	setup(true,85)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	lab.passive = false
	enemy.cooldown = 0
	await frames(3)
	p.position = Vector2(1300,1250)
	for i in 120:
		await physics_frame
		if enemy.opening_left>0: break
	check(enemy.last_attack=="bash" and enemy.opening_left>0 and not enemy.shield_is_up(),"The shield bash creates a punishable unguarded recovery")
	lab.reset_encounter("spearman")
	lab.passive = false
	lab.player.read_input = false
	lab.player.position = Vector2(1450,1100)
	enemy = lab.dogs[0]
	enemy.position = Vector2(1600,1100)
	enemy.cooldown = 0
	await frames(5)
	check(enemy.attack_kind=="thrust" and enemy.windup>0,"The spear guard telegraphs its distinct thrust")
	var facing_before: Vector2 = enemy.facing
	enemy.windup = .18
	lab.player.position = Vector2(1700,1200)
	await frames(5)
	check(enemy.facing.dot(facing_before)>.999,"The final anticipation window locks the enemy attack direction")
	check(not enemy.attack_contains(enemy.position+Vector2(0,80)),"A side position lies outside the narrow spear lane")
	# Tools must travel / detonate and use the same guard and damage rules.
	setup(false,160)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	check(p.use_tool("projectile") and not p.use_tool("projectile"),"Moon dart launches once and respects its cooldown")
	await frames(35)
	check(enemy.health==enemy.maximum_health-2,"The swept projectile contacts the enemy and deals damage once")
	setup(false,110)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	enemy.windup = .5
	check(p.use_tool("wind"),"Wind is available as a separate field tool")
	check(enemy.windup==0 and enemy.stagger>0 and enemy.knockback.length()>200,"Wind interrupts a vulnerable attack and creates physical space")
	check(not p.use_tool("wind"),"Wind cannot be spammed during its cooldown")
	setup(true,160)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	p.locked_target = enemy
	check(p.use_tool("bomb") and p.bombs==2,"A thrown Moonfire consumes one of three round-limited charges")
	await frames(35)
	check(enemy.health==enemy.maximum_health,"The thrown bomb has a visible fuse before damage")
	await frames(45)
	check(enemy.guard_breaks==1,"The delayed explosion can break a shield's guard")
	setup(false,160)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	p.set_guard(true)
	lab.spawn_projectile(enemy,enemy.position,Vector2.LEFT,true)
	await frames(35)
	check(p.health==6 and p.blocks==1,"Enemy projectiles use the same directional shield defence")
	setup(false,160)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	lab.spawn_projectile(enemy,enemy.position,Vector2.LEFT,true)
	await frames(10)
	p.try_parry()
	await frames(65)
	check(p.parries==1 and enemy.health==enemy.maximum_health-2,"A timed projectile parry reflects the dart back into the attacker")
	# Multi-enemy lock switching, attack coordination, pause, and resets.
	lab.reset_encounter("skirmish")
	lab.passive = true
	lab.player.read_input = false
	await frames(3)
	p = lab.player
	check(lab.dogs.size()==3,"Skirmish places a swordsman, shieldbearer and archer together")
	p.toggle_lock()
	var first: Node2D = p.locked_target
	p.cycle_lock()
	check(is_instance_valid(p.locked_target) and p.locked_target!=first,"Target cycling selects another living enemy")
	lab.dogs[0].begin_pattern()
	check(not lab.can_begin_attack(lab.dogs[1]) and lab.can_begin_attack(lab.dogs[2]),"Attack coordination allows a ranged threat while preventing simultaneous melee windups")
	p.projectile_cooldown = 1
	lab.set_paused(true)
	await frames(10)
	check(is_equal_approx(p.projectile_cooldown,1),"Pausing also freezes field-tool cooldowns")
	lab.set_paused(false)
	lab.reset_encounter("skirmish")
	await frames(3)
	check(lab.dogs.size()==3 and lab.player.bombs==3 and lab.player.health==6 and not is_instance_valid(lab.player.locked_target),"Round reset restores tools, hearts and enemies and clears stale targeting")
	lab.player.read_input = true
	key(KEY_TAB,true)
	key(KEY_TAB,false)
	await frames(2)
	check(is_instance_valid(lab.player.locked_target),"The real Tab binding acquires lock without UI focus swallowing it")
	var old: Node2D = lab.player.locked_target
	key(KEY_E,true)
	key(KEY_E,false)
	await frames(2)
	check(lab.player.locked_target!=old,"The real E binding changes the locked target")
	key(KEY_G,true)
	key(KEY_G,false)
	await frames(2)
	check(lab.player.parry_left>0,"The separate G binding begins the deliberate shield swipe")

	await frames(35)
	key(KEY_Z,true)
	key(KEY_Z,false)
	await frames(3)
	check(lab.player.projectile_cooldown>0,"Z launches the ranged tool through the real input handler")
	await frames(25)
	key(KEY_X,true)
	key(KEY_X,false)
	await frames(3)
	check(lab.player.wind_cooldown>0,"X casts wind through the real input handler")
	await frames(25)
	key(KEY_C,true)
	key(KEY_C,false)
	await frames(3)
	check(lab.player.bombs==2,"C throws a bomb through the real input handler")
	key(KEY_3,true)
	key(KEY_3,false)
	await frames(3)
	check(lab.encounter=="spearman" and lab.dogs[0].role=="spearman","The 3 hotkey opens the spear duel")
	key(KEY_4,true)
	key(KEY_4,false)
	await frames(3)
	check(lab.encounter=="skirmish" and lab.dogs.size()==3,"The 4 hotkey opens the full skirmish")
	lab.player.read_input = false
	lab.player.grace = 100
	lab.passive = false
	var obeyed_budget := true
	var live_attacks := 0
	for i in 220:
		await physics_frame
		var melee_count := 0
		var all_count := 0
		for target in lab.dogs:
			if target.windup>0 or target.swing>0:
				all_count += 1
				if target.role!="archer": melee_count += 1
		if melee_count>1 or all_count>2: obeyed_budget = false
	for target in lab.dogs: live_attacks += target.attacks_started
	check(obeyed_budget and live_attacks>=2,"The live three-enemy encounter obeys its attack budget over multiple patterns")
	setup(false,160)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	p.facing = Vector2.LEFT
	p.set_guard(true)
	lab.spawn_projectile(enemy,enemy.position,Vector2.LEFT,true)
	await frames(35)
	check(p.health==5 and p.blocks==0,"A shield facing away cannot block an incoming dart")
	setup(false,160)
	await frames(2)
	p = lab.player
	var shot: Node2D = lab.spawn_projectile(p,p.position,Vector2.RIGHT,false)
	var at: Vector2 = shot.position
	lab.set_paused(true)
	await frames(12)
	check(shot.position==at,"Pause freezes travelling projectiles as well as actors")
	lab.set_paused(false)
	var bomb: Node2D = lab.throw_bomb(p)
	lab.set_paused(true)
	await frames(12)
	check(bomb.elapsed==0 and not bomb.detonated,"Pause freezes a thrown bomb and its fuse")
	lab.set_paused(false)
	p.position = Vector2(2130,1350)
	p.facing = Vector2.RIGHT
	var edge_bomb: Node2D = lab.throw_bomb(p)
	check(lab.is_walkable(edge_bomb.goal),"Bomb landing positions remain inside the arena boundary")
	setup(false,160)
	await frames(2)
	p = lab.player
	enemy = lab.dogs[0]
	p.position = Vector2(2140,1100)
	p.facing = Vector2.RIGHT
	enemy.position = Vector2(2250,1100)
	await frames(2)
	lab.spawn_projectile(p,p.position,Vector2.RIGHT,false)
	await frames(30)
	check(enemy.health==enemy.maximum_health,"A close-wall cast cannot spawn a projectile on the other side of the boundary")

func pad_axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = 77
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func pad_button(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 77
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(button: JoyButton) -> void:
	pad_button(button,true)
	pad_button(button,false)

func controller_checks() -> void:
	setup(false,300)
	await frames(3)
	var p: Node2D = lab.player
	var pad: Node = lab.controller
	pad.clear_state()
	pad.device = -1
	p.read_input = true
	pad_axis(JOY_AXIS_LEFT_X,.1)
	await frames(2)
	check(pad.movement()==Vector2.ZERO,"Stick drift inside the deadzone does not move the player")
	var origin: Vector2 = p.position
	pad_axis(JOY_AXIS_LEFT_X,.6)
	await frames(10)
	check(pad.using_pad and p.position.x>origin.x+5 and p.position.x<origin.x+30,"Partial left-stick tilt produces proportional analog movement")
	pad_axis(JOY_AXIS_LEFT_X,0)
	pad_axis(JOY_AXIS_RIGHT_Y,-1)
	await frames(3)
	check(p.facing.y<-.99,"The right stick aims the character while unlocked")
	pad_axis(JOY_AXIS_RIGHT_Y,0)
	tap(JOY_BUTTON_RIGHT_STICK)
	await frames(2)
	check(p.locked_target==lab.dogs[0],"R3 locks onto the enemy through real joypad input")
	pad_axis(JOY_AXIS_LEFT_Y,1)
	await frames(8)
	check(p.facing.dot(p.ground_vector(lab.dogs[0].position-p.position).normalized())>.99,"Controller movement strafes around a locked target")
	pad_axis(JOY_AXIS_LEFT_Y,0)
	pad_button(JOY_BUTTON_RIGHT_SHOULDER,true)
	await frames(2)
	check(p.swing>0,"R1 begins a light cut")
	pad_button(JOY_BUTTON_RIGHT_SHOULDER,true)
	check(p.moves_started.size()==1,"A held controller button cannot repeatedly enqueue attacks")
	pad_button(JOY_BUTTON_RIGHT_SHOULDER,false)
	await frames(40)
	pad_axis(JOY_AXIS_TRIGGER_RIGHT,.6)
	await frames(39)
	check(p.charging and p.charge_time>=p.CHARGE_TIME,"R2 holds the heavy charge across physics frames")
	pad_axis(JOY_AXIS_TRIGGER_RIGHT,.45)
	check(p.charging,"Trigger hysteresis prevents a noisy held R2 from releasing the charge")
	pad_axis(JOY_AXIS_TRIGGER_RIGHT,.2)
	check(p.move==p.HEAVY and p.swing>0 and not p.charging,"Releasing R2 launches the charged heavy exactly once")
	await frames(65)
	pad_axis(JOY_AXIS_TRIGGER_LEFT,.7)
	await frames(2)
	check(p.guarding,"L2 raises and holds directional guard")
	pad_axis(JOY_AXIS_TRIGGER_LEFT,.45)
	await frames(2)
	check(p.guarding,"L2 hysteresis keeps a slightly noisy trigger held")
	pad_axis(JOY_AXIS_TRIGGER_LEFT,.1)
	await frames(2)
	check(not p.guarding,"Releasing L2 lowers the shield")
	tap(JOY_BUTTON_LEFT_SHOULDER)
	await frames(2)
	check(p.parry_left>0,"L1 starts the deliberate parry swipe")
	await frames(40)
	tap(JOY_BUTTON_B)
	await frames(2)
	check(p.roll_left>0,"Circle starts a dodge")
	await frames(45)
	tap(JOY_BUTTON_A)
	await frames(2)
	check(p.projectile_cooldown>0,"Cross casts the Moon dart")
	await frames(25)
	tap(JOY_BUTTON_X)
	await frames(2)
	check(p.wind_cooldown>0,"Square casts the wind burst")
	await frames(25)
	tap(JOY_BUTTON_Y)
	await frames(2)
	check(p.bombs==2,"Triangle throws a Moonfire charge")
	tap(JOY_BUTTON_START)
	await frames(2)
	check(lab.paused,"Options pauses the arena")
	tap(JOY_BUTTON_START)
	check(not lab.paused,"Options also resumes the arena")
	var was_passive: bool = lab.passive
	tap(JOY_BUTTON_TOUCHPAD)
	check(lab.passive!=was_passive,"Touchpad toggles the practice target mode")
	tap(JOY_BUTTON_BACK)
	await frames(3)
	check(lab.tuned and lab.passive!=was_passive,"Create switches combat feel and preserves practice mode")
	lab.tuned = false
	tap(JOY_BUTTON_DPAD_RIGHT)
	await frames(3)
	check(lab.encounter=="shieldbearer","D-pad right selects the shieldbearer duel")
	tap(JOY_BUTTON_DPAD_DOWN)
	await frames(3)
	check(lab.encounter=="spearman","D-pad down selects the spear duel")
	tap(JOY_BUTTON_DPAD_LEFT)
	await frames(3)
	check(lab.encounter=="skirmish","D-pad left selects the skirmish")
	lab.player.toggle_lock()
	var first: Node2D = lab.player.locked_target
	pad_axis(JOY_AXIS_RIGHT_X,.85)
	await frames(2)
	var second: Node2D = lab.player.locked_target
	check(second!=first,"A right-stick flick switches the locked target")
	pad_axis(JOY_AXIS_RIGHT_X,.9)
	check(lab.player.locked_target==second,"Holding the right stick does not cycle through every enemy")
	pad_axis(JOY_AXIS_RIGHT_X,0)
	pad_axis(JOY_AXIS_RIGHT_X,.9)
	check(lab.player.locked_target!=second,"Returning to neutral rearms target switching")
	pad_axis(JOY_AXIS_RIGHT_X,0)
	tap(JOY_BUTTON_DPAD_UP)
	await frames(3)
	check(lab.encounter=="swordsman","D-pad up returns to the first duel")
	lab.player.bombs = 0
	tap(JOY_BUTTON_LEFT_STICK)
	await frames(3)
	check(lab.player.bombs==3 and lab.player.health==6,"L3 resets the encounter and restores its resources")
	check(lab.ui.controls.text.contains("R1 cut") and lab.ui.pause_label.text.contains("Options"),"HUD hints switch to PlayStation controls")
	if "--capture-controller" in OS.get_cmdline_user_args():
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/kingdom_lab_controller.png")
	pad_axis(JOY_AXIS_TRIGGER_RIGHT,.8)
	await frames(3)
	pad_axis(JOY_AXIS_LEFT_X,1)
	pad.connection_changed(77,false)
	check(lab.paused and not lab.player.charging and pad.movement()==Vector2.ZERO and not pad.guard_held,"Disconnect clears held inputs and pauses without releasing a phantom attack")
	key(KEY_ESCAPE,true)
	key(KEY_ESCAPE,false)
	await frames(2)
	check(not lab.paused and not pad.using_pad and lab.ui.controls.text.contains("WASD"),"The keyboard resumes play and restores keyboard prompts after disconnect")
	pad.connection_changed(77,true)
	check(pad.device==77,"A reconnect can acquire the controller again")
	pad.clear_state()
	pad.device = -1
	pad.using_pad = false
	print("PHYSICAL_CONTROLLER_COUNT ",Input.get_connected_joypads().size())
	for id in Input.get_connected_joypads(): print("PHYSICAL_CONTROLLER ",Input.get_joy_name(id))
