extends RefCounted
const ROOT := "res://experiments/anime_hub_demo_v07/assets/equipment_families_v01/"
const FAMILIES := ["greenwood","hearthsteel","moonroot","tideglass"]
const CATEGORIES := ["sword","staff","charm"]
static var cache := {}

static func find(id: String) -> Resource:
	if not ids().has(id): return null
	if not cache.has(id): cache[id]=load(ROOT+"resources/"+id+".tres")
	return cache[id]

static func ids() -> Array[String]:
	var result: Array[String]=[]
	for family in FAMILIES:
		for category in CATEGORIES: result.append("family_"+family+"_"+category)
	return result

static func all() -> Array[Resource]:
	var result: Array[Resource]=[]
	for id in ids(): result.append(find(id))
	return result
