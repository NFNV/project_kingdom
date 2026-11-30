extends SceneTree
const ROOT := "res://experiments/overworld_2d_v01/"
const NEW_KINDS := ["silver_birch","copper_beech","rowan"]
var world: Node2D
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
 checks+=1
 if not ok:
  failures.append(label)
  push_error(label)
func run() -> void:
 world = load(ROOT+"world.tscn").instantiate()
 root.add_child(world)
 world.automated = true
 world.auto_clock = false
 world.set_physics_process(false)
 var counts := {}
 for prop in world.props:
  if prop.kind in world.Dressing.TREE_KINDS: counts[prop.kind] = counts.get(prop.kind,0)+1
 for kind in NEW_KINDS:
  check(counts.get(kind,0)>=25,kind+": is distributed through the actual overworld")
  var source: Texture2D = load(world.Dressing.CATALOG[kind])
  var image := source.get_image()
  check(image.has_mipmaps() and image.get_pixel(0,0).a<.01,kind+": detailed art has mipmaps and transparent padding")
  var example: Dictionary = world.props.filter(func(p): return p.kind==kind)[0]
  var texture: Texture2D = world.textures[kind]
  var crop: Rect2i = world.texture_crops[texture.get_instance_id()]
  var foot: Vector2 = world.foot_uv(example)
  var record: Dictionary = world.ground_contacts[world.Dressing.CATALOG[kind]]
  check((Vector2(crop.position)+foot*Vector2(crop.size)).distance_to(Vector2(record.contact_pixel[0],record.contact_pixel[1]))<.01,kind+": the visible trunk foot uses the calibrated original pixel")
 var markers: Array = []
 var groves: Node2D = world.region_layout.get_node("Woodland/MixedGroves")
 for group in groves.get_children(): markers.append_array(group.get_children())
 check(markers.size()==204 and groves.get_child_count()==28,"Twenty-eight editable groves add 204 individually placed trees")
 var minimum_margin := INF
 var actual := 0
 for marker in markers:
  var at: Vector2 = world.region_layout.world_point(world.region_layout.to_local(marker.global_position))
  var label: String = String(marker.get_parent().name)+"/"+String(marker.name)
  var matches: Array = world.props.filter(func(p): return p.kind==marker.kind and p.p.distance_to(at)<.002)
  if matches.size()==1: actual+=1
  check(matches.size()==1,label+": authored tree appears once in the live region")
  check(world.Map.safe_ground(at,world.bridge_center.x) and not world.region_layout.reserved(at),label+": stays on dry unpaved ground")
  check(not world.can_stand(at),label+": trunk participates in the existing collision grid")
  check(not world.fortifications.blocks(at,2) and not world.mill_neighborhood.blocks(at),label+": stays clear of walls and field boundaries")
  var margin := INF
  for route in world.region_layout.routes:
   for i in range(1,route.points.size()):
    margin = minf(margin,world.Map.segment_distance(at,route.points[i-1],route.points[i])-route.width*.5-marker.height*.32-1.4)
  minimum_margin = minf(minimum_margin,margin)
  check(margin>=-.005,label+": leaves room beyond the full road width for its crown")
 check(actual==204,"No added grove disappears behind placement filters")
 var peak_visible := 0
 for view in [["meadow",Vector2(0,0)],["crossing",Vector2(18,104)],["forest",Vector2(9,155)],["windsong",Vector2(-125,128)],["lake",Vector2(95,178)],["ivykeep",Vector2(-64,295)]]:
  world.player = view[1]
  world.rotate_camera(0,0)
  world.update_visible()
  var visible: Array = world.visible_props.filter(func(p): return p.kind in NEW_KINDS)
  check(visible.size()>=3,view[0]+": new tree silhouettes are visible from the travel route")
  peak_visible = maxi(peak_visible,world.visible_props.size())
  for i in 3: await process_frame
  if DisplayServer.get_name()!="headless" and "--capture-trees" in OS.get_cmdline_user_args():
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("/tmp/kingdom_trees_after_"+view[0]+".png")
 world.player = Vector2(0,0)
 world.rotate_camera(0,0)
 world.day_phase = 3
 world.update_lighting()
 world.update_shader()
 world.update_visible()
 for i in 3: await process_frame
 check(world.night_weight>.99 and world.light_tint!=Color.WHITE,"New trees use existing night tint, sway and visibility rules")
 if DisplayServer.get_name()!="headless" and "--capture-trees" in OS.get_cmdline_user_args():
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("/tmp/kingdom_trees_after_night.png")
 var report := {"checks":checks,"passed":checks-failures.size(),"failures":failures,"tree_counts":counts,"added_trees":actual,"groves":groves.get_child_count(),"minimum_crown_road_margin":minimum_margin,"peak_visible_props":peak_visible}
 FileAccess.open("/tmp/kingdom_woodland_variety_results.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print("WOODLAND ",JSON.stringify(report))
 world.queue_free()
 await process_frame
 quit(0 if failures.is_empty() else 1)
