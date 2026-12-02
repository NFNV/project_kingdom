extends RefCounted
## Shop stock and unique dungeon grants; artwork lives in the reusable kit.
const SHOP_FAMILIES := ["greenwood","hearthsteel","tideglass"]
const REWARDS := {"passage_cache":"family_moonroot_sword","cistern_cache":"family_moonroot_staff","vault":"family_moonroot_charm"}
const Catalog := preload("res://experiments/anime_hub_demo_v07/assets/equipment_families_v01/equipment_catalog.gd")
static func shop_stock() -> Array[String]:
	var result: Array[String]=[]
	for family in SHOP_FAMILIES:
		for category in Catalog.CATEGORIES: result.append("family_"+family+"_"+category)
	return result
