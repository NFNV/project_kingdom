extends SceneTree
## Exercise the production bridge with real world actors, inventory and saves.
const Moon := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_forest.gd")
const Party := preload("res://experiments/anime_hub_demo_v07/tools/turn_party.gd")
const SLOT := "/tmp/kingdom-turn-journey-test.json"
var game: Node2D
var checks := 0
var failures: Array[String] = []
var captures := false
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
 checks+=1
 if not ok:
  failures.append(label)
  push_error(label)
func ticks(count := 2) -> void:
 for i in count: await process_frame
func enter(zone: String) -> void:
 game._load_zone(zone,"start")
 game.dialogue_left = 0
 game.talk_panel.hide()
 for dog in game.dogs: dog.process_mode = Node.PROCESS_MODE_DISABLED
 game.player.stop_motion()
 game.turn_battles.cooldown = 0
func shot(label: String) -> void:
 await entry_finished()
 if not captures: return
 await ticks(4)
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_turn_journey_"+label+".png")
func entry_finished() -> void:
 for i in 400:
  if not is_instance_valid(game.turn_battles.battle) or not game.turn_battles.battle.entering: return
  await process_frame
 check(false,"Encounter reveal completes before battle commands")
func resolve_win() -> void:
 await entry_finished()
 var arena: Node2D = game.turn_battles.battle
 # Keep one target at 1 HP and resolve a genuine finishing command.
 for enemy in arena.model.enemies: enemy.hp = 0
 arena.model.enemies[0].hp = 1
 arena.model.phase = "planning"
 arena.model.side_turn = "party"
 arena.model.party_turn_index = 0
 var hero: String = arena.model.next_hero()
 check(arena.model.submit_action(hero,"attack",arena.model.enemies[0].id),"Victory accepts a real targeted command")
 var event: Dictionary = arena.model.resolve_next()
 check(event.outcome=="victory","Finishing impact produces victory")
 arena.input_locked = false
 arena.refresh()
 arena.return_to_journey()
 await ticks()
func run() -> void:
 captures = "--capture-journey" in OS.get_cmdline_user_args()
 game = load("res://experiments/anime_hub_demo_v07/demo.tscn").instantiate()
 game.save_path = SLOT
 root.add_child(game)
 game.autosave_enabled = false
 game.auto_clock = false
 game.audio.set_muted(false,false)
 await ticks()
 if captures: root.size = Vector2i(1600,900)
 check(game.turn_based_enabled,"Turn-based combat is enabled in the shipped main scene")
 check(not game.turn_battles.can_start(),"Town residents never trigger battle")
 check(not game.player.can_fight(),"World sword and spell damage cannot run beside JRPG combat")
 check(is_instance_valid(game.player.dodge_art) and is_instance_valid(game.player.shield),"World character finishes initializing its inherited movement rig")
 game.player.combat_left = 10
 game.player.shield.sync_pose()
 check(not game.player.shield.visible,"Legacy combat timers cannot restore the removed journey shield")
 game.player.combat_left = 0
 enter("wilds")
 var bridge: Node = game.turn_battles
 var bandit: Node2D = game.dogs[0]
 game.player.position = bandit.position+Vector2(30,0)
 var before: Vector2 = game.player.position
 # Use the actual proximity-trigger path, rather than calling begin directly.
 bandit.process_mode = Node.PROCESS_MODE_INHERIT
 for i in 10:
  await physics_frame
  if bridge.busy: break
 before = game.player.position
 await ticks()
 check(bridge.busy and is_instance_valid(bridge.battle),"Visible hostile contact opens a real encounter")
 if not bridge.busy:
  finish()
  return
 check(game.paused and not game.zone_root.visible and game.zone_root.process_mode==Node.PROCESS_MODE_DISABLED,"World and enemy processing freeze during battle")
 check(not game.save_game() and not game.load_game(),"No mid-battle save or load can duplicate resources")
 game._load_zone("town","start")
 check(game.zone=="wilds","World exits cannot interrupt an encounter")
 check(bridge.battle.journey_mode and bridge.battle.environment_id=="briarwood","Production battle uses the shared polished scene and local scenery")
 check(bridge.battle.model.enemies.size()==3,"One visible Briarwood patrol becomes one three-enemy encounter")
 var world_ids: Array = bridge.actors.map(func(a): return a.resident_id)
 check(bridge.battle.model.enemies.all(func(e): return e.world_id in world_ids),"Enemy identity stays linked to the actual patrol")
 check(game.state.turn_party.provisioned and game.state.count("healing_draught")==3,"First encounter supplies enter the real bag once")
 check(bridge.battle.environment.fireflies.night_weight==game.Mill.night_weight(game.clock),"Outdoor battle fireflies follow the journey time of day")
 check(bridge.battle.model.party[0].art==game.state.appearance.species,"The chosen hero species leads the party")
 var arena: Node2D = bridge.battle
 await entry_finished()
 arena.speed = 4
 arena.choose_action("dart")
 check(arena.menu_mode=="target","A spell still asks which visible opponent to target")
 arena.pick_target("center")
 for i in 900:
  await process_frame
  if not arena.input_locked: break
 check(arena.model.party[0].mp==15 and arena.current_hero=="bramble","Selected magic executes immediately before the next ally chooses")
 check(arena.model.enemies[1].hp<arena.model.enemies[1].max_hp,"The chosen world enemy receives the spell")
 await shot("briarwood")
 arena.model.party[0].hp = 31
 arena.model.items.potion-=1
 await resolve_win()
 check(not bridge.busy and not game.paused and game.zone_root.visible and game.camera.enabled,"Continue restores world, input and camera")
 check(game.player.position.is_equal_approx(before),"Victory returns to the exact encounter position")
 check(game.state.turn_party.members.aster.hp==31 and game.state.turn_party.members.aster.mp==15,"Exact HP and MP carry out of battle")
 check(game.state.count("healing_draught")==2,"Battle items consume actual inventory")
 check(world_ids.all(func(id): return id in game.state.forest_defeated and game.state.pending_loot.has(id)),"Victory preserves existing badge and quest loot hooks")
 var coins: int = game.state.coins
 bridge.finish("victory")
 check(game.state.coins==coins and game.state.count("healing_draught")==2,"A repeated completion cannot grant rewards or spend supplies twice")
 check(bridge.cooldown>0 and not bridge.can_start(),"Returning from battle has a contact grace period")
 check(game.save_game(),"A production victory saves through the normal save entry point")
 var saved_party: Dictionary = game.state.turn_party.duplicate(true)
 check(game.load_game(),"A production victory loads through the normal save entry point")
 check(game.state.turn_party==saved_party,"Party snapshots are identical after JSON save/load normalization")
 check(game.state.turn_party.members.aster.hp==31 and game.state.turn_party.members.aster.mp==15,"Save/load preserves exact resource values")
 var doc: Dictionary = game.make_save_document()
 check(game.saves.validate(doc),"Current save passes strict inventory and quest validation")
 var old := doc.duplicate(true)
 old.version = 9
 old.state.erase("turn_party")
 old.state.items.erase("revival_leaf")
 var migrated: Dictionary = game.saves.upgrade(old)
 check(not migrated.is_empty() and game.saves.validate(migrated),"Version 9 saves migrate without losing existing quest or inventory state")
 check(migrated.state.coins==doc.state.coins and migrated.state.forest_defeated==doc.state.forest_defeated,"Migration preserves existing rewards and defeated encounters")
 var legacy := {"format":"project_kingdom","version":1,"state":{"coins":23,"delivery_stage":2,"clock":2.25,"discoveries":["old_elm"],"district_places":[],"forest_defeated":["wild_dog_0_0","wild_dog_0_1","wild_dog_0_2"],"forest_recoveries":1,"loot":{},"items":{"bread":1,"tea":0,"honey":0,"bandit_badge":0,"travel_sword":0,"warden_charm":0},"equipment":{"weapon":"travel_sword","charm":"warden_charm"},"quest":{"accepted":true,"rewarded":true}},"player":{"zone":"town","position":[840,905],"health":4,"facing":[.7071,.7071],"skill_cooldown":2.0}}
 check(game.saves.validate(game.saves.upgrade(legacy)),"The original version 1 save still upgrades to the persistent JRPG party")
 for version in range(2,10):
  var previous := doc.duplicate(true)
  previous.version = version
  previous.state.erase("turn_party")
  previous.state.items.erase("revival_leaf")
  if version<=8:
   previous.state.moonlight.erase("adventure")
   previous.state.items.erase(game.state.MoonQuest.REWARD_ITEM)
  if version<=7: previous.state.erase("moonlight")
  if version<=6: previous.state.erase("lighthouse_stage")
  if version<=5: previous.player.health = 5
  if version<=4:
   previous.state.erase("stoneback_stage")
   previous.state.items.erase("ivykeep_seal")
  if version<=3:
   previous.state.items.erase("healing_draught")
   previous.state.items.erase("wind_tonic")
  if version==2:
   previous.state.items.erase("trail_shield")
   previous.state.items.erase("ironleaf_shield")
   previous.state.equipment.erase("shield")
  var upgraded: Dictionary = game.saves.upgrade(previous)
  check(not upgraded.is_empty() and game.saves.validate(upgraded),"Legacy migration preserves a valid journey: version "+str(version))
 for mutation in ["negative","overflow","fractional","missing","both_dead","marker"]:
  var broken := doc.duplicate(true)
  match mutation:
   "negative": broken.state.turn_party.members.aster.hp = -1
   "overflow": broken.state.turn_party.members.bramble.mp = 19
   "fractional": broken.state.turn_party.members.aster.hp = 1.5
   "missing": broken.state.turn_party.members.erase("bramble")
   "both_dead":
    broken.state.turn_party.members.aster.hp = 0
    broken.state.turn_party.members.bramble.hp = 0
   "marker": broken.state.turn_party.world_health = 6 if broken.player.health!=6 else 1
  check(not game.saves.validate(broken),"Invalid party state rejected: "+mutation)
 # Exercise every dungeon composition and the existing five-minute respawn rule.
 game.state.accept_moonlight_quest()
 for zone in [Moon.FOREST,Moon.PASSAGE,Moon.CISTERN,Moon.CHAPEL]:
  enter(zone)
  Party.rest(game.state)
  var selected: Node2D = game.dogs[0]
  var position_before: Vector2 = game.player.position
  check(bridge.begin_encounter(selected),"Dungeon encounter starts: "+zone)
  if not bridge.busy: continue
  var ids: Array = bridge.actors.map(func(a): return a.resident_id)
  check(bridge.battle.environment_id=={Moon.FOREST:"forest",Moon.PASSAGE:"corridor",Moon.CISTERN:"undercroft",Moon.CHAPEL:"chapel"}[zone],"Local battle scenery matches "+zone)
  check(bridge.battle.model.party.all(func(h): return ("armour_break" if h.id=="aster" else "rally") in h.spells and h.has("magic_defence")),"Journey encounters use the shared tactical movesets and stats")
  check(bridge.battle.model.enemies.all(func(e): return e.has("affinities") and e.has("statuses") and e.magic_defence>0),"World enemies receive elemental roles and temporary battle state")
  await shot(zone)
  if zone==Moon.CHAPEL:
   check(bridge.battle.model.enemies.any(func(e): return e.art=="blackthorn_captain"),"Root Chapel includes its actual boss")
  if zone==Moon.CISTERN:
   check(bridge.battle.figures.values().all(func(f): return bridge.battle.environment.source_point(f.home).x>2120),"Undercroft homes and direct melee paths stay beside the pool on dry stone")
  await resolve_win()
  check(ids.all(func(id): return id in game.state.moonlight.defeated),"Dungeon victory records only the encountered group")
  check(game.player.position.is_equal_approx(position_before),"Dungeon return keeps local position")
  if zone in [Moon.PASSAGE,Moon.CISTERN]:
   check(game.state.moonlight.respawn_at.get(zone,0)>Time.get_unix_time_from_system(),"Room clear keeps the existing timed repopulation")
  if zone==Moon.CHAPEL:
   check("captain" in game.state.MoonQuest.data(game.state.moonlight).steps,"Boss victory advances the adventure quest")
 # Real equipment affects the party member and the spell calculation.
 var equipment_before := Party.battle_stats(game.state)
 game.state.add_item("swift_charm")
 game.state.equip_item("swift_charm","charm")
 var equipped := Party.battle_stats(game.state)
 check(equipped.magic_bonus==equipment_before.magic_bonus+3,"Windfeather charm retains a useful turn-based magic upgrade")
 game.state.unequip_item("charm")
 var primary_before: String = Party.primary(game.state.appearance)
 var stats_before := Party.battle_stats(game.state)
 game.state.appearance.species = "dog"
 Party.sync(game.state)
 check(bridge.party_members(preload("res://experiments/turn_based_lab_v01/battle.gd").new())[0].id=="bramble","A dog protagonist leads the integrated party")
 game.state.appearance.species = "cat" if primary_before=="aster" else "dog"
 Party.sync(game.state)
 check(Party.battle_stats(game.state).max_hp==stats_before.max_hp,"Switching species retains the correct health capacity")
 # A defeat spends supplies but neither rewards enemies nor erases quest progress.
 enter(Moon.PASSAGE)
 Party.rest(game.state)
 var defeated_before: Array = game.state.moonlight.defeated.duplicate()
 var checkpoint: String = game.state.moonlight.checkpoint
 if game.dogs.is_empty():
  game.state.moonlight.respawn_at[Moon.PASSAGE] = Time.get_unix_time_from_system()-1
  enter(Moon.PASSAGE)
 check(bridge.begin_encounter(game.dogs[0]),"A new encounter starts after room respawn")
 var supply_before: int = game.state.count("wind_tonic")
 bridge.battle.model.items.ether-=1
 for member in bridge.battle.model.party: member.hp = 0
 bridge.battle.model.phase = "defeat"
 bridge.finish("defeat")
 check(game.zone==checkpoint and not game.paused and not bridge.busy,"Defeat returns to the established safe checkpoint")
 check(game.state.turn_party.members.values().all(func(m): return m.hp==m.max_hp and m.mp==18),"Checkpoint recovery restores both members")
 check(game.state.count("wind_tonic")==supply_before-1,"Defeat retains spent supplies")
 check(not game.state.moonlight.defeated.any(func(id): return id not in defeated_before),"Defeat grants no enemy kills or rewards")
 check(game.saves.validate(game.make_save_document()),"Defeat recovery produces a valid save")
 # Visit the real linked overworld: hub processing is disabled during this path.
 enter("town")
 game.state.accept_stoneback_quest()
 game.overworld_travel = game.OverworldTravel.new()
 game.overworld_travel.hub = game
 game.add_child(game.overworld_travel)
 await game.overworld_travel.begin("town")
 var world: Node2D = game.overworld_travel.overworld
 bridge.cooldown = 0
 var map_position: Vector2 = world.player
 world.enter_ivykeep()
 check(bridge.busy and bridge.battle.environment_id=="ivykeep","Linked Ivykeep uses turn-based Stoneback, not the old action arena")
 check(world.process_mode==Node.PROCESS_MODE_DISABLED and not world.visible,"Overworld freezes and hides behind the battle")
 await ticks()
 check(game.audio.paused,"Overworld music stays suspended behind Stoneback's battle music")
 await shot("ivykeep")
 check(bridge.battle.model.enemy_action(bridge.battle.model.enemies[0])=="charge","Stoneback announces a readable party-wide attack")
 await resolve_win()
 check(world.visible and world.process_mode!=Node.PROCESS_MODE_DISABLED and world.player==map_position,"Stoneback returns to the same live overworld position")
 check(game.state.stoneback_stage==game.state.StonebackStage.RETURN and game.state.count("ivykeep_seal")==1,"Stoneback victory recovers the quest seal exactly once")
 check(game.overworld_travel.save_checkpoint(),"Overworld battle state saves at the existing regional checkpoint")
 await game.overworld_travel.return_to_town()
 check(game.process_mode!=Node.PROCESS_MODE_DISABLED and game.visible,"World return restores the main journey after a battle")
 Party.rest(game.state)
 game.state.turn_party.members.aster.hp = 20
 game.state.turn_party.members.bramble.mp = 7
 game.state.turn_party.world_health = game.state.health
 check(game.use_item("healing_draught"),"Existing satchel can restore party HP")
 game.ui.satchel.selected = "wind_tonic"
 game.ui.satchel.refresh()
 check(not game.ui.satchel.primary_button.disabled,"The satchel enables MP recovery even when HP is full")
 check(game.use_item("wind_tonic") and game.state.turn_party.members.bramble.mp==15,"Field tonic targets the ally who needs MP")
 Party.rest(game.state)
 check(game.state.turn_party.members.values().all(func(m): return m.hp==m.max_hp and m.mp==18),"Rest refills the entire persistent party")
 finish()
func finish() -> void:
 var report := {"checks":checks,"passed":checks-failures.size(),"failures":failures}
 FileAccess.open("/tmp/kingdom_turn_journey_results.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print(JSON.stringify(report))
 game.queue_free()
 await process_frame
 quit(0 if failures.is_empty() else 1)
