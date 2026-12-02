extends SceneTree
const Catalog := preload("res://experiments/anime_hub_demo_v07/assets/equipment_families_v01/equipment_catalog.gd")
const Art := preload("res://experiments/anime_hub_demo_v07/tools/equipment_art.gd")
const Sword := preload("res://experiments/turn_based_lab_v01/painted_sword.gd")
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
 checks+=1
 if not ok:
  failures.append(label)
  push_error(label)
func run() -> void:
 var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Catalog.ROOT+"manifest.json"))
 var hashes := {}
 check(Catalog.ids().size()==12,"Four complete three-piece equipment families")
 check(Catalog.find("moonroot_charm")==null and Catalog.find("missing")==null,"Namespacing cannot replace the existing quest charm")
 for id in Catalog.ids():
  var data: Resource=Catalog.find(id)
  check(data!=null and data.asset_id==id,id+": resource loads by canonical id")
  if data==null: continue
  var info: Dictionary=manifest.assets[id]
  check(data.family_id in Catalog.FAMILIES and data.category in Catalog.CATEGORIES,id+": complete family/category metadata")
  var image := Image.load_from_file(ProjectSettings.globalize_path(Catalog.ROOT+info.file))
  check(image!=null and image.get_format()==Image.FORMAT_RGBA8,id+": original transparent PNG loads")
  check(image.get_width()>=1024 and image.get_height()>=1024,id+": detailed original painting retained")
  check(image.get_pixel(0,0).a<.01 and image.get_pixel(image.get_width()-1,image.get_height()-1).a<.01,id+": transparent canvas corners")
  check(FileAccess.get_sha256(Catalog.ROOT+info.file)==info.sha256,id+": original source bytes preserved")
  hashes[info.sha256]=true
  check(Rect2i(Vector2i.ZERO,image.get_size()).encloses(data.source_rect),id+": authored crop is inside source")
  check(Rect2(data.source_rect).has_point(data.mount_pixel) and Rect2(data.source_rect).has_point(data.axis_pixel),id+": mount and axis are inside the painting")
  check(data.icon()==data.icon() and Art.icon(id)==data.icon(),id+": inventory and equipped views share one cached texture object")
  check(data.icon().atlas==data.texture and data.icon().region==Rect2(data.source_rect),id+": identical source pixels in both views")
  check(Art.icon("sample_loot",{"sample_loot":{"icon":id}})==data.icon(),id+": item definition icon aliases share the same drawing")
  var local_mount: Vector2=data.mount_pixel-Vector2(data.source_rect.position)
  var local_axis: Vector2=data.axis_pixel-Vector2(data.source_rect.position)
  for length in [32.0,100.0,180.0]:
   var transform: Transform2D=data.equipped_transform(length)
   check((transform*local_mount).length()<.001,id+": grip/neck remains fixed at length "+str(length))
   var expected := Vector2(0,length if data.category=="charm" else -length)
   check((transform*local_axis).distance_to(expected)<.001,id+": proportions and axis remain correct at length "+str(length))
  var piece: Node2D=load(Catalog.ROOT+"equipped/"+id+".tscn").instantiate()
  root.add_child(piece)
  check(piece.asset==data,id+": ready equipped scene shares catalogue resource")
  piece.rotation=.8
  piece.position=Vector2(100,100)
  piece.scale=Vector2.ONE*1.5
  check((piece.transform*data.equipped_transform()*local_mount).distance_to(piece.position)<.001,id+": transformed parent cannot displace the attachment")
  piece.queue_free()
  if data.category=="sword":
   var sword := Sword.new()
   root.add_child(sword)
   sword.equip(id)
   check(sword.texture==data.icon(),id+": existing combat sword adapter uses the inventory drawing")
   check((sword.artwork_transform*local_mount).distance_to(Vector2(0,-2))<.001 and (sword.artwork_transform*local_axis).distance_to(Vector2(0,-42))<.001,id+": existing combat grip and tip remain exact")
   sword.equip("travel_sword")
   check(sword.texture==Art.icon("travel_sword"),id+": returning to existing equipment works")
   sword.queue_free()
 check(hashes.size()==12,"Twelve distinct original paintings")
 check(Art.icon("moonroot_charm")!=Catalog.find("family_moonroot_charm").icon(),"Existing adventure quest charm keeps its original art")
 check(Art.icon("family_missing_sword")==null,"Unknown family equipment fails cleanly")
 var preview: Node2D=load(Catalog.ROOT+"showcase.tscn").instantiate()
 root.add_child(preview)
 await process_frame
 for i in 12:
  preview.select_item(i)
  await process_frame
  var data: Resource=Catalog.all()[i]
  for actor in preview.previews:
   check(actor.weapon.asset.family_id==data.family_id and actor.charm.asset.family_id==data.family_id,data.asset_id+": both heroes display the matching family")
   check(actor.weapon.position.distance_to(actor.hand())<.01,data.asset_id+": weapon is mounted to the real animated paw")
 check(preview.previews[0].sprite.is_dog()==false and preview.previews[1].sprite.is_dog(),"Preview uses real cat and dog animation rigs")
 preview.queue_free()
 await process_frame
 var report := {"checks":checks,"passed":checks-failures.size(),"failures":failures}
 FileAccess.open(Catalog.ROOT+"test_results.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print("EQUIPMENT FAMILIES ",JSON.stringify(report))
 quit(0 if failures.is_empty() else 1)
