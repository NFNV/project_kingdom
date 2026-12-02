extends SceneTree
const ROOT := "res://experiments/anime_hub_demo_v07/assets/exploration_rewards_v01/"
const Catalog := preload(ROOT+"reward_catalog.gd")
const Prop := preload(ROOT+"reward_prop.gd")
var stage: Node2D
var checks := 0
var failures: Array[String]=[]
var events := {"collect":0,"activate":0,"open":0,"unlock":0,"locked":0}
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		push_error(label)
func node_for(id: String, at: Vector2) -> Node2D:
	var node := Node2D.new()
	node.set_script(Prop)
	node.asset=Catalog.find(id)
	node.position=at
	stage.add_child(node)
	node.collected.connect(func(_id): events.collect+=1)
	node.activated_changed.connect(func(_active): events.activate+=1)
	node.opened_container.connect(func(): events.open+=1)
	node.unlocked.connect(func(): events.unlock+=1)
	node.locked_attempted.connect(func(): events.locked+=1)
	return node
func settle() -> void:
	await process_frame
	await physics_frame
	await physics_frame
func blocked(point: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position=point
	return not stage.get_world_2d().direct_space_state.intersect_point(query).is_empty()
func run() -> void:
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	check(Catalog.IDS.size()==12,"Twelve reusable exploration paintings")
	var categories := {}
	for record in manifest.assets:
		var data: Resource=Catalog.find(record.id)
		categories[data.category]=true
		check(FileAccess.get_sha256(ROOT+record.file)==record.sha256,record.id+": original PNG preserved")
		var img: Image=data.texture.get_image()
		check(img.get_pixel(0,0).a<.01 and img.has_mipmaps(),record.id+": transparent padding and mipmaps")
		check(data.source_rect.size.x>0 and data.reference_width>0,record.id+": calibrated crop and scale")
		if record.has("base_bounds"):
			var base: Array=record.base_bounds
			check(absf(data.reference_width-base[2])<.01 and absf(data.contact_pixel.x-(base[0]+base[2]*.5))<.01,record.id+": ground contact is calibrated from the fixed base")
		var packed: PackedScene=load(ROOT+"props/"+record.id+".tscn")
		var prop: Node2D=packed.instantiate()
		check(prop.asset.asset_id==record.scene_asset and prop.current_asset()==data,record.id+": reusable scene shows the intended state")
		prop.free()
	check(categories.has_all(["herb","ore","loot","relic","switch","container"]),"All six exploration categories are available")
	stage=Node2D.new()
	root.add_child(stage)
	var collectibles: Array[Node2D]=[]
	for i in 8: collectibles.append(node_for(Catalog.IDS[i],Vector2(100+i*250,300)))
	var lever := node_for("switch_rest",Vector2(100,700))
	var chest := node_for("container_locked",Vector2(700,700))
	chest.locked=true
	await settle()
	for prop in collectibles:
		check(prop.interact()=="collected" and prop.claimed,prop.asset.asset_id+": collection succeeds")
		check(prop.interact()=="spent",prop.asset.asset_id+": duplicate collection is refused")
	check(events.collect==8,"Exactly one collection event for each prop")
	await settle()
	for prop in collectibles: check(not blocked(prop.position),prop.asset.asset_id+": claimed resource clears its ground")
	check(blocked(chest.position),"Locked coffer has ground collision")
	check(chest.interact()=="locked" and not chest.opened and events.open==0 and events.locked==1,"A locked attempt cannot open or grant loot")
	check(chest.unlock() and not chest.unlock() and events.unlock==1,"Unlock succeeds once")
	check(chest.interact()=="opened" and chest.current_asset().asset_id=="container_open","Unlocked coffer switches to its empty painting")
	check(chest.interact()=="spent" and events.open==1,"Opened container cannot replay its opening event")
	await settle()
	check(blocked(chest.position),"Open coffer keeps the same physical base")
	check(lever.interact()=="activated" and lever.current_asset().asset_id=="switch_active","Lever displays the activated painting")
	var active: Dictionary=lever.snapshot_state()
	check(lever.interact()=="deactivated" and lever.current_asset().asset_id=="switch_rest","Lever returns to its resting painting")
	var before: Dictionary=events.duplicate()
	check(lever.restore_state(active) and lever.activated and events==before,"Restoring a lever does not replay activation")
	var opened: Dictionary=chest.snapshot_state()
	check(chest.restore_state(opened) and chest.opened and events==before,"Restoring an opened coffer cannot replay its reward")
	for prop in collectibles:
		var saved: Dictionary=prop.snapshot_state()
		check(prop.restore_state(saved) and prop.interact()=="spent",prop.asset.asset_id+": saved collection remains spent")
	check(events==before,"Loading collected resources never emits new collection events")
	var original: Dictionary=chest.snapshot_state()
	check(not chest.restore_state({"locked":true,"claimed":false,"activated":false,"opened":true}) and chest.snapshot_state()==original,"Contradictory open/locked state is rejected without mutation")
	check(not chest.restore_state({"locked":"false","claimed":false,"activated":false,"opened":true}),"Malformed state is rejected")
	for pair in [["switch_rest","switch_active"],["container_locked","container_open"]]:
		var a: Resource=Catalog.find(pair[0])
		var b: Resource=Catalog.find(pair[1])
		check(a.footprint==b.footprint,pair[0]+": alternate painting keeps the same ground footprint")
		check(a.display_width==b.display_width,pair[0]+": alternate painting uses the same calibrated base span")
	print("EXPLORATION REWARD CHECKS ",checks-failures.size(),"/",checks," FAILURES ",failures)
	FileAccess.open(ROOT+"test_results.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"passed":checks-failures.size(),"failures":failures},"  "))
	stage.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
