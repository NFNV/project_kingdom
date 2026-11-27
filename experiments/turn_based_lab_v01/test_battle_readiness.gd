extends SceneTree
## Check the actual visible head scale, held equipment and waiting movement.
const ROOT := "res://experiments/turn_based_lab_v01/"
const Look := preload("res://experiments/anime_hub_demo_v07/tools/hero_look.gd")
var arena: Node2D
var checks := 0
var failures: Array[String] = []
var captures := false
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
 checks+=1
 if not ok:
  failures.append(label)
  push_error(label)
func tick() -> void:
 await process_frame
 await process_frame
func photograph(label: String) -> void:
 if not captures: return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_battle_ready_"+label+".png")
func planted(figure: Node2D) -> bool:
 var lowest := -INF
 for foot in figure.pose_contacts(): lowest = maxf(lowest,(figure.body.transform*foot.point).y)
 return absf(lowest)<.01
func run() -> void:
 captures = "--capture-ready" in OS.get_cmdline_user_args()
 arena = load(ROOT+"arena.tscn").instantiate()
 root.add_child(arena)
 arena.set_sound(false)
 await tick()
 for figure in arena.figures.values(): figure.set_process(false)
 await photograph("formation")
 for figure in arena.figures.values():
  figure.elapsed = 0
  figure._process(0)
  var start: Transform2D = figure.body.transform
  figure._process(.65)
  check(not figure.body.transform.is_equal_approx(start),figure.member.name+" has visible waiting movement")
  check(figure.body.scale==Vector2.ONE and planted(figure),figure.member.name+" breathes without resizing or floating")
  var stopped: Transform2D = figure.body.transform
  figure.hold(.5)
  figure._process(.1)
  check(figure.body.transform.is_equal_approx(stopped),figure.member.name+" respects hit pause")
  figure.freeze_left = 0
  if figure.member.side=="party":
   check(figure.equipment.visible and figure.equipment.sword.visible and figure.equipment.get_child_count()==2,figure.member.name+" holds its sword without the removed shield")
   check((figure.equipment.sword.transform*Vector2(0,-2)).distance_to(figure.equipment.weapon_hand)<.01,figure.member.name+" sword handle attaches to the actual drawn paw")
  figure.member.hp = 0
  figure._process(0)
  var fallen: Transform2D = figure.body.transform
  figure._process(.7)
  check(figure.body.transform.is_equal_approx(fallen),figure.member.name+" stops waiting movement when defeated")
  figure.member.hp = figure.member.max_hp
  figure.rest()
 var dog: Node2D = arena.figures.bramble
 var largest := 0.0
 for facing in [Vector2.DOWN,Vector2(1,1),Vector2.RIGHT,Vector2(1,-1),Vector2.UP,Vector2(-1,-1),Vector2.LEFT,Vector2(-1,1)]:
  dog.heading = facing.normalized()
  dog.idle_heading = dog.heading
  dog.motion.heading_angle = dog.heading.angle()
  dog.rest()
  dog.begin("attack",dog.home+dog.heading*400)
  var timing: Dictionary = dog.choreography
  for at in [0.0,.12,.30,timing.approach+.08,timing.impact,timing.impact+.09,timing.impact+.22,timing.duration-.1]:
   dog.action_time = at
   dog._process(0)
   var source: Dictionary
   var width: float
   var visual_height: float
   var direction: String
   if dog.combat.visible:
    direction = dog.combat.current_direction
    source = dog.DogArt.cel("combat",direction,dog.combat.current_pose)
    width = source.head[2]*dog.combat.dog_body.scale.x
    var rendered := Rect2(dog.dog_pose.art.polygon[0],Vector2.ZERO)
    for vertex in dog.dog_pose.art.polygon: rendered = rendered.expand(vertex)
    visual_height = rendered.size.y*dog.dog_pose.scale.y
    if dog.blade.visible:
     check((dog.blade.transform*Vector2(0,-2)).distance_to(dog.combat.dog_grip)<.01,"Dog sword stays in the same grip through strike and recovery")
   else:
    direction = dog.motion.facing_direction
    source = dog.motion.dog_cel
    width = source.head[2]*dog.motion.scale.x
    visual_height = source.region[3]*dog.motion.scale.y
   var ratio := absf(width/dog.dog_reference(direction)-1)
   largest = maxf(largest,ratio)
   check(ratio<.002,"Dog keeps its reference head size: "+direction+" / "+dog.stage)
   check(visual_height<dog.height*1.11,"Dog's whole figure never swells during the attack")
   check(planted(dog) and dog.body.scale==Vector2.ONE,"Dog stays planted with a fixed root scale")
  dog.rest()
 for hero in [arena.figures.aster,arena.figures.bramble]:
  for facing in [Vector2.DOWN,Vector2(1,1),Vector2.RIGHT,Vector2(1,-1),Vector2.UP,Vector2(-1,-1),Vector2.LEFT,Vector2(-1,1)]:
   hero.heading = facing.normalized()
   hero.idle_heading = hero.heading
   hero.motion.heading_angle = hero.heading.angle()
   hero.rest()
   check(hero.equipment.visible and (hero.equipment.sword.transform*Vector2(0,-2)).distance_to(hero.equipment.weapon_hand)<.01,"Ready weapon tracks its paw in every facing: "+hero.member.id)
  hero.member.weapon = ""
  hero.member.shield = ""
  hero._process(0)
  check(not hero.equipment.sword.visible,"Unequipped gear stays hidden")
  hero.member.erase("weapon")
  hero.member.erase("shield")
  hero.rest()
 # The same living waiting cycle covers the remaining world enemy families.
 for art in ["raider","mauler","blackthorn_captain","stoneback"]:
  var enemy := preload("res://experiments/turn_based_lab_v01/figure.gd").new()
  enemy.member = arena.model.fighter("ready_"+art,art,"enemy",art,40,0,10,3,8,[])
  enemy.home = Vector2(960,450)
  enemy.height = 205
  arena.world.add_child(enemy)
  enemy.set_process(false)
  var start: Transform2D = enemy.body.transform
  enemy._process(.8)
  check(not enemy.body.transform.is_equal_approx(start) and planted(enemy),art+" has a planted waiting movement")
  enemy.queue_free()
 # Capture the normal formation, dash, impact and recovery for visual review.
 arena.reset_battle("captain")
 await tick()
 for figure in arena.figures.values(): figure.set_process(false)
 dog = arena.figures.bramble
 for label in ["waiting","approach","strike","recovery"]:
  if label!="waiting":
   dog.begin("attack",arena.figures.center.home)
   dog.action_time = {"approach":.20,"strike":dog.choreography.impact+.01,"recovery":dog.choreography.impact+.22}[label]
  dog._process(0)
  await photograph(label)
  dog.rest()
 # A custom dog uses the same calibrated presentation and gear rules.
 dog.member.appearance = Look.DEFAULT.duplicate()
 dog.member.appearance.species = "dog"
 dog.member.appearance.coat = 2
 dog.motion.set_appearance(dog.member.appearance)
 dog.combat.set_appearance(dog.member.appearance)
 dog.rest()
 check(dog.equipment.visible,"Custom dog appearances retain ready equipment")
 await photograph("custom_dog")
 arena.queue_free()
 await tick()
 var result := {"checks":checks,"passed":checks-failures.size(),"failures":failures,"largest_head_scale_error":largest}
 FileAccess.open("/tmp/kingdom_battle_readiness_results.json",FileAccess.WRITE).store_string(JSON.stringify(result,"  "))
 print("BATTLE READINESS "+JSON.stringify(result))
 quit(0 if failures.is_empty() else 1)
