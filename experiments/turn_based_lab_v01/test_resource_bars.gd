extends SceneTree
## Test live Range data separately from the animated painted fill.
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
func settled() -> void:
 await ticks(35)
func snap(name: String) -> void:
 if DisplayServer.get_name()=="headless": return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_resource_bars_"+name+".png")
func run() -> void:
 arena = load("res://experiments/turn_based_lab_v01/arena.tscn").instantiate()
 root.add_child(arena)
 arena.set_sound(false)
 await ticks(8)
 var hp: ProgressBar = arena.ui.cards.aster.hp
 var mp: ProgressBar = arena.ui.cards.aster.mp
 var original_rect := hp.get_rect()
 check(hp.resource_kind=="hp" and mp.resource_kind=="mp" and arena.ui.plates.left.hp.resource_kind=="enemy","HP, MP and enemy bars use their separate painted fills")
 check(hp.value==48 and mp.value==18 and hp.displayed_ratio==1 and mp.displayed_ratio==1,"Initial values are full immediately, without a fill-up animation")
 await snap("full")
 arena.model.party[0].hp = 24
 arena.model.party[0].mp = 9
 arena.model.party[1].hp = 29
 arena.model.party[1].mp = 9
 arena.model.enemies[0].hp = 19
 arena.refresh()
 check(hp.value==24 and mp.value==9,"Logical resource values update immediately")
 check(arena.ui.cards.aster.hp_words.text=="24 / 48" and arena.ui.cards.aster.mp_words.text=="9 / 18","Numeric values remain exact during the animation")
 check(hp.displayed_ratio==1 and mp.displayed_ratio==1,"A new value starts from the existing visible fill")
 await ticks(4)
 check(hp.displayed_ratio>.5 and hp.displayed_ratio<1 and mp.displayed_ratio>.5 and mp.displayed_ratio<1,"Damage and spending ease visibly toward the correct fractions")
 var previous: float = hp.displayed_ratio
 var monotonic := true
 for i in 25:
  await process_frame
  monotonic = monotonic and hp.displayed_ratio<=previous+.00001 and hp.displayed_ratio>=.5-.00001
  previous = hp.displayed_ratio
 check(monotonic and is_equal_approx(hp.displayed_ratio,.5),"Damage reaches half without overshooting or oscillating")
 check(is_equal_approx(arena.ui.plates.left.hp.displayed_ratio,.5),"Enemy HP uses the same live animation")
 check(hp.get_rect()==original_rect,"The frame stays the same size while the fill changes")
 await snap("partial")
 arena.model.party[0].hp = 1
 arena.model.party[0].mp = 0
 arena.model.party[1].hp = 6
 arena.model.party[1].mp = 0
 arena.refresh()
 await settled()
 check(is_equal_approx(hp.displayed_ratio,1.0/48.0),"One remaining HP is represented as its actual small fraction")
 check(mp.displayed_ratio==0 and mp.value==0,"An exhausted MP bar is completely empty")
 check(hp.get_rect()==original_rect and hp.fill_bounds().has_area(),"Low values preserve the full frame and its recessed slot")
 await snap("critical")
 arena.model.party[0].hp = 0
 arena.refresh()
 await settled()
 check(hp.displayed_ratio==0 and hp.value==0,"Zero HP leaves the painted track empty without a residual fill")
 await snap("empty")
 arena.model.party[0].hp = 48
 arena.model.party[0].mp = 18
 arena.refresh()
 await ticks(4)
 check(hp.displayed_ratio>0 and hp.displayed_ratio<1,"Healing visibly refills the existing frame")
 await settled()
 check(hp.displayed_ratio==1 and mp.displayed_ratio==1,"Restoration reaches full exactly")
 await snap("healed")
 # Retargeting an in-progress animation starts from the currently shown amount.
 arena.model.party[0].hp = 10
 arena.refresh()
 await ticks(3)
 var visible_before: float = hp.displayed_ratio
 arena.model.party[0].hp = 35
 arena.refresh()
 check(is_equal_approx(hp.displayed_ratio,visible_before),"A second resource change does not snap the ongoing fill")
 await settled()
 check(is_equal_approx(hp.displayed_ratio,35.0/48.0),"Rapid changes settle on the latest actual value")
 hp.max_value = 96
 hp.value = 48
 await settled()
 check(is_equal_approx(hp.displayed_ratio,.5),"Changing maximum HP recomputes the painted fraction")
 hp.value = 200
 await settled()
 check(hp.value==96 and hp.displayed_ratio==1,"Overfull values clamp to the maximum")
 hp.value = -10
 await settled()
 check(hp.value==0 and hp.displayed_ratio==0,"Negative values clamp to zero")
 hp.max_value = 0
 await settled()
 check(is_finite(hp.displayed_ratio) and hp.displayed_ratio==0,"A zero-size resource range stays empty and finite")
 arena.reset_battle("patrol")
 check(hp.value==48 and hp.max_value==48 and hp.displayed_ratio==1,"A new battle snaps to its restored HP and maximum")
 arena.model.party[0].hp = 2
 arena.refresh()
 await ticks(4)
 check(hp.displayed_ratio<1,"Damage is animating before reset")
 arena.reset_battle("captain")
 check(hp.displayed_ratio==1 and hp.value==48,"Restart cancels any pending damage animation")
 arena.speed = 2
 arena.model.party[0].mp = 0
 arena.refresh()
 await ticks(10)
 check(mp.displayed_ratio==0,"Fill animation respects the arena's faster playback speed")
 arena.reset_battle("patrol")
 arena.speed = 8
 arena.choose_action("dart")
 arena.pick_target("center")
 for i in 600:
  await process_frame
  if not arena.input_locked: break
 check(arena.model.party[0].mp==15 and mp.value==15 and is_equal_approx(mp.displayed_ratio,15.0/18.0),"A real spell updates data and painted MP through the turn handoff")
 arena.reset_battle("patrol")
 arena.model.party[0].hp = 20
 arena.refresh()
 await settled()
 arena.choose_action("potion")
 arena.pick_target("aster")
 for i in 600:
  await process_frame
  if not arena.input_locked: break
 check(arena.model.party[0].hp==48 and hp.value==48 and hp.displayed_ratio==1,"A real healing item restores the painted HP bar")
 arena.queue_free()
 await ticks()
 print("PAINTED RESOURCE BARS ",checks-failures.size(),"/",checks," FAILURES ",failures)
 quit(0 if failures.is_empty() else 1)
