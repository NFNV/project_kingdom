extends SceneTree
const ROOT := "res://experiments/overworld_2d_v01/art/nature_shore_kit_v01/"
const Catalog := preload(ROOT+"nature_catalog.gd")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		push_error(label)

func run() -> void:
	var entries: Array[Resource] = Catalog.all()
	check(entries.size()==28,"Complete 28-piece library")
	check(Catalog.find("../unknown")==null,"Unknown asset IDs are rejected")
	var counts := {"forest":0,"shore":0}
	var hashes := {}
	for asset in entries:
		check(asset!=null,"Catalog entry loads")
		if asset==null: continue
		var id: String = asset.asset_id
		counts[asset.category]+=1
		var path: String = ROOT+"textures/"+id+".png"
		var digest := FileAccess.get_sha256(path)
		check(not hashes.has(digest),id+": individually painted source")
		hashes[digest]=true
		var image: Image = asset.texture.get_image()
		check(image!=null and image.has_mipmaps(),id+": imports with mipmaps")
		check(image.get_pixel(0,0).a==0 and image.get_pixel(image.get_width()-1,image.get_height()-1).a==0,id+": genuine transparent padding")
		check(Rect2i(Vector2i.ZERO,image.get_size()).encloses(asset.source_rect),id+": crop stays within original texture")
		var anchor: Vector2 = asset.anchor_uv()
		check(anchor.x>=0 and anchor.x<=1 and anchor.y>=0 and anchor.y<=1,id+": calibrated contact stays within its source crop")
		check(asset.map_height>0 and asset.footprint.x>0 and asset.footprint.y>0,id+": positive scale and footprint guidance")
		check(not asset.permitted_surfaces.is_empty(),id+": habitat tags are available")
		if asset.category=="forest": check(not asset.accepts_surface("sand") and not asset.accepts_surface("water"),id+": forest habitat excludes sand and water")
		if asset.placement=="floating": check(asset.accepts_surface("water") and asset.collision_radius==0,id+": floating leaves have water habitat without blocking feet")
		var scene: PackedScene = load(ROOT+"props/"+id+".tscn")
		check(scene!=null,id+": reusable prop scene loads")
		if scene:
			var prop: Node2D = scene.instantiate()
			root.add_child(prop)
			check(prop.asset==asset and prop.position==Vector2.ZERO,id+": shared resource and ground origin are preserved")
			prop.queue_free()
	check(counts.forest==14 and counts.shore==14,"Both 14-piece kits are complete")
	var gallery: Node2D = load(ROOT+"showcase.tscn").instantiate()
	root.add_child(gallery)
	check(gallery.get_child_count()==28,"Preview instantiates every reusable drawing")
	for i in 3: await process_frame
	if DisplayServer.get_name()!="headless" and "--capture" in OS.get_cmdline_user_args():
		gallery.queue_redraw()
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("/tmp/kingdom_nature_kit_godot.png")
	print("NATURE KIT CHECKS ",checks-failures.size(),"/",checks," FAILURES ",failures)
	gallery.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
