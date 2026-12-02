extends RefCounted
const ROOT := "res://experiments/turn_based_lab_v01/assets/combat_effects_kit_v01/"
const IDS := ["slash","impact_spark","moonfire","ice_burst","lightning_strike","water_splash","wind_burst","moon_dart","shadow_burst","mend","mana","ward","rally","armour_break","stone_quake","stone_hit","granite_guard","poison_status","stun_status","bleed_status"]
static var cache: Dictionary={}
static func find(id: String) -> Resource:
	if id not in IDS: return null
	if not cache.has(id): cache[id]=load(ROOT+"resources/"+id+".tres")
	return cache[id]
static func all() -> Array[Resource]:
	var entries: Array[Resource]=[]
	for id in IDS: entries.append(find(id))
	return entries
