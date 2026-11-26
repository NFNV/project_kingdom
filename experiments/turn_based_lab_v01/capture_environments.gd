extends SceneTree
var arena: Node2D
func _initialize() -> void: run.call_deferred()
func photograph(id: String) -> void:
 for i in 6: await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_turn_environment_"+id+".png")
func run() -> void:
 arena = load("res://experiments/turn_based_lab_v01/arena.tscn").instantiate()
 root.add_child(arena)
 arena.set_sound(false)
 for id in arena.Battlefield.IDS:
  arena.set_environment(id)
  arena.reset_battle("patrol")
  print(id," native magnification ",arena.environment.native_magnification())
  await photograph(id)
  arena.reset_battle("captain")
  await photograph(id+"_captain")
 arena.queue_free()
 await process_frame
 print("BATTLE ENVIRONMENT PREVIEWS COMPLETE")
 quit()
