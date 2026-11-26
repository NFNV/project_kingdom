extends SceneTree
var arena: Node2D
func _initialize() -> void: run.call_deferred()
func photograph(id: String) -> void:
 for i in 5: await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_turn_arena_"+id+".png")
func run() -> void:
 arena = load("res://experiments/turn_based_lab_v01/arena.tscn").instantiate()
 root.add_child(arena)
 arena.set_sound(false)
 await photograph("patrol")
 arena.ui.buttons[1].pressed.emit()
 await photograph("magic")
 arena.ui.buttons[1].pressed.emit()
 await photograph("target")
 arena.pick_target("center")
 for i in 1500:
  await process_frame
  if arena.effects.get_children().any(func(f): return f.kind in ["dart","blast","wind"]): break
 await photograph("spell")
 for i in 1500:
  await process_frame
  if not arena.input_locked: break
 await photograph("next_hero")
 arena.choose_action("fire")
 arena.pick_target("left")
 for i in 1500:
  await process_frame
  if arena.model.unit(arena.acting_id).get("side","")=="enemy": break
 await photograph("enemy_turn")
 arena.reset_battle("patrol")
 arena.choose_action("attack")
 arena.pick_target("center")
 for i in 1500:
  await process_frame
  if arena.figures.aster.acting and arena.figures.aster.current_action=="attack" and arena.figures.aster.action_time>arena.figures.aster.choreography.release-.02: break
 await photograph("attack")
 arena.reset_battle("captain")
 await photograph("captain")
 arena.reset_battle("patrol")
 arena.choose_action("wind")
 await photograph("area_targets")
 arena.back()
 arena.open_menu("items")
 arena.choose_action("potion")
 arena.highlight_target("bramble")
 await photograph("ally_target")
 arena.queue_free()
 await process_frame
 print("TURN ARENA PREVIEWS COMPLETE")
 quit()
