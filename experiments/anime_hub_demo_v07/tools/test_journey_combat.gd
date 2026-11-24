extends SceneTree
## Exercise the shipped hub and Ivykeep, not an arena substitute. Temporary saves only.
const ROOT := "res://experiments/anime_hub_demo_v07/"
const Moonlight := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_forest.gd")
var game: Node2D
var checks := 0
var failures: Array[String] = []

func _initialize() -> void: run.call_deferred()
func check(ok: bool, words: String) -> void:
	checks += 1
	if not ok:
		failures.append(words)
		push_error(words)
func ticks(count: int) -> void:
	for i in count: await physics_frame
func key(code: Key, pressed := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func enter(zone: String) -> void:
	game._load_zone(zone,"start")
	game.player.automated = true
	game.dialogue_left = 0
	game.talk_panel.hide()
	for dog in game.dogs: dog.process_mode = Node.PROCESS_MODE_DISABLED
func arrange() -> Node2D:
	game.combat.reset_transients()
	game.player.stop_motion()
	game.player.position = Vector2(1450,1380)
	game.player.facing = Vector2.RIGHT
	game.player.grace = 0
	game.player.health = game.player.maximum_health
	game.player.stamina = 100
	game.player.exhausted = false
	game.player.cooldown = 0
	game.player.guard_break = 0
	game.player.roll_cooldown = 0
	game.player.parry_cooldown = 0
	game.combat_active = false # Freeze AI decisions, keep real hurt/grace timers ticking.
	for dog in game.dogs:
		dog.position = Vector2(1950,1200)
	var target: Node2D = game.dogs[0]
	target.position = Vector2(1530,1380)
	target.home = target.position
	target.maximum_health = 40
	target.health = 40
	target.active = true
	target.enemy = true
	target.grace = 0
	target.stagger = 0
	target.windup = 0
	target.swing = 0
	target.knockback = Vector2.ZERO
	target.journey_stagger.clear()
	target.process_mode = Node.PROCESS_MODE_INHERIT
	game.player.reset_physics_interpolation()
	target.reset_physics_interpolation()
	return target

func run() -> void:
	game = load(ROOT+"demo.tscn").instantiate()
	game.save_path = "/tmp/kingdom-integrated-combat.json"
	root.add_child(game)
	game.autosave_enabled = false
	game.auto_clock = false
	game.player.automated = true
	await ticks(2)
	check(game.player.has_method("begin_heavy") and game.player.has_method("toggle_lock"),"Main game creates the shared combat player")
	check(is_equal_approx(game.player.sprite.display_height,72.9),"Journey retains its original character scale")
	check(not game.player.try_attack() and not game.player.try_parry() and not game.player.use_tool("bomb"),"Peaceful town blocks every offensive action")
	check(not game.player.set_guard(true),"Town wardens remain peaceful")
	enter(Moonlight.CISTERN)
	var target := arrange()
	await ticks(2)
	key(KEY_TAB)
	key(KEY_TAB,false)
	check(game.player.locked_target==target,"Real Tab input locks a dungeon enemy")
	key(KEY_SPACE)
	key(KEY_SPACE,false)
	await ticks(14)
	check(target.health==39 and target.journey_stagger.amount==14,"Main-game sword contact uses equipped damage and stagger")
	check(game.player.try_attack(),"A press queues the return cut")
	for i in 40:
		await physics_frame
		if game.player.move==game.player.MOVES[1]: break
	await ticks(15)
	check(game.player.try_attack(),"A second queued press requests the finisher")
	await ticks(50)
	check(target.health==36,"Journey's real three-hit sequence deals 1 / 1 / 2 damage")
	check(target.journey_stagger.opening>0 and target.swing==0 and target.windup==0,"The finisher completes a real dungeon stagger")
	check(game.player.stamina==100,"Ordinary combo swings cost no stamina")
	target = arrange()
	check(game.player.begin_heavy(),"Charged heavy starts in a real dungeon")
	await ticks(38)
	check(game.player.release_heavy(),"Charged heavy releases")
	await ticks(24)
	check(target.health==36 and target.journey_stagger.opening>0,"Heavy damage and stagger reach the original dungeon enemy")
	check(game.player.stamina==73,"Charged heavy spends stamina once")
	var shieldbearer: Node2D = game.dogs.filter(func(dog): return dog.archetype=="ashen_vanguard")[0]
	shieldbearer.position = Vector2(1650,1380)
	shieldbearer.facing = Vector2.LEFT
	shieldbearer.stagger = 0
	shieldbearer.swing = 0
	shieldbearer.windup = 0
	shieldbearer.cooldown = 0
	shieldbearer.grace = 0
	game.player.position = shieldbearer.position-Vector2(70,0)
	game.player.facing = Vector2.RIGHT
	var shield_health: int = shieldbearer.health
	check(not shieldbearer.receive_strike(game.player,game.player.MOVES[0]) and shieldbearer.health==shield_health and shieldbearer.journey_stagger.guard==42,"A dungeon shieldbearer blocks a frontal cut with its separate guard meter")
	check(shieldbearer.receive_strike(game.player,game.player.HEAVY) and shieldbearer.journey_stagger.guard_broken>0 and shieldbearer.journey_stagger.opening==2,"A charged attack breaks a real dungeon shield for a two-second opening")
	target = arrange()
	game.player.set_guard(true)
	check(not game.player.receive_hit(Vector2.LEFT,1,0,target) and game.player.blocks>0 and game.player.parries==0,"Holding guard blocks without granting an instant parry")
	check(game.player.stamina==76,"Starter shield uses the stamina rule")
	game.player.set_guard(false)
	game.state.coins = 100
	game.state.buy_equipment("ironleaf_shield")
	game.state.equip_item("ironleaf_shield","shield")
	game.player.stamina = 100
	game.player.set_guard(true)
	game.player.receive_hit(Vector2.LEFT,1,0,target)
	check(game.player.stamina>82 and game.player.stamina<84,"Equipped shield upgrades still reduce guard cost")
	game.player.set_guard(false)
	check(game.player.try_parry(),"Deliberate parry begins")
	await ticks(11)
	game.player.receive_hit(Vector2.LEFT,1,0,target)
	check(game.player.parries==1 and target.journey_stagger.opening>=1.2,"Timed parry interrupts a real dungeon enemy")
	target = arrange()
	game.state.unequip_item("shield")
	check(not game.player.set_guard(true) and not game.player.try_parry(),"Unequipping a shield disables guard and parry")
	game.state.equip_item("trail_shield","shield")
	game.player.stamina = 0
	game.player.exhausted = true
	game.player.intent = Vector2.LEFT
	check(game.player.try_roll() and game.player.weak_roll,"Exhaustion allows a weaker quickstep")
	var initial: Vector2 = game.player.position
	await ticks(12)
	check(game.player.position.x<initial.x-35 and game.player.dodge_art.visible,"Quickstep moves the actual body and displays its painted poses")
	check(not game.player.roll_invulnerable(),"Exhausted quickstep has shorter protection")
	game.set_paused(true)
	var before: float = game.player.roll_left
	var position_before: Vector2 = game.player.position
	await ticks(8)
	check(game.player.roll_left==before and game.player.position==position_before,"Pause freezes the new combat and movement")
	game.set_paused(false)
	target = arrange()
	game.player.projectile_cooldown = 0
	check(game.player.use_tool("projectile"),"Moon dart casts in the main game")
	await ticks(40)
	check(target.health==38 and target.journey_stagger.amount>0,"Swept dart damages and pressures a dungeon target")
	target = arrange()
	game.player.skill_cooldown = 0
	game.player.wind_cooldown = 0
	key(KEY_Q)
	key(KEY_Q,false)
	check(game.player.cast_kind=="wind" and game.player.skill_cooldown>0,"Existing Q binding casts the new Wind skill")
	check(target.health==37 and target.journey_stagger.opening>0,"Wind respects the equipped journey's wind damage")
	target = arrange()
	game.player.bombs = 3
	game.player.throw_cooldown = 0
	game.player.locked_target = target
	check(game.player.use_tool("bomb"),"Moonfire casts in the main game")
	await ticks(90)
	check(target.health==35 and game.player.bombs==2,"Moonfire detonates once and spends one flask")
	check(game.ui.skill_panel.tools.size()==2,"Journey HUD exposes the two added painted skill buttons")
	game.combat.reset_transients()
	game.player.stop_motion()
	game.player.projectile_cooldown = 0
	game.ui.skill_panel.tools.projectile.button.pressed.emit()
	check(game.player.cast_kind=="projectile" and game.player.projectile_cooldown>0,"Clicking the painted Dart button casts its own skill")
	game.player.stop_motion()
	game.player.throw_cooldown = 0
	game.ui.skill_panel.tools.bomb.button.pressed.emit()
	check(game.player.cast_kind=="bomb" and game.player.bombs==1,"Clicking the painted Moonfire button casts its own skill")
	game.player.stop_motion()
	game.combat.reset_transients()
	game.player.bombs = 2
	game.player.projectile_cooldown = 1.2
	game.player.throw_cooldown = .4
	game.player.skill_cooldown = 2
	var document: Dictionary = game.make_save_document()
	check(game.saves.validate(document) and game.save_game(),"New cooldowns and flask counts save through the existing format")
	check(game.load_game() and game.player.bombs==2 and is_equal_approx(game.player.projectile_cooldown,1.2),"Real save/load preserves the new combat resources")
	var legacy: Dictionary = document.duplicate(true)
	legacy.player.erase("combat")
	check(game.saves.validate(legacy),"Existing journeys without combat metadata remain valid")
	var invalid: Dictionary = document.duplicate(true)
	invalid.player.combat.throws = 999
	check(not game.saves.validate(invalid),"Invalid combat resources are rejected")
	enter(Moonlight.CISTERN)
	game.player.charging = true
	game.player.queued = true
	game.player.locked_target = game.dogs[0]
	game.player.bombs = 1
	enter(Moonlight.PASSAGE)
	check(not game.player.charging and not game.player.queued and game.player.locked_target==null and game.player.bombs==1,"Room travel clears actions and targeting without refilling flasks")
	enter(Moonlight.CHAPEL)
	var boss: Node2D = game.dogs.filter(func(dog): return dog.is_boss())[0]
	check(boss.journey_stagger.maximum==140,"Chapel boss has a larger stagger threshold")
	game.player.position = boss.position-Vector2(70,0)
	game.player.facing = Vector2.RIGHT
	boss.grace = 0
	game.player.move = game.player.HEAVY
	boss.receive_strike(game.player,game.player.strike_for(boss))
	boss.grace = 0
	boss.receive_strike(game.player,game.player.strike_for(boss))
	check(boss.journey_stagger.opening>0,"The chapel boss accepts shared weapon pressure")
	enter(Moonlight.CISTERN)
	enter(Moonlight.CHAPEL)
	boss = game.dogs.filter(func(dog): return dog.is_boss())[0]
	check(boss.health==36 and boss.journey_stagger.amount==0,"Leaving the chapel resets boss health and stagger")
	enter("town")
	check(game.player.bombs==3 and not game.player.use_tool("projectile"),"Safe town resupplies flasks while preserving peaceful rules")
	game.player.automated = false
	var pad_motion := InputEventJoypadMotion.new()
	pad_motion.device = 111
	pad_motion.axis = JOY_AXIS_LEFT_X
	pad_motion.axis_value = 1
	game.controller.handle(pad_motion)
	var town_at: Vector2 = game.player.position
	await ticks(6)
	check(game.player.position.x>town_at.x+10,"Controller stick moves the real journey player")
	var hero_id: int = game.player.get_instance_id()
	var stick := InputEventJoypadButton.new()
	stick.device = 111
	stick.button_index = JOY_BUTTON_LEFT_STICK
	stick.pressed = true
	game.controller.handle(stick)
	check(game.player.get_instance_id()==hero_id and game.zone=="town","L3 never invokes the arena's encounter-reset shortcut")
	game.controller.clear_state()
	game.toggle_map()
	stick.button_index = JOY_BUTTON_START
	game.controller.handle(stick)
	check(not game.map_open and not game.paused,"Controller Options closes an open map without leaving a modal overlay")
	# The separate overworld boss must use the same player and attacks too.
	var duel: Node2D = load("res://experiments/overworld_2d_v01/ivykeep_arena.gd").new()
	duel.boss = load("res://experiments/overworld_2d_v01/stoneback.gd").new()
	root.add_child(duel)
	game.process_mode = Node.PROCESS_MODE_DISABLED
	duel.transitioning = false
	duel.player.automated = true
	await ticks(2)
	check(duel.player.has_method("begin_heavy"),"Stoneback duel creates the same combat player")
	duel.boss.set_phase("recover",10)
	duel.player.position = duel.BOSS_FEET+Vector2(0,60)
	duel.player.facing = Vector2.UP
	check(duel.player.try_attack(),"A real sword swing starts against Stoneback")
	await ticks(18)
	check(duel.boss.health==17 and duel.guardian.pressure==14,"Stoneback receives equipped sword damage and stagger pressure")
	duel.player.stop_motion()
	duel.boss.set_phase("recover",10)
	duel.player.projectile_cooldown = 0
	check(duel.player.use_tool("projectile"),"Stoneback supports the projectile skill")
	await ticks(25)
	check(duel.boss.health==15,"Projectile skill hits the separate overworld boss")
	duel.player.stop_motion()
	duel.player.skill_cooldown = 0
	check(duel.player.try_skill() and duel.boss.health==12,"Wind also damages Stoneback without assuming a movable enemy body")
	duel.guardian.receive_strike(duel.player,duel.player.HEAVY)
	check(duel.guardian.opening>0 and duel.boss.phase=="recover","Full stagger interrupts Stoneback into its recovery phase")
	duel.retry()
	check(duel.guardian.pressure==0 and duel.player.locked_target==null,"Stoneback rematch resets new combat state")
	duel.player.active = false
	duel.boss.phase = "idle"
	var duel_pad := InputEventJoypadButton.new()
	duel_pad.device = 112
	duel_pad.button_index = JOY_BUTTON_A
	duel_pad.pressed = true
	duel.controller.handle(duel_pad)
	await ticks(2)
	check(duel.player.active and duel.boss.fighting(),"Controller Cross retries Stoneback after defeat")
	duel.boss.phase = "defeated"
	duel_pad.button_index = JOY_BUTTON_B
	duel.controller.handle(duel_pad)
	check(duel.transitioning,"Controller Circle can leave the completed Stoneback duel")
	duel.queue_free()
	game.queue_free()
	await process_frame
	print("JOURNEY COMBAT CHECKS ",checks," FAILURES ",failures)
	quit(0 if failures.is_empty() else 1)
