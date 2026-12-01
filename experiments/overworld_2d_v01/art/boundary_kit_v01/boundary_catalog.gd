extends RefCounted
const ROOT := "res://experiments/overworld_2d_v01/art/boundary_kit_v01/"
const IDS := ["timber_panel", "timber_post", "timber_gate_closed", "timber_gate_open", "timber_broken", "hedge_panel", "hedge_end", "hedge_gap", "stone_panel", "stone_pillar", "stone_broken", "stone_end"]
static var cache: Dictionary={}
static func find(id: String) -> Resource:
	if id not in IDS: return null
	if not cache.has(id): cache[id]=load(ROOT+"resources/"+id+".tres")
	return cache[id]
static func all() -> Array[Resource]:
	var entries: Array[Resource]=[]
	for id in IDS: entries.append(find(id))
	return entries
