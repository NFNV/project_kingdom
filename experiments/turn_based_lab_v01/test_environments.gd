extends SceneTree
const Moonlight := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_forest.gd")
var arena: Node2D
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, words: String) -> void:
 checks+=1
 if not ok:
  failures.append(words)
  push_error(words)
func ticks(n := 3) -> void:
 for i in n: await process_frame
func run() -> void:
 arena = load("res://experiments/turn_based_lab_v01/arena.tscn").instantiate()
 root.add_child(arena)
 arena.set_sound(false)
 await ticks()
 check(arena.ui.environment_picker.item_count==3,"The arena offers all three reusable battle environments")
 for id in arena.Battlefield.IDS:
  arena.reset_battle("patrol")
  arena.set_environment(id)
  await ticks()
  var env: Node2D = arena.environment
  check(env.environment_id==id and arena.ui.title.text==env.profile().title,"The selected environment updates the scene and its title: "+id)
  check(arena.ui.environment_picker.selected==arena.Battlefield.IDS.find(id),"The selector reflects the active environment: "+id)
  check(arena.ui.message.text==env.profile().intro,"The opening text matches the environment: "+id)
  check(env.detail.get_child_count()==9,"Nine original native-detail panels are reused: "+id)
  check(env.native_magnification()<=1.1,"QHD scenery stays within 1.1x of its native texel density: "+id)
  check(env.clip.clip_contents and env.clip.size==Vector2(1920,1080),"Scenery fills the battlefield behind the floating HUD: "+id)
  check(env.source.z_index>=0,"The native paintings render above the environment base: "+id)
  check(is_instance_valid(env.fireflies)==(id=="forest"),"Only the forest uses the reusable painted fireflies: "+id)
  for kind in ["patrol","captain"]:
   arena.reset_battle(kind)
   for figure in arena.figures.values():
    var point: Vector2 = env.source_point(figure.home)
    var floor_id: String = {"forest":Moonlight.FOREST,"corridor":Moonlight.PASSAGE,"chapel":Moonlight.CHAPEL}[id]
    check(Geometry2D.is_point_in_polygon(point,Moonlight.floor_for(floor_id)),"Formation stands on the existing painted floor: "+id+" "+kind+" "+figure.member.id)
    if id=="forest": check(point.y<765,"The forest formation stays above the creek: "+figure.member.id)
    if id=="corridor": check(point.y>1040 and point.x>1020 and point.x<2310,"The corridor formation avoids both stair flights: "+figure.member.id)
    check(figure.modulate.is_equal_approx(env.actor_tint()),"Actors receive the environment's grade: "+id+" "+figure.member.id)
 # Changing scenery is presentation only, including while a command is selected.
 arena.reset_battle("patrol")
 arena.speed = 50
 arena.model.party[0].hp = 24
 arena.model.party[0].mp = 7
 arena.choose_action("attack")
 arena.pick_target("right")
 for i in 600:
  await process_frame
  if not arena.input_locked: break
 arena.open_menu("items")
 arena.choose_action("potion")
 var commands: Array = arena.model.commands.duplicate(true)
 var supplies: Dictionary = arena.model.items.duplicate(true)
 var token: int = arena.battle_token
 for i in 3:
  arena.ui.environment_picker.item_selected.emit(i)
  await ticks()
  check(arena.model.party[0].hp==24 and arena.model.party[0].mp==7 and arena.model.items==supplies,"Switching environments preserves HP, MP and items")
  check(arena.model.commands==commands and arena.menu_mode=="target" and arena.current_hero=="bramble","Switching environments preserves completed actions and pending target choices")
  check(arena.battle_token==token,"A scenery change never resets the battle")
 arena.pick_target("bramble")
 arena.speed = 30
 arena.set_environment("forest")
 for i in 500:
  await process_frame
  if not arena.input_locked: break
 check(arena.model.round_number==2 and not arena.input_locked,"An animated round completes after changing scenery during resolution")
 check(arena.environment_id=="forest","The selected scenery survives round completion")
 arena.reset_battle("captain")
 check(arena.environment_id=="forest","Changing encounter preserves the selected environment")
 var previous: Node2D = arena.environment
 arena.set_environment("unknown")
 check(arena.environment==previous,"Invalid environment ids leave the current scene intact")
 arena.queue_free()
 await ticks()
 print("BATTLE ENVIRONMENTS ",checks-failures.size(),"/",checks," FAILURES ",failures)
 quit(0 if failures.is_empty() else 1)
