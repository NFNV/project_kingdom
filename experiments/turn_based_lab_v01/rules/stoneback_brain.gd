extends RefCounted
## Round-committed decisions: previews never consume RNG or read future commands.

static func prepare(model: RefCounted, boss: Dictionary) -> void:
 if not boss.has("boss_state"):
  boss.boss_state = {"phase":1,"plan":"charge","target":"","last":"","threat":{},"physical_hits":0,"guard_cooldown":0,"exposed":false}
 var state: Dictionary = boss.boss_state
 if boss.hp*2<=boss.max_hp: state.phase = 2
 state.guard_cooldown = maxi(0,state.guard_cooldown-1)
 match state.last:
  "charge": state.plan = "stone_quake"
  "stone_quake": state.plan = "stone_recover"
  "stone_recover", "stone_stagger", "stone_guard": state.plan = "stone_bash"
  "stone_bash":
   if state.physical_hits>=2 and state.guard_cooldown==0:
    state.plan = "stone_guard"
   elif state.phase==2 and model.living("party").size()>1:
    state.plan = "stone_sweep"
   else: state.plan = "charge"
  "stone_sweep": state.plan = "charge"
 state.exposed = state.plan=="stone_recover"
 state.target = ""
 var best := -INF
 for ally in model.living("party"):
  # Threat comes from real damage/healing in previous turns. A committed
  # target remains visible even if the player guards or heals this round.
  var score: float = float(state.threat.get(ally.id,0))+4*(1-float(ally.hp)/ally.max_hp)
  if score>best:
   best = score
   state.target = ally.id
 for id in state.threat: state.threat[id]*=.5
 state.physical_hits = 0

static func action(boss: Dictionary) -> String:
 return boss.get("boss_state",{}).get("plan","charge")

static func target(model: RefCounted, boss: Dictionary) -> Dictionary:
 var aimed: Dictionary = model.unit(boss.get("boss_state",{}).get("target",""))
 if aimed.get("hp",0)>0: return aimed
 var living: Array = model.living("party")
 return living[0] if not living.is_empty() else {}

static func intent(model: RefCounted, boss: Dictionary) -> String:
 var prefix := "Enraged · " if boss.get("boss_state",{}).get("phase",1)==2 else ""
 match action(boss):
  "charge": return prefix+"Gathering strength · quake next round"
  "stone_quake": return prefix+"Quake · Wind interrupts / Defend"
  "stone_bash": return prefix+"Shield bash → "+target(model,boss).get("name","party")+" · Defend"
  "stone_guard": return prefix+"Granite guard · use spells / Armour Break"
  "stone_recover": return prefix+"Recovering · defences exposed"
  "stone_stagger": return prefix+"Quake interrupted · defences exposed"
  "stone_sweep": return prefix+"Ruin sweep · hits the party"
 return prefix+"Watching the party"

static func hit(boss: Dictionary, action_id: String, result: Dictionary) -> void:
 if boss.hp<=0 or result.type!="damage" or result.amount<=0: return
 if action_id=="wind" and action(boss)=="stone_quake":
  boss.boss_state.plan = "stone_stagger"
  boss.boss_state.exposed = true
  result.notice = "QUAKE INTERRUPTED"
 if action_id=="armour_break" and boss.statuses.has("granite_guard"):
  boss.statuses.erase("granite_guard")
  result.notice = "GRANITE SHATTERED"

static func observe(model: RefCounted, boss: Dictionary, event: Dictionary) -> void:
 var actor: Dictionary = model.unit(event.actor)
 if actor.side!="party" or event.skipped: return
 var state: Dictionary = boss.boss_state
 var threat := 0.0
 for result in event.targets:
  if result.id==boss.id and result.type=="damage":
   threat+=result.amount
   if model.ACTIONS[event.action].physical and result.amount>0: state.physical_hits+=1
  elif result.type in ["heal","revive"]: threat+=result.amount*.6
 state.threat[actor.id] = float(state.threat.get(actor.id,0))+threat

static func acted(boss: Dictionary, action_id: String) -> void:
 boss.boss_state.last = action_id
 if action_id=="stone_guard": boss.boss_state.guard_cooldown = 3
