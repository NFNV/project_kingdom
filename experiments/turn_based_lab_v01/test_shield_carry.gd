extends SceneTree
## Retained test entry point: removed party shields must not return in any view.
const Figure := preload("res://experiments/turn_based_lab_v01/figure.gd")
const Rules := preload("res://experiments/turn_based_lab_v01/battle.gd")
const Render := preload("res://experiments/anime_hub_demo_v07/tools/render_settings.gd")
const DIRECTIONS := ["s","se","e","ne","n","nw","w","sw"]
const VECTORS := [Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(1,-1),Vector2(0,-1),Vector2(-1,-1),Vector2(-1,0),Vector2(-1,1)]
var checks := 0
var failures: Array[String] = []
var captures := false
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
 checks+=1
 if not ok:
  failures.append(message)
  push_error(message)
func run() -> void:
 captures = "--capture-shields" in OS.get_cmdline_user_args()
 Render.configure(root)
 root.size = Vector2i(1600,900)
 var rules := Rules.new()
 var layer := CanvasLayer.new()
 root.add_child(layer)
 var sheet := Node2D.new()
 sheet.scale = Vector2.ONE*Render.SCALE
 layer.add_child(sheet)
 var backing := ColorRect.new()
 backing.size = Vector2(1920,1080)
 backing.color = Color("353e3a")
 backing.z_index = -20
 sheet.add_child(backing)
 for species in ["dog","cat"]:
  var figures: Array[Node2D] = []
  for index in 8:
   var facing: String = DIRECTIONS[index]
   var figure := Figure.new()
   figure.member = rules.fighter(species,species,"party",species,48,18,12,4,8,[])
   figure.height = 310
   figure.home = Vector2(240+(index%4)*480,480+(index/4)*520)
   figure.heading = VECTORS[index].normalized()
   sheet.add_child(figure)
   figure.set_process(false)
   figure._process(0)
   var equipment: Node2D = figure.equipment
   check(equipment.visible and equipment.sword.visible,"Sword remains visible without the removed shield")
   check(equipment.get_child_count()==2 and not equipment.get_children().any(func(child): return child is Sprite2D),"No shield renderer exists: "+species+" / "+facing)
   check((equipment.sword.transform*Vector2(0,-2)).distance_to(equipment.weapon_hand)<.001,"Sword still attaches to its original paw")
   figure.member.shield = "ironleaf_shield"
   figure._process(.6)
   check(equipment.get_child_count()==2,"Existing saved shield equipment cannot restore the overlay")
   figure.begin("defend")
   figure._process(.1)
   check(equipment.get_child_count()==2,"Defend never redraws a shield")
   figure.rest()
   var label := Label.new()
   label.text = species.to_upper()+" · "+facing.to_upper()
   label.position = Vector2((index%4)*480+150,45+(index/4)*520)
   label.add_theme_font_size_override("font_size",24)
   sheet.add_child(label)
   figure.set_meta("label",label)
   figures.append(figure)
  await process_frame
  if captures:
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("/tmp/kingdom_shield_carry_"+species+".png")
  for figure in figures:
   var label: Label = figure.get_meta("label")
   label.queue_free()
   figure.queue_free()
  await process_frame
 layer.queue_free()
 await process_frame
 var result := {"checks":checks,"passed":checks-failures.size(),"failures":failures}
 FileAccess.open("/tmp/kingdom_shield_carry_results.json",FileAccess.WRITE).store_string(JSON.stringify(result,"  "))
 print("SHIELD CARRY "+JSON.stringify(result))
 quit(0 if failures.is_empty() else 1)
