extends RefCounted
## Whitelisted, versioned JSON. Validate everything before touching live state.
const VERSION := 12
const Exploration := preload("res://experiments/anime_hub_demo_v07/tools/exploration_rewards.gd")
const POTION_IDS := ["healing_draught","wind_tonic"]
const Legacy := preload("res://experiments/anime_hub_demo_v07/tools/save_v1.gd")
const State := preload("res://experiments/anime_hub_demo_v07/tools/game_state.gd")
const DEFAULT_PATH := "user://kingdom_journey.json"
const Lighthouse := preload("res://experiments/anime_hub_demo_v07/tools/palestone_lighthouse.gd")
const Moonlight := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_forest.gd")
const ZONES := ["town","bakery","district","trail","river","wilds","forge","mill_garden","mill_room","mill_loft"] + Lighthouse.ZONES + Moonlight.ZONES
const MEMORIES := ["old_elm","meadow","river_view"]
const PLACES := ["north_place_plaza","north_place_park","north_place_civic"]
var definitions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://experiments/anime_hub_demo_v07/data/items.json"))
var migrated := false
var last_error := ""
var used_backup := false

static func enemy_ids() -> Array[String]:
	var ids: Array[String] = []
	for camp in 4:
		for member in 3:
			ids.append("wild_dog_%d_%d" % [camp,member])
	return ids

static func whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and value>=low and value<=high

static func number(value: Variant, low: float, high: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=low and value<=high

static func ids_valid(value: Variant, allowed: Array) -> bool:
	if not value is Array or value.size()>allowed.size():
		return false
	var seen := {}
	for id in value:
		if not id is String or id not in allowed or seen.has(id):
			return false
		seen[id] = true
	return true

static func pair_valid(value: Variant, max_x: float, max_y: float) -> bool:
	return value is Array and value.size()==2 and number(value[0],0,max_x) and number(value[1],0,max_y)

func validate(doc: Variant) -> bool:
	last_error = "The save is incomplete or contains invalid game data."
	if not doc is Dictionary or doc.get("format")!="project_kingdom":
		return false
	if doc.has("saved_at") and not number(doc.saved_at,0,4102444800):
		return false
	if not whole(doc.get("version"),VERSION,VERSION):
		last_error = "This save version is not supported. Your current journey was kept."
		return false
	var data: Variant = doc.get("state")
	var player: Variant = doc.get("player")
	if not data is Dictionary or not player is Dictionary:
		return false
	if player.has("combat"):
		var combat: Variant = player.combat
		if not combat is Dictionary or combat.size()!=3: return false
		if not number(combat.get("dart"),0,2.5) or not number(combat.get("moonfire"),0,.8) or not whole(combat.get("throws"),0,3): return false
	if data.has("moonlight") and not Moonlight.progress_valid(data.moonlight):
		return false
	if data.has("appearance") and not State.HeroLook.valid(data.appearance):
		return false
	if not data.has("turn_party"): return false
	if not Exploration.valid_claims(data.get("exploration_claims")): return false
	if not whole(data.get("coins"),0,999999) or not whole(data.get("delivery_stage"),0,5) or not number(data.get("clock"),0,3.99999999) or not whole(data.get("forest_recoveries"),0,999999):
		return false
	if not ids_valid(data.get("discoveries"),MEMORIES) or not ids_valid(data.get("district_places"),PLACES) or not ids_valid(data.get("forest_defeated"),enemy_ids()):
		return false
	var patrol: Variant = data.get("forest_patrol_defeated",[])
	if not ids_valid(patrol,enemy_ids()) or (not patrol.is_empty() and data.forest_defeated.size()!=12):
		return false
	var items: Variant = data.get("items")
	var equipment: Variant = data.get("equipment")
	var quest: Variant = data.get("quest")
	if not items is Dictionary or not equipment is Dictionary or not quest is Dictionary:
		return false
	if items.size()!=definitions.size():
		return false
	for id in definitions:
		if not whole(items.get(id),0,999):
			return false
	if equipment.size()!=State.SLOTS.size():
		return false
	var owned: Dictionary = items.duplicate()
	var maximum_hearts := State.Hearts.BASE_HEARTS
	for slot in State.SLOTS:
		var id: Variant = equipment.get(slot)
		if not id is String:
			return false
		if id!="":
			if not definitions.has(id) or definitions[id].get("slot")!=slot:
				return false
			owned[id] += 1
			maximum_hearts += int(definitions[id].get("hearts",0))
	if not State.TurnParty.valid(data.turn_party,data.get("appearance",{}),maximum_hearts*State.Hearts.UNITS_PER_HEART): return false
	for id in definitions:
		if definitions[id].has("slot") and owned[id]>1:
			return false
	var grants: Variant = data.get("equipment_rewards")
	if not grants is Dictionary or grants.size()>State.EquipmentFamilies.REWARDS.size(): return false
	for cache_id in grants:
		if not State.EquipmentFamilies.REWARDS.has(cache_id) or not grants[cache_id] is bool or not grants[cache_id]: return false
	for cache_id in State.EquipmentFamilies.REWARDS:
		var claimed: bool = grants.has(cache_id)
		if int(owned[State.EquipmentFamilies.REWARDS[cache_id]])!=int(claimed): return false
		if claimed:
			var progress: Dictionary = data.get("moonlight",{})
			var eligible: bool = progress.get("vault_claimed",false) if cache_id=="vault" else State.MoonQuest.data(progress).get(cache_id,false)
			if not eligible: return false
	for id in State.STARTER.values():
		if id!="" and owned[id]!=1:
			return false
	if not quest.get("accepted") is bool or not quest.get("rewarded") is bool:
		return false
	if int(owned.warden_charm)!=(1 if quest.rewarded else 0):
		return false
	if quest.rewarded and (not quest.accepted or data.forest_defeated.size()<3):
		return false
	var smith: Variant = data.get("smith")
	if not smith is Dictionary or not smith.get("accepted") is bool or not smith.get("rewarded") is bool or not smith.get("tools_recovered") is bool:
		return false
	if int(owned.tempered_sword)!=(1 if smith.rewarded else 0) or int(items.smith_tools)!=(1 if smith.tools_recovered and not smith.rewarded else 0):
		return false
	if smith.rewarded and (not smith.accepted or not smith.tools_recovered):
		return false
	if data.get("tracked_quest") not in ["morning_rounds","briarwood_patrol","emberforge_tools",State.STONEBACK_QUEST,State.LIGHTHOUSE_QUEST,State.MoonQuest.ID]:
		return false
	var moon_rewarded: bool = State.MoonQuest.data(data.get("moonlight",{})).rewarded
	if int(owned[State.MoonQuest.REWARD_ITEM])!=int(moon_rewarded): return false
	if not whole(data.get("lighthouse_stage"),State.LighthouseStage.AVAILABLE,State.LighthouseStage.COMPLETE):
		return false
	var stoneback_stage: Variant = data.get("stoneback_stage")
	if not whole(stoneback_stage,State.StonebackStage.AVAILABLE,State.StonebackStage.COMPLETE):
		return false
	if int(items[State.STONEBACK_RELIC]) != (1 if stoneback_stage == State.StonebackStage.RETURN else 0):
		return false
	var loot: Variant = data.get("loot")
	if not loot is Dictionary or loot.size()>12:
		return false
	for id in loot:
		if id not in data.forest_defeated or not loot[id] is Dictionary or not pair_valid(loot[id].get("position"),4608,2592):
			return false
	if smith.tools_recovered!=(State.CAPTAIN_ID in data.forest_defeated and not loot.has(State.CAPTAIN_ID)):
		return false
	# Every defeated bandit yields one badge, either on the ground, in the bag,
	# or among the three already handed in. A damaged save cannot duplicate it.
	if int(items.bandit_badge)+loot.size()+(3 if quest.rewarded else 0)!=data.forest_defeated.size():
		return false
	# Unmarked garden saves used the original larger map; the current layout
	# has stricter dimensions below. Loading rescales those legacy coordinates.
	var sizes := {"town":Vector2(1920,1080),"bakery":Vector2(1920,1080),"district":Vector2(6400,3840),"trail":Vector2(1920,1080),"river":Vector2(1920,1080),"wilds":Vector2(4608,2592),"forge":Vector2(1920,1080),"mill_garden":Vector2(2400,1600),"mill_room":Vector2(1920,1080),"mill_loft":Vector2(1280,720)}
	if player.get("zone") not in ZONES:
		return false
	var dimensions := Vector2(Moonlight.SIZE) if player.zone in Moonlight.ZONES else (Vector2(Lighthouse.size_for(player.zone)) if player.zone in Lighthouse.ZONES else Vector2(sizes[player.zone]))
	if player.zone=="mill_garden" and player.has("mill_garden_layout"):
		if player.mill_garden_layout!=2: return false
		dimensions = Vector2(1920,1280)
	if player.zone=="mill_room" and player.has("mill_room_layout"):
		# Unmarked room saves retain the original 1920x1080 validation above.
		if player.mill_room_layout!=2: return false
		dimensions = Vector2(1280,720)
	if not pair_valid(player.get("position"),dimensions.x,dimensions.y) or not whole(player.get("health"),1,maximum_hearts * State.Hearts.UNITS_PER_HEART):
		return false
	if data.turn_party.world_health!=player.health: return false
	var facing: Variant = player.get("facing")
	if not facing is Array or facing.size()!=2 or not number(facing[0],-1,1) or not number(facing[1],-1,1) or Vector2(facing[0],facing[1]).length_squared()<.01 or not number(player.get("skill_cooldown"),0,6):
		return false
	last_error = ""
	return true

func upgrade(source: Variant) -> Dictionary:
	migrated = false
	last_error = "The save is incomplete or contains invalid game data."
	if not source is Dictionary:
		last_error = "The save is incomplete or contains invalid game data."
		return {}
	if whole(source.get("version"),2,10):
		source = add_family_items(source)
		if source.is_empty(): return {}
	if source.get("version")==11:
		if not source.get("state") is Dictionary or source.state.get("exploration_claims",[])!=[]: return {}
		var upgraded: Dictionary=source.duplicate(true)
		upgraded.state.exploration_claims=[]
		upgraded.version=VERSION
		migrated=true
		return upgraded
	if source.get("version")==1:
		var legacy := Legacy.new()
		if not legacy.validate(source):
			last_error = legacy.last_error
			return {}
		var result: Dictionary = source.duplicate(true)
		for id in definitions:
			if not result.state.items.has(id):
				result.state.items[id] = 0
		for slot in State.SLOTS:
			if not result.state.equipment.has(slot):
				result.state.equipment[slot] = State.STARTER[slot]
		var recovered: bool = State.CAPTAIN_ID in result.state.forest_defeated and not result.state.loot.has(State.CAPTAIN_ID)
		result.state.smith = {"accepted":false,"rewarded":false,"tools_recovered":recovered}
		result.state.items.smith_tools = 1 if recovered else 0
		result.state.tracked_quest = "briarwood_patrol"
		result.state.stoneback_stage = State.StonebackStage.AVAILABLE
		return upgrade_health(result)
	if source.get("version")==2 or source.get("version")==3 or source.get("version")==4:
		# Add only items introduced since the saved version.
		var needs_shields: bool = source.version == 2
		var new_items := [State.STONEBACK_RELIC,"revival_leaf"]
		if source.get("state",{}).get("items",{}).has(State.MoonQuest.REWARD_ITEM)==false:
			new_items.append(State.MoonQuest.REWARD_ITEM)
		if source.version < 4:
			new_items.append_array(POTION_IDS)
		if needs_shields:
			new_items.append_array(["trail_shield","ironleaf_shield"])
		var result: Dictionary = source.duplicate(true)
		var data: Variant = result.get("state")
		if not data is Dictionary or not data.get("items") is Dictionary or not data.get("equipment") is Dictionary:
			return {}
		if data.has("stoneback_stage"):
			return {}
		if data.items.size()!=definitions.size()-new_items.size() or data.equipment.size()!=State.SLOTS.size()-int(needs_shields):
			return {}
		for id in new_items:
			if data.items.has(id):
				return {}
			data.items[id] = 0
		if needs_shields:
			if data.equipment.has("shield"):
				return {}
			data.equipment.shield = "trail_shield"
		data.stoneback_stage = State.StonebackStage.AVAILABLE
		return upgrade_health(result)
	if source.get("version")==5:
		return upgrade_health(source.duplicate(true))
	if source.get("version")==6:
		return upgrade_lighthouse(source.duplicate(true))
	if source.get("version")==9:
		return upgrade_turn_party(source.duplicate(true))
	if source.get("version")==10:
		source.state.exploration_claims=[]
		source.version = VERSION
		migrated = true
		return source
	if source.get("version") in [7,8]:
		return upgrade_adventure(source.duplicate(true))
	return source

func add_family_items(source: Dictionary) -> Dictionary:
	# Earlier migrations can already have zero-initialized new definitions.
	# Reject partial family lists and gear injected into an older schema.
	if not source.get("state") is Dictionary or not source.state.get("items") is Dictionary or not source.state.get("equipment") is Dictionary: return {}
	var ids := State.EquipmentFamilies.Catalog.ids()
	var present := 0
	for id in ids:
		if source.state.items.has(id):
			present+=1
			if not whole(source.state.items[id],0,0): return {}
	if present!=0 and present!=ids.size(): return {}
	var claims: Variant=source.state.get("equipment_rewards",{})
	if not claims is Dictionary or not claims.is_empty(): return {}
	for id in source.state.get("equipment",{}).values():
		if id in ids: return {}
	var result: Dictionary = source.duplicate(true)
	for id in ids: result.state.items[id]=0
	result.state.equipment_rewards={}
	return result

func upgrade_health(doc: Dictionary) -> Dictionary:
	var player: Variant = doc.get("player")
	var data: Variant = doc.get("state")
	if not player is Dictionary or not data is Dictionary or not data.get("equipment") is Dictionary:
		return {}
	var bonus := 0
	for slot in State.SLOTS:
		var id: Variant = data.equipment.get(slot)
		if not id is String:
			return {}
		bonus += int(definitions.get(id,{}).get("hearts",0))
	var old_capacity := 5 + bonus
	if not whole(player.get("health"),1,old_capacity):
		return {}
	var capacity := (State.Hearts.BASE_HEARTS + bonus) * State.Hearts.UNITS_PER_HEART
	player.health = ceili(float(player.health) * capacity / old_capacity)
	return upgrade_lighthouse(doc)

func upgrade_lighthouse(doc: Dictionary) -> Dictionary:
	if not doc.get("state") is Dictionary:
		return {}
	doc.state.lighthouse_stage = State.LighthouseStage.AVAILABLE
	return upgrade_adventure(doc)

func upgrade_adventure(doc: Dictionary) -> Dictionary:
	var data: Variant = doc.get("state")
	if not data is Dictionary or not data.get("items") is Dictionary: return {}
	var additions := [State.MoonQuest.REWARD_ITEM,"revival_leaf"]
	var missing := additions.filter(func(id): return not data.items.has(id))
	if data.items.size()!=definitions.size()-missing.size(): return {}
	for id in missing: data.items[id] = 0
	if data.has("moonlight") and not Moonlight.progress_valid(data.moonlight): return {}
	if not data.has("moonlight"): data.moonlight = Moonlight.fresh_progress()
	State.MoonQuest.ensure(data.moonlight)
	return upgrade_turn_party(doc)

func upgrade_turn_party(doc: Dictionary) -> Dictionary:
	if not doc.get("state") is Dictionary or not doc.get("player") is Dictionary: return {}
	var data: Dictionary = doc.state
	if not data.get("items") is Dictionary or not data.get("equipment") is Dictionary: return {}
	if not data.items.has("revival_leaf"):
		if data.items.size()!=definitions.size()-1: return {}
		data.items.revival_leaf = 0
	var maximum := State.Hearts.BASE_HEALTH
	for id in data.equipment.values(): maximum+=int(definitions.get(id,{}).get("hearts",0))*State.Hearts.UNITS_PER_HEART
	if not whole(doc.player.get("health"),1,maximum): return {}
	data.turn_party = State.TurnParty.fresh(data.get("appearance",{}),int(doc.player.health),maximum)
	data.equipment_rewards = {}
	data.exploration_claims = []
	doc.version = VERSION
	migrated = true
	return doc

func has_journey(path := DEFAULT_PATH) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak") or FileAccess.file_exists(path+".auto") or FileAccess.file_exists(path+".auto.bak")

func latest_document(path := DEFAULT_PATH) -> Dictionary:
	var candidates := [path,path+".auto"]
	candidates.sort_custom(func(a: String,b: String): return FileAccess.get_modified_time(a)>FileAccess.get_modified_time(b))
	var original_error := "No saved journey was found."
	var latest: Dictionary = {}
	var latest_time := -1.0
	var latest_backup := false
	var latest_migrated := false
	for candidate in candidates:
		if not FileAccess.file_exists(candidate) and not FileAccess.file_exists(candidate+".bak"):
			continue
		var document := load_document(candidate)
		if not document.is_empty():
			var stamp := float(document.get("saved_at",FileAccess.get_modified_time(candidate)))
			if stamp>latest_time:
				latest_time = stamp
				latest = document
				latest_backup = used_backup
				latest_migrated = migrated
			continue
		original_error = last_error
		if last_error.contains("version"):
			return {}
	if not latest.is_empty():
		used_backup = latest_backup
		migrated = latest_migrated
		last_error = ""
		return latest
	last_error = original_error
	return {}

func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null:
		last_error = "No saved journey was found. Press F5 to save."
		return {}
	if file.get_length()>524288:
		last_error = "The save file is too large. Your current journey was kept."
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text())!=OK:
		last_error = "The save file could not be read. Your current journey was kept."
		return {}
	var document := upgrade(parser.data)
	if document.is_empty() or not validate(document):
		return {}
	if document.state.has("appearance"):
		document.state.appearance = State.HeroLook.normalized(document.state.appearance)
	return document

func load_document(path := DEFAULT_PATH) -> Dictionary:
	used_backup = false
	var document := _read(path)
	if not document.is_empty():
		return document
	var original_error := last_error
	# Do not silently downgrade a save from a future version.
	if original_error.contains("version"):
		return {}
	if FileAccess.file_exists(path+".bak"):
		document = _read(path+".bak")
		if not document.is_empty():
			used_backup = true
			return document
	last_error = original_error
	return {}

func write_document(document: Dictionary, path := DEFAULT_PATH) -> bool:
	document = document.duplicate(true)
	document.saved_at = Time.get_unix_time_from_system()
	if not validate(document):
		return false
	var temporary := path+".tmp"
	var file := FileAccess.open(temporary,FileAccess.WRITE)
	if file==null:
		last_error = "Could not write the save. Your previous save was kept."
		return false
	file.store_string(JSON.stringify(document,"  ")+"\n")
	file.flush()
	var error := file.get_error()
	file.close()
	if error!=OK or _read(temporary).is_empty():
		last_error = "Could not finish the save. Your previous save was kept."
		return false
	var existing_valid := not _read(path).is_empty() if FileAccess.file_exists(path) else false
	if existing_valid:
		# Copy a known-good prior document before the atomic replacement.
		var backup_error := DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(path+".bak"))
		if backup_error!=OK:
			last_error = "Could not preserve the previous save. Saving was cancelled."
			return false
	var result := DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary),ProjectSettings.globalize_path(path))
	if result!=OK:
		last_error = "Could not replace the save. Your previous save was kept."
		return false
	last_error = ""
	return true
