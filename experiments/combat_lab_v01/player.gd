extends "res://experiments/anime_hub_demo_v07/tools/actor.gd"
## Shared swordplay controller. Journey-specific equipment and travel live in journey_player.gd.
const MOVES := [preload("res://experiments/combat_lab_v01/moves/cut.tres"),preload("res://experiments/combat_lab_v01/moves/return_cut.tres"),preload("res://experiments/combat_lab_v01/moves/finisher.tres")]
const HEAVY := preload("res://experiments/combat_lab_v01/moves/heavy.tres")
const COUNTER := preload("res://experiments/combat_lab_v01/moves/counter.tres")
const CHARGE_TIME := .60
const Feel := preload("res://experiments/combat_lab_v01/feel.gd")
const QuickstepArt := preload("res://experiments/combat_lab_v01/quickstep_art.gd")
const PaintedShield := preload("res://experiments/combat_lab_v01/painted_shield.gd")
const CarrySword := preload("res://experiments/combat_lab_v01/carry_sword.gd")
var dodge_art: Node2D
var dodge_view := "se"
var dodge_facing := Vector2.RIGHT
var step_stopped := false
var read_input := true
var move: Resource
var next_combo := 0
var combo_memory := 0.0
var queued := false
var queue_time := 0.0
var charging := false
var charge_time := 0.0
var hurt_left := 0.0
var moves_started: Array[String] = []
var locked_target: Node2D
var exhausted := false
var weak_roll := false
var parry_left := 0.0
var parry_cooldown := 0.0
var projectile_cooldown := 0.0
var wind_cooldown := 0.0
var throw_cooldown := 0.0
var bombs := 3
var cast_left := 0.0
var cast_kind := ""
const PARRY_DURATION := .48
const PARRY_START := .10
const PARRY_END := .24

func lock_candidates() -> Array:
	var candidates := []
	for target in hub.dogs:
		if is_instance_valid(target) and target.active and ground_vector(target.position-position).length()<650 and hub.clear_line(position,target.position):
			candidates.append(target)
	candidates.sort_custom(func(a, b): return ground_vector(a.position-position).angle()<ground_vector(b.position-position).angle())
	return candidates

func toggle_lock() -> void:
	if is_instance_valid(locked_target):
		locked_target = null
		return
	var best := -INF
	for target in lock_candidates():
		var offset := ground_vector(target.position-position)
		var score := facing.dot(offset.normalized())*180-offset.length()
		if score>best:
			best = score
			locked_target = target

func cycle_lock(step := 1) -> void:
	var candidates := lock_candidates()
	if candidates.is_empty():
		locked_target = null
		return
	var index := candidates.find(locked_target)
	locked_target = candidates[posmod(index+step,candidates.size())]

func spend_stamina(cost: float) -> void:
	stamina = maxf(0,stamina-cost)
	stamina_delay = .7
	if stamina<=0: exhausted = true

func try_parry() -> bool:
	if busy() or swing>0 or charging or parry_cooldown>0 or exhausted: return false
	parry_left = PARRY_DURATION
	parry_cooldown = .78
	guarding = false
	queued = false
	enter_combat()
	hub.announce("Shield swipe",Color("c0efe0"))
	return true

func parry_active() -> bool:
	var elapsed := PARRY_DURATION-parry_left
	return parry_left>0 and elapsed>=PARRY_START and elapsed<=PARRY_END

func use_tool(kind: String) -> bool:
	if busy() or swing>0 or charging or guarding: return false
	if kind=="projectile":
		if projectile_cooldown>0: return false
		projectile_cooldown = 2.5
		hub.spawn_projectile(self,position,facing,false)
		hub.announce("Moon dart — ranged pressure",Color("c0efe0"))
	elif kind=="wind":
		if wind_cooldown>0: return false
		wind_cooldown = 6
		hub.wind_burst(self)
	elif kind=="bomb":
		if throw_cooldown>0 or bombs<=0: return false
		bombs -= 1
		throw_cooldown = .8
		hub.throw_bomb(self)
	else: return false
	cast_left = .30
	cast_kind = kind
	hub.audio.play_event("wind_charge" if kind=="wind" else "sword",position,-13)
	enter_combat()
	return true

func _ready() -> void:
	controlled = true
	super._ready()
	sprite.configure("cat",102.0,0)
	combat_art.configure_reference(sprite.metadata,102.0)
	# Reconfiguration replaces the inherited frame resource. Refresh the look
	# even if the base actor already applied it, especially for dog motion art.
	sprite.appearance = {}
	set_appearance(hub.state.appearance)
	remove_child(weapon)
	weapon.queue_free()
	weapon = CarrySword.new()
	weapon.actor = self
	add_child(weapon)
	weapon.sync_pose()
	remove_child(shield)
	shield.queue_free()
	shield = PaintedShield.new()
	shield.actor = self
	add_child(shield)
	dodge_art = QuickstepArt.new()
	add_child(dodge_art)
	collision_mask = 3

func busy() -> bool:
	return not active or hub.paused or hub.transitioning or guard_break>0 or roll_left>0 or hurt_left>0 or parry_left>0 or cast_left>0

func set_guard(held: bool) -> bool:
	guard_requested = held
	if not held:
		guarding = false
		return false
	if not can_defend() or roll_left>0 or guard_break>0 or swing>0 or parry_left>0 or cast_left>0 or exhausted:
		guarding = false
		return false
	if charging:
		charging = false
		charge_time = 0
	guarding = true
	guard_age = PARRY_WINDOW+1 # Holding guard never grants an automatic parry.
	return true

func try_attack(aim := Vector2.ZERO) -> bool:
	if busy() or charging: return false
	if swing>0:
		if not queued and move!=null and move.next_combo>0 and attack_duration-swing>=move.contact and stamina>=MOVES[move.next_combo].stamina_cost:
			queued = true
			queue_time = .42
			return true
		return false
	if guarding and riposte_left<=0: return false
	if cooldown>0: return false
	if aim.length()>.1 and not is_instance_valid(locked_target): facing = ground_vector(aim).normalized()
	if riposte_left>0:
		var accepted := start_move(COUNTER)
		if accepted: riposte_left = 0
		return accepted
	return start_move(MOVES[next_combo if combo_memory>0 else 0])

func start_move(next: Resource) -> bool:
	if stamina<next.stamina_cost:
		hub.announce("Catch your breath",Color("ddb07a"))
		return false
	move = next
	step_stopped = false
	spend_stamina(move.stamina_cost)
	stamina_delay = .65
	attack_duration = move.duration
	swing = attack_duration
	cooldown = 0
	guarding = false
	charging = false
	queued = false
	queue_time = 0
	swing_hits.clear()
	swing_audio_played = false
	next_combo = move.next_combo
	combo_memory = .65
	attack_kind = "lab"
	enter_combat()
	moves_started.append(move.title)
	hub.announce(move.title,move.ink)
	return true

func begin_heavy(aim := Vector2.ZERO) -> bool:
	if busy() or guarding or swing>0 or cooldown>0 or stamina<HEAVY.stamina_cost: return false
	if aim.length()>.1 and not is_instance_valid(locked_target): facing = ground_vector(aim).normalized()
	charging = true
	charge_time = 0
	queued = false
	enter_combat()
	hub.audio.play_event("wind_charge",position,-12)
	return true

func release_heavy() -> bool:
	if not charging: return false
	var charged := charge_time>=CHARGE_TIME
	charging = false
	if charged: return start_move(HEAVY)
	next_combo = 0
	combo_memory = 0
	return start_move(MOVES[0])

func try_roll() -> bool:
	if not can_defend() or roll_left>0 or roll_cooldown>0 or guard_break>0 or parry_left>0 or hurt_left>0 or cast_left>0: return false
	if swing>0 and move!=null and attack_duration-swing<move.dodge_after: return false
	if read_input:
		# Direction and dodge can arrive within the same physics frame.
		intent = Input.get_vector("hub_left","hub_right","hub_up","hub_down")
		if hub.controller.movement().length()>intent.length(): intent = hub.controller.movement()
	weak_roll = exhausted or stamina<ROLL_COST
	spend_stamina(ROLL_COST)
	var directional := intent.length()>.1
	roll_heading = intent.normalized() if directional else -facing.normalized()
	if not is_instance_valid(locked_target) and directional: facing = roll_heading
	dodge_facing = facing.normalized()
	dodge_view = sprite.direction_for(dodge_facing)
	roll_left = ROLL_DURATION
	roll_cooldown = .64
	guarding = false
	swing = 0
	charging = false
	queued = false
	move = null
	next_combo = 0
	combo_memory = 0
	knockback = Vector2.ZERO
	enter_combat()
	return true

func roll_invulnerable() -> bool:
	var elapsed := ROLL_DURATION-roll_left
	return roll_left>0 and elapsed>=.06 and elapsed<=(.13 if weak_roll else .30)

func _update_defence(delta: float) -> void:
	roll_left = maxf(0,roll_left-delta)
	roll_cooldown = maxf(0,roll_cooldown-delta)
	guard_break = maxf(0,guard_break-delta)
	parry_left = maxf(0,parry_left-delta)
	parry_cooldown = maxf(0,parry_cooldown-delta)
	riposte_left = maxf(0,riposte_left-delta)
	defence_flash = maxf(0,defence_flash-delta)
	projectile_cooldown = maxf(0,projectile_cooldown-delta)
	wind_cooldown = maxf(0,wind_cooldown-delta)
	throw_cooldown = maxf(0,throw_cooldown-delta)
	cast_left = maxf(0,cast_left-delta)
	stamina_delay = maxf(0,stamina_delay-delta)
	if swing>0 or charging: stamina_delay = maxf(stamina_delay,.3)
	if stamina_delay<=0 and roll_left<=0 and not guarding and parry_left<=0 and guard_break<=0:
		stamina = minf(MAX_STAMINA,stamina+32*delta)
	if stamina<=0: exhausted = true
	if stamina>=25: exhausted = false
	if exhausted: guarding = false

func _physics_process(delta: float) -> void:
	if hub.paused or hub.transitioning or not active or hub.hit_stop>0: return
	var dodging := roll_left>0
	var dodge_time := ROLL_DURATION-roll_left
	grace = maxf(0,grace-delta)
	cooldown = maxf(0,cooldown-delta)
	flash = maxf(0,flash-delta*4)
	hurt_left = maxf(0,hurt_left-delta)
	combat_left = maxf(0,combat_left-delta)
	knockback = knockback.move_toward(Vector2.ZERO,1000*delta)
	_update_defence(delta)
	if read_input:
		intent = Input.get_vector("hub_left","hub_right","hub_up","hub_down")
		if hub.controller.movement().length()>intent.length(): intent = hub.controller.movement()
		set_guard(Input.is_action_pressed("hub_guard") or hub.controller.guard_held)
	if is_instance_valid(locked_target):
		if not locked_target.active or ground_vector(locked_target.position-position).length()>700:
			locked_target = null
		elif swing<=0 and roll_left<=0 and parry_left<=0:
			facing = ground_vector(locked_target.position-position).normalized()
	if swing<=0 and not charging:
		combo_memory = maxf(0,combo_memory-delta)
		if combo_memory<=0: next_combo = 0
		if intent.length()>.1 and not guarding and roll_left<=0 and not is_instance_valid(locked_target): facing = intent.normalized()
	if read_input and not is_instance_valid(locked_target): hub.controller.aim_player()
	if charging:
		charge_time = minf(1.5,charge_time+delta)
		stamina_delay = maxf(stamina_delay,.2)
	if queued:
		queue_time -= delta
		if queue_time<=0: queued = false
	var forward := Vector2(facing.x,facing.y*GROUND_Y)
	var speed := movement_speed()*(.38 if guarding else 1.0)
	if charging: speed *= .22
	if exhausted: speed *= .85
	if parry_left>0: speed *= .3
	if cast_left>0: speed *= .45
	if swing>0 or hurt_left>0 or guard_break>0: speed = 0
	var before := position
	velocity = Vector2(intent.x,intent.y*GROUND_Y)*speed+knockback
	if swing>0 and move!=null:
		var time := attack_duration-swing
		if hub.tuned:
			if not step_stopped:
				velocity += forward*(Feel.travel(move,time+delta)-Feel.travel(move,time))/delta
		elif time<move.contact_end:
			velocity += forward*move.advance
	if dodging:
		var step := QuickstepArt.travel(minf(ROLL_DURATION,dodge_time+delta))-QuickstepArt.travel(dodge_time)
		velocity = Vector2(roll_heading.x,roll_heading.y*GROUND_Y)*step/delta
	move_and_slide()
	moved_distance = ground_vector(position-before).length()
	if moved_distance>.1 and swing<=0: hub.audio.footsteps(self,moved_distance,false)
	if swing>0 and move!=null:
		swing = maxf(0,swing-delta)
		var elapsed := attack_duration-swing
		if elapsed>=move.contact and not swing_audio_played:
			swing_audio_played = true
			hub.audio.play_event("sword",position,-4)
		if elapsed>=move.contact and elapsed<=move.contact_end: resolve_hits()
		if queued and elapsed>=move.chain_after and move.next_combo>0:
			start_move(MOVES[move.next_combo])
	_update_animation(delta,moved_distance)
	if hurt_left>0:
		sprite.rotation = (-.065 if hub.tuned else -.12)*sin(hurt_left/.28*PI)
		if not hub.tuned: sprite.position = Vector2(-4*sin(hurt_left/.28*PI),0)
	if exhausted and swing<=0 and roll_left<=0:
		sprite.rotation += .045*sin(hub.elapsed*4)
		if not hub.tuned: sprite.position.y += 3
	if guarding: sprite.rotation += -.055*facing.x
	if parry_left>0: sprite.rotation -= .035*signf(facing.x)*sin((1.0-parry_left/PARRY_DURATION)*PI)
	sprite.modulate = hub.actor_tint.lerp(Color("ffd0ad"),flash*.75)
	_update_combat_art()
	shield.tick(delta)
	queue_redraw()

func _update_animation(delta: float, distance: float) -> void:
	if roll_left>0:
		sprite.set_pose("idle",dodge_view,0)
		sprite.heading_angle = dodge_facing.angle()
		sprite.position = Vector2.ZERO
		sprite.rotation = 0
		direction = dodge_view
		dodge_art.present(sprite.appearance,sprite.display_height,dodge_view,ROLL_DURATION-roll_left)
		return
	dodge_art.hide()
	super._update_animation(delta,distance)

func _update_combat_art() -> void:
	if not is_instance_valid(combat_art): return
	if roll_left>0:
		sprite.hide()
		combat_art.hide()
		dodge_art.modulate = sprite.modulate
		weapon.hide()
		shield.hide()
		return
	if hub.tuned:
		var reference := Feel.view_reference(sprite,facing)
		for view in ["se","sw","ne","nw"]: combat_art.references[view] = reference
	var attacking := swing>0 and move!=null
	sprite.visible = not attacking and not charging and cast_left<=0
	combat_art.visible = (attacking or charging or cast_left>0) and active
	if cast_left>0:
		combat_art.pose(facing,.16+.20*(1.0-cast_left/.30),true)
		combat_art.rotation = 0
		combat_art.modulate = Color("ddf5d9") if cast_kind!="bomb" else Color("ffe4b2")
	elif charging:
		combat_art.pose(facing,.22,true)
		combat_art.rotation = 0
		combat_art.modulate = Color.WHITE.lerp(Color("ffe4a6"),clampf(charge_time/CHARGE_TIME,0,1)*.3)
	elif attacking:
		var elapsed := attack_duration-swing
		var phase: float
		if elapsed<move.contact:
			phase = lerpf(.10,.37,elapsed/move.contact)
		elif elapsed<move.contact_end:
			phase = lerpf(.37,.67,(elapsed-move.contact)/(move.contact_end-move.contact))
		else:
			phase = lerpf(.67,1.0,(elapsed-move.contact_end)/(move.duration-move.contact_end))
		if move.art=="backhand" and phase<.75: phase = .85-phase*.65
		if hub.tuned: phase = Feel.pose_progress(move,elapsed)
		combat_art.pose(facing,phase,move.art=="overhead")
		combat_art.modulate = sprite.modulate
		if move.art=="overhead" and not hub.tuned: combat_art.rotation = -.065*sin(phase*PI)*(1 if facing.x>0 else -1)
		else: combat_art.rotation = 0
	weapon.sync_pose()
	if charging or cast_left>0: weapon.hide()

func resolve_hits() -> void:
	if move==null or swing<=0 or busy(): return
	var elapsed := attack_duration-swing
	if elapsed<move.contact or elapsed>move.contact_end: return
	for target in hub.dogs:
		if not target.active or target in swing_hits: continue
		var offset := ground_vector(target.position-position)
		if offset.length()>move.reach or (offset.length()>15 and facing.dot(offset.normalized())<move.cosine): continue
		if not hub.clear_line(position,target.position): continue
		swing_hits.append(target)
		var guards_before: int = target.guarded_hits
		var accepted: bool = target.receive_strike(self,strike_for(target))
		if hub.tuned:
			if target.guarded_hits>guards_before:
				step_stopped = true
				knockback = -Vector2(facing.x,facing.y*GROUND_Y)*65
			elif accepted:
				hub.strike_contact(self,target,move)

func receive_hit(from: Vector2, damage := 1, force := 170.0, source: Node2D = null) -> bool:
	if not active or hub.paused or hub.transitioning or grace>0: return false
	enter_combat()
	if roll_invulnerable():
		dodges += 1
		return false
	var incoming := ground_vector(source.position-position).normalized() if is_instance_valid(source) else -from.normalized()
	if facing.dot(incoming)>=.25:
		if parry_active():
			parries += 1
			parry_left = 0
			shield.react("parry")
			riposte_left = 1.6
			stamina = minf(MAX_STAMINA,stamina+14)
			if is_instance_valid(source) and source.has_method("receive_parry"): source.receive_parry()
			hub.impact(position,"PERFECT PARRY",Color("c0efe0"),.08,shield.contact_point())
			hub.announce("Parried — light attack to counter",Color("c0efe0"))
			return false
		if guarding and not exhausted:
			var cost := blocking_cost(damage)
			if stamina>=cost:
				spend_stamina(cost)
				blocks += 1
				shield.react("block")
				knockback = Vector2(from.x,from.y*GROUND_Y)*force*.2
				hub.impact(position,"BLOCK",Color("cbd4db"),.035,shield.contact_point())
				return false
			spend_stamina(stamina)
			guard_break = .8
			shield.react("break")
			hub.impact(position,"GUARD BROKEN",Color("f0c890"),.06,shield.contact_point())
	var actual_damage := damage+1 if exhausted else damage
	health = maxi(0,health-actual_damage)
	grace = .65
	flash = 1
	guarding = false
	roll_left = 0
	swing = 0
	parry_left = 0
	cast_left = 0
	charging = false
	queued = false
	move = null
	next_combo = 0
	combo_memory = 0
	hurt_left = .28
	knockback = Vector2(from.x,from.y*GROUND_Y)*force
	hub.audio.play_event("hurt_player",position,-2)
	hub.impact(position,"−"+str(actual_damage),Color("e7a496"),.04)
	if health<=0:
		active = false
		collision_layer = 0
		velocity = Vector2.ZERO
		hub.actor_yielded(self)
	return true

func movement_speed() -> float:
	return 210.0

func blocking_cost(damage: int) -> float:
	return 24.0*damage

func strike_for(_target: Node2D) -> Resource:
	return move

func _draw() -> void:
	if not active: return
	draw_set_transform(Vector2(0,-2),0,Vector2(1,.36))
	draw_circle(Vector2.ZERO,19,Color(.05,.08,.09,.26))
	draw_set_transform(Vector2.ZERO)
	if exhausted:
		draw_arc(Vector2(0,-sprite.display_height-12),9,0,TAU,24,Color("e4a482",.7),2,true)
	if charging:
		var weight := clampf(charge_time/CHARGE_TIME,0,1)
		draw_set_transform(Vector2(0,-6),0,Vector2(1,GROUND_Y))
		draw_arc(Vector2.ZERO,32,-PI/2,-PI/2+TAU*maxf(.01,weight),40,Color("f0ce82"),3,true)
		draw_set_transform(Vector2.ZERO)
	if move!=null and swing>0:
		var elapsed := attack_duration-swing
		if elapsed>=move.contact-.035 and elapsed<move.contact_end+.12:
			var progress := clampf((elapsed-move.contact)/(move.contact_end-move.contact+.1),0,1)
			var angle := atan2(facing.y*GROUND_Y,facing.x)
			draw_set_transform(Vector2(0,-40),angle,Vector2(1,.62))
			var spread := 1.0 if move.art!="thrust" else .24
			var center := lerpf(-spread,spread,progress)
			if move.art=="backhand": center = -center
			draw_arc(Vector2.ZERO,move.reach*.7,center-.45,center+.28,24,Color(move.ink,(1-progress)*.75),4,true)
			draw_arc(Vector2.ZERO,move.reach*.62,center-.35,center+.2,20,Color("fff5d5",(1-progress)*.8),1.4,true)
			draw_set_transform(Vector2.ZERO)
