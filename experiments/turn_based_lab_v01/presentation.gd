extends RefCounted
## Shared arena choreography clock. Rules resolve at impact, never at selection.
const Timing := preload("res://experiments/anime_hub_demo_v07/tools/combat_timing.gd")
static func for_action(action: String, party := true, art := "") -> Dictionary:
 var p := {"approach":0.0,"windup":.24,"travel":0.0,"recovery":.32,"return":0.0,"pause":0.0,"cast":false,"projectile":""}
 if action in ["attack","armour_break","cleave"]:
  p.approach = .34 if party else .10
  p.windup = .27 if party else .30
  p.recovery = .33
  p["return"] = .34 if party else .14
  p.pause = .055
 elif action in ["dart","moon_shot","fire","wind","mend","rally"]:
  p.cast = true
  p.windup = .48 if action=="fire" else .40
  p.travel = .38 if action=="fire" else (.30 if action in ["dart","moon_shot"] else .16)
  p.recovery = .40
  p.projectile = {"dart":"dart","moon_shot":"dart","fire":"blast","wind":"wind"}.get(action,"")
  p.pause = .035 if action in ["dart","moon_shot","fire","wind"] else 0.0
 if art=="stoneback":
  match action:
   "stone_bash":
    p.approach = .42
    p.windup = .46
    p.travel = .10
    p.recovery = .36
    p["return"] = .46
    p.pause = .08
   "stone_sweep":
    p.approach = .28
    p.windup = .52
    p.travel = .10
    p.recovery = .38
    p["return"] = .30
    p.pause = .08
   "stone_quake":
    p.windup = .82
    p.travel = .10
    p.recovery = .56
    p.pause = .10
   "charge", "stone_guard":
    p.windup = .65
    p.recovery = .40
   "stone_stagger", "stone_recover":
    p.windup = .32
    p.recovery = .52
 p.release = p.approach+p.windup
 p.impact = p.release+p.travel
 p.duration = p.impact+p.recovery+p["return"]
 return p
