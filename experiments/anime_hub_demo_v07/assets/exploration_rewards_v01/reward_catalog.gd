extends RefCounted
const ROOT := "res://experiments/anime_hub_demo_v07/assets/exploration_rewards_v01/"
const IDS := ["herb_moonleaf","herb_redbloom","ore_iron","ore_moonstone","loot_leather","loot_cloth","relic_moon","relic_roots","switch_rest","switch_active","container_locked","container_open"]
static var cache: Dictionary={}
static func find(id: String) -> Resource:
	if id not in IDS: return null
	if not cache.has(id): cache[id]=load(ROOT+"resources/"+id+".tres")
	return cache[id]
static func all() -> Array[Resource]:
	var entries: Array[Resource]=[]
	for id in IDS: entries.append(find(id))
	return entries
