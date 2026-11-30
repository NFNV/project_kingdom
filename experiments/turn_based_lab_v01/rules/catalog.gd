extends RefCounted
const ROOT := "res://experiments/turn_based_lab_v01/rules/"
const SKILLS := ["attack","wind","dart","fire","mend","armour_break","rally","moon_shot","potion","ether","revive","defend","charge","quake","cleave","stone_bash","stone_quake","stone_sweep","stone_guard","stone_recover","stone_stagger"]
const PROFILES := ["cat","dog","ashen_vanguard","briar_spearman","gloam_arbalist","blackthorn_captain","stoneback"]
static var profiles := {}
static var effects := {}
static func actions() -> Dictionary:
 var result := {}
 for id in SKILLS:
  var data: Resource = load(ROOT+"skills/"+id+".tres")
  result[id] = data.action()
 return result
static func profile(id: String) -> Resource:
 id = {"raider":"briar_spearman","mauler":"ashen_vanguard"}.get(id,id)
 if id not in PROFILES: id = "briar_spearman"
 if not profiles.has(id): profiles[id] = load(ROOT+"battlers/"+id+".tres")
 return profiles[id]
static func status(id: String) -> Resource:
 if not effects.has(id): effects[id] = load(ROOT+"statuses/"+id+".tres")
 return effects[id]
