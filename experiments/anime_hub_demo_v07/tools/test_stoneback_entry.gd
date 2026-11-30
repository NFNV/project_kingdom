extends SceneTree
## Exercise the player's F-key path, including requests rejected during grace.
var game: Node2D
var world: Node2D
var checks := 0
var failures: Array[String] = []

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures.append(label)
  push_error(label)

func ticks(count := 3) -> void:
 for i in count: await process_frame

func press_f() -> void:
 for pressed in [true,false]:
  var event := InputEventKey.new()
  event.physical_keycode = KEY_F
  event.pressed = pressed
  Input.parse_input_event(event)
  await ticks()

func await_entry() -> void:
 for i in 400:
  if not game.turn_battles.battle.entering: return
  await process_frame
 check(false,"Stoneback versus introduction finishes")

func run() -> void:
 game = load("res://experiments/anime_hub_demo_v07/demo.tscn").instantiate()
 game.save_path = "/tmp/kingdom-stoneback-entry-test.json"
 root.add_child(game)
 game.autosave_enabled = false
 game.auto_clock = false
 await ticks()
 game.state.accept_stoneback_quest()
 game.overworld_travel = game.OverworldTravel.new()
 game.overworld_travel.hub = game
 game.add_child(game.overworld_travel)
 await game.overworld_travel.begin("town")
 world = game.overworld_travel.overworld
 world.automated = true
 world.player = world.Stoneback.SITE+Vector2(0,12)
 world.update_camera()
 var position_before: Vector2 = world.player
 var bridge: Node = game.turn_battles
 bridge.cooldown = 10
 await press_f()
 check(not bridge.busy and not is_instance_valid(bridge.battle),"Contact grace rejects F without opening a battle")
 check(not world.transitioning and world.visible and world.can_process(),"Rejected F leaves the overworld responsive")
 bridge.cooldown = 0
 await press_f()
 check(bridge.busy and is_instance_valid(bridge.battle),"F near Stoneback opens the turn-based battle")
 if not bridge.busy:
  await finish()
  return
 var arena: Node2D = bridge.battle
 check(arena.environment_id=="ivykeep" and arena.model.enemies.size()==1 and arena.model.enemies[0].art=="stoneback","Ivykeep contains the actual Stoneback boss")
 check(world.transitioning and not world.visible and world.process_mode==Node.PROCESS_MODE_DISABLED,"Accepted battle freezes the overworld behind the arena")
 await await_entry()
 check(not arena.input_locked and arena.current_hero!="","Commands become available after the versus screen")
 var hp_before: int = arena.model.enemies[0].hp
 arena.speed = 4
 arena.choose_action("attack")
 arena.pick_target("center")
 for i in 500:
  await process_frame
  if not arena.input_locked: break
 check(arena.model.enemies[0].hp<hp_before,"A selected sword attack damages Stoneback")
 check(arena.current_hero=="bramble","The next party member can act immediately")
 # Return through real defeat and victory paths, checking both unlock input.
 for member in arena.model.party: member.hp = 0
 arena.model.phase = "defeat"
 bridge.finish("defeat")
 await ticks()
 check(not bridge.busy and not world.transitioning and world.visible and world.can_process(),"Defeat restores a responsive overworld")
 check(world.player==position_before,"Defeat returns to the original overworld position")
 check(game.state.count("ivykeep_seal")==0,"Defeat does not award the quest seal")
 await press_f()
 check(not bridge.busy and not world.transitioning,"F during the post-battle grace period cannot freeze the world")
 bridge.cooldown = 0
 await press_f()
 check(bridge.busy,"Stoneback can be challenged again with F")
 if not bridge.busy:
  await finish()
  return
 await await_entry()
 arena = bridge.battle
 arena.model.enemies[0].hp = 1
 var actor: String = arena.model.next_hero()
 check(arena.model.submit_action(actor,"attack","center"),"A real finishing attack is accepted")
 var event: Dictionary = arena.model.resolve_next()
 check(event.outcome=="victory","The finishing impact defeats Stoneback")
 arena.input_locked = false
 arena.refresh()
 arena.return_to_journey()
 await ticks()
 check(not bridge.busy and not world.transitioning and world.visible and world.can_process(),"Victory restores a responsive overworld")
 check(game.state.stoneback_stage==game.state.StonebackStage.RETURN and game.state.count("ivykeep_seal")==1,"Victory grants the existing quest seal exactly once")
 check(world.player==position_before and world.boss.phase=="idle","Victory preserves position and resets the overworld guardian")
 check(game.overworld_travel.save_checkpoint(),"Stoneback's result saves through the journey checkpoint")
 await game.overworld_travel.return_to_town()
 check(game.visible and game.can_process(),"The journey remains usable after returning to town")
 await finish()

func finish() -> void:
 var report := {"checks":checks,"passed":checks-failures.size(),"failures":failures}
 FileAccess.open("/tmp/kingdom_stoneback_entry_results.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print(JSON.stringify(report))
 game.queue_free()
 await process_frame
 quit(0 if failures.is_empty() else 1)
