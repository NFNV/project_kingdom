extends RefCounted
## Pure arena rules. No scene, physics, inventory, quest or save dependencies.
const ACTIONS := {
 "attack":{"name":"Attack","cost":0,"side":"enemy","power":0,"physical":true,"effect":"slash","description":"Strike one enemy with your sword."},
 "wind":{"name":"Wind arc","cost":4,"side":"enemy","power":12,"all":true,"effect":"wind","description":"Deal 12 magic damage to every enemy. 4 MP."},
 "dart":{"name":"Moon dart","cost":3,"side":"enemy","power":19,"effect":"dart","description":"Deal 19 magic damage to one enemy. 3 MP."},
 "fire":{"name":"Moonfire","cost":5,"side":"enemy","power":27,"effect":"blast","description":"Deal 27 magic damage to one enemy. 5 MP."},
 "mend":{"name":"Mend","cost":4,"side":"party","power":28,"heal":true,"effect":"heal","description":"Restore 28 HP to a standing ally. 4 MP."},
 "potion":{"name":"Rosehip draught","cost":0,"side":"party","power":30,"heal":true,"item":true,"effect":"heal","description":"Restore 30 HP to a standing ally."},
 "ether":{"name":"Windmint tonic","cost":0,"side":"party","power":8,"mp_restore":true,"item":true,"effect":"mana","description":"Restore 8 MP to a standing ally."},
 "revive":{"name":"Revival leaf","cost":0,"side":"party","power":20,"revive":true,"item":true,"effect":"heal","description":"Revive a fallen ally with 20 HP."},
 "defend":{"name":"Defend","cost":0,"side":"self","effect":"guard","description":"Halve incoming damage until your next turn."},
 "charge":{"name":"Gathering strength","cost":0,"side":"self","effect":"charge"},
 "quake":{"name":"Quake ring","cost":0,"side":"enemy","power":18,"physical":true,"all":true,"effect":"charge"},
 "cleave":{"name":"Blackthorn sweep","cost":0,"side":"enemy","power":21,"physical":true,"all":true,"effect":"slash"}
}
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
 return {"id":id,"name":title,"side":side,"art":art,"hp":hp,"max_hp":hp,"mp":mp,"max_mp":mp,"attack":attack,"defence":defence,"agility":agility,"spells":spells,"defending":false}

func setup(kind := "patrol", seed_value := 1) -> void:
 encounter = kind
 rng.seed = seed_value
 round_number = 1
 phase = "planning"
 side_turn = "party"
 party_turn_index = 0
 commands.clear()
 turn_queue.clear()
 party = [fighter("aster","Aster","party","cat",48,18,14,4,12,["wind","dart"]),fighter("bramble","Bramble","party","dog",58,18,12,7,8,["fire","mend"])]
 if kind=="captain":
  enemies = [fighter("left","Ashen guard","enemy","ashen_vanguard",28,0,10,3,7,[]),fighter("center","Blackthorn Captain","enemy","blackthorn_captain",145,0,17,5,9,[]),fighter("right","Briar guard","enemy","briar_spearman",30,0,12,2,10,[])]
 else:
  enemies = [fighter("left","Ashen guard","enemy","ashen_vanguard",38,0,10,4,7,[]),fighter("center","Briar guard","enemy","briar_spearman",36,0,12,2,10,[]),fighter("right","Gloam scout","enemy","gloam_arbalist",30,0,9,1,14,[])]
 items = {"potion":3,"ether":2,"revive":1}

func setup_journey(request: Dictionary, seed_value := 1) -> void:
 setup("patrol",seed_value)
 encounter = request.get("encounter","journey")
 party.assign(request.party.duplicate(true))
 enemies.assign(request.enemies.duplicate(true))
 items = request.items.duplicate(true)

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
 if enemy.art=="stoneback": return "charge" if round_number%3==1 else ("quake" if round_number%3==2 else "attack")
 if enemy.art=="blackthorn_captain": return "charge" if round_number%3==1 else ("cleave" if round_number%3==2 else "attack")
 if enemy.art=="ashen_vanguard" and round_number%2==1: return "defend"
 return "attack"

func intent(enemy: Dictionary) -> String:
 if enemy.hp<=0: return "Defeated"
 if enemy.defending: return "Shield raised"
 return {"charge":"Preparing a sweep","quake":"Quake · all allies","cleave":"Sweep · all allies","defend":"Raising its shield","attack":"Ready to strike"}[enemy_action(enemy)]

func start_enemy_turn() -> void:
 side_turn = "enemy"
 for enemy in living("enemy"):
  var candidates := living("party")
  turn_queue.append({"actor":enemy.id,"action":enemy_action(enemy),"target":candidates[rng.randi_range(0,candidates.size()-1)].id})
 phase = "resolving"

func resolve_next() -> Dictionary:
 if phase!="resolving" or turn_queue.is_empty(): return {}
 var command: Dictionary = turn_queue.pop_front()
 var actor := unit(command.actor)
 var action: Dictionary = ACTIONS[command.action]
 var event := {"actor":actor.id,"action":command.action,"targets":[],"text":"","skipped":false,"outcome":""}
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
 else:
  var selected: Array[Dictionary] = []
  if action.get("all",false): selected.assign(candidates)
  if selected.is_empty():
   var target := unit(command.target)
   if target.is_empty() or not candidates.any(func(t): return t.id==target.id):
    target = candidates[0]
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
   else:
    if command.action=="attack": amount = int(actor.attack)
    elif not action.get("physical",false): amount+=int(actor.get("magic_bonus",0))
    if action.get("physical",false): amount = maxi(1,amount-int(target.defence))
    if target.defending: amount = maxi(1,ceili(amount*.5))
    amount = mini(amount,target.hp)
    target.hp-=amount
   event.targets.append({"id":target.id,"amount":amount,"type":type,"guarded":target.defending and type=="damage","fallen":target.hp<=0})
  var names := ", ".join(selected.map(func(t): return t.name))
  event.text = actor.name+" uses "+action.name+" on "+("all enemies" if action.get("all",false) and actor.side=="party" else ("the party" if action.get("all",false) else names))+"."
 return finish_action(event)

func finish_action(event: Dictionary) -> Dictionary:
 if side_turn=="party":
  for index in party.size():
   if party[index].id==event.actor: party_turn_index = index+1
 if living("enemy").is_empty(): phase = "victory"
 elif living("party").is_empty(): phase = "defeat"
 elif side_turn=="party":
  if next_hero().is_empty(): start_enemy_turn()
  else: phase = "planning"
 elif turn_queue.is_empty():
  round_number+=1
  phase = "planning"
  side_turn = "party"
  party_turn_index = 0
  commands.clear()
 if phase in ["victory","defeat"]:
  event.outcome = phase
  turn_queue.clear()
 return event
