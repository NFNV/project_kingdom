extends SceneTree
## Real entry, input isolation and presentation-only state in the shipped journey.
const ROOT := "res://experiments/turn_based_lab_v01/"
const Moon := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_forest.gd")
var game: Node2D
var arena: Node2D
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
func press(code: Key) -> void:
 for down in [true,false]:
  var event := InputEventKey.new()
  event.keycode = code
  event.physical_keycode = code
  event.pressed = down
  root.push_input(event,true)
  await process_frame
func settle() -> void:
 for i in 400:
  if not arena.entering: return
  await process_frame
 check(false,"Reveal finishes within its bounded duration")
func photograph(label: String) -> void:
 if not captures: return
 arena.entry.elapsed = 1.10
 arena.entry.render_time()
 arena.entry.set_process(false)
 await ticks(3)
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_battle_entry_"+label+".png")
 arena.entry.set_process(true)
func run() -> void:
 captures = "--capture-entry" in OS.get_cmdline_user_args()
 game = load("res://experiments/anime_hub_demo_v07/demo.tscn").instantiate()
 game.save_path = "/tmp/kingdom-battle-entry-test.json"
 root.add_child(game)
 game.autosave_enabled = false
 game.auto_clock = false
 game.audio.set_muted(false,false)
 if captures: root.size = Vector2i(1600,900)
 game._load_zone(Moon.CHAPEL,"start")
 game.dialogue_left = 0
 game.talk_panel.hide()
 for enemy in game.dogs: enemy.process_mode = Node.PROCESS_MODE_DISABLED
 var at: Vector2 = game.player.position
 check(game.turn_battles.begin_encounter(game.dogs[0]),"Real chapel encounter starts the versus reveal")
 arena = game.turn_battles.battle
 var snapshot: Dictionary = game.state.snapshot().duplicate(true)
 var before: Array = arena.model.party.duplicate(true)
 check(arena.entering and arena.input_locked and not arena.ui.visible,"Battle commands remain hidden and locked during entry")
 check(game.paused and game.zone_root.process_mode==Node.PROCESS_MODE_DISABLED,"World stays frozen throughout the intro")
 check(arena.entry.enemies.size()==3 and arena.entry.party.size()==2,"Intro uses the actual boss escorts and party")
 check(arena.entry.portraits.size()==5,"Each participant receives its own clipped close-up")
 check(arena.entry.enemy_band.position.y<arena.entry.party_band.position.y,"Enemies occupy the upper strip and allies the lower strip")
 check(not arena.play_entry(),"A duplicate start cannot stack another overlay")
 arena.choose_action("attack")
 check(arena.model.phase=="planning" and arena.model.commands.is_empty(),"Programmatic action attempts cannot bypass the intro")
 arena.entry.set_process(false)
 arena.entry.elapsed = .1
 arena.entry.render_time()
 await press(KEY_ENTER)
 check(arena.entering and arena.entry.elapsed<.2,"The triggering confirm cannot immediately dismiss the reveal")
 arena.entry.elapsed = 1.1
 arena.entry.render_time()
 check(absf(arena.entry.enemy_band.position.x)<.01 and absf(arena.entry.party_band.position.x)<.01,"Both teams settle before the VS hold")
 check(arena.entry.emblem.modulate.a>.99,"The painted VS emblem is fully visible during the hold")
 check(arena.entry.enemy_band.clip_contents and arena.entry.party_band.clip_contents,"Close-ups stay inside their strips")
 await photograph("chapel")
 arena.entry.set_process(true)
 await press(KEY_F5)
 check(not game.save_game(),"Saving remains blocked during the transition")
 await press(KEY_ENTER)
 await settle()
 check(not arena.entering and not arena.input_locked and arena.ui.visible,"Skip reveals the live battle commands")
 check(arena.model.phase=="planning" and arena.model.commands.is_empty() and arena.current_hero==arena.model.next_hero(),"Skipping does not also submit an attack or advance turns")
 check(arena.model.party==before and game.state.snapshot()==snapshot,"Entry changes neither battle resources nor saved world facts")
 check(game.player.position.is_equal_approx(at),"Entry cannot move the explorer")
 # Finish once through the production Continue path, then cover isolated variants.
 for enemy in arena.model.enemies: enemy.hp = 0
 arena.model.phase = "victory"
 arena.refresh()
 arena.return_to_journey()
 await ticks()
 check(not game.turn_battles.busy and game.zone_root.visible,"Normal Continue still restores the world after an intro")
 game.queue_free()
 await ticks()
 for kind in ["patrol","raiders","stoneback","dog_leader"]:
  var fixture := preload("res://experiments/turn_based_lab_v01/battle.gd").new()
  fixture.setup()
  if kind=="raiders":
   fixture.enemies[0].art = "raider"
   fixture.enemies[0].name = "Briarwood raider"
   fixture.enemies[1].art = "mauler"
   fixture.enemies[1].name = "Briarwood mauler"
   fixture.enemies.remove_at(2)
  if kind=="stoneback":
   fixture.enemies.assign([fixture.fighter("center","Stoneback","enemy","stoneback",135,0,15,5,8,[])])
  if kind=="dog_leader":
   fixture.party.reverse()
   fixture.party[0].name = "Amber"
   fixture.party[0].appearance = {"name":"Amber","species":"dog","coat":1,"markings":1,"eyes":1,"scarf":1}
   fixture.party[1].hp = 0
  arena = load(ROOT+"arena.tscn").instantiate()
  arena.journey_request = {"title":"Ivykeep Ruins" if kind=="stoneback" else "Moonlight Forest","party":fixture.party,"enemies":fixture.enemies,"items":fixture.items}
  if kind=="stoneback": arena.environment_id = "ivykeep"
  root.add_child(arena)
  arena.set_sound(false)
  var saved_party: Array = arena.model.party.duplicate(true)
  var saved_enemies: Array = arena.model.enemies.duplicate(true)
  check(arena.play_entry(),"Shared reveal supports "+kind)
  check(arena.entry.portraits.size()==arena.model.party.size()+arena.model.enemies.size(),"Portrait count matches "+kind)
  if kind=="dog_leader":
   check(arena.entry.party[0].appearance.name=="Amber","Custom dog appearance and party order carry into the close-up")
   check(arena.model.party[1].hp==0,"Showing a fallen ally never revives the real party member")
  await photograph(kind)
  if kind=="patrol":
   await settle()
   check(not arena.entering and arena.ui.visible,"Normal playback finishes automatically without input")
  elif kind=="raiders":
   arena.entry.elapsed = 1
   var click := InputEventMouseButton.new()
   click.button_index = MOUSE_BUTTON_LEFT
   click.position = Vector2(900,500)
   click.pressed = true
   root.push_input(click,true)
   await settle()
   check(arena.model.commands.is_empty(),"Click-to-skip cannot hit a hidden battle target")
  elif kind=="stoneback":
   arena.entry.elapsed = 1
   var confirm := InputEventJoypadButton.new()
   confirm.button_index = JOY_BUTTON_A
   confirm.pressed = true
   root.push_input(confirm,true)
   await settle()
   check(arena.model.commands.is_empty(),"DualSense Cross skips without confirming a battle command")
  else:
   var old_token: int = arena.battle_token
   arena.reset_battle()
   arena.finish_entry(old_token)
   check(not arena.entering and arena.entry==null and arena.ui.visible and not arena.input_locked,"Reset cancels entry and stale completion callbacks safely")
  if kind!="dog_leader":
   check(arena.model.party==saved_party and arena.model.enemies==saved_enemies,"Intro preserves all combatant state: "+kind)
  arena.queue_free()
  await ticks()
 var report := {"checks":checks,"passed":checks-failures.size(),"failures":failures}
 FileAccess.open("/tmp/kingdom_battle_entry_results.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print("BATTLE ENTRY "+JSON.stringify(report))
 quit(0 if failures.is_empty() else 1)
