extends SceneTree
## Compare rendered body area below the jaw, not merely root/head scale.
const Figure := preload("res://experiments/turn_based_lab_v01/figure.gd")
const Rules := preload("res://experiments/turn_based_lab_v01/battle.gd")
const DogArt := preload("res://experiments/anime_hub_demo_v07/tools/dog_art.gd")
const DIRECTIONS := [Vector2.DOWN,Vector2(1,1),Vector2.RIGHT,Vector2(1,-1),Vector2.UP,Vector2(-1,-1),Vector2.LEFT,Vector2(-1,1)]
var checks := 0
var failures: Array[String] = []
var viewport: SubViewport
var native := false
var largest_body_ratio := 0.0
var unfitted_body_ratio := 0.0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
 checks+=1
 if not ok:
  failures.append(message)
  push_error(message)
func jaw(figure: Node2D) -> float:
 var point: Vector2
 if figure.combat.visible:
  var entry: Dictionary = figure.dog_pose.entry
  var source := Vector2(entry.head[0],entry.head[1]+entry.head[3])
  point = figure.dog_pose.transform*figure.dog_pose.point(source) if figure.dog_pose.art.visible else figure.combat.dog_body.transform*(source+figure.combat.dog_body.offset)
 else:
  var entry: Dictionary = figure.motion.dog_cel
  point = figure.motion.transform*(Vector2(entry.head[0],entry.head[1]+entry.head[3])+figure.motion.offset)
 return (figure.transform*figure.body.transform*point).y
func body_pixels(figure: Node2D) -> int:
 if not native: return 0
 viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
 await process_frame
 await RenderingServer.frame_post_draw
 var image := viewport.get_texture().get_image()
 var data := image.get_data()
 var count := 0
 for y in range(ceili(jaw(figure)),image.get_height()):
  for x in image.get_width():
   if data[(y*image.get_width()+x)*4+3]>=225: count+=1
 return count
func planted(figure: Node2D) -> bool:
 var lowest := -INF
 for foot in figure.pose_contacts(): lowest = maxf(lowest,(figure.body.transform*foot.point).y)
 return absf(lowest)<.01
func run() -> void:
 native = DisplayServer.get_name()!="headless"
 viewport = SubViewport.new()
 viewport.size = Vector2i(320,320)
 viewport.transparent_bg = true
 viewport.world_2d = World2D.new()
 viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
 root.add_child(viewport)
 var rules := Rules.new()
 var dog := Figure.new()
 dog.member = rules.fighter("dog_size","Bramble","party","dog",48,18,12,4,8,[])
 dog.member.weapon = ""
 dog.member.shield = ""
 dog.height = 200
 dog.home = Vector2(160,280)
 viewport.add_child(dog)
 dog.set_process(false)
 for direction in DIRECTIONS:
  dog.heading = direction.normalized()
  dog.idle_heading = dog.heading
  dog.motion.heading_angle = dog.heading.angle()
  dog.rest()
  var reference := await body_pixels(dog)
  var facing: String = dog.motion.facing_direction
  for action in ["attack","fire"]:
   dog.begin(action,dog.home+dog.heading*400)
   dog.strike_at = dog.home
   var timing: Dictionary = dog.choreography
   for time in [timing.approach+.02,timing.impact+.01,timing.impact+.23]:
    dog.action_time = time
    dog._process(0)
    check(dog.combat.visible and dog.dog_pose.art.visible,"Painted attack body is rendered")
    check(dog.combat.dog_body.self_modulate.a==0,"Unfitted source body cannot render a second enlarged dog")
    var head: Array = dog.dog_pose.entry.head
    var left: Vector2 = dog.dog_pose.point(Vector2(head[0],head[1]+head[3]*.5))
    var right: Vector2 = dog.dog_pose.point(Vector2(head[0]+head[2],head[1]+head[3]*.5))
    check(absf(left.distance_to(right)*dog.dog_pose.scale.x/dog.dog_reference(dog.combat.current_direction)-1)<.002,"Body fitting preserves the original head size")
    check(planted(dog) and dog.body.scale==Vector2.ONE,"Adjusted boots stay on the floor without scaling the actor")
    check((dog.blade.transform*Vector2(0,-2)).distance_to(dog.combat.dog_grip)<.01 or action!="attack","Sword follows the adjusted arm")
    var pixels := await body_pixels(dog)
    if native:
     var ratio := float(pixels)/maxi(1,reference)
     largest_body_ratio = maxf(largest_body_ratio,ratio)
     check(reference>1000 and pixels>1000,"Body-area comparison uses opaque character pixels")
     check(ratio<=1.12,"No visible body swelling: "+facing+" "+action+" "+str(dog.combat.current_pose)+" ratio="+str(ratio))
     if facing=="ne" and action=="attack" and dog.combat.current_pose==0:
      viewport.get_texture().get_image().save_png("/tmp/kingdom_dog_size_after.png")
      # Negative control: restore the actual old renderer. This comparison must
      # reproduce the swelling, rather than pass on root/head scale alone.
      dog.dog_pose.art.hide()
      dog.combat.dog_body.self_modulate.a = 1
      var unfitted := await body_pixels(dog)
      unfitted_body_ratio = float(unfitted)/reference
      viewport.get_texture().get_image().save_png("/tmp/kingdom_dog_size_before.png")
      check(unfitted_body_ratio>1.25,"Rendered comparison catches the original oversized body")
      dog.combat.dog_body.self_modulate.a = 0
      dog.dog_pose.art.show()
   dog.rest()
   check(planted(dog) and dog.motion.visible,"Attack returns to the planted walking character")
 dog.queue_free()
 viewport.queue_free()
 await process_frame
 var result := {"checks":checks,"passed":checks-failures.size(),"failures":failures,"native_pixel_comparison":native,"largest_body_ratio":largest_body_ratio,"unfitted_body_ratio":unfitted_body_ratio}
 FileAccess.open("/tmp/kingdom_dog_attack_size_results.json",FileAccess.WRITE).store_string(JSON.stringify(result,"  "))
 print("DOG ATTACK SIZE "+JSON.stringify(result))
 quit(0 if failures.is_empty() else 1)
