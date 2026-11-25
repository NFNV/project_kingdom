extends "res://experiments/overworld_2d_v01/wildlife_animal.gd"
## A saved rock perch is an elevated landing, not walkable scenery for the rider.
@export_range(0.0,3.0,.05) var perch_height := 0.0

func ground_valid(at: Vector2) -> bool:
	if not world.Map.safe_ground(at,world.bridge_center.x): return false
	var shore: float = world.Map.coast_x(at.y)-at.x
	if shore<1.5 or shore>24: return false
	if ground_height(at)>0: return true
	return world.can_stand(at)

func ground_height(at: Vector2) -> float:
	return perch_height if perch_height>0 and at.distance_to(home)<.45 else 0.0

func can_travel_to(candidate: Vector2, fleeing: bool) -> bool:
	if ground_height(ground)>0 or ground_height(candidate)>0: return true
	return super.can_travel_to(candidate,fleeing)

func goal_around(origin: Vector2, fleeing := false) -> Vector2:
	if not fleeing and perch_height>0 and ground.distance_to(home)>1.5 and random.randf()<.35:
		return home
	return super.goal_around(origin,fleeing)

func begin_move(destination: Vector2, next_state: String) -> void:
	if next_state=="step" and (ground_height(ground)>0 or ground_height(destination)>0):
		next_state = "flight"
	super.begin_move(destination,next_state)
