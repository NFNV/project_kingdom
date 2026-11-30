extends Resource
## Editable battle action. Presentation still uses the shared action clock.
@export var id := ""
@export var display_name := ""
@export var cost := 0
@export_enum("enemy","party","self") var side := "enemy"
@export var power := 0
@export var physical := false
@export var attack_scale := 0.0
@export_enum("none","fire","wind","moon") var element := "none"
@export var all_targets := false
@export var healing := false
@export var mana_restore := false
@export var revival := false
@export var consumable := false
@export var status_id := ""
@export var status_turns := 2
@export var status_blocked_by_guard := false
@export var effect := "slash"
@export_multiline var description := ""

func action() -> Dictionary:
 return {"name":display_name,"cost":cost,"side":side,"power":power,"physical":physical,"attack_scale":attack_scale,"element":element,"all":all_targets,"heal":healing,"mp_restore":mana_restore,"revive":revival,"item":consumable,"status":status_id,"status_turns":status_turns,"status_blocked_by_guard":status_blocked_by_guard,"effect":effect,"description":description}
