extends RefCounted
const ROOT := "res://experiments/anime_hub_demo_v07/assets/dungeon_dressing_v01/"
const IDS := ["column_intact", "column_broken", "arch_round", "arch_rooted", "door_oak", "door_iron", "rubble_small", "rubble_large", "roots_wall", "roots_floor", "candles_cluster", "candle_stand", "banner_castle", "banner_tattered", "tomb_sarcophagus", "tomb_slab"]
static var cache: Dictionary={}
static func find(id: String) -> Resource:
	if id not in IDS: return null
	if not cache.has(id): cache[id]=load(ROOT+"resources/"+id+".tres")
	return cache[id]
static func all() -> Array[Resource]:
	var entries: Array[Resource]=[]
	for id in IDS: entries.append(find(id))
	return entries
