extends SceneTree
const Painted := preload("res://experiments/turn_based_lab_v01/painted_skill_effects.gd")
const Battle := preload("res://experiments/turn_based_lab_v01/battle.gd")
const Effect := preload("res://experiments/turn_based_lab_v01/effect.gd")
var checks := 0
var failures: Array[String] = []
var arena: Node2D

func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
 checks+=1
 if not ok:
  failures.append(label)
  push_error(label)

func until(condition: Callable) -> void:
 for i in 1000:
  if condition.call(): return
  await process_frame
 check(false,"Painted skill completes its presentation")

func active_effect(kind: String, mode := "impact") -> Node2D:
 for effect in arena.effects.get_children():
  if effect.kind==kind and effect.mode==mode: return effect
 return null

func snap(id: String) -> void:
 if DisplayServer.get_name()=="headless" or "--capture-painted-skills" not in OS.get_cmdline_user_args(): return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_painted_skill_"+id+".png")

func show_impact(id: String, kind: String) -> void:
 await until(func(): return is_instance_valid(active_effect(kind)))
 var effect := active_effect(kind)
 check(effect.Painted.texture(kind)!=null,id+": impact references the painted atlas")
 await until(func(): return not is_instance_valid(effect) or effect.elapsed>=.22)
 await snap(id)
 await until(func(): return not arena.input_locked)

func run() -> void:
 var ids := {}
 for kind in Painted.ASSETS:
  var texture := Painted.texture(kind)
  check(texture!=null,kind+": painted effect loads")
  if texture==null: continue
  ids[Painted.ASSETS[kind]] = true
  check(texture.get_width()>=512 and texture.get_height()>=512,kind+": native paintings retain detail")
 check(ids.size()==9,"Nine reusable paintings cover the missing skill families")
 for id in ids:
  var image := Image.load_from_file(ProjectSettings.globalize_path(Painted.ROOT+id+"_sheet.png"))
  check(image.get_format()==Image.FORMAT_RGBA8 and image.get_pixel(0,0).a<.05,id+": original RGBA art has transparent corners")
  var hashes := {}
  var size := Vector2i(image.get_size()/2)
  for i in 4:
   var frame := image.get_region(Rect2i(Vector2i(i%2,i/2)*size,size))
   hashes[hash(frame.get_data())] = true
  check(hashes.size()==4,id+": four distinct painted chronological cels")
 for action in Battle.ACTIONS:
  var kind: String = Battle.ACTIONS[action].effect
  check(kind in ["dart","wind","blast"] or Painted.ASSETS.has(kind),action+": has an existing or new painted animation")
 var standalone := Effect.new()
 standalone.kind = "rally"
 root.add_child(standalone)
 standalone.set_process(false)
 standalone.hold(.10)
 standalone._process(.08)
 check(standalone.elapsed==0,"Painted buff respects impact pause")
 standalone.playback_speed = 2
 standalone._process(.11)
 check(absf(standalone.elapsed-.20)<.001,"Painted buff follows battle speed after the remaining pause")
 standalone._process(1)
 check(standalone.is_queued_for_deletion(),"Painted effects expire instead of accumulating")
 await process_frame
 arena = load("res://experiments/turn_based_lab_v01/arena.tscn").instantiate()
 root.add_child(arena)
 arena.set_sound(false)
 arena.speed = 1.5
 arena.choose_action("armour_break")
 arena.pick_target("left")
 await until(func(): return arena.model.enemies[0].statuses.has("defence_down"))
 check(arena.model.party[0].mp==15,"Armour Break still spends its real MP at impact")
 await show_impact("armour_break","armour_break")
 arena.reset_battle("patrol")
 arena.choose_action("defend")
 await show_impact("ward","guard")
 arena.choose_action("rally")
 arena.pick_target("aster")
 await until(func(): return is_instance_valid(active_effect("rally","gather")))
 check(not arena.model.party[0].statuses.has("attack_up"),"Painted Rally gathering precedes the buff")
 await until(func(): return arena.model.party[0].statuses.has("attack_up"))
 check(active_effect("rally").words.is_empty(),"Friendly buff does not create a zero-damage number")
 await show_impact("rally","rally")
 arena.reset_battle("patrol")
 arena.model.party[0].hp = 12
 arena.choose_action("defend")
 await until(func(): return not arena.input_locked)
 arena.choose_action("mend")
 arena.pick_target("aster")
 await until(func(): return is_instance_valid(active_effect("heal","gather")))
 check(arena.model.party[0].hp==12,"Mend gathering does not heal before impact")
 await until(func(): return arena.model.party[0].hp>12)
 check(active_effect("heal").words=="+28" and active_effect("heal").number_style=="healing","Mend preserves dynamic painted green recovery numbers")
 await show_impact("mend","heal")
 arena.reset_battle("patrol")
 arena.model.party[0].mp = 4
 arena.choose_action("ether")
 arena.pick_target("aster")
 await until(func(): return arena.model.party[0].mp==12)
 check(active_effect("mana").words=="+8 MP" and arena.model.items.ether==1,"Mana painting accompanies the exact resource and inventory update")
 await show_impact("mana","mana")
 arena.reset_battle("patrol")
 arena.model.party[0].hp = 0
 arena.model.party_turn_index = 1
 arena.current_hero = "bramble"
 arena.refresh()
 arena.choose_action("revive")
 arena.pick_target("aster")
 await until(func(): return arena.model.party[0].hp>0)
 check(arena.model.party[0].hp==20 and active_effect("revive").words=="+20","Revival uses its own presentation without changing revived HP")
 await show_impact("revive","revive")
 arena.reset_battle("stoneback")
 arena.speed = 3
 arena.choose_action("wind")
 arena.pick_target(arena.ALL_ENEMIES)
 await until(func(): return arena.effects.get_children().any(func(f): return f.mode=="travel"))
 arena.reset_battle("patrol")
 await until(func(): return arena.effects.get_child_count()==0)
 check(arena.model.party[0].mp==18 and arena.model.enemies[0].hp==38,"Restart still cancels travelling art and pending damage")
 arena.queue_free()
 await process_frame
 var report := {"checks":checks,"passed":checks-failures.size(),"failures":failures}
 FileAccess.open("/tmp/kingdom_painted_skills_results.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print("PAINTED SKILLS ",JSON.stringify(report))
 quit(0 if failures.is_empty() else 1)
