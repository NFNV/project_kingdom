extends "res://experiments/anime_hub_demo_v07/assets/moonlight_guard/fireflies.gd"
## Stable map-space swarms, projected through the same curved view as scenery.
const CELL_SIZE := 16.0
const MOTES_PER_CELL := 2
var world: Node2D
var cells: Dictionary = {}
var visible_ids: Array[int] = []

func rebuild() -> void:
	if not is_instance_valid(batch) or not is_instance_valid(world): return
	motes.clear()
	cells.clear()
	batch.multimesh.instance_count = amount
	for y in range(floori(area.position.y/CELL_SIZE),ceili(area.end.y/CELL_SIZE)):
		for x in range(floori(area.position.x/CELL_SIZE),ceili(area.end.x/CELL_SIZE)):
			var cell := Vector2i(x,y)
			var random := RandomNumberGenerator.new()
			random.seed = pattern_seed ^ (x*73856093) ^ (y*19349663)
			var indices: Array[int] = []
			for i in MOTES_PER_CELL:
				var at := Vector2(cell)*CELL_SIZE+Vector2(random.randf_range(1,15),random.randf_range(1,15))
				if not area.has_point(at) or not world.Map.safe_ground(at,world.bridge_center.x): continue
				indices.append(motes.size())
				motes.append({"at":at,"phase":random.randf()*TAU,"size":random.randf_range(insect_size.x,insect_size.y),"speed":random.randf_range(.25,.65),"flutter":random.randf()})
			if not indices.is_empty(): cells[cell] = indices
	update_motes()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or night_weight<=.005: return
	if not world.paused and not world.region_map and not world.transitioning: elapsed += delta
	update_motes()

func ground_position(index: int) -> Vector2:
	var mote: Dictionary = motes[index]
	# A small local flight path in map units; the camera never enters this motion.
	return mote.at+Vector2(sin(elapsed*mote.speed+mote.phase)*.65,cos(elapsed*mote.speed*.8+mote.phase)*.45)

func hover_height(index: int) -> float:
	var mote: Dictionary = motes[index]
	return .45+.15*sin(elapsed*mote.speed+mote.phase)

func update_motes() -> void:
	if not is_instance_valid(batch) or not is_instance_valid(world): return
	visible_ids.clear()
	var limit: float = world.horizon_radius()
	var origin := Vector2i((world.camera_ground/CELL_SIZE).floor())
	var reach := ceili(limit/CELL_SIZE)+1
	# Visit only nearby cells. Their seeds and anchors stay fixed when cells leave
	# the view, so returning to a clearing restores the same insects.
	for y in range(origin.y-reach,origin.y+reach+1):
		for x in range(origin.x-reach,origin.x+reach+1):
			for index in cells.get(Vector2i(x,y),[]):
				var at := ground_position(index)
				var relative: Vector2 = world.view_point(at)
				var distance: float = world.camera_ground.distance_to(at)
				if relative.y<4 or distance>limit: continue
				var point: Vector2 = world.project(at,hover_height(index))
				if not Rect2(-24,0,1968,1104).has_point(point): continue
				var opacity := smoothstep(4,10,relative.y)*(1.0-smoothstep(limit-12,limit,distance))
				if opacity<=.005: continue
				var mote: Dictionary = motes[index]
				var size := minf(16,float(mote.size)*world.CAMERA_LEAD/relative.y)
				var slot := visible_ids.size()
				batch.multimesh.set_instance_transform_2d(slot,Transform2D(0,Vector2.ONE*size,0,point))
				batch.multimesh.set_instance_custom_data(slot,Color(mote.phase/TAU,mote.flutter,0,opacity))
				visible_ids.append(index)
				if visible_ids.size()>=amount: break
			if visible_ids.size()>=amount: break
		if visible_ids.size()>=amount: break
	batch.multimesh.visible_instance_count = visible_ids.size()
