extends SceneTree
const ROOT := "res://experiments/overworld_2d_v01/art/boundary_kit_v01/"
const Catalog := preload(ROOT+"boundary_catalog.gd")
const Piece := preload(ROOT+"boundary_piece.gd")
const Run := preload(ROOT+"boundary_run.gd")
var failures: Array[String]=[]
var checks := 0
var stage: Node2D
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		push_error(label)
func blocked(point: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position=point
	return not stage.get_world_2d().direct_space_state.intersect_point(query).is_empty()
func make_piece(id: String, point: Vector2) -> Node2D:
	var node := Node2D.new()
	node.set_script(Piece)
	node.asset=Catalog.find(id)
	node.position=point
	stage.add_child(node)
	return node
func settle() -> void:
	await process_frame
	await physics_frame
	await physics_frame
func run() -> void:
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	check(Catalog.IDS.size()==12,"Twelve reusable boundary paintings")
	for record in manifest.assets:
		var data: Resource=Catalog.find(record.id)
		check(FileAccess.get_sha256(ROOT+record.file)==record.sha256,record.id+": original art is preserved")
		var img: Image=data.texture.get_image()
		check(img.get_pixel(0,0).a<.01 and img.has_mipmaps(),record.id+": transparent padding and mipmaps")
		check(data.source_rect.size.x>0 and data.source_rect.size.y>0,record.id+": calibrated source crop")
		var scene: PackedScene=load(ROOT+"pieces/"+record.id+".tscn")
		var instance: Node2D=scene.instantiate()
		check(instance.asset==data,record.id+": reusable scene shares its resource")
		instance.free()
	stage=Node2D.new()
	root.add_child(stage)
	var gate := make_piece("timber_gate_closed",Vector2(100,100))
	var broken_ids := ["timber_broken","hedge_gap","stone_broken"]
	for i in broken_ids.size(): make_piece(broken_ids[i],Vector2(100,250+i*150))
	var fence := Node2D.new()
	fence.set_script(Run)
	fence.panel=Catalog.find("timber_panel")
	fence.support=Catalog.find("timber_post")
	fence.points=PackedVector2Array([Vector2.ZERO,Vector2(384,0),Vector2(576,48)])
	fence.position=Vector2(600,100)
	stage.add_child(fence)
	await settle()
	check(blocked(Vector2(196,100)),"Closed gate blocks its center")
	gate.gate_open=true
	await settle()
	check(not blocked(Vector2(196,100)),"Open gate clears the center")
	check(blocked(Vector2(108,100)),"Open gate retains hinge-side collision")
	gate.gate_open=false
	await settle()
	check(blocked(Vector2(196,100)),"Closing a gate restores collision")
	for i in broken_ids.size():
		var y := 250+i*150
		check(not blocked(Vector2(196,y)),broken_ids[i]+": visible break is passable")
		check(blocked(Vector2(120,y)) and blocked(Vector2(272,y)),broken_ids[i]+": surviving sides block")
	var supports := 0
	var panels := 0
	for piece in fence.generated.get_children():
		if piece.asset.asset_id=="timber_post": supports+=1
		else: panels+=1
	check(panels==4 and supports==5,"Bent run repeats panels and shares exactly one support at every join")
	check(fence.generated.get_children().all(func(p): return p.get_node("End").position==p.end_point),"Assembly sockets match each actual ground span")
	print("BOUNDARY KIT CHECKS ",checks-failures.size(),"/",checks," FAILURES ",failures)
	stage.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
