extends SceneTree
const Battle := preload("res://experiments/turn_based_lab_v01/battle.gd")
var checks := 0
var failures: Array[String] = []
var arena: Node2D
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
 checks+=1
 if not ok:
  failures.append(message)
  push_error(message)
func settle(model: RefCounted) -> Array:
 var events := []
 for i in 12:
  if model.phase!="resolving": break
  events.append(model.resolve_next())
 return events
func act(model: RefCounted, actor: String, action: String, target := "") -> Array:
 check(model.submit_action(actor,action,target),"Legal tactical command: "+actor+" "+action)
 return settle(model)
func until(condition: Callable) -> void:
 for i in 1500:
  if condition.call(): return
  await process_frame
 check(false,"Animation completes")
func snap(label: String) -> void:
 if DisplayServer.get_name()=="headless" or "--capture-tactics" not in OS.get_cmdline_user_args(): return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_tactics_"+label+".png")
func run() -> void:
 var model := Battle.new()
 model.setup("patrol")
 check(model.party[0].spells==["wind","dart","armour_break"] and model.party[1].spells==["fire","mend","rally"],"Two distinct three-skill movesets come from editable profiles")
 for member in model.party+model.enemies:
  check(member.has_all(["hp","mp","attack","defence","magic","magic_defence","statuses","affinities"]),"Battlers expose all six core stats")
 var a: Dictionary = model.party[0]
 var guard: Dictionary = model.enemies[0]
 var scout: Dictionary = model.enemies[2]
 check(model.damage_amount(a,guard,Battle.ACTIONS.attack)==6,"Armour reduces ordinary physical damage")
 check(model.damage_amount(a,guard,Battle.ACTIONS.wind)==18,"Wind exploits the armoured guard's weakness")
 check(model.damage_amount(model.party[1],guard,Battle.ACTIONS.fire)==15,"The same guard resists Fire")
 check(model.damage_amount(a,scout,Battle.ACTIONS.dart)==26,"Moon exploits the scout's weakness after Magic Defence")
 check(model.damage_amount(a,scout,Battle.ACTIONS.wind)==5,"Wind resistance changes the best spell choice")
 check(model.damage_amount(scout,a,Battle.ACTIONS.moon_shot)==10 and model.damage_amount(scout,model.party[1],Battle.ACTIONS.moon_shot)==8,"Magic Defence protects each hero from enemy Moonshot")
 a.magic+=3
 check(model.damage_amount(a,model.enemies[1],Battle.ACTIONS.dart)==22,"Magic growth raises spell damage")
 a.magic-=3
 a.magic_bonus = 3
 check(model.damage_amount(a,model.enemies[1],Battle.ACTIONS.dart)==22,"Existing magic equipment bonuses stay useful")
 a.erase("magic_bonus")
 model.apply_status(a,"attack_up",2)
 model.apply_status(a,"attack_up",2)
 check(a.statuses.size()==1 and model.effective_stat(a,"attack")==21,"Rally refreshes without multiplying repeatedly")
 model.apply_status(guard,"defence_down",2)
 check(model.effective_stat(guard,"defence")==5 and model.damage_amount(a,guard,Battle.ACTIONS.attack)==16,"Rally and Armour Break combine through actual effective stats")
 guard.defending = true
 check(model.damage_amount(a,guard,Battle.ACTIONS.attack)==8,"Guard halves the modified physical hit")
 # Follow durations through complete real team turns.
 model.setup("captain")
 model.enemies[0].hp = 0
 model.enemies[2].hp = 0
 var boss: Dictionary = model.enemies[1]
 act(model,"aster","armour_break","center")
 check(boss.statuses.defence_down.turns==2 and model.next_hero()=="bramble","Armour Break applies before the next ally acts")
 act(model,"bramble","rally","aster")
 check(boss.statuses.defence_down.turns==1 and model.party[0].statuses.attack_up.turns==2,"Each status counts its affected owner's turns")
 var events := act(model,"aster","attack","center")
 check(events[0].targets[0].amount==17 and model.party[0].statuses.attack_up.turns==1,"A boosted sword strike exploits broken armour")
 act(model,"bramble","defend")
 check(not boss.statuses.has("defence_down"),"Defence recovers after two affected turns")
 events = act(model,"aster","attack","center")
 check(events[0].targets[0].amount==14 and model.party[0].statuses.is_empty(),"The second boosted attack uses recovered enemy armour, then Rally expires")
 # Self-casting Rally must not waste its first turn on the cast itself.
 model.setup("captain")
 model.enemies[0].hp = 0
 model.enemies[2].hp = 0
 act(model,"aster","defend")
 act(model,"bramble","rally","bramble")
 check(model.party[1].statuses.attack_up.turns==2,"Self Rally grants two future affected turns")
 # Burn ticks separately after an enemy acts, including charge/guard turns.
 model.setup("captain")
 model.enemies[0].hp = 0
 model.enemies[2].hp = 0
 act(model,"aster","defend")
 events = act(model,"bramble","fire","center")
 check(model.enemies[1].hp==117 and model.enemies[1].statuses.burn.turns==1,"Moonfire deals 25 direct damage and a separate 3-point Burn tick")
 check(events[-1].status_ticks.size()==1 and events[-1].status_ticks[0].amount==3,"Burn damage is exposed as a presentation event")
 act(model,"aster","defend")
 act(model,"bramble","defend")
 check(model.enemies[1].hp==114 and not model.enemies[1].statuses.has("burn"),"Burn ticks exactly twice and expires")
 # Burn can finish the final enemy without leaving a stuck queue.
 model.setup("patrol")
 model.enemies[0].hp = 0
 model.enemies[2].hp = 0
 model.enemies[1].hp = 3
 model.apply_status(model.enemies[1],"burn",2)
 act(model,"aster","defend")
 events = act(model,"bramble","defend")
 check(model.phase=="victory" and model.turn_queue.is_empty() and events[-1].outcome=="victory","A final Burn kill ends the enemy sequence cleanly")
 model.setup("patrol")
 model.enemies[0].hp = 0
 model.enemies[2].hp = 0
 model.enemies[1].hp = 3
 model.party[0].hp = 0
 model.party[1].hp = 1
 model.apply_status(model.enemies[1],"burn",2)
 events = act(model,"bramble","defend")
 check(model.phase=="defeat" and events[-1].outcome=="defeat" and model.turn_queue.is_empty(),"Simultaneous Burn/enemy KOs recover through defeat instead of saving an all-dead victorious party")
 model.setup("patrol")
 events = act(model,"aster","wind")
 check(events[0].targets.map(func(t): return t.amount)==[18,12,5],"One area spell applies each target's independent weakness or resistance")
 model.setup("patrol")
 model.party[0].mp = 2
 check(not model.available("aster","armour_break"),"New skills obey MP costs")
 check(not model.submit_action("aster","rally","aster"),"Characters cannot use another hero's skill")
 model.party[0].hp = 25
 model.party[1].hp = 28
 var state: int = model.rng.state
 check(model.intent(model.enemies[2]).contains("Bramble") and model.enemy_target(model.enemies[2]).id=="bramble","Scouts telegraph an attack on the lowest proportional HP")
 check(model.rng.state==state,"Reading enemy intent never changes randomness")
 model.start_enemy_turn()
 model.party[0].hp = 1
 check(model.intent(model.enemies[2]).contains("Bramble"),"A queued Moonshot previews its committed target even after other damage changes HP priorities")
 model.party[1].hp = 0
 model.turn_queue.assign(model.turn_queue.filter(func(command): return command.actor=="right"))
 var redirected := model.resolve_next()
 check(redirected.targets[0].id=="aster","A Moonshot whose aimed ally falls retargets a living opponent")
 model.setup("patrol")
 var request := {"party":model.party.duplicate(true),"enemies":model.enemies.duplicate(true),"items":model.items.duplicate()}
 request.party[0].statuses.burn = {"turns":2,"applied":0}
 model.setup_journey(request)
 check(model.party[0].statuses.is_empty() and request.party[0].statuses.has("burn"),"Temporary effects clear between encounters without mutating the host request")
 # Repeated complete encounters exercise skills, healing, MP pressure and bounds.
 for kind in ["patrol","captain"]:
  for seed_value in 4:
   model.setup(kind,seed_value)
   for decision in 120:
    if model.phase in ["victory","defeat"]: break
    var hero := model.unit(model.next_hero())
    var foes := model.living("enemy")
    var target: Dictionary = foes[0]
    for enemy in foes:
     if enemy.hp<target.hp: target = enemy
    var action := "attack"
    var target_id: String = target.id
    var fallen := model.party.filter(func(h): return h.hp<=0)
    var hurt: Dictionary = model.party[0] if float(model.party[0].hp)/model.party[0].max_hp<float(model.party[1].hp)/model.party[1].max_hp else model.party[1]
    if kind=="captain" and model.enemies[1].hp>0 and model.round_number%3==2: action = "defend"
    elif not fallen.is_empty() and model.items.revive>0:
     action = "revive"
     target_id = fallen[0].id
    elif hurt.hp<hurt.max_hp*.5 and model.available(hero.id,"mend"):
     action = "mend"
     target_id = hurt.id
    elif hurt.hp<hurt.max_hp*.5 and model.items.potion>0:
     action = "potion"
     target_id = hurt.id
    elif hero.mp<3 and model.items.ether>0:
     action = "ether"
     target_id = hero.id
    elif target.hp<=model.damage_amount(hero,target,Battle.ACTIONS.attack): action = "attack"
    elif hero.id=="aster" and foes.size()==1 and model.round_number%3==0 and target.defence>=7 and not target.statuses.has("defence_down") and model.available(hero.id,"armour_break"): action = "armour_break"
    elif hero.id=="aster" and hero.statuses.has("attack_up"): action = "attack"
    elif hero.id=="aster" and model.available(hero.id,"dart"): action = "dart"
    elif hero.id=="bramble" and foes.size()==1 and model.round_number%3==0 and model.party[0].mp<3 and not model.party[0].statuses.has("attack_up") and model.available(hero.id,"rally"):
     action = "rally"
     target_id = "aster"
    elif hero.id=="bramble" and model.available(hero.id,"fire"): action = "fire"
    check(model.submit_action(hero.id,action,target_id),"A tactical encounter policy always selects a legal command")
    settle(model)
   check(model.phase=="victory",kind+" is winnable with the tactical toolkit: seed "+str(seed_value))
   check((model.party+model.enemies).all(func(u): return u.hp>=0 and u.hp<=u.max_hp and u.mp>=0 and u.mp<=u.max_mp),"All resources stay bounded")
 # The real UI, animation and effect adapter must handle the new skills too.
 arena = load("res://experiments/turn_based_lab_v01/arena.tscn").instantiate()
 root.add_child(arena)
 arena.set_sound(false)
 await process_frame
 arena.open_menu("magic")
 check(arena.ui.buttons.size()==4,"All three Aster skills and Back fit the existing command panel")
 arena.choose_action("dart")
 check(arena.ui.buttons[2].text.contains("Weak") and arena.ui.plates.left.affinity.text.contains("Wind"),"Weaknesses are visible before committing a target")
 await snap("weakness_preview")
 arena.back()
 arena.choose_action("armour_break")
 arena.pick_target("left")
 await process_frame
 check(arena.figures.aster.choreography.approach>0,"Armour Break uses the existing melee approach")
 arena.speed = 4
 await until(func(): return not arena.input_locked)
 check(arena.model.enemies[0].statuses.has("defence_down") and arena.ui.plates.left.statuses.statuses.defence_down.turns==2,"The actual attack applies a visible two-turn debuff")
 await snap("armour_break")
 arena.choose_action("rally")
 arena.pick_target("aster")
 await until(func(): return arena.model.party[0].statuses.has("attack_up"))
 check(arena.effects.get_children().any(func(f): return f.annotation.contains("ATTACK")) and arena.ui.cards.aster.stats.text.contains("21"),"Rally displays a friendly buff and live boosted stats")
 check(arena.figures.aster.reacting==0,"Friendly Rally does not play a damage reaction")
 await snap("rally")
 await until(func(): return not arena.input_locked)
 await snap("statuses")
 arena.reset_battle("captain")
 arena.speed = 4
 arena.choose_action("defend")
 await until(func(): return not arena.input_locked)
 arena.choose_action("fire")
 arena.pick_target("center")
 await until(func(): return arena.model.enemies[1].statuses.has("burn"))
 check(arena.effects.get_children().any(func(f): return f.annotation.contains("BURN")),"Moonfire visibly applies Burn using existing artwork")
 await snap("moonfire")
 await until(func(): return not arena.input_locked)
 check(arena.ui.plates.center.statuses.statuses.has("burn"),"Burn remains visible after the enemy has acted")
 await snap("burn")
 arena.reset_battle("patrol")
 for hero in arena.model.party: hero.hp = 0
 arena.model.phase = "defeat"
 arena.ui.render()
 check(arena.ui.buttons.size()==2 and arena.ui.plates.right.intent.text=="Moonshot","A surviving scout's intent renders safely after a party wipe and leaves retry usable")
 arena.queue_free()
 await process_frame
 print("TACTICS "+str(checks-failures.size())+"/"+str(checks)+" "+str(failures))
 quit(0 if failures.is_empty() else 1)
