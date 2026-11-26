extends SceneTree
## Exercise real choreography, impact timing and reuse of the original art.
var arena: Node2D
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, words: String) -> void:
 checks+=1
 if not ok:
  failures.append(words)
  push_error(words)
func until(condition: Callable) -> void:
 for i in 900:
  await process_frame
  if condition.call(): return
 check(false,"Timed out waiting for an animation stage")
func snap(name: String) -> void:
 if DisplayServer.get_name()=="headless": return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_turn_polish_"+name+".png")
func run() -> void:
 arena = load("res://experiments/turn_based_lab_v01/arena.tscn").instantiate()
 root.add_child(arena)
 arena.set_sound(false)
 await process_frame
 for hero in ["aster","bramble"]:
  for action in ["attack","dart" if hero=="aster" else "fire"]:
   arena.reset_battle("patrol")
   if hero=="bramble":
    arena.speed = 30
    arena.choose_action("defend")
    await until(func(): return not arena.input_locked)
   arena.speed = 1
   var figure: Node2D = arena.figures[hero]
   var target: Node2D = arena.figures.center
   var hp: int = target.member.hp
   var mp: int = figure.member.mp
   var label: String = hero+"_"+action
   arena.choose_action(action)
   arena.pick_target("center")
   await until(func(): return figure.stage=="windup" and figure.action_time>figure.choreography.approach+figure.choreography.windup*.4)
   check(target.member.hp==hp and figure.member.mp==mp,label+" waits for visual contact before changing HP/MP")
   check(figure.combat.visible and not figure.motion.visible,label+" uses the original painted action poses")
   check(figure.body.scale==Vector2.ONE,label+" keeps a fixed body scale")
   var lowest := -INF
   for foot in figure.pose_contacts(): lowest = maxf(lowest,(figure.body.transform*foot.point).y)
   check(absf(lowest)<.01,label+" keeps the sole on the ground during anticipation")
   if action=="attack":
    check(figure.position.distance_to(target.home)<130 and figure.position.distance_to(figure.home)>120,label+" approaches the chosen enemy, within sword reach")
    check(figure.heading.dot((target.home-figure.home).normalized())>.99,label+" faces the selected opponent")
    check(not arena.ui.plates.center.panel.visible,label+" clears nameplates away from the close attack")
   else:
    check(figure.position.distance_to(figure.home)<.1,label+" casts from its formation slot")
    check(arena.effects.get_children().any(func(f): return f.mode=="gather"),label+" gathers energy using the existing skill painting")
   await snap(label+"_windup")
   if action!="attack":
    await until(func(): return arena.effects.get_children().any(func(f): return f.mode=="travel"))
    check(target.member.hp==hp and figure.member.mp==mp,label+" projectile launches before damage or MP spending")
    var flight: Node2D = arena.effects.get_children().filter(func(f): return f.mode=="travel")[0]
    check((flight.position+flight.destination).distance_to(target.position-Vector2(0,target.height*.52))<1,label+" projectile is aimed at the selected enemy")
    check(flight.kind==("dart" if hero=="aster" else "blast"),label+" uses its matching spell artwork")
    await snap(label+"_flight")
   await until(func(): return target.member.hp<hp)
   check(arena.input_locked and arena.current_hero==hero,label+" keeps the acting hero in control until recovery finishes")
   check(target.reacting>0 and figure.freeze_left>0,label+" synchronizes recoil with a short impact pause")
   check(figure.member.mp==mp-arena.Battle.ACTIONS[action].cost,label+" spends MP exactly at impact")
   check(arena.ui.cards[hero].mp.value==figure.member.mp and arena.ui.plates.center.hp.value==target.member.hp,label+" updates resource bars at impact")
   await snap(label+"_impact")
   await until(func(): return not arena.input_locked)
   check(figure.position.is_equal_approx(figure.home) and not figure.acting,label+" returns cleanly to its original formation slot")
   check(figure.body.scale==Vector2.ONE and not figure.combat.visible,label+" restores the original idle presentation without resizing")
   check(arena.ui.plates.center.panel.visible,label+" restores enemy nameplates after the action")
   check(arena.current_hero==("bramble" if hero=="aster" else "aster"),label+" preserves the sequential combat handoff")
 # Restart during projectile travel must remove the old drawing and its pending hit.
 arena.reset_battle("patrol")
 arena.choose_action("dart")
 arena.pick_target("center")
 await until(func(): return arena.effects.get_children().any(func(f): return f.mode=="travel"))
 arena.reset_battle("captain")
 for i in 100: await process_frame
 check(arena.model.enemies[1].hp==145 and arena.model.party[0].mp==18 and arena.effects.get_child_count()==0,"Restart cancels the travelling projectile, pending damage and resource spending")
 arena.queue_free()
 await process_frame
 print("BATTLE PRESENTATION ",checks-failures.size(),"/",checks," FAILURES ",failures)
 quit(0 if failures.is_empty() else 1)
