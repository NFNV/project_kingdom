extends RefCounted
## Pure arena rules. No scene, physics, inventory, quest or save dependencies.
const Catalog := preload("res://experiments/turn_based_lab_v01/rules/catalog.gd")
const StonebackBrain := preload("res://experiments/turn_based_lab_v01/rules/stoneback_brain.gd")
static var ACTIONS: Dictionary = Catalog.actions()
var action_serial := 0

var party: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var items := {}
# Current-round party history for the HUD, never a batch awaiting confirmation.
var commands: Array[Dictionary] = []
var turn_queue: Array[Dictionary] = []
var round_number := 1
var phase := "planning"
var side_turn := "party"
var party_turn_index := 0
var encounter := "patrol"
var rng := RandomNumberGenerator.new()

func fighter(id: String, title: String, side: String, art: String, hp: int, mp: int, attack: int, defence: int, agility: int, spells: Array) -> Dictionary:
 var profile: Resource = Catalog.profile(art)
 return {"id":id,"name":title,"side":side,"art":art,"hp":hp,"max_hp":hp,"mp":mp,"max_mp":mp,"attack":attack,"defence":defence,"magic":profile.magic,"magic_defence":profile.magic_defence,"affinities":profile.affinities.duplicate(),"statuses":{},"agility":agility,"spells":spells,"defending":false}

func profile_fighter(id: String, art: String) -> Dictionary:
 var profile: Resource = Catalog.profile(art)
 return fighter(id,profile.display_name,"party" if art in ["cat","dog"] else "enemy",art,profile.hp,profile.mp,profile.attack,profile.defence,12 if art=="cat" else 8,profile.skills.duplicate())

func setup(kind := "patrol", seed_value := 1) -> void:
 encounter = kind
 rng.seed = seed_value
 round_number = 1
 phase = "planning"
 side_turn = "party"
 party_turn_index = 0
 action_serial = 0
 commands.clear()
 turn_queue.clear()
 party = [profile_fighter("aster","cat"),profile_fighter("bramble","dog")]
 if kind=="stoneback":
  enemies = [profile_fighter("center","stoneback")]
 elif kind=="captain":
  enemies = [profile_fighter("left","ashen_vanguard"),profile_fighter("center","blackthorn_captain"),profile_fighter("right","briar_spearman")]
  enemies[0].hp = 28
  enemies[0].max_hp = 28
  enemies[2].hp = 30
  enemies[2].max_hp = 30
 else:
  enemies = [profile_fighter("left","ashen_vanguard"),profile_fighter("center","briar_spearman"),profile_fighter("right","gloam_arbalist")]
 items = {"potion":3,"ether":2,"revive":1}
 prepare_bosses()

func setup_journey(request: Dictionary, seed_value := 1) -> void:
 setup("patrol",seed_value)
 encounter = request.get("encounter","journey")
 party.assign(request.party.duplicate(true))
 enemies.assign(request.enemies.duplicate(true))
 items = request.items.duplicate(true)
 for member in party+enemies:
  var profile: Resource = Catalog.profile(member.art)
  for stat in ["magic","magic_defence"]:
   if not member.has(stat): member[stat] = profile.get(stat)
  member.affinities = member.get("affinities",profile.affinities).duplicate()
  member.statuses = {} # Temporary effects never cross encounter/save boundaries.
  member.erase("boss_state")
 prepare_bosses()

func prepare_bosses() -> void:
 for enemy in enemies:
  if enemy.art=="stoneback" and enemy.hp>0: StonebackBrain.prepare(self,enemy)

func effective_stat(member: Dictionary, stat: String) -> int:
 var value := float(member.get(stat,0))
 if stat=="magic": value+=float(member.get("magic_bonus",0))
 for id in member.get("statuses",{}):
  var status: Resource = Catalog.status(id)
  if status.stat==stat: value*=status.multiplier
 if member.get("boss_state",{}).get("exposed",false):
  if stat=="defence": value*=.5
  elif stat=="magic_defence": value*=.75
 return maxi(0,roundi(value))

func affinity(target: Dictionary, element: String) -> float:
 return float(target.get("affinities",{}).get(element,1.0)) if element!="none" else 1.0

func damage_amount(actor: Dictionary, target: Dictionary, action: Dictionary) -> int:
 var amount: int = int(action.get("power",0))
 if action.get("physical",false):
  amount+=roundi(effective_stat(actor,"attack")*float(action.get("attack_scale",0)))
  amount-=effective_stat(target,"defence")
  if actor.get("boss_state",{}).get("phase",1)==2: amount+=4
 else:
  amount+=effective_stat(actor,"magic")-effective_stat(target,"magic_defence")
 amount = maxi(1,roundi(maxi(1,amount)*affinity(target,action.get("element","none"))))
 if target.defending: amount = maxi(1,ceili(amount*.5))
 return amount

func apply_status(target: Dictionary, id: String, turns: int) -> void:
 if target.hp<=0: return
 target.statuses[id] = {"turns":turns,"applied":action_serial}

func status_summary(member: Dictionary) -> String:
 var pieces: Array[String] = []
 for id in member.get("statuses",{}):
  pieces.append(Catalog.status(id).display_name+" · "+str(member.statuses[id].turns)+" turns")
 return "; ".join(pieces)

func stats_summary(member: Dictionary) -> String:
 return "HP %d/%d · MP %d/%d\nAttack %d · Defence %d\nMagic %d · Magic Defence %d" % [member.hp,member.max_hp,member.mp,member.max_mp,effective_stat(member,"attack"),effective_stat(member,"defence"),effective_stat(member,"magic"),effective_stat(member,"magic_defence")]

func affinity_summary(member: Dictionary) -> String:
 var weak: Array[String] = []
 var resist: Array[String] = []
 for element in ["fire","wind","moon"]:
  var multiplier := affinity(member,element)
  if multiplier>1: weak.append(element.capitalize())
  elif multiplier<1: resist.append(element.capitalize())
 var parts: Array[String] = []
 if not weak.is_empty(): parts.append("Weak: "+", ".join(weak))
 if not resist.is_empty(): parts.append("Resists: "+", ".join(resist))
 return " · ".join(parts) if not parts.is_empty() else "No elemental weakness"

func target_hint(actor_id: String, action_id: String, target: Dictionary) -> String:
 var action: Dictionary = ACTIONS[action_id]
 if action.side!="enemy":
  return "HP %d/%d · MP %d/%d · ATK %d · DEF %d" % [target.hp,target.max_hp,target.mp,target.max_mp,effective_stat(target,"attack"),effective_stat(target,"defence")]
 var element: String = action.get("element","none")
 var multiplier := affinity(target,element)
 var match := "Weak ×1.5" if multiplier>1 else ("Resists ×0.5" if multiplier<1 else "Normal")
 var counter := ""
 if target.art=="stoneback":
  if action_id=="wind" and enemy_action(target)=="stone_quake": counter = " · Interrupts quake"
  elif action_id=="armour_break" and target.statuses.has("granite_guard"): counter = " · Shatters granite"
 return ("%s · %s · %d damage" % [element.capitalize() if element!="none" else "Physical",match,mini(target.hp,damage_amount(unit(actor_id),target,action))])+counter

func unit(id: String) -> Dictionary:
 for member in party+enemies:
  if member.id==id: return member
 return {}

func living(side: String) -> Array[Dictionary]:
 var result: Array[Dictionary] = []
 for member in party if side=="party" else enemies:
  if member.hp>0: result.append(member)
 return result

func valid_targets(actor_id: String, action_id: String) -> Array[Dictionary]:
 var result: Array[Dictionary] = []
 if not ACTIONS.has(action_id): return result
 var actor := unit(actor_id)
 if actor.is_empty() or actor.hp<=0: return result
 var action: Dictionary = ACTIONS[action_id]
 if action.side=="self": return [actor]
 var allies: bool = action.side=="party"
 var side: String = actor.side if allies else ("enemy" if actor.side=="party" else "party")
 for target in party if side=="party" else enemies:
  if (target.hp<=0) if action.get("revive",false) else (target.hp>0): result.append(target)
 return result

func available(actor_id: String, action_id: String) -> bool:
 var actor := unit(actor_id)
 if actor.is_empty() or actor.hp<=0 or not ACTIONS.has(action_id): return false
 if action_id not in ["attack","defend","potion","ether","revive"] and action_id not in actor.spells: return false
 var action: Dictionary = ACTIONS[action_id]
 if actor.mp<action.cost or (action.get("item",false) and items.get(action_id,0)<=0): return false
 return not valid_targets(actor_id,action_id).is_empty()

func submit_action(actor_id: String, action_id: String, target_id := "") -> bool:
 if phase!="planning" or side_turn!="party" or actor_id!=next_hero() or not available(actor_id,action_id): return false
 var targets := valid_targets(actor_id,action_id)
 var action: Dictionary = ACTIONS[action_id]
 if action.side=="self": target_id = actor_id
 elif not action.get("all",false) and not targets.any(func(t): return t.id==target_id): return false
 var command := {"actor":actor_id,"action":action_id,"target":target_id}
 commands.append(command)
 turn_queue.assign([command])
 phase = "resolving"
 return true

func next_hero() -> String:
 # Advancing past a fallen slot prevents a later revival granting an out-of-order turn.
 for index in range(party_turn_index,party.size()):
  if party[index].hp>0: return party[index].id
 return ""

func enemy_action(enemy: Dictionary) -> String:
 if enemy.art=="gloam_arbalist": return "moon_shot"
 if enemy.art=="stoneback": return StonebackBrain.action(enemy)
 if enemy.art=="blackthorn_captain": return "charge" if round_number%3==1 else ("cleave" if round_number%3==2 else "attack")
 if enemy.art=="ashen_vanguard" and round_number%2==1: return "defend"
 return "attack"

func intent(enemy: Dictionary) -> String:
 if enemy.hp<=0: return "Defeated"
 if enemy.art=="stoneback": return StonebackBrain.intent(self,enemy)
 if enemy.defending: return "Shield raised"
 if enemy.art=="gloam_arbalist":
  if living("party").is_empty(): return "Moonshot"
  var aimed := enemy_target(enemy)
  for command in turn_queue:
   if command.actor==enemy.id and unit(command.target).get("hp",0)>0: aimed = unit(command.target)
  return "Moonshot → "+aimed.name
 return {"charge":"Preparing a sweep","quake":"Quake · all allies","cleave":"Sweep · all allies","defend":"Raising its shield","attack":"Ready to strike"}[enemy_action(enemy)]

func enemy_target(enemy: Dictionary) -> Dictionary:
 var candidates := living("party")
 if candidates.is_empty(): return {}
 if enemy.art=="stoneback": return StonebackBrain.target(self,enemy)
 if enemy.art=="gloam_arbalist":
  var wounded: Dictionary = candidates[0]
  for ally in candidates:
   if float(ally.hp)/ally.max_hp<float(wounded.hp)/wounded.max_hp: wounded = ally
  return wounded
 return candidates[rng.randi_range(0,candidates.size()-1)]

func start_enemy_turn() -> void:
 side_turn = "enemy"
 for enemy in living("enemy"):
  turn_queue.append({"actor":enemy.id,"action":enemy_action(enemy),"target":enemy_target(enemy).id})
 phase = "resolving"

func resolve_next() -> Dictionary:
 if phase!="resolving" or turn_queue.is_empty(): return {}
 var command: Dictionary = turn_queue.pop_front()
 action_serial+=1
 var actor := unit(command.actor)
 var action: Dictionary = ACTIONS[command.action]
 var event := {"actor":actor.id,"action":command.action,"targets":[],"status_ticks":[],"text":"","skipped":false,"outcome":""}
 if actor.hp<=0:
  event.skipped = true
  return finish_action(event)
 # Guard lasts through the opposing side's turn, expiring on this actor's next action.
 actor.defending = false
 var candidates := valid_targets(actor.id,command.action)
 if candidates.is_empty() or actor.mp<action.cost or (action.get("item",false) and items[command.action]<=0):
  event.text = actor.name+" could not use "+action.name+"."
  event.skipped = true
  return finish_action(event)
 actor.mp -= action.cost
 if action.get("item",false): items[command.action]-=1
 if command.action=="defend":
  actor.defending = true
  event.text = actor.name+" raises a guard until their next turn."
 elif command.action=="charge":
  event.text = actor.name+" gathers strength. A party-wide strike is coming next round!"
 elif command.action in ["stone_recover","stone_stagger"]:
  event.text = "Stoneback reels as the quake collapses. His defences are exposed!" if command.action=="stone_stagger" else "Stoneback catches his breath. His defences are exposed!"
 else:
  var selected: Array[Dictionary] = []
  if action.get("all",false): selected.assign(candidates)
  if selected.is_empty():
   var target := unit(command.target)
   if target.is_empty() or not candidates.any(func(t): return t.id==target.id):
    target = enemy_target(actor) if actor.art=="gloam_arbalist" and actor.side=="enemy" else candidates[0]
    if action.get("heal",false):
     for ally in candidates:
      if float(ally.hp)/ally.max_hp<float(target.hp)/target.max_hp: target = ally
   selected.append(target)
  for target in selected:
   var amount := int(action.get("power",0))
   var type := "damage"
   if action.get("revive",false):
    target.hp = mini(target.max_hp,amount)
    amount = target.hp
    type = "revive"
   elif action.get("heal",false):
    amount = mini(amount,target.max_hp-target.hp)
    target.hp+=amount
    type = "heal"
   elif action.get("mp_restore",false):
    amount = mini(amount,target.max_mp-target.mp)
    target.mp+=amount
    type = "mp"
   elif action.get("status","")!="" and Catalog.status(action.status).positive:
    amount = 0
    type = "buff"
   else:
    amount = mini(damage_amount(actor,target,action),target.hp)
    target.hp-=amount
   var applied := ""
   if action.get("status","")!="" and target.hp>0 and not (action.get("status_blocked_by_guard",false) and target.defending):
    applied = action.status
    apply_status(target,applied,action.status_turns)
   if target.hp<=0: target.statuses.clear()
   var result := {"id":target.id,"amount":amount,"type":type,"guarded":target.defending and type=="damage","fallen":target.hp<=0,"element":action.get("element","none"),"affinity":affinity(target,action.get("element","none")),"status":applied}
   if target.art=="stoneback": StonebackBrain.hit(target,command.action,result)
   event.targets.append(result)
  var names := ", ".join(selected.map(func(t): return t.name))
  event.text = actor.name+" uses "+action.name+" on "+("all enemies" if action.get("all",false) and actor.side=="party" else ("the party" if action.get("all",false) else names))+"."
  for result in event.targets:
   if result.has("notice"): event.text+=" "+result.notice.capitalize()+"!"
 return finish_action(event)

func finish_action(event: Dictionary) -> Dictionary:
 var actor := unit(event.actor)
 if not event.skipped:
  if actor.art=="stoneback": StonebackBrain.acted(actor,event.action)
  for enemy in enemies:
   if enemy.art=="stoneback" and enemy.hp>0: StonebackBrain.observe(self,enemy,event)
 if actor.hp>0:
  for id in actor.statuses.keys():
   var state: Dictionary = actor.statuses[id]
   if state.applied==action_serial: continue
   var status: Resource = Catalog.status(id)
   if status.tick_damage>0:
    var amount := mini(actor.hp,int(status.tick_damage))
    actor.hp-=amount
    event.status_ticks.append({"id":actor.id,"amount":amount,"type":"damage","status":id,"element":"fire","affinity":1.0})
    event.text+=" Burn deals %d damage to %s." % [amount,actor.name]
   state.turns-=1
   if state.turns<=0: actor.statuses.erase(id)
   if actor.hp<=0:
    actor.statuses.clear()
    break
 if side_turn=="party":
  for index in party.size():
   if party[index].id==event.actor: party_turn_index = index+1
 # A final enemy can die to Burn after its attack downs the last ally. Treat
 # that simultaneous wipe as defeat, so the journey recovers a valid party.
 if living("party").is_empty(): phase = "defeat"
 elif living("enemy").is_empty(): phase = "victory"
 elif side_turn=="party":
  if next_hero().is_empty(): start_enemy_turn()
  else: phase = "planning"
 elif turn_queue.is_empty():
  round_number+=1
  phase = "planning"
  side_turn = "party"
  party_turn_index = 0
  commands.clear()
  prepare_bosses()
 if phase in ["victory","defeat"]:
  event.outcome = phase
  turn_queue.clear()
 return event
