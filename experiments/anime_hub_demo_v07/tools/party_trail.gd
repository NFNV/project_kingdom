extends RefCounted
## Arc-length breadcrumbs shared by foot travel and the projected overworld.
var metric := Vector2.ONE
var retained := 500.0
var teleport_distance := 220.0
var points: Array[Vector2] = []
var distances: Array[float] = []
var total := 0.0
func distance(a: Vector2, b: Vector2) -> float:
 return ((a-b)*metric).length()
func seed(path: PackedVector2Array) -> void:
 points.clear()
 distances.clear()
 total = 0
 for at in path: append(at)
func append(at: Vector2) -> bool:
 if points.is_empty():
  points.append(at)
  distances.append(total)
  return true
 var moved := distance(at,points[-1])
 if moved>teleport_distance: return false
 if moved<.0001: return true
 total+=moved
 points.append(at)
 distances.append(total)
 while points.size()>2 and distances[1]<total-retained:
  points.pop_front()
  distances.pop_front()
 return true
func sample(progress: float) -> Vector2:
 if points.is_empty(): return Vector2.ZERO
 if progress<=distances[0]: return points[0]
 for index in range(1,points.size()):
  if progress<=distances[index]:
   return points[index-1].lerp(points[index],inverse_lerp(distances[index-1],distances[index],progress))
 return points[-1]
func next_stop(progress: float, limit: float) -> float:
 # Stop at each bend instead of drawing a chord across the corner of a wall.
 for value in distances:
  if value>progress+.0001: return minf(limit,value)
 return limit
