extends Node2D
## A view of real combat state: no timers, damage or status application here.
const Catalog := preload("res://experiments/turn_based_lab_v01/assets/combat_effects_kit_v01/effect_catalog.gd")
const Player := preload("res://experiments/turn_based_lab_v01/assets/combat_effects_kit_v01/effect_player.gd")
const ART := {
	"burn":"moonfire", "attack_up":"rally", "defence_down":"armour_break",
	"granite_guard":"granite_guard", "defending":"ward",
	"poison":"poison_status", "stun":"stun_status", "bleed":"bleed_status"
}
var symbols := {}

func clear() -> void:
	for node in symbols.values():
		remove_child(node)
		node.queue_free()
	symbols.clear()

func sync(members: Array, figures: Dictionary, enabled: bool, speed: float) -> void:
	var wanted := {}
	if enabled:
		for member in members:
			if member.hp<=0 or not figures.has(member.id): continue
			var statuses: Array = member.get("statuses",{}).keys()
			if member.get("defending",false): statuses.append("defending")
			statuses.sort()
			var visible_statuses := statuses.filter(func(id): return ART.has(id))
			for index in visible_statuses.size():
				var id: String = visible_statuses[index]
				var key: String = member.id+":"+id
				wanted[key] = true
				var figure: Node2D = figures[member.id]
				if not symbols.has(key):
					var player := Player.new()
					player.asset = Catalog.find(ART[id])
					player.loop_mode = 2
					player.auto_free = false
					player.follow_target = figure
					player.tint.a = .88
					add_child(player)
					symbols[key] = player
				var node: Node2D = symbols[key]
				var scale_factor := clampf(figure.height/185.0,1,1.35)
				var extent: Vector2 = node.asset.extent
				node.extent_override = extent*(52.0/extent.y)*scale_factor
				node.anchor_offset = Vector2((index-(visible_statuses.size()-1)*.5)*62*scale_factor,-figure.height-36*scale_factor)
				node.position = figure.position
				node.playback_speed = speed*.75
	for key in symbols.keys():
		if not wanted.has(key):
			var node: Node2D = symbols[key]
			remove_child(node)
			node.queue_free()
			symbols.erase(key)
