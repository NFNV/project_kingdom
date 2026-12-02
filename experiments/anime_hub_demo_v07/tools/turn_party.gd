extends RefCounted
## Persistent JRPG resources, with an explicit bridge to the existing field hearts.
const BASE := {"aster":48,"bramble":58}
const ITEMS := {"potion":"healing_draught","ether":"wind_tonic","revive":"revival_leaf"}
const Catalog := preload("res://experiments/turn_based_lab_v01/rules/catalog.gd")
static func primary(appearance: Dictionary) -> String:
 return "bramble" if appearance.get("species","cat")=="dog" else "aster"
static func roster(appearance: Dictionary) -> Array[Dictionary]:
 var leader := primary(appearance)
 var result: Array[Dictionary] = []
 for id in [leader,"aster" if leader=="bramble" else "bramble"]:
  var look: Dictionary = appearance.duplicate() if id==leader else {"name":"Aster" if id=="aster" else "Bramble","species":"cat" if id=="aster" else "dog","coat":0,"markings":0,"eyes":0,"scarf":0}
  result.append({"id":id,"name":look.name,"art":look.species,"appearance":look})
 return result
static func capacity(id: String, hero: String, world_max: int) -> int:
 return roundi(BASE[id]*world_max/6.0) if id==hero else int(BASE[id])
static func battle_stats(state: Node, replacements: Dictionary = {}) -> Dictionary:
 var field: Dictionary = state.stats(replacements)
 var hero := primary(state.appearance)
 var profile: Resource = Catalog.profile("cat" if hero=="aster" else "dog")
 return {"max_hp":capacity(hero,hero,int(field.hearts)*2),"attack":int(profile.attack)+maxi(0,int(field.attack)-1)*4 if field.attack>0 else 6,"defence":int(profile.defence)+roundi(float(field.guard)*2),"magic_bonus":maxi(0,int(field.wind)-3)*2+roundi(maxf(0,6.0-field.recharge)*2)+int(field.magic),"speed":field.speed}
static func field_target(state: Node, id: String) -> Dictionary:
 sync(state)
 var hero := primary(state.appearance)
 for key in [hero,"aster" if hero=="bramble" else "bramble"]:
  var member: Dictionary = state.turn_party.members[key]
  var useful: bool = member.hp<=0 if id=="revival_leaf" else (member.hp>0 and (member.mp<18 if id=="wind_tonic" else (member.hp<member.max_hp or (state.definitions[id].get("refresh_skill",false) and member.mp<18))))
  if useful: return member
 return {}
static func fresh(appearance: Dictionary = {}, health := 6, world_max := 6) -> Dictionary:
 var hero := primary(appearance)
 var result := {"provisioned":false,"world_health":health,"members":{}}
 for id in BASE:
  var maximum := capacity(id,hero,world_max)
  result.members[id] = {"hp":ceili(maximum*health/float(world_max)) if id==hero else maximum,"mp":18,"max_hp":maximum}
 return result
static func restored(data: Dictionary) -> Dictionary:
 var result := {"provisioned":bool(data.provisioned),"world_health":int(data.world_health),"members":{}}
 for id in BASE:
  var member: Dictionary = data.members[id]
  result.members[id] = {"hp":int(member.hp),"mp":int(member.mp),"max_hp":int(member.max_hp)}
 return result
static func valid(data: Variant, appearance: Dictionary, world_max: int) -> bool:
 if not data is Dictionary or data.size()!=3 or not data.get("provisioned") is bool or not data.get("members") is Dictionary or data.members.size()!=2: return false
 if not whole(data.get("world_health"),1,world_max): return false
 var hero := primary(appearance)
 for id in BASE:
  var member: Variant = data.members.get(id)
  var maximum := capacity(id,hero,world_max)
  if not member is Dictionary or member.size()!=3 or member.get("max_hp")!=maximum: return false
  if not whole(member.get("hp"),0,maximum) or not whole(member.get("mp"),0,18): return false
 return data.members.aster.hp>0 or data.members.bramble.hp>0
static func whole(value: Variant, low: int, high: int) -> bool:
 return (value is int or value is float) and is_finite(float(value)) and value==floorf(value) and value>=low and value<=high
static func sync(state: Node) -> void:
 var data: Dictionary = state.turn_party
 var hero := primary(state.appearance)
 for id in BASE:
  var maximum := capacity(id,hero,state.maximum_health)
  var member: Dictionary = data.members[id]
  if maximum!=member.max_hp:
   member.hp = clampi(member.hp,0,maximum)
   member.max_hp = maximum
 if state.health!=data.world_health:
  data.members[hero].hp = clampi(ceili(state.health*data.members[hero].max_hp/float(state.maximum_health)),0,data.members[hero].max_hp)
  data.world_health = state.health
static func rest(state: Node) -> void:
 sync(state)
 for member in state.turn_party.members.values():
  member.hp = member.max_hp
  member.mp = 18
 state.health = state.maximum_health
 state.turn_party.world_health = state.health
static func provision(state: Node) -> void:
 if state.turn_party.provisioned: return
 for pair in [["healing_draught",3],["wind_tonic",2],["revival_leaf",1]]:
  var amount := mini(pair[1],999-state.count(pair[0]))
  if amount>0: state.add_item(pair[0],amount)
 state.turn_party.provisioned = true
static func commit(state: Node, party: Array, supplies: Dictionary, initial: Dictionary) -> void:
 for member in party:
  state.turn_party.members[member.id] = {"hp":member.hp,"mp":member.mp,"max_hp":member.max_hp}
 for action in ITEMS:
  var spent := maxi(0,int(initial.get(action,0))-int(supplies.get(action,0)))
  if spent>0: state.remove_item(ITEMS[action],spent)
 var hero := primary(state.appearance)
 var lead: Dictionary = state.turn_party.members[hero]
 # Field saves require one living field heart unit. Exact battle HP stays in members.
 state.health = clampi(ceili(lead.hp*state.maximum_health/float(lead.max_hp)),1,state.maximum_health)
 state.turn_party.world_health = state.health
