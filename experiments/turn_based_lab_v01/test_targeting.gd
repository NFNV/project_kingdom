extends SceneTree
## Exercise real GUI mouse hit-testing and key events, rather than emitting signals.
var arena: Node2D
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, words: String) -> void:
 checks+=1
 if not ok:
  failures.append(words)
  push_error(words)
func ticks(n := 3) -> void:
 for i in n: await process_frame
func mouse(at: Vector2) -> void:
 var motion := InputEventMouseMotion.new()
 motion.position = at
 root.push_input(motion,true)
 await ticks()
 var event := InputEventMouseButton.new()
 event.button_index = MOUSE_BUTTON_LEFT
 event.position = at
 event.global_position = at
 event.pressed = true
 root.push_input(event,true)
 await ticks()
 event.pressed = false
 root.push_input(event,true)
 await ticks()
func click(control: Control) -> void:
 await mouse(control.get_global_rect().get_center())
func key(code: Key) -> void:
 var event := InputEventKey.new()
 event.keycode = code
 event.pressed = true
 Input.parse_input_event(event)
 await ticks()
 event.pressed = false
 Input.parse_input_event(event)
 await ticks()
func complete() -> void:
 arena.speed = 50
 for i in 600:
  await process_frame
  if not arena.input_locked: break
 check(not arena.input_locked,"The selected action completes")
 arena.speed = 1
func reset() -> void:
 arena.reset_battle("patrol")
 await ticks()
func run() -> void:
 arena = load("res://experiments/turn_based_lab_v01/arena.tscn").instantiate()
 root.add_child(arena)
 arena.set_sound(false)
 await ticks()
 var ids := ["left","center","right"]
 for i in 3:
  await reset()
  await click(arena.ui.buttons[0])
  check(arena.menu_mode=="target" and arena.model.commands.is_empty(),"Attack waits for an explicit target "+ids[i])
  await click(arena.ui.buttons[i])
  check(arena.input_locked and arena.model.commands[0].target==ids[i],"Mouse target-menu choice immediately starts the exact enemy action "+ids[i])
  await complete()
  check(arena.current_hero=="bramble" and arena.model.enemies[i].hp<arena.model.enemies[i].max_hp,"The selected enemy takes damage before the next hero chooses "+ids[i])
  check(arena.ui.cards.aster.queued.text.contains(arena.model.enemies[i].name),"The completed command displays its chosen enemy "+ids[i])
 for i in 3:
  await reset()
  await click(arena.ui.buttons[1])
  await click(arena.ui.buttons[1])
  check(arena.menu_mode=="target" and arena.model.commands.is_empty(),"Moon dart waits for a target "+ids[i])
  # The plate is below the body, outside the old target hit rectangle.
  await click(arena.ui.plates[ids[i]].panel)
  check(arena.input_locked and arena.model.commands[0].action=="dart" and arena.model.commands[0].target==ids[i],"Clicking an enemy nameplate selects that enemy "+ids[i])
  await complete()
  check(arena.model.party[0].mp==15 and arena.model.enemies[i].hp==arena.model.enemies[i].max_hp-[19,19,26][i],"Moon damage accounts for Magic Defence and the scout's weakness "+ids[i])
 await reset()
 await click(arena.ui.buttons[0])
 var point: Vector2 = arena.figures.right.home+Vector2(0,-90)
 await mouse(arena.to_global(point))
 check(arena.model.commands[0].target=="right","Clicking the enemy drawing selects it directly")
 await reset()
 await click(arena.ui.buttons[1])
 await click(arena.ui.buttons[0])
 check(arena.menu_mode=="target" and arena.current_hero=="aster" and arena.model.commands.is_empty(),"Wind arc no longer skips target confirmation")
 check(arena.ui.buttons[0].text=="All enemies" and arena.figures.values().filter(func(f): return f.is_target).size()==3,"Area magic explicitly previews all enemy targets")
 await click(arena.ui.buttons[1])
 check(arena.menu_mode=="magic" and arena.model.commands.is_empty() and arena.model.party[0].mp==18,"Cancelling area targeting spends no command or MP")
 await click(arena.ui.buttons[0])
 await click(arena.ui.buttons[0])
 check(arena.model.commands[0].target==arena.ALL_ENEMIES and arena.ui.cards.aster.queued.text.contains("All enemies"),"Confirming All enemies records and displays the area target")
 for id in ["aster","bramble"]:
  await reset()
  await click(arena.ui.buttons[2])
  await click(arena.ui.buttons[0])
  check(arena.menu_mode=="target" and not arena.target_buttons.any(func(b): return b.visible and b.get_meta("id") in ids),"Healing items offer allies instead of hostile targets: "+id)
  await click(arena.ui.cards[id].panel)
  check(arena.input_locked and arena.model.commands[0].target==id and arena.model.commands[0].action=="potion","Clicking an ally portrait targets that ally: "+id)
  await complete()
  check(arena.model.items.potion==2 and arena.current_hero=="bramble","The item is consumed before the next hero chooses: "+id)
 await reset()
 await click(arena.ui.buttons[3])
 await complete()
 await click(arena.ui.buttons[1])
 await click(arena.ui.buttons[1])
 check(arena.current_hero=="bramble" and arena.menu_mode=="target","Mend opens ally targeting for the second hero")
 await click(arena.ui.cards.aster.panel)
 check(arena.model.commands[1].target=="aster" and arena.model.commands[1].action=="mend","The second hero's healing spell keeps the chosen ally")
 await reset()
 arena.model.party[0].hp = 0
 arena.current_hero = arena.model.next_hero()
 arena.refresh()
 await ticks()
 await click(arena.ui.buttons[2])
 await click(arena.ui.buttons[2])
 check(arena.ui.cards.aster.target_button.visible and not arena.ui.cards.bramble.target_button.visible,"Revival targeting offers only the fallen ally")
 await click(arena.ui.cards.aster.panel)
 check(arena.model.commands[0].action=="revive" and arena.model.commands[0].target=="aster","Revival can target a fallen ally through its portrait")
 await reset()
 await click(arena.ui.buttons[0])
 await key(KEY_RIGHT)
 check(arena.figures.center.is_target,"Keyboard focus moves the battlefield target indicator")
 await key(KEY_ENTER)
 check(arena.input_locked and arena.model.commands[0].target=="center","Keyboard confirmation immediately executes against the highlighted enemy")
 await reset()
 await click(arena.ui.buttons[0])
 var hover := InputEventMouseMotion.new()
 hover.position = arena.to_global(arena.figures.center.home+Vector2(0,-90))
 root.push_input(hover,true)
 await ticks()
 check(arena.ui.buttons[1].has_focus() and arena.figures.center.is_target,"Hovering an enemy synchronizes the target cursor and menu focus")
 await key(KEY_ENTER)
 check(arena.model.commands[0].target=="center","Confirm after battlefield hover selects the highlighted enemy, not the old menu target")
 await reset()
 arena.choose_action("wind")
 await ticks()
 await key(KEY_RIGHT)
 await key(KEY_ENTER)
 check(arena.menu_mode=="magic" and arena.model.commands.is_empty(),"Keyboard Back remains reachable during all-enemy confirmation")
 await reset()
 arena.model.enemies[0].hp = 0
 await click(arena.ui.buttons[0])
 check(arena.ui.buttons.size()==3 and not arena.target_buttons[0].visible,"Defeated enemies are excluded from both mouse and menu targeting")
 arena.pick_target("left")
 check(arena.model.commands.is_empty() and arena.menu_mode=="target","A stale defeated-enemy target cannot queue an action")
 await click(arena.ui.buttons[1])
 check(arena.model.commands[0].target=="right","Remaining target buttons retain correct enemy bindings")
 await reset()
 await click(arena.ui.buttons[1])
 await click(arena.ui.buttons[1])
 await click(arena.ui.plates.right.panel)
 await complete()
 await click(arena.ui.buttons[3])
 arena.speed = 50
 for i in 500:
  await process_frame
  if not arena.input_locked: break
 check(arena.model.enemies[2].hp==4 and arena.model.enemies[0].hp==38 and arena.model.enemies[1].hp==36,"The resolved spell exploits Moon weakness only on the enemy selected through the mouse UI")
 # Options replace the old toolbar without stealing or cancelling a battle choice.
 await reset()
 await click(arena.ui.buttons[1])
 await click(arena.ui.buttons[1])
 await click(arena.ui.settings_button)
 check(arena.ui.options.visible and arena.ui.environment_picker.has_focus(),"The options button opens the compact settings panel with keyboard focus")
 var previous_speed: float = arena.speed
 await click(arena.ui.speed_button)
 check(arena.speed!=previous_speed,"The hidden-toolbar speed control remains clickable")
 await click(arena.ui.sound_button)
 check(arena.sound_enabled,"Sound remains accessible through the options panel")
 arena.set_sound(false)
 await key(KEY_ESCAPE)
 check(not arena.ui.options.visible and arena.menu_mode=="target" and arena.model.commands.is_empty(),"Escape closes options while preserving the unconfirmed target choice")
 check(arena.ui.buttons[0].has_focus(),"Closing options restores command navigation focus")
 await click(arena.ui.plates.center.panel)
 check(arena.input_locked and arena.model.commands[0].target=="center","Portrait and enemy target controls work after returning from options")
 await complete()
 check(arena.current_hero=="bramble" and arena.model.enemies[1].hp==17,"The preserved choice executes normally after closing options")
 arena.queue_free()
 await ticks()
 print("TURN-BASED TARGETING ",checks-failures.size(),"/",checks," FAILURES ",failures)
 quit(0 if failures.is_empty() else 1)
