extends RefCounted
const ROOT := "res://experiments/overworld_2d_v01/art/nature_shore_kit_v01/"
static var _assets: Dictionary = {}
const IDS := ["fern_broad", "fern_upright", "fern_unfurling", "bush_white_blossom", "bush_blue_blossom", "bush_rose_blossom", "mushrooms_ochre", "mushrooms_red", "log_mossy", "log_hollow", "stump_old", "stump_mossy", "branch_pile", "exposed_roots", "reeds_tall", "reeds_short", "cattails", "lily_pads_green", "lily_pads_flower", "shore_stones_small", "shore_stones_layered", "shore_stones_mossy", "driftwood_branch", "driftwood_root", "bank_grass_soft", "bank_grass_rush", "wooden_footbridge", "stepping_stones"]

static func find(asset_id: String) -> Resource:
	if asset_id not in IDS: return null
	if not _assets.has(asset_id): _assets[asset_id] = load(ROOT+"resources/"+asset_id+".tres")
	return _assets[asset_id]

static func all() -> Array[Resource]:
	var result: Array[Resource] = []
	for asset_id in IDS: result.append(find(asset_id))
	return result
