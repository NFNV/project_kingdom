extends SceneTree
## Eight-view visual review plus carry geometry and hidden-arm regressions.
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
   var shield: Sprite2D = equipment.shield
   check(equipment.visible and shield.visible,"Equipped shield is carried in "+species+" / "+facing)
   check((shield.transform*(equipment.shield_grip+shield.offset)).distance_to(equipment.shield_anchor)<.001,"Shield's actual grip stays attached to the carry anchor")
   var border := Rect2(Vector2(28,12),Vector2(200,236))
   var corners := PackedVector2Array([border.position,Vector2(border.end.x,border.position.y),border.end,Vector2(border.position.x,border.end.y)])
   var bounds := Rect2(shield.transform*corners[0],Vector2.ZERO)
   for point in corners: bounds = bounds.expand(shield.transform*point)
   check(bounds.size.y<figure.height*.32,"Shield remains a forearm-sized buckler")
   if facing in ["ne","nw"]:
    check(shield.scale.x/shield.scale.y<.55 and absf(shield.rotation)>.1,"Three-quarter shield is foreshortened and angled")
    if species=="dog":
     check(shield.z_index<0 and absf(shield.position.x)>figure.height*.14,"Hidden dog offhand stays beyond the backpack and behind the body")
   if facing in ["e","w"]: check(shield.scale.x/shield.scale.y<.3,"Side view shows the shield edge")
   var before := shield.position
   figure._process(.6)
   check(shield.position.distance_to(before)<.01,"Waiting sway keeps the shield anchored")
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
