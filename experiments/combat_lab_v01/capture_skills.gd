extends SceneTree
## Native-renderer review of painted skills and their live HUD states.
var lab: Node2D
func _initialize() -> void: run.call_deferred()

func frames(count: int) -> void:
	for i in count: await physics_frame

func photo(name: String) -> void:
	await frames(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/kingdom_skills_"+name+".png")

func run() -> void:
	lab = load("res://experiments/combat_lab_v01/arena.tscn").instantiate()
	root.add_child(lab)
	lab.passive = true
	lab.player.read_input = false
	await frames(8)
	await photo("ready")
	lab.player.use_tool("projectile")
	await photo("dart_cooldown")
	await frames(20)
	lab.player.use_tool("wind")
	await photo("wind_cooldown")
	await frames(20)
	lab.player.use_tool("bomb")
	await photo("moonfire")
	lab.controller.using_pad = true
	await photo("controller")
	lab.player.bombs = 0
	await photo("empty")
	print("Painted skill HUD capture complete")
	lab.queue_free()
	await process_frame
	quit()
