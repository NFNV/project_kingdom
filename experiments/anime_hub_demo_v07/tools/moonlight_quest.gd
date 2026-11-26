extends RefCounted
## Quest objectives begin at acceptance; dungeon loot and door history stay separate.
const ID := "moonlit_roots"
const REWARD_ITEM := "moonroot_charm"
const REWARD_COINS := 30
const ZONES := ["moonlight_forest","moonlight_passage","moonlight_cistern","moonlight_chapel"]
# service_open is retired, but remains readable in existing journeys.
const FLAGS := ["accepted","rewarded","clue","archive_read","passage_cache","cistern_cache","service_open"]
const STEPS := ["castle","passage","winch","captain","relic"]

static func fresh() -> Dictionary:
	return {"accepted":false,"rewarded":false,"clue":false,"archive_read":false,"passage_cache":false,"cistern_cache":false,"service_open":false,"visited":[],"steps":[]}

static func data(progress: Dictionary) -> Dictionary:
	var quest: Dictionary = progress.get("adventure",fresh())
	if not quest.has("steps"):
		quest = quest.duplicate(true)
		quest.steps = STEPS.duplicate() if quest.rewarded else []
	return quest

static func ensure(progress: Dictionary) -> Dictionary:
	if not progress.has("adventure"): progress.adventure = fresh()
	var quest: Dictionary = progress.adventure
	# Version eight inferred objectives from old exploration. Clear those inferred
	# checks once, while retaining acceptance, collected supplies and final rewards.
	if not quest.has("steps"):
		quest.steps = STEPS.duplicate() if quest.rewarded else []
		quest.visited = ZONES.duplicate() if quest.rewarded else []
		quest.clue = quest.rewarded
	# Keep old completed vaults physically accessible, without awarding quest credit.
	if "vault_keeper" in progress.get("defeated",[]) or progress.get("vault_claimed",false):
		progress.winch = true
	return quest

static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.size() not in [8,9]: return false
	for flag in FLAGS:
		if not value.get(flag) is bool: return false
	if not value.get("visited") is Array or value.visited.size()>4: return false
	var seen := {}
	for zone in value.visited:
		if zone not in ZONES or seen.has(zone): return false
		seen[zone] = true
	if value.has("steps"):
		if value.size()!=9 or not value.steps is Array or value.steps.size()>STEPS.size(): return false
		seen.clear()
		for step in value.steps:
			if step not in STEPS or seen.has(step): return false
			seen[step] = true
		if not value.accepted and not value.steps.is_empty(): return false
		if "relic" in value.steps and "captain" not in value.steps: return false
		if value.rewarded and value.steps.size()!=STEPS.size(): return false
	elif value.size()!=8: return false
	return not value.rewarded or value.accepted

static func record(progress: Dictionary, step: String) -> bool:
	var quest := ensure(progress)
	if not quest.accepted or quest.rewarded or step not in STEPS or step in quest.steps: return false
	if step=="relic" and "captain" not in quest.steps: return false
	quest.steps.append(step)
	if step=="castle": quest.clue = true
	return true

static func note_visit(progress: Dictionary, zone: String) -> bool:
	var quest := ensure(progress)
	if not quest.accepted or quest.rewarded: return false
	var changed := false
	if zone not in quest.visited:
		quest.visited.append(zone)
		changed = true
	if zone=="moonlight_passage":
		changed = record(progress,"castle") or changed
		changed = record(progress,"passage") or changed
	elif zone=="moonlight_chapel" and progress.get("winch",false):
		changed = record(progress,"winch") or changed
	return changed

static func found_castle(progress: Dictionary) -> bool:
	return "castle" in data(progress).steps

static func text(progress: Dictionary) -> String:
	var quest := data(progress)
	if quest.rewarded: return "Beneath the Moonlit Roots complete. The relic is safe with Elder Mallow."
	if not quest.accepted: return "Garden Square: accept Beneath the Moonlit Roots at the quest board."
	if "relic" in quest.steps: return "Return the moonlit relic to Elder Mallow in Garden Square."
	if not found_castle(progress): return "Moonlight Forest: find the castle and read the waystone by its steps."
	if "passage" not in quest.steps: return "Enter the castle and descend into the Lower Passages."
	if "winch" not in quest.steps: return "Climb the far stairs into the Undercroft. Turn the eastern winch."
	return "Root Chapel: defeat Blackthorn Captain and recover the relic from his vault chest."

static func entry(progress: Dictionary) -> Dictionary:
	var quest := data(progress)
	return {
		"id":ID,"title":"Beneath the Moonlit Roots","giver":"Elder Mallow · Garden Square",
		"status":"Completed" if quest.rewarded else ("Ready to return" if "relic" in quest.steps else ("Active" if quest.accepted else "Available")),
		"summary":"Recover the moonlit relic from the castle beneath Moonlight Forest. The old guard still protects the chapel.",
		"route":"Moonlight Forest → Lower Passages → Undercroft → Root Chapel → Elder Mallow.",
		"reward":"30 coins + Moonroot charm (+1 heart, faster Wind recharge).",
		"objectives":[
			{"text":"Accept Mallow's notice","done":quest.accepted},
			{"text":"Find the ruined castle","done":"castle" in quest.steps},
			{"text":"Explore the Lower Passages","done":"passage" in quest.steps},
			{"text":"Open the path to Root Chapel","done":"winch" in quest.steps},
			{"text":"Defeat Blackthorn Captain","done":"captain" in quest.steps},
			{"text":"Recover the relic from the vault","done":"relic" in quest.steps},
			{"text":"Return to Elder Mallow","done":quest.rewarded}
		]}
