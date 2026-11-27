extends SceneTree
## Verify item identity across ready/moving/striking poses, plus native reviews.
const Figure := preload("res://experiments/turn_based_lab_v01/figure.gd")
const Rules := preload("res://experiments/turn_based_lab_v01/battle.gd")
const Art := preload("res://experiments/anime_hub_demo_v07/tools/equipment_art.gd")
const VECTORS := [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
 checks+=1
 if not ok:
  failures.append(label)
  push_error(label)
func run() -> void:
 var capture := "--capture-swords" in OS.get_cmdline_user_args()
 root.size = Vector2i(1500,1200)
 root.content_scale_size = root.size
 var sheet := Node2D.new()
 root.add_child(sheet)
 var backing := ColorRect.new()
 backing.size = Vector2(1500,1200)
 backing.color = Color("414e48")
 backing.z_index = -20
 sheet.add_child(backing)
 var rules := Rules.new()
 for species in ["cat","dog"]:
  for weapon in ["travel_sword","tempered_sword"]:
   var figures: Array[Node2D] = []
   var labels: Array[Label] = []
   for row in 4:
    for column in 4:
     var figure := Figure.new()
     figure.member = rules.fighter(species,species,"party",species,48,18,12,4,8,[])
     figure.member.weapon = weapon
     figure.height = 200
     figure.home = Vector2(190+column*375,270+row*295)
     figure.heading = VECTORS[column].normalized()
     sheet.add_child(figure)
     figure.set_process(false)
     check(figure.equipment.sword.texture==Art.icon(weapon),"Ready sword is the exact inventory texture: "+species+" "+weapon)
     check((figure.equipment.sword.transform*Vector2(0,-2)).distance_to(figure.equipment.weapon_hand)<.001,"Ready handle follows the drawn paw")
     # All original frames remain available; only their baked weapon is omitted.
     if row>0:
      figure.begin("attack",figure.home+figure.heading*400)
      figure.strike_at = figure.home
      figure.action_time = [0,figure.choreography.approach+.08,figure.choreography.impact+.01,figure.choreography.impact+.22][row]
      figure._process(0)
      check(figure.blade.visible and figure.blade.texture==Art.icon(weapon),"Strike keeps the equipped inventory design")
      var grip: Vector2 = figure.combat.dog_grip if species=="dog" else figure.combat.source_point(figure.combat.weapon_pose.grip)
      check((figure.blade.transform*Vector2(0,-2)).distance_to(grip)<.001,"Attack handle follows the painted paw")
      check(figure.combat.layers.size()<=6,"Weapon masking preserves a small number of drawing layers")
     var lowest := -INF
     for foot in figure.pose_contacts(): lowest = maxf(lowest,(figure.body.transform*foot.point).y)
     check(absf(lowest)<.01 and figure.body.scale==Vector2.ONE,"Equipped artwork never changes character scale or grounding")
     # Change the item while this same figure is alive, including strike frames.
     figure.member.weapon = "tempered_sword" if weapon=="travel_sword" else "travel_sword"
     figure._process(0)
     var visible_sword: Node2D = figure.blade if row>0 else figure.equipment.sword
     check(visible_sword.texture==Art.icon(figure.member.weapon),"Changing equipment immediately changes the visible sword")
     figure.member.weapon = ""
     figure._process(0)
     check(not figure.blade.visible and not figure.equipment.sword.is_visible_in_tree(),"Empty weapon slot has no held sword")
     figure.member.weapon = weapon
     figure._process(0)
     figures.append(figure)
     var label := Label.new()
     label.text = species+" · "+weapon+" · "+["ready","windup","impact","recover"][row]+" · "+str(column+1)
     label.position = Vector2(column*375+12,row*295+12)
     label.add_theme_font_size_override("font_size",16)
     sheet.add_child(label)
     labels.append(label)
   await process_frame
   if capture:
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("/tmp/kingdom_swords_"+species+"_"+weapon+".png")
   for figure in figures: figure.queue_free()
   for label in labels: label.queue_free()
   await process_frame
 # Exercise every registered cat drawing, not only the displayed impact cels.
 var cat := Figure.new()
 cat.member = rules.fighter("all_poses","cat","party","cat",48,18,12,4,8,[])
 sheet.add_child(cat)
 cat.set_process(false)
 for kind in ["attack","transition"]:
  for direction in ["se","sw","ne","nw"]:
   for index in 4:
    var parts: Array = cat.combat._parts_for(kind,direction,index,cat.combat.catalogs[kind][direction][index])
    check(not parts.is_empty() and parts.size()<=6,"Every registered pose keeps the original character mesh")
    var area := 0.0
    for part in parts:
     for face in part.faces:
      var a: Vector2 = part.uv[face[0]]
      var b: Vector2 = part.uv[face[1]]
      var c: Vector2 = part.uv[face[2]]
      area+=absf((b-a).cross(c-a))*.5
    check(area>10000,"Blade replacement retains the body silhouette: "+kind+" "+direction+" "+str(index))
 cat.queue_free()
 await process_frame
 if capture:
  for kind in ["attack","transition"]:
   var figures: Array[Node2D] = []
   var labels: Array[Label] = []
   for row in 4:
    for column in 4:
     var figure := Figure.new()
     figure.member = rules.fighter("pose","cat","party","cat",48,18,12,4,8,[])
     figure.member.weapon = "tempered_sword"
     figure.height = 200
     figure.home = Vector2(190+column*375,270+row*295)
     figure.heading = VECTORS[row].normalized()
     sheet.add_child(figure)
     figure.set_process(false)
     var time: float = {"attack":[.12,.25,.37,.44],"transition":[.04,.20,.31,.55]}[kind][column]
     figure.combat.pose(figure.heading,time/.60,false)
     figure.motion.hide()
     figure.equipment.hide()
     figure.combat.show()
     figure.blade.show()
     figure.sword_paw.show()
     figure.sync_cat_sword()
     figure.plant_feet()
     figures.append(figure)
     var label := Label.new()
     label.text = kind+" · "+figure.combat.current_direction+" · "+str(column)
     label.position = Vector2(column*375+12,row*295+12)
     sheet.add_child(label)
     labels.append(label)
   await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("/tmp/kingdom_swords_all_"+kind+".png")
   for figure in figures: figure.queue_free()
   for label in labels: label.queue_free()
   await process_frame
 print("PAINTED SWORDS "+str(checks-failures.size())+"/"+str(checks)+" "+str(failures))
 quit(0 if failures.is_empty() else 1)
