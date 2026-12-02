extends SceneTree
const Moon := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_forest.gd")
const Quest := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_quest.gd")
const SLOT := "/tmp/kingdom-moonlight-adventure-test.json"
var game: Node2D
var checks := 0
var failures: Array[String] = []
var capture := false

func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)
func ticks(count: int) -> void:
	for i in count: await physics_frame
func historical_gear(doc: Dictionary) -> void:
	# These historical schemas existed before the equipment-family drops.
	for id in game.state.EquipmentFamilies.Catalog.ids(): doc.state.items.erase(id)
	doc.state.erase("equipment_rewards")
func quiet() -> void:
	for dog in game.dogs: dog.process_mode = Node.PROCESS_MODE_DISABLED
	game.player.grace = 999
	game.dialogue_left = 0
	game.talk_panel.hide()
func move_to(at: Vector2) -> void:
	game.player.position = at
	game.player.route.clear()
	game.player.stop_motion()
	game.player.reset_physics_interpolation()
	game.camera.reset_smoothing()
	game.camera.force_update_scroll()
func walk(at: Vector2, label: String) -> void:
	quiet()
	var route: PackedVector2Array = game.find_path(game.player.position,at)
	check(not route.is_empty(),"Navigation reaches "+label)
	game.player.route = route
	for i in 1800:
		await physics_frame
		if game.player.position.distance_to(at)<30: break
	check(game.player.position.distance_to(at)<42,"Physical walking reaches "+label)
	game.player.stop_motion()
func travel(id: String, destination: String) -> void:
	game.travel_cooldown = 0
	game.request_travel(id)
	for i in 300:
		await physics_frame
		if game.zone==destination and not game.transitioning: break
	check(game.zone==destination and not game.transitioning,"Travel connects "+id+" to "+destination)
	quiet()
func photograph(label: String) -> void:
	if not capture: return
	game.dialogue_left = 0
	game.talk_panel.hide()
	game.camera.force_update_scroll()
	await ticks(3)
	game.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/kingdom_adventure_"+label+".png")
func run() -> void:
	capture = "--capture-adventure" in OS.get_cmdline_user_args()
	var slot := SLOT+(".native" if capture else "")
	for suffix in ["",".bak",".auto",".auto.bak"]:
		if FileAccess.file_exists(slot+suffix): DirAccess.remove_absolute(slot+suffix)
	game = load("res://experiments/anime_hub_demo_v07/demo.tscn").instantiate()
	game.save_path = slot
	root.add_child(game)
	await process_frame
	game.auto_clock = false
	game.autosave_enabled = false
	# Reproduce an existing explorer accepting the new quest after a previous clear.
	game.state.moonlight.winch = true
	game.state.moonlight.vault_claimed = true
	game.state.moonlight.defeated = ["vault_keeper"]
	check(not Quest.entry(game.state.moonlight).objectives.any(func(o): return o.done),"A previously cleared dungeon leaves an unaccepted quest entirely unchecked")
	var journal: Control = game.ui.journal_view
	game.toggle_journal(true)
	journal.selected = Quest.ID
	journal.refresh()
	journal.quest_scroll.ensure_control_visible(journal.cards[Quest.ID])
	await ticks(2)
	check(journal.can_accept_notice(),"Quest board offers the complete Moonlight adventure")
	check(journal.cards.size()==6 and journal.quest_scroll.get_v_scroll_bar().max_value>journal.quest_scroll.size.y,"Six quests fit in the scrollable journal")
	await photograph("quest_board")
	journal.track_button.pressed.emit()
	check(Quest.data(game.state.moonlight).accepted and game.state.tracked_quest==Quest.ID,"Notice acceptance tracks the quest")
	check(not game.state.accept_moonlight_quest(),"Accepting twice cannot reset progress")
	check(Quest.entry(game.state.moonlight).objectives[0].done and not Quest.entry(game.state.moonlight).objectives.slice(1).any(func(o): return o.done),"Acceptance checks only the notice, never historical doors, visits or boss kills")
	check(not game.state.can_claim_moonlight(),"Old vault treasure cannot immediately complete the newly accepted quest")
	game.toggle_journal()
	# Follow the four real rooms; the existing journey suite covers overworld entry.
	game._load_zone(Moon.FOREST,"overworld")
	quiet()
	check(game.is_walkable(game.player.position,14),"Forest arrival is safe")
	await walk(Vector2(1870,1030),"bridge approach")
	await walk(Vector2(1870,720),"the forest crossing")
	await walk(game.interactables.moon_inscription.at,"the castle waystone")
	game.interact("moon_inscription")
	check(Quest.found_castle(game.state.moonlight),"Reading the clue advances the adventure")
	check(not game.interactables.has("moon_wicket") and not game.interactables.has("moon_wicket_return"),"Forest has no castle wicket interactions")
	check(not game.moonlight_area.layout.get_node(Moon.FOREST).has_node("Wicket"),"Forest placement scene has no wicket markers")
	await walk(game.exits.castle.at,"castle entrance")
	await travel("castle",Moon.PASSAGE)
	check(game.player.position.distance_to(game.exits.castle.at)>80,"Stair arrival cannot immediately bounce back")
	check(Quest.data(game.state.moonlight).visited.has(Moon.PASSAGE),"Entering Lower Passages records permanent quest credit")
	await walk(Vector2(570,1100),"the descent landing")
	await walk(game.interactables.moon_archive.at,"the archive side chamber")
	game.interact("moon_archive")
	await photograph("archive")
	check(Quest.data(game.state.moonlight).archive_read,"The optional archive supplies its own story clue")
	await walk(game.interactables.moon_passage_cache.at,"the archive supplies")
	var coins: int = game.coins
	var draughts: int = game.state.count("healing_draught")
	game.interact("moon_passage_cache")
	game.interact("moon_passage_cache")
	check(game.coins==coins+8 and game.state.count("healing_draught")==draughts+2,"Archive supplies are awarded once")
	check(not game.exits.has("service"),"Lower Passages have no service-stair exit")
	check(not game.moonlight_area.layout.get_node(Moon.PASSAGE).has_node("ServiceDoor"),"Lower Passages have no service doorway placement")
	await walk(Vector2(2400,1280),"the far staircase landing")
	await walk(game.exits.undercroft.at,"stairs up to the Undercroft")
	await travel("undercroft",Moon.CISTERN)
	game.interact("moon_entry")
	check(game.state.moonlight.checkpoint==Moon.CISTERN,"The existing Undercroft recovery checkpoint remains usable")
	check(not game.exits.has("service") and not game.interactables.has("moon_service_latch"),"Undercroft has no service stairs or latch")
	check(not game.moonlight_area.layout.get_node(Moon.CISTERN).has_node("ServiceDoor"),"Undercroft has no service doorway placement")
	await walk(Vector2(660,580),"western dry aisle")
	await walk(Vector2(2350,580),"northern dry aisle")
	await walk(game.moonlight_area.point("Winch"),"the eastern chapel winch")
	game.interact("moon_winch")
	check(game.state.moonlight.winch and game.moonlight_area.cistern_detail.door_open,"Winch artwork and permanent objective agree")
	await walk(Vector2(2480,1290),"the eastern dry aisle")
	await walk(game.interactables.moon_cistern_cache.at,"the optional cistern supplies")
	game.interact("moon_cistern_cache")
	check(Quest.data(game.state.moonlight).cistern_cache,"Optional cistern supplies are recorded")
	check(game.save_game(),"Partial adventure can be saved")
	check(game.load_game(),"Partial adventure can be loaded")
	quiet()
	check("winch" in Quest.data(game.state.moonlight).steps and Quest.data(game.state.moonlight).passage_cache and game.state.moonlight.winch,"Loading preserves earned quest objectives, supplies and doors")
	game.player.grace = 0
	game.player.receive_hit(Vector2.RIGHT,game.player.health,0)
	for i in 300:
		await physics_frame
		if game.player.active and not game.transitioning: break
	quiet()
	check(game.zone==Moon.CISTERN and game.player.active,"A partial-adventure death returns to the selected checkpoint")
	check(Quest.data(game.state.moonlight).accepted and "winch" in Quest.data(game.state.moonlight).steps and Quest.data(game.state.moonlight).passage_cache and game.state.moonlight.winch,"Death preserves accepted objectives, opened doors and collected supplies")
	await walk(Vector2(2450,600),"return around the cistern")
	await walk(game.exits.chapel.at,"open chapel doors")
	await travel("chapel",Moon.CHAPEL)
	await photograph("chapel")
	for enemy in game.dogs:
		enemy.grace = 0
		enemy.receive_hit(Vector2.RIGHT,enemy.health,0,game.player)
	check(is_instance_valid(game.moonlight_area.chest),"Defeating the current chapel encounter reveals the relic chest")
	coins = game.coins
	draughts = game.state.count("healing_draught")
	game.interact("moon_chest")
	check(game.coins==coins and game.state.count("healing_draught")==draughts,"A new quest relic never pays out previously collected vault coins or supplies again")
	check(game.state.can_claim_moonlight(),"Vault recovery makes the quest ready to return")
	check(Quest.entry(game.state.moonlight).objectives.slice(0,6).all(func(o): return o.done),"All six adventure objectives retain their completion facts")
	# Re-entering resets the boss while permanent quest facts remain complete.
	await travel("cistern",Moon.CISTERN)
	await travel("chapel",Moon.CHAPEL)
	check(game.dogs.any(func(d): return d.resident_id=="vault_keeper" and d.health==d.maximum_health),"Blackthorn still resets on a fresh room visit")
	check(game.state.can_claim_moonlight() and not is_instance_valid(game.moonlight_area.chest) and Quest.entry(game.state.moonlight).objectives.slice(0,6).all(func(o): return o.done),"Boss reset preserves every completed objective and hides rematch loot")
	await travel("cistern",Moon.CISTERN)
	await walk(Vector2(660,580),"return along the northern aisle")
	await walk(game.exits.stairs.at,"the original Undercroft return stairs")
	await travel("stairs",Moon.PASSAGE)
	check(game.player.facing==Vector2.DOWN,"The original return stair faces away from its doorway")
	await walk(Vector2(2400,1280),"the return ascent landing")
	await walk(Vector2(570,1100),"the return descent landing")
	await walk(game.exits.castle.at,"the castle return stairs")
	await travel("castle",Moon.FOREST)
	await walk(Vector2(1870,720),"the castle bridge return")
	await walk(Vector2(1870,1030),"the forest bridge return")
	await walk(game.exits.overworld.at,"the forest exit")
	for i in 400:
		await physics_frame
		if is_instance_valid(game.overworld_travel) and is_instance_valid(game.overworld_travel.overworld) and game.overworld_travel.overworld.visible and not game.overworld_travel.overworld.transitioning: break
	var region: Node2D = game.overworld_travel.overworld
	check(region.visible and not game.visible,"The completed route returns to the linked overworld")
	region.player = region.City.GATE-Vector2(0,4)
	region.gate_cooldown = 0
	region.request_town_entry()
	for i in 400:
		await physics_frame
		if game.visible and game.zone=="town" and not game.transitioning: break
	check(game.visible and not game.transitioning and game.zone=="town","The town gate returns the same live quest to Garden Square")
	game.interact("elder")
	check(Quest.data(game.state.moonlight).rewarded and game.state.owned(Quest.REWARD_ITEM)==1,"Returning to Mallow completes the quest and grants one unique charm")
	coins = game.coins
	game.interact("elder")
	check(game.coins==coins and not game.state.claim_moonlight_reward(),"Repeated conversations cannot duplicate the quest reward")
	check(game.state.equip_item(Quest.REWARD_ITEM) and game.state.maximum_health>game.GameState.Hearts.BASE_HEARTS*game.GameState.Hearts.UNITS_PER_HEART,"The Moonroot charm is usable equipment")
	check(game.save_game() and game.load_game(),"Completed adventure and equipped charm survive saving and loading")
	check(Quest.data(game.state.moonlight).rewarded and game.state.owned(Quest.REWARD_ITEM)==1,"Loaded completion remains one-time")
	game.toggle_journal()
	journal.selected = Quest.ID
	journal.refresh()
	journal.quest_scroll.ensure_control_visible(journal.cards[Quest.ID])
	await photograph("quest_complete")
	game.toggle_journal()
	# Version-seven journeys predate this quest and item, including already-won vaults.
	var old: Dictionary = game.make_save_document().duplicate(true)
	historical_gear(old)
	old.version = 7
	old.state.items.erase(Quest.REWARD_ITEM)
	old.state.equipment.charm = ""
	old.state.tracked_quest = "briarwood_patrol"
	old.state.moonlight.erase("adventure")
	old.player.health = 6
	var upgraded: Dictionary = game.saves.upgrade(old)
	check(game.saves.validate(upgraded),"A real version-seven item roster and completed vault migrate safely")
	check(not Quest.entry(upgraded.state.moonlight).objectives.any(func(o): return o.done),"Version-seven exploration never prechecks the new quest")
	var bad := upgraded.duplicate(true)
	bad.state.moonlight.adventure.rewarded = true
	check(not game.saves.validate(bad),"A completion flag without its unique reward is rejected")
	var progress := Moon.fresh_progress()
	progress.vault_claimed = true
	progress.defeated = ["vault_keeper"]
	progress.winch = false
	Quest.ensure(progress)
	check(not Quest.note_visit(progress,Moon.PASSAGE) and not Quest.record(progress,"captain") and not Quest.entry(progress).objectives.any(func(o): return o.done),"Exploration and kills before acceptance grant no quest objectives")
	check(progress.winch,"An older completed vault remains physically accessible without prechecking its quest")
	# Version eight stored inferred checks; migrate those once without touching loot.
	var legacy: Dictionary = game.make_save_document().duplicate(true)
	historical_gear(legacy)
	legacy.version = 8
	legacy.state.equipment.charm = ""
	legacy.state.items[Quest.REWARD_ITEM] = 0
	legacy.state.moonlight.adventure.erase("steps")
	legacy.state.moonlight.adventure.rewarded = false
	legacy.state.moonlight.adventure.service_open = true
	legacy.state.moonlight.forest_shortcut = true
	var repaired: Dictionary = game.saves.upgrade(legacy)
	check(game.saves.validate(repaired),"Version-eight journeys with retired shortcut flags still migrate")
	check(repaired.state.moonlight.adventure.accepted and repaired.state.moonlight.adventure.steps.is_empty() and not Quest.entry(repaired.state.moonlight).objectives.slice(1).any(func(o): return o.done),"An accepted version-eight quest clears its historical checks on migration")
	check(repaired.state.moonlight.vault_claimed and repaired.state.moonlight.adventure.passage_cache,"Checklist repair preserves previous loot and cache claims")
	legacy = game.make_save_document().duplicate(true)
	historical_gear(legacy)
	legacy.version = 8
	legacy.state.moonlight.adventure.erase("steps")
	repaired = game.saves.upgrade(legacy)
	check(game.saves.validate(repaired) and Quest.entry(repaired.state.moonlight).objectives.all(func(o): return o.done),"Already rewarded version-eight quests remain complete and keep their unique charm")
	var permanent: Dictionary = game.state.moonlight.adventure.duplicate(true)
	for room in Moon.ROOM_ENEMIES:
		game.state.moonlight.respawn_at[room] = 0
		Moon.refresh_encounter(game.state.moonlight,room,1)
	check(game.state.moonlight.adventure==permanent,"Timed guard resets preserve earned quest objectives and cache claims")
	print("MOONLIGHT ADVENTURE CHECKS ",checks-failures.size(),"/",checks," FAILURES ",failures)
	game.queue_free()
	await ticks(3)
	quit(0 if failures.is_empty() else 1)
