extends SceneTree
const Numbers := preload("res://experiments/turn_based_lab_v01/painted_numbers.gd")
const Effect := preload("res://experiments/turn_based_lab_v01/effect.gd")
var arena: Node2D
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
 checks+=1
 if not ok:
  failures.append(message)
  push_error(message)
func until(condition: Callable) -> void:
 for i in 1800:
  if condition.call(): return
  await process_frame
 check(false,"Timed out waiting for actual impact")
func numeric_effect() -> Node2D:
 for effect in arena.effects.get_children():
  if not effect.words.is_empty(): return effect
 return null
func photograph(label: String) -> void:
 if DisplayServer.get_name()=="headless": return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_painted_numbers_"+label+".png")
func run() -> void:
 Numbers.prepare()
 var source := Numbers.source.get_image()
 check(source.get_format()==Image.FORMAT_RGBA8 and source.get_pixel(0,0).a==0,"Painted glyphs have actual transparency")
 for style in ["damage","healing"]:
  check(Numbers.glyphs[style].size()==12,"Every digit and both signs are available")
  for character in "0123456789+−":
   var texture: AtlasTexture = Numbers.glyphs[style][character]
   check(texture.atlas==Numbers.source and texture.region.has_area(),"Glyph references its original painted atlas")
  for amount in ["0","−1","−208","+36","+9999","+8"]:
   var pieces := Numbers.layout(amount,style)
   check(pieces.size()==amount.length(),"Arbitrary live amounts use one painting per character")
   var left: float = pieces[0].rect.position.x
   var right: float = pieces[-1].rect.end.x
   check(absf(left+right)<.01,"Number group stays centered as its value changes")
   for i in range(1,pieces.size()): check(pieces[i].rect.position.x>pieces[i-1].rect.end.x,"Glyphs retain clear spacing")
 var effect := Effect.new()
 effect.words = "−108"
 root.add_child(effect)
 effect.set_process(false)
 check(effect.duration>=.9,"Numbers linger long enough to read")
 effect.hold(.05)
 effect._process(.03)
 check(effect.elapsed==0,"Number animation respects impact pause")
 effect.playback_speed = 2
 effect._process(.04)
 check(absf(effect.elapsed-.06)<.001,"Number animation respects battle playback speed")
 effect._process(1)
 check(effect.is_queued_for_deletion(),"Finished numbers clean themselves up")
 await process_frame
 arena = load("res://experiments/turn_based_lab_v01/arena.tscn").instantiate()
 root.add_child(arena)
 arena.set_sound(false)
 await process_frame
 var hp: int = arena.model.enemies[1].hp
 arena.choose_action("attack")
 arena.pick_target("center")
 await until(func(): return is_instance_valid(numeric_effect()))
 var damage: Node2D = numeric_effect()
 check(damage.number_style=="damage" and damage.words=="−"+str(hp-arena.model.enemies[1].hp),"Actual sword damage shows the real amount in painted red")
 check(damage.number_height>arena.figures.center.height,"Numbers appear above the target's head")
 await photograph("damage")
 arena.speed = 30
 await until(func(): return not arena.input_locked)
 arena.speed = 1
 arena.model.party[0].hp = 1
 arena.choose_action("mend")
 arena.pick_target("aster")
 await until(func(): return is_instance_valid(numeric_effect()) and numeric_effect().number_style=="healing")
 var healing: Node2D = numeric_effect()
 check(healing.words=="+"+str(arena.model.party[0].hp-1),"Actual Mend recovery shows the real amount in painted green")
 await photograph("healing")
 arena.reset_battle("patrol")
 check(arena.effects.get_child_count()==0,"Restart removes old numbers and effects")
 arena.queue_free()
 await process_frame
 print("PAINTED NUMBERS "+str(checks-failures.size())+"/"+str(checks)+" "+str(failures))
 quit(0 if failures.is_empty() else 1)
