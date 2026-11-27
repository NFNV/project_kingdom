extends Node2D
## Shared gameplay effects and targeting presentation, owned by the current area.
const Shot := preload("res://experiments/combat_lab_v01/projectile.gd")
const Field := preload("res://experiments/combat_lab_v01/field_effect.gd")
const Move := preload("res://experiments/combat_lab_v01/move.gd")
const Impact := preload("res://experiments/combat_lab_v01/impact.gd")
var game: Node2D
var shake := 0.0
var dogs: Array:
	get: return game.dogs
var player: CharacterBody2D:
	get: return game.player
var world: Node2D:
	get: return game.world
var audio:
	get: return game.audio
var controller: Node:
	get: return game.controller
var elapsed: float:
	get: return game.elapsed
var hit_stop: float:
	get: return game.hit_stop
	set(value): game.hit_stop = value

func _physics_process(delta: float) -> void:
	if game.paused or game.transitioning: return
	game.hit_stop = maxf(0,game.hit_stop-delta)
	shake = maxf(0,shake-delta*12)
	if is_instance_valid(game.get("camera")):
		game.camera.offset = Vector2(sin(elapsed*83),cos(elapsed*69))*shake
	queue_redraw()

func clear_line(from: Vector2, to: Vector2) -> bool:
	return game.clear_line(from,to)

func is_walkable(at: Vector2) -> bool:
	return game.is_walkable(at)

func announce(words: String, _ink := Color("e7d5a4")) -> void:
	if is_instance_valid(game.get("ui")): game.ui.show_notice(words)

func reset_transients() -> void:
	game.hit_stop = 0
	shake = 0
	controller.clear_state()
	if is_instance_valid(game.get("camera")): game.camera.offset = Vector2.ZERO
	for effect in get_tree().get_nodes_in_group("journey_combat_effects"):
		if effect.get_parent()==world:
			effect.get_parent().remove_child(effect)
			effect.queue_free()

func handle_input(event: InputEvent) -> bool:
	controller.keyboard_used(event)
	if game.has_method("uses_turn_based_combat") and game.uses_turn_based_combat(): return controller.handle(event)
	if controller.handle(event): return true
	if not controller.can_act(): return false
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_TAB:
				if event.shift_pressed: player.cycle_lock(-1)
				else: player.toggle_lock()
			KEY_G: player.try_parry()
			KEY_Z: player.use_tool("projectile")
			KEY_X: player.use_tool("wind")
			KEY_C: player.use_tool("bomb")
			KEY_SPACE: player.try_attack()
			_: return false
		return true
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_MIDDLE and event.pressed:
			player.toggle_lock()
			return true
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
			player.cycle_lock(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
			return true
		if event.button_index==MOUSE_BUTTON_RIGHT and not game.peaceful_mode:
			if event.pressed: player.begin_heavy(game.get_global_mouse_position()-player.position)
			else: player.release_heavy()
			return true
	return false

func spawn_projectile(source: Node2D, at: Vector2, heading: Vector2, hostile: bool) -> Node2D:
	var shot := Shot.new()
	shot.lab = game
	shot.source = source
	shot.heading = heading
	shot.hostile = hostile
	shot.position = at+Vector2(heading.x,heading.y*.65)*23
	if not clear_line(at,shot.position): shot.position = at
	shot.add_to_group("journey_combat_effects")
	world.add_child(shot)
	audio.play_event("sword",at,-12)
	return shot

func tool_hit(source: Node2D, target: Node2D, kind: String) -> bool:
	var move := Move.new()
	move.title = kind
	move.art = "cut"
	move.damage = {"projectile":2,"wind":int(game.state.stats().wind),"bomb":5}[kind]
	move.guard_damage = {"projectile":8.0,"wind":35.0,"bomb":80.0}[kind]
	move.poise_damage = {"projectile":12.0,"wind":80.0,"bomb":90.0}[kind]
	var accepted: bool = target.receive_strike(source,move)
	if accepted and kind=="wind" and target.get("knockback")!=null:
		target.knockback = Vector2(source.facing.x,source.facing.y*.65)*250
	return accepted

func wind_burst(source: Node2D) -> void:
	var effect := Field.new()
	effect.lab = game
	effect.source = source
	effect.heading = source.facing
	effect.position = source.position
	effect.add_to_group("journey_combat_effects")
	world.add_child(effect)
	for target in dogs:
		var offset: Vector2 = source.ground_vector(target.position-source.position)
		if target.active and offset.length()<180 and source.facing.dot(offset.normalized())>.25 and clear_line(source.position,target.position):
			tool_hit(source,target,"wind")
			effect.hits += 1
	announce("Wind burst — interrupt and create space",Color("b3f3d8"))

func throw_bomb(source: Node2D) -> Node2D:
	var effect := Field.new()
	effect.lab = game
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
	effect.add_to_group("journey_combat_effects")
	world.add_child(effect)
	announce("Moonfire — delayed blast; three throws; resupply in town",Color("edc785"))
	return effect

func impact(at: Vector2, words: String, ink: Color, pause_time: float, contact := Vector2.INF) -> void:
	var mark := Impact.new()
	mark.lab = game
	mark.position = at
	if contact!=Vector2.INF: mark.contact_offset = contact-at
	mark.words = words
	mark.ink = ink
	mark.add_to_group("journey_combat_effects")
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

func _draw() -> void:
	if not is_instance_valid(player) or not is_instance_valid(player.locked_target): return
	var at: Vector2 = player.locked_target.position
	draw_set_transform(at,0,Vector2(1,.65))
	for i in 4:
		var angle := elapsed*.65+float(i)*PI/2
		draw_arc(Vector2.ZERO,29,angle,angle+.72,12,Color("f7d998"),2.2,true)
	draw_set_transform(Vector2.ZERO)
	var tip := at+Vector2(0,-target_height(player.locked_target)-42)
	draw_colored_polygon(PackedVector2Array([tip+Vector2(-6,-9),tip+Vector2(6,-9),tip]),Color("f7d998"))

func target_height(target: Node2D) -> float:
	return target.sprite.display_height if is_instance_valid(target.get("sprite")) else 180.0

func can_begin_attack(actor: Node2D) -> bool:
	var melee_busy := 0
	var all_busy := 0
	for other in dogs:
		if other==actor or not other.active or not other.get("enemy"): continue
		if other.get("windup")>0 or other.get("swing")>0:
			all_busy += 1
			if other.get("archetype")!="gloam_arbalist": melee_busy += 1
	return all_busy<2 and (actor.get("archetype")=="gloam_arbalist" or melee_busy==0)
