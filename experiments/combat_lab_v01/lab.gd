extends Node2D
## Standalone sparring scene. Never reads, writes or changes a journey save.
const ROOT := "res://experiments/anime_hub_demo_v07/"
const State := preload("res://experiments/anime_hub_demo_v07/tools/game_state.gd")
const Sound := preload("res://experiments/anime_hub_demo_v07/tools/soundscape.gd")
const Player := preload("res://experiments/combat_lab_v01/player.gd")
const Opponent := preload("res://experiments/combat_lab_v01/opponent.gd")
const Impact := preload("res://experiments/combat_lab_v01/impact.gd")
const Pad := preload("res://experiments/combat_lab_v01/controller.gd")
const HUD := preload("res://experiments/combat_lab_v01/hud.gd")
const Shot := preload("res://experiments/combat_lab_v01/projectile.gd")
const Field := preload("res://experiments/combat_lab_v01/field_effect.gd")
const Move := preload("res://experiments/combat_lab_v01/move.gd")
const Render := preload("res://experiments/anime_hub_demo_v07/tools/render_settings.gd")
const Moonlight := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_forest.gd")
const Map := preload("res://experiments/anime_hub_demo_v07/tools/woodland_map.gd")
var FLOOR := PackedVector2Array([Vector2(950,790),Vector2(2120,790),Vector2(2180,1410),Vector2(890,1410)])
var player: CharacterBody2D
var dogs: Array = []
var world: Node2D
var state: Node
var audio: Node2D
var camera: Camera2D
var ui: Control
var controller: Node
var paused := false
var transitioning := false
var shopping := false
var title_active := false
var peaceful_mode := false
var combat_active := true
var actor_tint := Color.WHITE
var zone := "moonlight_chapel"
var clock := 1.0
var hit_stop := 0.0
var elapsed := 0.0
var selected_shield := false
var encounter := "swordsman"
var passive := false
var tuned := true
var status := "Charge a heavy to break the shield."
var status_ink := Color("e7d5a4")
var shake := 0.0

func _ready() -> void:
	Render.configure(get_window())
	get_window().size = Vector2i(1280,720)
	get_window().title = "Project Kingdom — Swordplay Study"
	Engine.max_fps = 60
	Engine.physics_ticks_per_second = 60
	get_tree().physics_interpolation = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_install_input()
	state = State.new()
	add_child(state)
	audio = Sound.new()
	audio.hub = self
	audio.persist_settings = false
	add_child(audio)
	var plate := Sprite2D.new()
	plate.texture = load(ROOT+"assets/moonlight/chapel.png")
	plate.centered = false
	plate.scale = Vector2(3072,1728)/plate.texture.get_size()
	plate.z_index = -10
	add_child(plate)
	var details := preload("res://experiments/anime_hub_demo_v07/assets/moonlight/forest_detail.gd").new()
	details.panel_root = ROOT+"assets/moonlight/chapel_panels/"
	details.z_index = -9
	add_child(details)
	var body := StaticBody2D.new()
	var shape := CollisionPolygon2D.new()
	shape.polygon = FLOOR
	shape.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(shape)
	add_child(body)
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	camera = Camera2D.new()
	camera.position = Vector2(1536,1070)
	camera.zoom = Vector2(1.8,1.8)
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	camera.make_current()
	controller = Pad.new()
	controller.lab = self
	add_child(controller)
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.scale = Vector2.ONE*Render.SCALE
	add_child(layer)
	ui = HUD.new()
	ui.lab = self
	layer.add_child(ui)
	reset_encounter(encounter)
	audio.enter_zone(zone)

func _install_input() -> void:
	var bindings := {"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],"guard":[KEY_F],"run":[KEY_SHIFT]}
	for id in bindings:
		var action := "hub_"+str(id)
		if InputMap.has_action(action): continue
		InputMap.add_action(action)
		for key in bindings[id]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action,event)

func reset_round(shielded := true) -> void:
	reset_encounter("shieldbearer" if shielded else "swordsman")

func toggle_feel() -> void:
	controller.clear_state()
	tuned = not tuned
	reset_encounter(encounter)
	announce(("TUNED" if tuned else "CURRENT")+" · same encounter restarted for comparison")

func reset_encounter(kind: String) -> void:
	encounter = kind
	selected_shield = kind=="shieldbearer"
	hit_stop = 0
	shake = 0
	camera.offset = Vector2.ZERO
	dogs.clear()
	for child in world.get_children():
		world.remove_child(child)
		child.queue_free()
	audio.listener = null
	state.health = state.maximum_health
	player = Player.new()
	player.hub = self
	player.position = Vector2(1390,1190)
	player.facing = Vector2(1,-.45).normalized()
	world.add_child(player)
	player.grace = 0
	player.enter_combat()
	audio.bind_player(player)
	var roles := [kind] if kind!="skirmish" else ["swordsman","shieldbearer","archer"]
	for i in roles.size():
		var opponent := Opponent.new()
		opponent.hub = self
		opponent.role = roles[i]
		opponent.enemy = true
		opponent.position = [Vector2(1580,1090),Vector2(1720,1160),Vector2(1840,970)][i]
		opponent.home = opponent.position
		opponent.facing = Vector2(-1,.5).normalized()
		world.add_child(opponent)
		dogs.append(opponent)
	announce("Observe the windup; sidestep the strike; punish the recovery.")

func can_begin_attack(actor: Node2D) -> bool:
	var melee_busy := 0
	var all_busy := 0
	for other in dogs:
		if other==actor or not other.active: continue
		if other.windup>0 or other.swing>0:
			all_busy += 1
			if other.role!="archer": melee_busy += 1
	return all_busy<2 and (actor.role=="archer" or melee_busy==0)

func spawn_projectile(source: Node2D, at: Vector2, heading: Vector2, hostile: bool) -> Node2D:
	var shot := Shot.new()
	shot.lab = self
	shot.source = source
	shot.heading = heading
	shot.hostile = hostile
	shot.position = at+Vector2(heading.x,heading.y*.65)*23
	if not clear_line(at,shot.position): shot.position = at
	world.add_child(shot)
	audio.play_event("sword",at,-12)
	return shot

func tool_hit(source: Node2D, target: Node2D, kind: String) -> bool:
	var move := Move.new()
	move.title = kind
	move.art = "cut"
	move.damage = {"projectile":2,"wind":1,"bomb":5}[kind]
	move.guard_damage = {"projectile":8.0,"wind":35.0,"bomb":80.0}[kind]
	move.poise_damage = {"projectile":12.0,"wind":80.0,"bomb":90.0}[kind]
	var accepted: bool = target.receive_strike(source,move)
	if accepted and kind=="wind":
		target.knockback = Vector2(source.facing.x,source.facing.y*.65)*250
	return accepted

func wind_burst(source: Node2D) -> void:
	var effect := Field.new()
	effect.lab = self
	effect.source = source
	effect.heading = source.facing
	effect.position = source.position
	world.add_child(effect)
	for target in dogs:
		var offset: Vector2 = source.ground_vector(target.position-source.position)
		if target.active and offset.length()<180 and source.facing.dot(offset.normalized())>.25 and clear_line(source.position,target.position):
			tool_hit(source,target,"wind")
			effect.hits += 1
	announce("Wind burst — interrupt and create space",Color("b3f3d8"))

func throw_bomb(source: Node2D) -> Node2D:
	var effect := Field.new()
	effect.lab = self
	effect.source = source
	effect.kind = "bomb"
	effect.start = source.position
	var aim: Vector2 = source.locked_target.position if is_instance_valid(source.locked_target) else source.position+Vector2(source.facing.x,source.facing.y*.65)*200
	if source.ground_vector(aim-source.position).length()>230:
		aim = source.position+(aim-source.position).normalized()*180
	effect.goal = source.position
	for i in range(1,21):
		var at := source.position.lerp(aim,float(i)/20)
		if not is_walkable(at) or not clear_line(source.position,at): break
		effect.goal = at
	effect.position = effect.start
	world.add_child(effect)
	announce("Moonfire — delayed blast; three throws per round",Color("edc785"))
	return effect

func set_paused(value: bool) -> void:
	paused = value
	audio.set_paused(value)
	if value:
		controller.stop_rumble()
		player.parry_left = 0
		player.charging = false
		player.queued = false
		player.set_guard(false)
		player.intent = Vector2.ZERO
		player.velocity = Vector2.ZERO

func announce(words: String, ink := Color("e7d5a4")) -> void:
	status = words
	status_ink = ink

func impact(at: Vector2, words: String, ink: Color, pause_time: float, contact := Vector2.INF) -> void:
	var mark := Impact.new()
	mark.lab = self
	mark.position = at
	if contact!=Vector2.INF: mark.contact_offset = contact-at
	mark.words = words
	mark.ink = ink
	world.add_child(mark)
	hit_stop = maxf(hit_stop,pause_time)
	shake = maxf(shake,2.4 if words=="GUARD BROKEN" else 1.0)
	if words=="PERFECT PARRY": controller.rumble(.25,.4,.12)
	elif words=="GUARD BROKEN": controller.rumble(.15,.5,.15)
	elif words=="BLOCK": controller.rumble(.16,.1,.07)
	elif words.begins_with("−"): controller.rumble(.1,.4,.12)

func strike_contact(source: Node2D, target: Node2D, move: Resource) -> void:
	var heavy: bool = move.art in ["overhead","thrust"]
	var at: Vector2 = target.position-Vector2(source.facing.x,source.facing.y*.65)*14
	var previous_shake := shake
	impact(at,"",move.ink,.065 if heavy else .04)
	shake = maxf(previous_shake,1.3 if heavy else .65)
	controller.rumble(.08,.24 if heavy else .12,.065)

func actor_yielded(actor: Node2D) -> void:
	var restart := "L3" if controller.using_pad else "R"
	if actor==player:
		announce("Downed — "+restart+" to try again.",Color("f0c890"))
	elif dogs.all(func(target): return not target.active):
		announce("Round complete — "+restart+" to spar again.",Color("f0c890"))
	else: announce("One down — keep your spacing.")

func is_walkable(at: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(at,FLOOR)

func clear_line(from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from,to,1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func find_path(_from: Vector2, to: Vector2) -> PackedVector2Array:
	return PackedVector2Array([to]) if is_walkable(to) else PackedVector2Array()

func _physics_process(delta: float) -> void:
	if paused: return
	elapsed += delta
	hit_stop = maxf(0,hit_stop-delta)
	shake = maxf(0,shake-delta*12)
	camera.offset = Vector2(sin(elapsed*83),cos(elapsed*69))*shake
	queue_redraw()

func _input(event: InputEvent) -> void:
	controller.keyboard_used(event)
	if controller.handle(event): get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				set_paused(not paused)
				return
			KEY_R:
				reset_encounter.call_deferred(encounter)
				return
			KEY_F2:
				toggle_feel.call_deferred()
				return
			KEY_1,KEY_2,KEY_3,KEY_4:
				reset_encounter.call_deferred(["swordsman","shieldbearer","spearman","skirmish"][event.physical_keycode-KEY_1])
				return
			KEY_T:
				passive = not passive
				return
	if paused or not player.active: return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_TAB: player.toggle_lock()
			KEY_E: player.cycle_lock(-1 if event.shift_pressed else 1)
			KEY_G: player.try_parry()
			KEY_Z: player.use_tool("projectile")
			KEY_X: player.use_tool("wind")
			KEY_C: player.use_tool("bomb")
	if event is InputEventMouseButton:
		if event.pressed and event.button_index==MOUSE_BUTTON_MIDDLE: player.toggle_lock()
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			player.cycle_lock(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
		var aim := get_global_mouse_position()-player.position
		if event.button_index==MOUSE_BUTTON_LEFT and event.pressed: player.try_attack(aim)
		elif event.button_index==MOUSE_BUTTON_RIGHT:
			if event.pressed: player.begin_heavy(aim)
			else: player.release_heavy()
	elif event is InputEventKey and not event.echo:
		if event.physical_keycode==KEY_SPACE and event.pressed: player.try_attack()
		elif event.physical_keycode==KEY_Q:
			if event.pressed: player.begin_heavy()
			else: player.release_heavy()
		elif event.physical_keycode in [KEY_V,KEY_CTRL] and event.pressed: player.try_roll()


func _draw() -> void:
	if not is_instance_valid(player) or not is_instance_valid(player.locked_target): return
	var at: Vector2 = player.locked_target.position
	draw_set_transform(at,0,Vector2(1,.65))
	for i in 4:
		var angle := elapsed*.65+float(i)*PI/2
		draw_arc(Vector2.ZERO,29,angle,angle+.72,12,Color("f7d998"),2.2,true)
	draw_set_transform(Vector2.ZERO)
	var tip := at+Vector2(0,-player.locked_target.sprite.display_height-42)
	draw_colored_polygon(PackedVector2Array([tip+Vector2(-6,-9),tip+Vector2(6,-9),tip]),Color("f7d998"))
