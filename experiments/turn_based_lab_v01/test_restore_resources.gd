extends SceneTree
const ROOT := "res://experiments/turn_based_lab_v01/"
var arena: Node2D
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
 checks+=1
 if not ok:
  failures.append(message)
  push_error(message)
func tick() -> void:
 await process_frame
 await process_frame
func click(button: Button) -> void:
 var at := button.get_global_rect().get_center()
 var motion := InputEventMouseMotion.new()
 motion.position = at
 root.push_input(motion,true)
 for i in 3: await process_frame
 for down in [true,false]:
  var event := InputEventMouseButton.new()
  event.button_index = MOUSE_BUTTON_LEFT
  event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
  event.position = at
  event.global_position = at
  event.pressed = down
  root.push_input(event,true)
  for i in 3: await process_frame
func photograph() -> void:
 if DisplayServer.get_name()=="headless": return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_restore_resources.png")
func run() -> void:
 arena = load(ROOT+"arena.tscn").instantiate()
 root.add_child(arena)
 arena.set_sound(false)
 await tick()
 check(arena.ui.restore_button.visible and not arena.ui.restore_button.disabled,"Restore button is visible and available when choosing a command")
 check(not arena.ui.restore_button.get_global_rect().intersects(arena.ui.settings_button.get_global_rect()),"Restore button leaves the options button clear")
 arena.model.party[0].hp = 5
 arena.model.party[0].mp = 0
 arena.model.party[1].hp = 0
 arena.model.party[1].mp = 2
 arena.model.enemies[1].hp = 11
 arena.model.items.potion = 1
 arena.refresh()
 var enemies: Array = arena.model.enemies.duplicate(true)
 var items: Dictionary = arena.model.items.duplicate()
 var round_before: int = arena.model.round_number
 var token_before: int = arena.battle_token
 await click(arena.ui.restore_button)
 check(arena.model.party.all(func(h): return h.hp==h.max_hp and h.mp==h.max_mp),"Clicking restores HP and MP for standing and fallen party members")
 check(arena.model.enemies==enemies and arena.model.items==items,"Restoring never heals enemies or replenishes consumables")
 check(arena.model.round_number==round_before and arena.model.commands.is_empty() and arena.battle_token==token_before,"Restoring does not spend a turn or restart the fight")
 for hero in arena.model.party:
  var card: Dictionary = arena.ui.cards[hero.id]
  check(card.hp.value==hero.max_hp and card.mp.value==hero.max_mp,"Both HUD resource bars update")
  check(arena.figures[hero.id].body.modulate.a>.9,"Revived character immediately stops showing its fallen appearance")
 await photograph()
 # Reviving a hero whose slot was already skipped must not rewind the turn.
 arena.model.party[0].hp = 0
 arena.current_hero = "bramble"
 arena.model.party_turn_index = 0
 arena.choose_action("revive")
 check(arena.menu_mode=="target" and arena.pending_action=="revive","An unconfirmed revival target is open")
 check(arena.restore_party_resources(),"Resources can be restored before confirming a target")
 check(arena.current_hero=="bramble" and arena.model.next_hero()=="bramble" and arena.model.party_turn_index==1,"Restoring a skipped ally preserves the active hero's turn")
 check(arena.menu_mode=="command" and arena.pending_action.is_empty(),"Restoring clears now-invalid unconfirmed revival targets")
 # Disabled UI and controller API both reject changes during an action.
 arena.choose_action("defend")
 arena.model.party[0].mp = 1
 check(arena.input_locked and arena.ui.restore_button.disabled,"The button disables while an action plays")
 check(not arena.restore_party_resources() and arena.model.party[0].mp==1,"Programmatic restore cannot bypass the action lock")
 arena.reset_battle("patrol")
 check(arena.play_entry(),"Encounter entry starts normally")
 arena.model.party[0].mp = 1
 check(not arena.restore_party_resources() and arena.model.party[0].mp==1,"Resources cannot be changed during the versus reveal")
 arena.reset_battle("patrol")
 for phase in ["victory","defeat"]:
  arena.model.phase = phase
  arena.ui.render()
  check(arena.ui.restore_button.disabled and not arena.restore_party_resources(),"Finished battles cannot be reopened by a refill")
 # The shared prototype HUD also supports the actual journey request model.
 var request := {"title":"Journey refill test","party":arena.model.party.duplicate(true),"enemies":arena.model.enemies.duplicate(true),"items":arena.model.items.duplicate(true)}
 arena.queue_free()
 await tick()
 arena = load(ROOT+"arena.tscn").instantiate()
 arena.journey_request = request
 root.add_child(arena)
 arena.set_sound(false)
 await tick()
 arena.model.party[0].hp = 1
 arena.model.party[0].mp = 0
 check(arena.ui.restore_button.visible and arena.restore_party_resources() and arena.model.party[0].hp==arena.model.party[0].max_hp and arena.model.party[0].mp==arena.model.party[0].max_mp,"The same button works in prototype journey battles")
 arena.queue_free()
 await tick()
 print("RESTORE RESOURCES "+str(checks-failures.size())+"/"+str(checks)+" "+str(failures))
 quit(0 if failures.is_empty() else 1)
