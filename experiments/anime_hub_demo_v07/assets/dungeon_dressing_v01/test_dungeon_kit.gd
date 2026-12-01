extends SceneTree
const ROOT := "res://experiments/anime_hub_demo_v07/assets/dungeon_dressing_v01/"
const Catalog := preload(ROOT+"dungeon_catalog.gd")
const Prop := preload(ROOT+"dungeon_prop.gd")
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
func make_prop(id: String, point: Vector2) -> Node2D:
	var node := Node2D.new()
	node.set_script(Prop)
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
	check(Catalog.IDS.size()==16,"Sixteen reusable dungeon paintings")
	for record in manifest.assets:
		var data: Resource=Catalog.find(record.id)
		check(FileAccess.get_sha256(ROOT+record.file)==record.sha256,record.id+": original painting preserved")
		var img: Image=data.texture.get_image()
		check(img.get_pixel(0,0).a<.01 and img.has_mipmaps(),record.id+": transparent padding and mipmaps")
		check(data.source_rect.size.x>0 and data.source_rect.size.y>0,record.id+": calibrated crop")
		var scene: PackedScene=load(ROOT+"props/"+record.id+".tscn")
		var node: Node2D=scene.instantiate()
		check(node.asset==data,record.id+": reusable scene shares its resource")
		node.free()
	stage=Node2D.new()
	root.add_child(stage)
	var arches: Array[Node2D]=[]
	for i in 2: arches.append(make_prop(["arch_round","arch_rooted"][i],Vector2(200+i*550,300)))
	var doors: Array[Node2D]=[]
	for i in 2: doors.append(make_prop(["door_oak","door_iron"][i],Vector2(1300+i*500,300)))
	var roots := make_prop("roots_floor",Vector2(200,600))
	var candle := make_prop("candles_cluster",Vector2(750,600))
	var column := make_prop("column_intact",Vector2(1300,600))
	var banner := make_prop("banner_castle",Vector2(1800,600))
	await settle()
	for arch in arches:
		check(not blocked(arch.position),arch.asset.asset_id+": center passage stays open")
		check(arch.body.get_child_count()==2,arch.asset.asset_id+": only piers have collision")
		for foot in arch.asset.footprints:
			check(blocked(arch.position+(foot.position+foot.size*.5)*arch.painted_size()),arch.asset.asset_id+": pier blocks at its ground contact")
	for door in doors: check(blocked(door.position),door.asset.asset_id+": closed leaf blocks")
	for door in doors: door.door_open=true
	await settle()
	for door in doors: check(not blocked(door.position),door.asset.asset_id+": open leaf clears passage")
	for door in doors: door.door_open=false
	await settle()
	for door in doors: check(blocked(door.position),door.asset.asset_id+": closing restores collision")
	check(not blocked(roots.position),"Low floor roots are passable dressing")
	check(not blocked(banner.position),"Wall banners do not obstruct walking")
	check(is_instance_valid(candle.glow),"Candle artwork includes a separate live light pool")
	candle.candlelight=false
	await settle()
	check(not is_instance_valid(candle.glow),"Candle light can be disabled independently")
	var target := Marker2D.new()
	target.position=column.position-Vector2(0,100)
	stage.add_child(target)
	column.occlusion_target=target
	column._process(.3)
	check(column.self_modulate.a<.6,"Tall prop fades for a player behind its painted silhouette")
	target.position=column.position+Vector2(0,100)
	column._process(.3)
	check(column.self_modulate.a>.99,"Tall prop restores opacity when player moves in front")
	for name in ["passage_doorway","rooted_doorway"]:
		var doorway: Node2D=load(ROOT+"assemblies/"+name+".tscn").instantiate()
		check(doorway.get_node("Arch").asset.placement=="frame" and doorway.get_node("Door").asset.placement=="door",name+": frame and working leaf are separately editable")
		doorway.free()
	print("DUNGEON KIT CHECKS ",checks-failures.size(),"/",checks," FAILURES ",failures)
	FileAccess.open(ROOT+"test_results.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"passed":checks-failures.size(),"failures":failures},"  "))
	stage.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
