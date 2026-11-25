extends SceneTree
const Layout := preload("res://experiments/overworld_2d_v01/palestone_layout.gd")
const Route := preload("res://experiments/overworld_2d_v01/palestone_route.gd")
var checks := 0
var failures: Array[String] = []
var layout: Node2D
func _initialize() -> void: run.call_deferred()
func check(ok: bool, words: String) -> void:
	checks += 1
	if not ok:
		failures.append(words)
		push_error(words)
func detail(at: Vector2) -> Color:
	return layout.road_detail.get_pixelv(Vector2i((at-layout.mask_bounds.position)*layout.pixels_per_unit))
func stone(at: Vector2) -> Color:
	return layout.stone_layout.get_pixelv(Vector2i((at-layout.mask_bounds.position)*layout.pixels_per_unit))
func bake() -> void:
	layout.clear_layout()
	layout.collect_layout(layout)
	layout.bake_surfaces(Rect2(-16,-16,32,32),8)
func run() -> void:
	layout = Layout.new()
	for name in ["Roads","Squares","Clearings","Scenery"]:
		var folder := Node2D.new()
		folder.name = name
		layout.add_child(folder)
	root.add_child(layout)
	var road := Route.new()
	road.name = "CountryRoad"
	road.width = 6
	road.width_variation = 0
	road.curve = Curve2D.new()
	road.curve.bake_interval = .5
	road.curve.add_point(Vector2(-12,0))
	road.curve.add_point(Vector2(12,0))
	layout.get_node("Roads").add_child(road)
	var branch := Route.new()
	branch.name = "Branch"
	branch.width = 5
	branch.width_variation = 0
	branch.curve = Curve2D.new()
	branch.curve.add_point(Vector2.ZERO)
	branch.curve.add_point(Vector2(0,-12))
	layout.get_node("Roads").add_child(branch)
	bake()
	check(layout.routes.size()==2 and layout.routes[0].wear==road.wear,"Editable curve nodes supply the reusable road renderer")
	check(layout.mask.get_size()==Vector2i(256,256) and layout.road_detail.get_size()==layout.mask.get_size(),"Coverage and wear fields share exact ground coordinates")
	check(layout.stone_layout.get_size()==layout.mask.get_size() and layout.stone_layout.get_format()==Image.FORMAT_RGF,"Painted borders retain precise signed lateral position and arc length")
	check(layout.surface_at(Vector2(-8,0)).r>.99 and layout.surface_at(Vector2(-8,4)).r==0,"A route paints its width without spilling onto nearby grass")
	check(layout.surface_at(Vector2.ZERO).r>.99 and layout.surface_at(Vector2(0,8)).r>.99,"A generated T junction joins both routes without a grass gap")
	check(detail(Vector2(-8,1.4)).r>.4 and detail(Vector2(-8,-1.4)).r>.4,"Both wheel-wear lanes follow the road")
	check(detail(Vector2(-8,0)).r<.01 and detail(Vector2(-8,0)).g>.99,"The center is distinct from the worn wheel lanes")
	check(detail(Vector2(-8,2.7)).b>.5 and detail(Vector2(-8,0)).b==0,"Natural shoulders stay at the edge rather than stamping segment caps through the center")
	check(detail(Vector2.ZERO).a>.99 and detail(Vector2(-8,0)).a==0,"Junction blending suppresses crossing tracks only where routes meet")
	check(stone(Vector2(-8,1.4)).r*stone(Vector2(-8,-1.4)).r<0,"The two curb edges have distinct signed road coordinates")
	check(stone(Vector2(-9,0)).g<stone(Vector2(-8,0)).g and stone(Vector2(-8,0)).g<stone(Vector2(-7,0)).g,"Curb blocks advance continuously along the curve")
	var phase: Color = stone(Vector2(-8,1.4))
	road.curve.bake_interval = 2
	bake()
	check(absf(stone(Vector2(-8,1.4)).r-phase.r)<.001 and absf(stone(Vector2(-8,1.4)).g-phase.g)<.001,"Changing curve sampling preserves curb position and repetition phase")
	var continuous := true
	for x in range(-10,11):
		continuous = continuous and detail(Vector2(x,0)).b==0
	check(continuous,"Changing curve sampling never adds repeated shoulder rings down the road")
	var first: PackedByteArray = layout.road_detail.get_data()
	bake()
	check(first==layout.road_detail.get_data(),"Generated wear is deterministic across reloads")
	road.wear = 0
	bake()
	check(detail(Vector2(-8,1.4)).r==0,"The Inspector's Wear setting can remove wheel ruts")
	road.surface = 2
	road.wear = .45
	bake()
	check(layout.surface_at(Vector2(-8,0)).b>.99 and detail(Vector2(-8,1.4)).r==0,"Stone paving uses its own material without dirt cart tracks")
	check(absf(detail(Vector2(-8,0)).g-.45)<.01,"Stone wear controls the painted weathering variant without adding grass tracks")
	road.surface = 3
	bake()
	check(layout.surface_at(Vector2(-8,0)).a>.99,"Forest dirt remains available as a separate preset")
	road.width = 2
	bake()
	check(detail(Vector2(-8,0)).g==0 and detail(Vector2(-8,.45)).r==0,"Narrow footpaths do not acquire cart-road tracks or a grassy median")
	road.width = 6
	road.surface = 0
	road.curve.set_point_position(0,Vector2(-12,-4))
	road.curve.set_point_position(1,Vector2(12,-4))
	bake()
	check(layout.surface_at(Vector2(-8,0)).r==0 and layout.surface_at(Vector2(-8,4)).r>.99,"Dragging the curve regenerates the complete road and its details")
	var square := Polygon2D.new()
	square.polygon = PackedVector2Array([Vector2(-10,-3),Vector2(-6,-3),Vector2(-6,-5),Vector2(-10,-5)])
	layout.get_node("Squares").add_child(square)
	bake()
	check(layout.surface_at(Vector2(-8,4)).b==1 and detail(Vector2(-8,4)).a==1,"Plazas blend over connecting routes and suppress inherited wheel tracks")
	# A new L bend must turn the border field, not keep a screen-axis strip.
	road.curve.clear_points()
	road.curve.add_point(Vector2(-12,0))
	road.curve.add_point(Vector2(-4,0))
	road.curve.add_point(Vector2(-4,-10))
	bake()
	check(stone(Vector2(-4,7)).g>stone(Vector2(-8,0)).g and absf(stone(Vector2(-4,7)).r)<.1,"Borders turn with a bent road and retain cumulative distance through the corner")
	layout.queue_free()
	await process_frame
	print("GENERATED ROAD CHECKS ",checks," FAILURES ",failures)
	quit(0 if failures.is_empty() else 1)
