extends SceneTree
const Moonlight := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_forest.gd")
var game: Node2D
func _initialize() -> void: run.call_deferred()
func ticks(count: int) -> void:
	for i in count: await physics_frame
func shot(label: String) -> void:
	game.camera.reset_smoothing()
	game.camera.force_update_scroll()
	game._update_hud()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/kingdom_journey_combat_"+label+".png")
func run() -> void:
	game = load("res://experiments/anime_hub_demo_v07/demo.tscn").instantiate()
	game.save_path = "/tmp/kingdom-combat-visual-only.json"
	root.add_child(game)
	game.autosave_enabled = false
	game.auto_clock = false
	game._load_zone(Moonlight.CHAPEL,"start")
	game.dialogue_left = 0
	game.talk_panel.hide()
	game.player.automated = true
	game.player.position = Vector2(1450,1180)
	game.player.facing = Vector2.RIGHT
	game.player.grace = 0
	for dog in game.dogs: dog.process_mode = Node.PROCESS_MODE_DISABLED
	var boss: Node2D = game.dogs.filter(func(dog): return dog.is_boss())[0]
	boss.position = Vector2(1550,1170)
	game.player.locked_target = boss
	game.player.enter_combat()
	game.player.reset_physics_interpolation()
	boss.reset_physics_interpolation()
	await ticks(4)
	game.player.try_attack()
	await ticks(14)
	await shot("chapel_contact")
	game.player.stop_motion()
	game.player.projectile_cooldown = 0
	game.player.use_tool("projectile")
	await ticks(8)
	await shot("skills")
	game.player.stop_motion()
	game.player.intent = Vector2.LEFT
	game.player.try_roll()
	await ticks(9)
	await shot("cat_quickstep")
	game.player.stop_motion()
	var look: Dictionary = game.state.appearance.duplicate()
	look.species = "dog"
	game.state.appearance = look
	game.player.set_appearance(look)
	game.player.enter_combat()
	game.player.facing = Vector2.DOWN
	game.player._update_animation(0,0)
	await ticks(3)
	await shot("dog_idle")
	game.player.roll_cooldown = 0
	game.player.intent = Vector2.LEFT
	game.player.try_roll()
	await ticks(9)
	await shot("dog_quickstep")
	game.hide()
	game.ui.hide()
	game.camera.enabled = false
	game.process_mode = Node.PROCESS_MODE_DISABLED
	root.canvas_transform = Transform2D.IDENTITY
	var duel: Node2D = load("res://experiments/overworld_2d_v01/ivykeep_arena.gd").new()
	duel.boss = load("res://experiments/overworld_2d_v01/stoneback.gd").new()
	root.add_child(duel)
	duel.transitioning = false
	duel.player.automated = true
	duel.boss.set_phase("recover",10)
	duel.player.position = duel.BOSS_FEET+Vector2(0,65)
	duel.player.facing = Vector2.UP
	duel.player.try_attack()
	await ticks(16)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/kingdom_journey_combat_stoneback.png")
	duel.queue_free()
	game.queue_free()
	await process_frame
	quit()
