@tool
extends Node2D
## Reusable neighborhood boundary renderer. Saved paths and props are gathered
## by the region's existing layout baker; these runs share rendering/collision.
const Map := preload("res://experiments/overworld_2d_v01/layout.gd")
const ART := "res://experiments/overworld_2d_v01/art/mill_neighborhood_v01/boundaries_atlas.png"
const PANELS := [Rect2(72,179,709,347),Rect2(62,810,717,309)]
const POSTS := [Rect2(974,97,106,451),Rect2(925,750,208,403)]
var runs: Array[Dictionary] = []
var pieces: Array[Dictionary] = []
var water_runs: Array[Dictionary] = []
var texture: Texture2D

func bake(reference: Node2D) -> void:
	runs.clear()
	pieces.clear()
	water_runs.clear()
	texture = load(ART)
	for line in $Watercourses.get_children():
		var a := reference.to_local(line.to_global(line.points[0]))
		var b := reference.to_local(line.to_global(line.points[1]))
		water_runs.append({"a":Vector2(a.x,-a.y),"b":Vector2(b.x,-b.y),"half_width":line.width*.5})
	for line in $Boundaries.get_children():
		if not line is Line2D: continue
		for i in range(1,line.points.size()):
			var local_a := reference.to_local(line.to_global(line.points[i-1]))
			var local_b := reference.to_local(line.to_global(line.points[i]))
			var a := Vector2(local_a.x,-local_a.y)
			var b := Vector2(local_b.x,-local_b.y)
			if a.is_equal_approx(b): continue
			var run := {"a":a,"b":b,"half_depth":line.width*.5,"style":line.style,"height":line.height,"id":String(line.name)}
			runs.append(run)
			var count := maxi(1,ceili(a.distance_to(b)/2.8))
			for span in count:
				var piece := run.duplicate()
				piece.a = a.lerp(b,float(span)/count)
				piece.b = a.lerp(b,float(span+1)/count)
				piece.p = (piece.a+piece.b)*.5
				piece.kind = "property_boundary"
				pieces.append(piece)

func blocks(p: Vector2, padding := .65) -> bool:
	for race in water_runs:
		if Map.segment_distance(p,race.a,race.b)<race.half_width+padding: return true
	for run in runs:
		if Map.segment_distance(p,run.a,run.b)<run.half_depth+padding:
			return true
	return false

func append_visible(world: Node2D, into: Array[Dictionary], limit: float) -> void:
	for piece in pieces:
		var depth: float = world.view_point(piece.p).y
		if depth<4 or depth>355 or (piece.p-world.camera_ground).length()>limit-2: continue
		if minf(world.view_point(piece.a).y,world.view_point(piece.b).y)<=3: continue
		var a: Vector2 = world.project(piece.a)
		var b: Vector2 = world.project(piece.b)
		if maxf(a.x,b.x)<-40 or minf(a.x,b.x)>1960: continue
		into.append(piece)

func draw_piece(world: Node2D, canvas: CanvasItem, piece: Dictionary) -> void:
	var a: Vector2 = piece.a
	var b: Vector2 = piece.b
	var normal := (b-a).normalized().orthogonal()
	if (world.camera_ground-piece.p).dot(normal)<0: normal = -normal
	var offset: Vector2 = normal*piece.half_depth
	var height: float = piece.height
	var depth: float = world.view_point(piece.p).y
	var tint: Color = world.light_tint.lerp(world.lighting.haze,smoothstep(80,330,depth)*.7)
	if world.bend()>0:
		tint.a *= 1.0-smoothstep(world.horizon_radius()-5,world.horizon_radius()-2,piece.p.distance_to(world.camera_ground))
	face(canvas,PANELS[piece.style],[world.project(a+offset,height),world.project(b+offset,height),world.project(b+offset),world.project(a+offset)],tint)
	if piece.style==1:
		# The coping has actual thickness; lateral walls remain grounded.
		face(canvas,Rect2(80,812,680,38),[world.project(a+offset,height),world.project(b+offset,height),world.project(b-offset,height),world.project(a-offset,height)],tint.lightened(.08))
	# Small end posts retain thickness even when a fence is viewed edge-on.
	for p in [a,b]:
		var half: float = .105 if piece.style==0 else .20
		var across: Vector2 = world.camera_right()*half
		face(canvas,POSTS[piece.style],[world.project(p-across,height+.08),world.project(p+across,height+.08),world.project(p+across),world.project(p-across)],tint)

func face(canvas: CanvasItem, art: Rect2, points: PackedVector2Array, tint: Color) -> void:
	if Geometry2D.triangulate_polygon(points).is_empty(): return
	var start := art.position/texture.get_size()
	var end := art.end/texture.get_size()
	canvas.draw_polygon(points,PackedColorArray([tint]),PackedVector2Array([start,Vector2(end.x,start.y),end,Vector2(start.x,end.y)]),texture)
