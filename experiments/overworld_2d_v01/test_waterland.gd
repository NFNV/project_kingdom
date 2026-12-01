extends SceneTree
const ROOT := "res://experiments/overworld_2d_v01/"
var world: Node2D
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
 checks+=1
 if not ok:
  failures.append(label)
  push_error(label)
func trees(node: Node) -> Array:
 var found := []
 for child in node.get_children():
  if child is Marker2D and "kind" in child and child.kind in world.Dressing.TREE_KINDS: found.append(child)
  else: found.append_array(trees(child))
 return found
func mask_at(image: Image, point: Vector2) -> float:
 var uv: Vector2 = (point-world.Map.BOUNDS.position)*4-Vector2(.5,.5)
 var base := Vector2i(uv.floor())
 var amount := uv-Vector2(base)
 return lerpf(lerpf(image.get_pixelv(base).r,image.get_pixelv(base+Vector2i(1,0)).r,amount.x),lerpf(image.get_pixelv(base+Vector2i(0,1)).r,image.get_pixelv(base+Vector2i(1,1)).r,amount.x),amount.y)
func photograph(id: String, point: Vector2, night := false) -> void:
 world.player = point
 world.rotate_camera(0,0)
 world.day_phase = 3 if night else 1
 world.update_lighting()
 world.update_shader()
 world.update_visible()
 for i in 3: await process_frame
 if DisplayServer.get_name()!="headless" and "--capture-waterland" in OS.get_cmdline_user_args():
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("/tmp/kingdom_waterland_"+id+".png")
func run() -> void:
 world = load(ROOT+"world.tscn").instantiate()
 root.add_child(world)
 world.automated = true
 world.auto_clock = false
 world.set_physics_process(false)
 var water: Resource = world.Map.WATERWAYS
 check(water.ponds.size()==8 and water.streams.size()==4,"Eight pools and four authored streams share one reusable resource")
 check(world.terrain.material.get_shader_parameter("has_regional_water"),"Production terrain enables the shared water field")
 var mask: Image = world.terrain.material.get_shader_parameter("regional_water").get_image()
 check(mask!=null and mask.get_size()==Vector2i(1920,2240),"Terrain receives the full map-aligned water-distance texture")
 if mask==null:
  await finish({})
  return
 var error := 0.0
 for index in water.ponds.size():
  var pond: Vector4 = water.ponds[index]
  var center := Vector2(pond.x,pond.y)
  check(not world.Map.safe_ground(center) and not world.can_stand(center),water.pond_names[index]+": water blocks walking")
  check(mask_at(mask,center)<0,water.pond_names[index]+": visible water matches the collision centre")
  for edge in water.pond_outline(index):
   var distance: float = water.signed_distance(edge)
   error = maxf(error,absf(mask_at(mask,edge)-distance))
   check(not world.Map.safe_ground(edge),water.pond_names[index]+": visible shoreline has rider clearance")
  var angle := 0.0
  var moved := false
  for attempt in 20:
   angle = attempt*TAU/20
   var bank := center+Vector2(cos(angle)*pond.z,sin(angle)*pond.w)*1.45
   if world.can_stand(bank):
    check(water.signed_distance(bank)>.75,water.pond_names[index]+": dry bank remains accessible")
    moved = true
    break
  check(moved,water.pond_names[index]+": has a reachable dry shore position")
 for index in water.streams.size():
  var stream: PackedVector2Array = water.stream_path(index)
  for at in range(1,stream.size()):
   var a := stream[at-1]
   var b := stream[at]
   for step in 9:
    var point := a.lerp(b,step/8.0)
    check((not world.Map.safe_ground(point) or world.Map.NATURE_CROSSINGS.allows(point)) and mask_at(mask,point)<0,water.stream_names[index]+": channel blocks feet except at authored crossings")
    var bank: Vector2 = point+(b-a).orthogonal().normalized()*water.stream_widths[index]*.5
    error = maxf(error,absf(mask_at(mask,bank)-water.signed_distance(bank)))
 check(error<.14,"Visible shore interpolation agrees with analytic collision within a small fraction of rider clearance")
 var road_samples := 0
 var road_water_free := true
 for route in world.region_layout.routes:
  for at in range(1,route.points.size()):
   var a: Vector2 = route.points[at-1]
   var b: Vector2 = route.points[at]
   var side: Vector2 = (b-a).orthogonal().normalized()*(route.width*.5+.8)
   for step in ceili(a.distance_to(b)*2)+1:
    var point := a.lerp(b,float(step)/maxi(1,ceili(a.distance_to(b)*2)))
    for offset in [Vector2.ZERO,side,-side]:
     road_water_free = road_water_free and water.signed_distance(point+offset)>.75
     road_samples+=1
 check(road_water_free and road_samples>3000,"Road centres and both shoulders remain dry across the entire route network")
 var dry_props := true
 for prop in world.props:
  if prop.get("flat_ground",false) or prop.get("crossing",false): continue
  dry_props = dry_props and water.signed_distance(prop.p)>.75
 check(dry_props,"Ground scenery stays dry; only floating art and crossings occupy channels")
 var beach_trees := 0
 for marker in trees(world.region_layout):
  var at: Vector2 = world.region_layout.world_point(world.region_layout.to_local(marker.global_position))
  if not world.Map.coastal_grass(at,maxf(1.5,marker.height*.22)): beach_trees+=1
 check(beach_trees==0,"All authored trees leave the full sandy beach and its grassy transition clear")
 check(not world.scenery_ground({"kind":"oak","at":Vector2(world.Map.coast_x(430)-8,430),"height":6.0}),"Tree placement rejects walkable sand rather than just seawater")
 check(world.Map.coastal_grass(Vector2(world.Map.coast_x(430)-30,430),1.5),"Inland grass remains available for coastal trees")
 var counts := {}
 for group in world.region_layout.get_node("Woodland").get_children():
  var members := trees(group)
  if members.size()<40: continue
  var types := {}
  var pines := 0
  for tree in members:
   types[tree.kind] = true
   if tree.kind=="pine": pines+=1
  counts[group.name] = {"trees":members.size(),"types":types.size(),"pines":pines}
  check(types.size()>=4 and float(pines)/members.size()<.72,String(group.name)+": large woodland areas contain several tree silhouettes")
 check(world.daytime_wildlife.placement_errors.is_empty(),"Existing bird and bunny habitats still have valid dry shelters")
 for view in [["westwood",Vector2(-197,231)],["fernpool",Vector2(-48,216)],["birchwater",Vector2(57,245)],["northwood",Vector2(-165,393)],["meadow",Vector2(68,24)],["fern_stream",Vector2(-46,195)],["west_pines",Vector2(-211,285)]]:
  var point: Vector2 = view[1]
  for offset in [Vector2.ZERO,Vector2(-5,0),Vector2(5,0),Vector2(-10,0),Vector2(10,0)]:
   if world.can_stand(point+offset):
    point+=offset
    break
  await photograph(view[0],point)
 await photograph("fernpool_night",Vector2(-48,216),true)
 world.region_map = true
 for i in 3: await process_frame
 if DisplayServer.get_name()!="headless" and "--capture-waterland" in OS.get_cmdline_user_args():
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("/tmp/kingdom_waterland_map.png")
 await finish({"max_shore_field_error":error,"road_samples":road_samples,"woodland":counts})
func finish(details: Dictionary) -> void:
 var report := {"checks":checks,"passed":checks-failures.size(),"failures":failures,"details":details}
 FileAccess.open("/tmp/kingdom_waterland_results.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print("WATERLAND ",JSON.stringify(report))
 world.queue_free()
 await process_frame
 quit(0 if failures.is_empty() else 1)
