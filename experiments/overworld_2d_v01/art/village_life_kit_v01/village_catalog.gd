extends RefCounted
const ROOT := "res://experiments/overworld_2d_v01/art/village_life_kit_v01/"
const IDS := ["barrel_closed","barrel_apples","crate_closed","crate_vegetables","basket_bread","basket_apples","sacks_flour","sacks_grain","handcart_empty","handcart_produce","washing_line_linen","washing_line_clothes","sign_bakery","sign_inn","firewood_stack","firewood_basket"]
static var _assets: Dictionary = {}

static func find(asset_id: String) -> Resource:
	if asset_id not in IDS: return null
	if not _assets.has(asset_id): _assets[asset_id] = load(ROOT+"resources/"+asset_id+".tres")
	return _assets[asset_id]

static func all() -> Array[Resource]:
	var entries: Array[Resource] = []
	for asset_id in IDS: entries.append(find(asset_id))
	return entries

