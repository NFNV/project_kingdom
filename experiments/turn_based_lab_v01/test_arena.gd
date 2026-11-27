extends SceneTree
const Battle := preload("res://experiments/turn_based_lab_v01/battle.gd")
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, words: String) -> void:
 checks+=1
 if not ok:
  failures.append(words)
  push_error(words)
func settle(model: RefCounted) -> Array:
 var events := []
 for i in 12:
  if model.phase!="resolving": break
  events.append(model.resolve_next())
 return events
func act(model: RefCounted, actor: String, action: String, target := "") -> Array:
 check(model.submit_action(actor,action,target),"Submit "+actor+" "+action)
 return settle(model)
func ticks(count := 3) -> void:
 for i in count: await process_frame
func animated(arena: Node2D) -> void:
 for i in 600:
  await process_frame
  if not arena.input_locked: break
 check(not arena.input_locked,"The confirmed action finishes and returns control")
func run() -> void:
 var m := Battle.new()
 m.setup("patrol",5)
 check(m.party.size()==2 and m.enemies.size()==3,"The arena has two allies and three enemies")
 check(not m.submit_action("left","attack","aster"),"Party input cannot submit enemy actions")
 check(not m.submit_action("bramble","attack","left"),"Party order cannot be bypassed")
 check(not m.submit_action("aster","attack","bramble"),"Sword attacks cannot target allies")
 check(not m.submit_action("aster","mend","aster"),"Unknown spells are rejected")
 check(not m.submit_action("aster","dart","missing"),"Unknown targets are rejected")
 check(m.submit_action("aster","dart","center") and m.phase=="resolving" and m.turn_queue.size()==1,"Confirming the first hero immediately starts that action alone")
 check(not m.submit_action("aster","attack","left") and not m.submit_action("bramble","defend"),"No commands can be submitted during an action")
 var event := m.resolve_next()
 check(event.actor=="aster" and m.enemies[1].hp==17 and m.party[0].mp==15,"First hero's spell deals damage and spends MP before the next menu")
 check(m.phase=="planning" and m.next_hero()=="bramble" and m.round_number==1,"The second hero chooses in the same round after the first action")
 check(m.party.all(func(h): return h.hp==h.max_hp),"Enemies do not interrupt between party members")
 check(not m.submit_action("aster","attack","left"),"An ally cannot act twice in a round")
 var events := act(m,"bramble","defend")
 check(events.map(func(e): return e.actor)==["bramble","left","center","right"],"After the last ally, enemies act one by one in formation order")
 check(m.phase=="planning" and m.round_number==2 and m.commands.is_empty() and m.next_hero()=="aster","The enemy phase returns to the first ally in a fresh round")
 check(m.party[1].defending,"Guard survives the opposing turn until its owner's next action")
 events = act(m,"aster","wind")
 check(events.size()==1 and events[0].targets.size()==3 and m.party[0].mp==11,"Area magic resolves immediately against all living enemies")
 check(m.party[1].defending,"Another ally's action does not expire guard")
 act(m,"bramble","attack","center")
 check(not m.party[1].defending,"Choosing a new action ends the previous guard")
 # Defending after the party turn must protect the enemy during the next party turn.
 m.setup("patrol",6)
 act(m,"aster","attack","left")
 act(m,"bramble","defend")
 check(m.enemies[0].defending,"The Ashen guard raises its shield on its own enemy turn")
 events = act(m,"aster","attack","left")
 check(events[0].targets[0].guarded and events[0].targets[0].amount==3,"Enemy guard halves damage after its heavy armour reduction")
 act(m,"bramble","defend")
 check(not m.enemies[0].defending,"Enemy guard expires when that enemy next acts")
 m.setup("patrol",7)
 m.party[0].mp = 2
 check(not m.submit_action("aster","dart","left"),"Insufficient MP prevents spell selection")
 check(m.submit_action("aster","attack","left"),"Attacks remain available without MP")
 m.setup("patrol",8)
 m.items.potion = 1
 m.party[0].hp = 47
 act(m,"aster","potion","aster")
 check(m.items.potion==0 and m.party[0].hp==48,"An item is consumed immediately and healing respects the HP cap")
 check(not m.available("bramble","potion"),"The next hero sees the updated shared supply")
 m.setup("patrol",9)
 m.party[0].mp = 16
 act(m,"aster","ether","aster")
 check(m.party[0].mp==18 and m.items.ether==1,"MP items restore only the missing MP and are consumed once")
 # Revived allies act only if their place in the party order has not passed.
 m.setup("patrol",10)
 m.party[0].hp = 0
 check(m.next_hero()=="bramble","A fallen first ally is skipped")
 events = act(m,"bramble","revive","aster")
 check(events[0].targets[0].type=="revive" and m.items.revive==0,"Revival restores a fallen ally and consumes one leaf")
 check(events.map(func(e): return e.actor)==["bramble","left","center","right"] and m.round_number==2,"An ally revived after its slot waits until the next round")
 check(m.party[0].hp>0 and m.next_hero()=="aster","The revived ally is available in the next party phase")
 m.setup("patrol",11)
 m.party[1].hp = 0
 act(m,"aster","revive","bramble")
 check(m.next_hero()=="bramble" and m.round_number==1,"An ally revived before its slot can act this round")
 m.setup("patrol",12)
 m.submit_action("aster","dart","left")
 m.party[0].hp = 0
 events = settle(m)
 check(events[0].skipped and m.party[0].mp==18 and m.next_hero()=="bramble","An actor lost before the impact is skipped without spending MP")
 m.setup("patrol",13)
 m.submit_action("aster","dart","left")
 m.enemies[0].hp = 0
 events = settle(m)
 check(events[0].targets[0].id=="center","A stale target falls back to a standing enemy")
 m.setup("patrol",14)
 m.enemies[0].hp = 1
 act(m,"aster","attack","left")
 events = act(m,"bramble","defend")
 check(events.map(func(e): return e.actor)==["bramble","center","right"],"An enemy defeated by the party never receives a turn")
 m.setup("captain",15)
 check(m.enemy_action(m.enemies[1])=="charge","Blackthorn begins with a telegraph")
 m.round_number = 2
 check(m.enemy_action(m.enemies[1])=="cleave" and m.intent(m.enemies[1]).contains("all"),"The following round announces the party-wide sweep")
 for hero in m.party: hero.defence = 0
 m.enemies[0].hp = 0
 m.enemies[2].hp = 0
 act(m,"aster","defend")
 events = act(m,"bramble","defend")
 var sweep: Dictionary = events.filter(func(e): return e.action=="cleave")[0]
 check(sweep.targets.size()==2 and sweep.targets.all(func(t): return t.guarded and t.amount==11),"Both heroes can guard before the enemy sweep")
 m.setup("patrol",16)
 for enemy in m.enemies: enemy.hp = 1
 events = act(m,"aster","wind")
 check(m.phase=="victory" and m.turn_queue.is_empty() and events.size()==1,"A finishing action ends combat before the next ally or enemy")
 m.setup("captain",17)
 for hero in m.party: hero.hp = 1
 m.enemies[0].hp = 0
 m.enemies[2].hp = 0
 m.round_number = 2
 act(m,"aster","attack","center")
 events = act(m,"bramble","attack","center")
 check(m.phase=="defeat" and m.turn_queue.is_empty() and events[-1].outcome=="defeat","An enemy party wipe ends its sequence immediately")
 # Complete encounters using real sequential decisions, refreshed after each action.
 for kind in ["patrol","captain"]:
  for sample in 6:
   m.setup(kind,sample)
   for decision in 100:
    if m.phase in ["victory","defeat"]: break
    var hero := m.unit(m.next_hero())
    var target: Dictionary = m.living("enemy")[0]
    for enemy in m.living("enemy"):
     if enemy.hp<target.hp: target = enemy
    var action := "attack"
    var target_id: String = target.id
    var fallen := m.party.filter(func(h): return h.hp<=0)
    if kind=="captain" and m.enemies[1].hp>0 and m.round_number%3==2: action = "defend"
    elif not fallen.is_empty() and m.items.revive>0:
     action = "revive"
     target_id = fallen[0].id
    elif hero.hp<hero.max_hp*.6 and m.items.potion>0:
     action = "potion"
     target_id = hero.id
    elif hero.mp<5 and m.items.ether>0:
     action = "ether"
     target_id = hero.id
    elif hero.id=="aster" and hero.mp>=3: action = "dart"
    elif hero.id=="bramble" and hero.mp>=5: action = "fire"
    check(m.submit_action(hero.id,action,target_id),"Legal sequential decision in "+kind+" seed "+str(sample))
    settle(m)
   check(m.phase=="victory",kind+" remains winnable, seed "+str(sample))
   check((m.party+m.enemies).all(func(u): return u.hp>=0 and u.hp<=u.max_hp and u.mp>=0 and u.mp<=u.max_mp),"Resources remain bounded in "+kind+" seed "+str(sample))
 # Exercise native menu signals, pad/keyboard navigation, immediate animation and restart cancellation.
 var arena: Node2D = load("res://experiments/turn_based_lab_v01/arena.tscn").instantiate()
 root.add_child(arena)
 arena.set_sound(false)
 arena.speed = 30
 await ticks()
 check(arena.ui.buttons.size()==4 and arena.current_hero=="aster","The arena opens on the first hero's commands")
 check(arena.ui.cards.aster.hp.value==48 and arena.ui.cards.bramble.mp.value==18,"The right HUD reflects actual resources")
 var right := InputEventKey.new()
 right.keycode = KEY_RIGHT
 right.pressed = true
 Input.parse_input_event(right)
 await ticks()
 right.pressed = false
 Input.parse_input_event(right)
 check(arena.ui.buttons[1].has_focus(),"Keyboard navigation reaches Magic")
 for binding in [[JOY_BUTTON_A,"magic"],[JOY_BUTTON_B,"command"]]:
  var pad := InputEventJoypadButton.new()
  pad.button_index = binding[0]
  pad.pressed = true
  Input.parse_input_event(pad)
  await ticks()
  pad.pressed = false
  Input.parse_input_event(pad)
  await ticks()
  check(arena.menu_mode==binding[1],"Controller confirm/cancel reaches "+binding[1])
 arena.open_menu("magic")
 arena.choose_action("dart")
 arena.back()
 check(arena.menu_mode=="magic" and arena.model.commands.is_empty() and arena.model.party[0].mp==18,"Cancelling an unconfirmed target spends no action or MP")
 arena.choose_action("dart")
 arena.pick_target("center")
 check(arena.input_locked and arena.model.phase=="resolving" and arena.model.turn_queue.size()==1,"The first confirmation immediately locks input and starts its action")
 arena.choose_action("wind")
 arena.pick_target("left")
 arena.back()
 check(arena.model.commands.size()==1,"Extra click/cancel input cannot duplicate or replace an executing action")
 await animated(arena)
 check(arena.model.enemies[1].hp==17 and arena.model.party[0].mp==15 and arena.current_hero=="bramble" and arena.model.round_number==1,"Damage and MP update before the second hero's menu appears")
 check(arena.ui.cards.aster.mp.value==15 and arena.ui.cards.aster.queued.text.begins_with("Acted"),"The right HUD reports the completed action")
 arena.back()
 check(arena.current_hero=="bramble" and arena.model.enemies[1].hp==17,"Back cannot undo an action that has already executed")
 arena.choose_action("fire")
 arena.pick_target("left")
 await animated(arena)
 check(arena.model.round_number==2 and arena.current_hero=="aster","The last ally automatically hands off to every living enemy, then a fresh party turn")
 arena.speed = 1
 arena.choose_action("wind")
 arena.pick_target(arena.ALL_ENEMIES)
 var token: int = arena.battle_token
 arena.reset_battle("captain")
 check(arena.battle_token!=token and not arena.input_locked,"Restart invalidates an immediate action already in progress")
 await ticks(50)
 check(arena.model.encounter=="captain" and arena.model.party.all(func(h): return h.hp==h.max_hp and h.mp==h.max_mp),"An interrupted action cannot affect the replacement encounter")
 arena.speed = 30
 arena.reset_battle("patrol")
 for enemy in arena.model.enemies: enemy.hp = 1
 arena.choose_action("wind")
 arena.pick_target(arena.ALL_ENEMIES)
 await animated(arena)
 check(arena.model.phase=="victory" and arena.ui.buttons.size()==2,"Immediate victory opens usable replay commands")
 arena.ui.buttons[1].pressed.emit()
 check(arena.model.encounter=="captain" and arena.model.phase=="planning","Next encounter works after a first-hero victory")
 arena.model.round_number = 2
 for hero in arena.model.party: hero.hp = 1
 arena.model.enemies[0].hp = 0
 arena.model.enemies[2].hp = 0
 arena.choose_action("attack")
 arena.pick_target("center")
 await animated(arena)
 arena.choose_action("attack")
 arena.pick_target("center")
 await animated(arena)
 check(arena.model.phase=="defeat" and arena.ui.buttons.size()==2,"Enemy-phase defeat opens usable retry commands")
 arena.ui.buttons[0].pressed.emit()
 check(arena.model.phase=="planning" and arena.model.party.all(func(h): return h.hp==h.max_hp),"Retry restores the party and its action order")
 # Restart during an enemy's windup as well as a hero's windup.
 arena.choose_action("defend")
 await animated(arena)
 arena.speed = 1
 arena.choose_action("defend")
 for i in 200:
  await process_frame
  if arena.model.side_turn=="enemy": break
 check(arena.input_locked and arena.model.side_turn=="enemy","Enemy sequence remains input-locked")
 arena.reset_battle("patrol")
 await ticks(70)
 check(arena.model.round_number==1 and arena.current_hero=="aster" and arena.model.party.all(func(h): return h.hp==h.max_hp),"Restart safely cancels the old enemy sequence")
 arena.queue_free()
 await ticks()
 print("TURN-BASED ARENA ",checks-failures.size(),"/",checks," FAILURES ",failures)
 quit(0 if failures.is_empty() else 1)
