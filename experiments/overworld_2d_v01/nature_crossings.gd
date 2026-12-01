@tool
extends Resource
## Shared art placement and walkable centre lines for the small stream crossings.
@export var sites: Array[Dictionary] = []

func allows(point: Vector2) -> bool:
	for site in sites:
		var path: PackedVector2Array = site.path
		for i in range(1,path.size()):
			if point.distance_to(Geometry2D.get_closest_point_to_segment(point,path[i-1],path[i]))<site.half_width: return true
	return false

func height_at(point: Vector2) -> float:
	for site in sites:
		if site.rise<=0: continue
		var path: PackedVector2Array = site.path
		for i in range(1,path.size()):
			var near := Geometry2D.get_closest_point_to_segment(point,path[i-1],path[i])
			if point.distance_to(near)<site.half_width:
				var t := clampf((near-path[0]).length()/path[0].distance_to(path[-1]),0,1)
				return site.rise*sin(t*PI)
	return 0.0
