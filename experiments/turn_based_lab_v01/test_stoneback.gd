extends SceneTree
const Battle := preload("res://experiments/turn_based_lab_v01/battle.gd")
var checks := 0
var failures: Array[String] = []
var arena: Node2D

func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
 checks+=1
 if not ok:
  failures.append(label)
  push_error(label)

func act(model: RefCounted, actor: String, action: String, target := "") -> Array:
 check(model.submit_action(actor,action,target),actor+" can use "+action)
 var events := []
 for i in 12:
  if model.phase!="resolving": break
  events.append(model.resolve_next())
 return events

func until(condition: Callable) -> void:
 for i in 900:
  if condition.call(): return
  await process_frame
 check(false,"Choreography completes")

func snap(label: String) -> void:
 if DisplayServer.get_name()=="headless" or "--capture-stoneback" not in OS.get_cmdline_user_args(): return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_stoneback_"+label+".png")

func simulate(smart: bool, seed_value: int, dog_first := false) -> Dictionary:
 var model := Battle.new()
 model.setup("stoneback",seed_value)
 if dog_first: model.party.reverse()
 var moves := []
 for step in 100:
  if model.phase in ["victory","defeat"]: break
  var id: String = model.next_hero()
  var actor: Dictionary = model.unit(id)
  var boss: Dictionary = model.enemies[0]
  var action := "attack"
  var target := "center"
  if smart:
   var wounded: Dictionary = model.living("party")[0]
   for ally in model.living("party"):
    if float(ally.hp)/ally.max_hp<float(wounded.hp)/wounded.max_hp: wounded = ally
   if model.party.any(func(ally): return ally.hp<=0) and model.available(id,"revive"):
    action = "revive"
    target = model.party.filter(func(ally): return ally.hp<=0)[0].id
   elif wounded.hp<24 and model.available(id,"potion"):
    action = "potion"
    target = wounded.id
   elif id=="bramble" and wounded.hp<30 and model.available(id,"mend"):
    action = "mend"
    target = wounded.id
   elif model.enemy_action(boss)=="stone_quake":
    action = "wind" if model.available(id,"wind") else "defend"
    target = ""
   elif id=="aster" and model.available(id,"armour_break") and (boss.statuses.has("granite_guard") or not boss.statuses.has("defence_down")):
    action = "armour_break"
   elif id=="bramble" and model.available(id,"rally") and not model.unit("aster").statuses.has("attack_up"):
    action = "rally"
    target = "aster"
   elif actor.mp<4 and model.available(id,"ether"):
    action = "ether"
    target = id
   elif model.enemy_action(boss)=="stone_bash" and model.enemy_target(boss).id==id and actor.hp<30:
    action = "defend"
    target = ""
  for event in act(model,id,action,target):
   if event.actor=="center": moves.append(event.action)
 return {"outcome":model.phase,"rounds":model.round_number,"moves":moves,"hp":model.party.map(func(p): return p.hp),"items":model.items}

func run() -> void:
 var model := Battle.new()
 model.setup("stoneback")
 var boss: Dictionary = model.enemies[0]
 check(boss.max_hp==160 and boss.defence==6 and boss.affinities.is_empty(),"Stoneback has a dedicated profile instead of inheriting a guard's elemental weaknesses")
 var rng_before: int = model.rng.state
 var plan_before: Dictionary = boss.boss_state.duplicate(true)
 for i in 100: model.intent(boss)
 check(model.rng.state==rng_before and boss.boss_state==plan_before,"Reading tells never rerolls or changes the committed decision")
 act(model,"aster","defend")
 act(model,"bramble","defend")
 check(model.enemy_action(boss)=="stone_quake" and model.intent(boss).contains("Wind"),"Charging announces the interruptible quake before party commands")
 check(model.target_hint("aster","wind",boss).contains("Interrupts quake"),"Target preview explains Wind Arc's boss counter")
 var hp: Array = model.party.map(func(p): return p.hp)
 var events := act(model,"aster","wind")
 check(model.enemy_action(boss)=="stone_stagger" and events[0].targets[0].notice=="QUAKE INTERRUPTED","Wind Arc interrupts a charged quake at impact")
 check(model.effective_stat(boss,"defence")==3 and model.effective_stat(boss,"magic_defence")==9,"Interrupt immediately exposes both defences for the next ally")
 events = act(model,"bramble","attack","center")
 check(model.party.map(func(p): return p.hp)==hp and events[-1].action=="stone_stagger","Interrupted quake consumes the boss turn without hurting the party")
 check(model.enemy_action(boss)=="stone_bash" and not boss.boss_state.exposed,"Boss resumes with a new announced attack instead of looping the interrupted quake")
 var target: String = model.enemy_target(boss).id
 act(model,"aster","attack","center")
 check(model.enemy_target(boss).id==target,"Party commands cannot silently retarget an announced bash")
 # Resolve shield bash with/without guard through the real status pipeline.
 for guarding in [false,true]:
  model.setup("stoneback")
  boss = model.enemies[0]
  boss.boss_state.plan = "stone_bash"
  boss.boss_state.target = "aster"
  model.party[0].defending = guarding
  model.side_turn = "enemy"
  model.phase = "resolving"
  model.turn_queue.assign([{"actor":"center","action":"stone_bash","target":"aster"}])
  var amount: int = model.damage_amount(boss,model.party[0],Battle.ACTIONS.stone_bash)
  var event: Dictionary = model.resolve_next()
  check(event.targets[0].amount==amount and model.party[0].statuses.has("defence_down")==not guarding,"Defend halves bash and prevents its armour debuff: "+str(guarding))
 # Physical pressure produces a guard, but its cooldown prevents endless turtling.
 model.setup("stoneback")
 boss = model.enemies[0]
 boss.boss_state.plan = "stone_bash"
 act(model,"aster","attack","center")
 act(model,"bramble","attack","center")
 check(model.enemy_action(boss)=="stone_guard","Boss reacts to a previous round of physical pressure with Granite Guard")
 act(model,"aster","defend")
 act(model,"bramble","defend")
 check(boss.statuses.has("granite_guard") and model.effective_stat(boss,"defence")==12,"Granite Guard doubles physical Defence for one opposing turn")
 check(model.target_hint("aster","armour_break",boss).contains("Shatters granite"),"Target preview explains the armour counter")
 var spell_damage: int = model.damage_amount(model.party[0],boss,Battle.ACTIONS.dart)
 events = act(model,"aster","armour_break","center")
 check(not boss.statuses.has("granite_guard") and events[0].targets[0].notice=="GRANITE SHATTERED","Armour Break removes the granite stance at impact")
 check(model.damage_amount(model.party[0],boss,Battle.ACTIONS.dart)==spell_damage,"Granite armour does not reduce spell damage")
 act(model,"bramble","attack","center")
 check(model.enemy_action(boss)!="stone_guard","Guard cooldown prevents a permanent defensive loop")
 # An un-interrupted quake has a full recovery round and respects Defend.
 model.setup("stoneback")
 boss = model.enemies[0]
 act(model,"aster","defend")
 act(model,"bramble","defend")
 hp = model.party.map(func(p): return p.hp)
 act(model,"aster","defend")
 events = act(model,"bramble","defend")
 check(events[-1].action=="stone_quake" and events[-1].targets.all(func(t): return t.guarded),"Both heroes can reduce quake damage with Defend")
 check(model.enemy_action(boss)=="stone_recover" and boss.boss_state.exposed,"A completed quake leaves a predictable recovery opening")
 var hp_after_quake: Array = model.party.map(func(p): return p.hp)
 act(model,"aster","attack","center")
 act(model,"bramble","attack","center")
 check(model.party.map(func(p): return p.hp)==hp_after_quake,"Recovery does not secretly damage the party")
 # Half-health changes damage and unlocks sweep at the next visible round.
 model.setup("stoneback")
 boss = model.enemies[0]
 boss.hp = 75
 boss.boss_state.last = "stone_bash"
 model.prepare_bosses()
 check(boss.boss_state.phase==2 and model.enemy_action(boss)=="stone_sweep" and model.intent(boss).begins_with("Enraged"),"Half health visibly unlocks the second phase and party-wide sweep")
 var enraged_damage: int = model.damage_amount(boss,model.party[0],Battle.ACTIONS.stone_sweep)
 boss.boss_state.phase = 1
 check(enraged_damage==model.damage_amount(boss,model.party[0],Battle.ACTIONS.stone_sweep)+4,"Phase two adds a bounded four damage, rather than extra unannounced turns")
 # AI threat responds to real prior damage/healing, and ignores fallen targets.
 model.setup("stoneback")
 boss = model.enemies[0]
 boss.boss_state.last = "stone_recover"
 boss.boss_state.threat = {"bramble":40,"aster":1}
 model.prepare_bosses()
 check(model.enemy_target(boss).id=="bramble","Boss pressures the previously threatening party member")
 model.party[1].hp = 0
 check(model.enemy_target(boss).id=="aster" and model.intent(boss).contains("Aster"),"A fallen target is retargeted visibly to the surviving ally")
 model.setup("stoneback")
 check(not model.enemies[0].boss_state.exposed and model.enemies[0].boss_state.phase==1 and model.enemy_action(model.enemies[0])=="charge","Restart clears boss phase, threat and interruption state")
 var naive := simulate(false,1)
 var smart := simulate(true,1)
 print("BALANCE ",JSON.stringify({"attack_only":naive,"tactical":smart}))
 check(naive.outcome=="defeat","Repeated unguarded sword attacks are not enough to beat the guardian")
 check(smart.outcome=="victory" and smart.rounds>=5 and smart.rounds<=20,"A resource-limited tactical party can win a substantial encounter")
 var dog_lead := simulate(true,2,true)
 print("DOG LEAD ",JSON.stringify(dog_lead))
 check(dog_lead.outcome=="victory","The same fight is beatable with Bramble leading the turn order")
 # Actual scene: impact timing, fixed scale, planted soles and recovery for all moves.
 arena = load("res://experiments/turn_based_lab_v01/arena.tscn").instantiate()
 arena.environment_id = "ivykeep"
 root.add_child(arena)
 arena.set_sound(false)
 arena.speed = 3
 for action in ["stone_bash","stone_quake","stone_sweep","stone_guard","stone_stagger","stone_recover"]:
  arena.reset_battle("stoneback")
  boss = arena.model.enemies[0]
  boss.boss_state.plan = action
  boss.boss_state.exposed = action in ["stone_stagger","stone_recover"]
  if action=="stone_sweep": boss.boss_state.phase = 2
  var figure: Node2D = arena.figures.center
  var hp_before: Array = arena.model.party.map(func(p): return p.hp)
  arena.choose_action("defend")
  await until(func(): return not arena.input_locked)
  arena.choose_action("defend")
  await until(func(): return figure.acting and figure.stage=="windup")
  check(arena.model.party.map(func(p): return p.hp)==hp_before,action+": anticipation precedes damage")
  check(figure.body.scale==Vector2.ONE,action+": keeps a constant body size")
  var lowest := -INF
  for foot in figure.pose_contacts(): lowest = maxf(lowest,(figure.body.transform*foot.point).y)
  check(absf(lowest)<.01,action+": soles stay on the ground")
  if action=="stone_bash": check(figure.position.distance_to(figure.home)>100,action+": lunges toward the announced party member")
  await until(func(): return figure.action_time>=figure.choreography.release-.10)
  await snap(action+"_windup")
  await until(func(): return figure.action_time>=figure.choreography.impact)
  if action in ["stone_bash","stone_quake","stone_sweep"]:
   await until(func(): return arena.effects.get_children().any(func(f): return f.mode=="impact" and f.elapsed>.27))
  await snap(action+"_impact")
  await until(func(): return not arena.input_locked)
  check(figure.position.distance_to(figure.home)<=4.1 and not figure.acting,action+": returns to formation before commands resume")
  check(arena.model.phase=="planning",action+": gives control back to the party")
 arena.queue_free()
 await process_frame
 var report := {"checks":checks,"passed":checks-failures.size(),"failures":failures}
 FileAccess.open("/tmp/kingdom_stoneback_results.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print("STONEBACK ",JSON.stringify(report))
 quit(0 if failures.is_empty() else 1)
