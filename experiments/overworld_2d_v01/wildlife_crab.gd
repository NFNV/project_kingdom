extends "res://experiments/overworld_2d_v01/wildlife_animal.gd"
## The dry sand strip follows the real coastline rather than a screen-space band.
@export var minimum_shore_distance := 1.8
@export var maximum_shore_distance := 12.0

func ground_valid(at: Vector2) -> bool:
	var shore: float = world.Map.coast_x(at.y)-at.x
	if at.y<300 or shore<minimum_shore_distance or shore>maximum_shore_distance: return false
	var surface: Color = world.region_layout.surface_at(at)
	if maxf(maxf(surface.r,surface.g),maxf(surface.b,surface.a))>.15: return false
	return world.can_stand(at)
