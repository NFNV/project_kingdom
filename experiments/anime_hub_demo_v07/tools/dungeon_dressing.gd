extends RefCounted
## Shared authored placement scenes, with ground footprints in the hub's path grid.
const ROOT := "res://experiments/anime_hub_demo_v07/assets/dungeon_dressing_v01/placements/"
const SCENES := {
	"moonlight_passage":"passage_landing.tscn",
	"moonlight_cistern":"undercroft_niche.tscn",
	"moonlight_chapel":"chapel_entrance.tscn"
}

static func build(hub: Node2D) -> Array[Node2D]:
	var props: Array[Node2D]=[]
	if not SCENES.has(hub.zone): return props
	var group: Node2D=load(ROOT+SCENES[hub.zone]).instantiate()
	hub.world.add_child(group)
	for prop in group.get_children():
		props.append(prop)
		# The prop supplies physical ground collision. Register the same rectangles
		# with click-to-move, so navigation plans around the visible stonework.
		var size: Vector2=prop.painted_size()
		for footprint in prop.asset.footprints:
			var polygon := PackedVector2Array()
			for corner in [footprint.position,Vector2(footprint.end.x,footprint.position.y),footprint.end,Vector2(footprint.position.x,footprint.end.y)]:
				polygon.append(hub.zone_root.to_local(prop.to_global(corner*size)))
			hub.blockers.append(polygon)
	return props
