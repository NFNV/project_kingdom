extends "res://experiments/anime_hub_demo_v07/tools/actor.gd"

const BanditArt := preload("res://experiments/anime_hub_demo_v07/tools/bandit_sprite.gd")
const HitFeedback := preload("res://experiments/anime_hub_demo_v07/tools/hit_feedback.gd")
const ATTACKS := {
	"slash":{"warning":.46,"duration":.44,"contact":.10,"end":.22,"reach":96.0,"cosine":.40,"cooldown":.92,"damage":1},
	"lunge":{"warning":.62,"duration":.58,"contact":.04,"end":.26,"reach":70.0,"cosine":.05,"cooldown":1.18,"damage":1},
	"sweep":{"warning":.84,"duration":.72,"contact":.12,"end":.30,"reach":132.0,"cosine":-.15,"cooldown":1.42,"damage":2}
}
var variant := "raider"
var captain := false
var state := "patrol"
var stagger := 0.0
var returning := false
var attacks_started := 0
var hits_taken := 0
var last_attack := ""
var patrol_distance := 0.0
var peak_navigation_ms := 0.0
var poise_hits := 0
var poise_reset := 0.0
var combo_step := 0
var guarded_hits := 0
var journey_stagger: RefCounted

func _ready() -> void:
	if level==1: level = 8 if captain else (6 if variant=="mauler" else 4)
	super._ready()
	remove_child(sprite)
	sprite.queue_free()
	sprite = BanditArt.new()
	add_child(sprite)
	sprite.configure(variant,(118.0 if variant=="mauler" else 108.0)*ANIMAL_SCALE)
	attack_kind = "sweep" if variant=="mauler" else "slash"
	patrol_wait = .5
	if hub.has_method("uses_journey_combat"):
		journey_stagger = preload("res://experiments/anime_hub_demo_v07/tools/enemy_stagger.gd").new()
		journey_stagger.actor = self
		journey_stagger.maximum = 140.0 if captain or (has_method("is_boss") and call("is_boss")) else 70.0

func profile() -> Dictionary:
	if captain:
		var data: Dictionary = ATTACKS[attack_kind].duplicate()
		data.warning *= .9
		data.cooldown *= .8
		data.damage = 3
		return data
	return ATTACKS[attack_kind]

func _physics_process(delta: float) -> void:
	if hub.has_method("uses_turn_based_combat") and hub.uses_turn_based_combat():
		hub.turn_battles.enemy_tick(self,delta)
		return
	if hub.paused or hub.transitioning or not active:
		return
	if journey_stagger!=null:
		if hub.hit_stop>0: return
	grace = maxf(0,grace-delta)
	cooldown = maxf(0,cooldown-delta)
	stagger = maxf(0,stagger-delta)
	if journey_stagger!=null: journey_stagger.tick(delta)
	poise_reset = maxf(0,poise_reset-delta)
	if poise_reset<=0: poise_hits = 0
	flash = maxf(0,flash-delta*4)
	defence_flash = maxf(0,defence_flash-delta)
	knockback = knockback.move_toward(Vector2.ZERO,1000*delta)
	if hub.peaceful_mode or not enemy or not hub.combat_active or not hub.player.active:
		windup = 0
		swing = 0
		intent = Vector2.ZERO
	else:
		if alerted and (ground_vector(hub.player.position-home).length()>650 or ground_vector(position-home).length()>700):
			alerted = false
			returning = true
			windup = 0
			swing = 0
			route.clear()
			path_timer = 0
		if stagger>0:
			state = "hurt"
			intent = Vector2.ZERO
		elif windup>0:
			state = "windup"
			intent = Vector2.ZERO
			windup = maxf(0,windup-delta)
			if windup<=0:
				try_attack()
		elif swing>0:
			swing = maxf(0,swing-delta)
			var elapsed := attack_duration-swing
			state = "attack" if elapsed<=float(profile().end) else "recover"
			intent = facing if attack_kind=="lunge" and elapsed<float(profile().end) else Vector2.ZERO
			if swing<=0 and captain and combo_step==0 and ground_vector(hub.player.position-position).length()<155 and hub.clear_line(position,hub.player.position):
				# The captain commits twice, with a fresh locked warning between hits.
				combo_step = 1
				attack_kind = "slash"
				facing = ground_vector(hub.player.position-position).normalized()
				windup = profile().warning
				cooldown = 0
				state = "windup"
		else:
			intent = _enemy_intent(delta)
	if intent.length()>.05 and windup<=0 and swing<=0 and stagger<=0 and state in ["patrol","return","chase"]:
		facing = intent.normalized()
	var speed := 174.0 if variant=="raider" else 138.0
	if state=="patrol":
		speed = 72.0 if variant=="raider" else 57.0
	elif state=="return":
		speed = 145.0
	elif state=="attack" and attack_kind=="lunge":
		speed = 480.0
	var before := position
	velocity = Vector2(intent.x,intent.y*GROUND_Y)*speed+knockback
	move_and_slide()
	moved_distance = ground_vector(position-before).length()
	if intent.length()>.05 and state in ["patrol","return","chase"]:
		hub.audio.footsteps(self,moved_distance)
	if state=="patrol":
		patrol_distance += moved_distance
	if swing>0:
		var elapsed := attack_duration-swing
		if elapsed>=float(profile().contact) and elapsed<=float(profile().end):
			resolve_hits()
	_update_animation(delta,moved_distance)
	sprite.modulate = hub.actor_tint.lerp(Color(1,.96,.72),flash*.85)
	queue_redraw()

func _enemy_intent(delta: float) -> Vector2:
	if not enemy or hub.peaceful_mode or not hub.combat_active:
		return Vector2.ZERO
	path_timer -= delta
	if returning:
		state = "return"
		if ground_vector(position-home).length()<24:
			returning = false
			patrol_wait = 1.8
			route.clear()
			return Vector2.ZERO
		return _toward(home,.45)
	var offset := ground_vector(hub.player.position-position)
	var distance := offset.length()
	if not alerted and distance<330 and ground_vector(hub.player.position-home).length()<600 and hub.clear_line(position,hub.player.position):
		alerted = true
		hub.audio.play_event("bandit_alert",position,-15)
		route.clear()
		path_timer = 0
	if not alerted:
		state = "patrol"
		patrol_wait = maxf(0,patrol_wait-delta)
		if patrol.is_empty() or patrol_wait>0:
			return Vector2.ZERO
		var goal := patrol[patrol_index]
		if ground_vector(goal-position).length()<18:
			patrol_index = (patrol_index+1)%patrol.size()
			patrol_wait = .8+patrol_index*.35
			route.clear()
			path_timer = 0
			return Vector2.ZERO
		return _toward(goal,.65)
	state = "chase"
	var attack_range := 200.0 if variant=="raider" else 122.0
	if distance<attack_range and cooldown<=0 and hub.clear_line(position,hub.player.position) and (journey_stagger==null or hub.can_begin_attack(self)):
		combo_step = 0
		attack_kind = "sweep" if variant=="mauler" else ("lunge" if distance>108 else "slash")
		facing = offset.normalized()
		windup = profile().warning
		state = "windup"
		route.clear()
		return Vector2.ZERO
	if distance<70 and cooldown>.25:
		facing = offset.normalized()
		return -offset.normalized()*.35
	if distance<90 and cooldown>0:
		facing = offset.normalized()
		return Vector2.ZERO
	return _toward(hub.player.position,.30)

func _toward(goal: Vector2, refresh: float) -> Vector2:
	if path_timer<=0:
		path_timer = refresh
		var started := Time.get_ticks_usec()
		route = hub.find_path(position,goal)
		peak_navigation_ms = maxf(peak_navigation_ms,(Time.get_ticks_usec()-started)/1000.0)
	return follow_route()

func try_attack(aim := Vector2.ZERO) -> bool:
	if not active or not enemy or hub.paused or hub.transitioning or hub.peaceful_mode or not hub.combat_active or cooldown>0 or swing>0 or stagger>0:
		return false
	if aim.length()>.1:
		facing = ground_vector(aim).normalized()
	windup = 0
	attack_duration = profile().duration
	swing = attack_duration
	cooldown = profile().cooldown
	swing_hits.clear()
	attacks_started += 1
	last_attack = attack_kind
	hub.audio.play_event("club" if variant=="mauler" else "sword",position,-6)
	state = "attack"
	hub.player.enter_combat()
	return true

func attack_contains(point: Vector2) -> bool:
	var offset := ground_vector(point-position)
	if attack_kind=="lunge":
		return offset.dot(facing)>=0 and offset.dot(facing)<=70 and absf(offset.dot(facing.orthogonal()))<=30
	return offset.length()<=float(profile().reach) and (offset.length()<12 or facing.dot(offset.normalized())>=float(profile().cosine))

func resolve_hits() -> void:
	if hub.peaceful_mode or hub.paused or hub.transitioning or not active or not enemy:
		return
	var elapsed := attack_duration-swing
	if windup>0 or swing<=0 or elapsed<float(profile().contact) or elapsed>float(profile().end):
		return
	var target = hub.player
	if target.active and target not in swing_hits and attack_contains(target.position) and hub.clear_line(position,target.position):
		swing_hits.append(target)
		target.receive_hit(facing,int(profile().damage),230.0 if variant=="mauler" else 155.0,self)

func receive_hit(from: Vector2, damage := 1, force := 170.0, source: Node2D = null) -> bool:
	var committed_heavy := variant=="mauler" and (windup>0 or swing>0)
	var saved_windup := windup
	var saved_swing := swing
	var accepted := super.receive_hit(from,damage,force,source)
	if not accepted:
		return false
	hits_taken += 1
	poise_hits += 1
	poise_reset = 1.2
	if active and committed_heavy and poise_hits<2 and damage<3:
		# One light hit still deals damage, but cannot repeatedly stun a mauler.
		windup = saved_windup
		swing = saved_swing
		knockback *= .15
		_defence_feedback("ARMORED",.4)
		var impact := HitFeedback.new()
		impact.hub = hub
		impact.amount = damage
		impact.heading = from
		impact.position = position
		hub.world.add_child(impact)
		return true
	windup = 0
	swing = 0
	stagger = .34 if variant=="mauler" else .27
	cooldown = maxf(cooldown,.55)
	intent = Vector2.ZERO
	route.clear()
	state = "hurt"
	sprite.set_pose("hurt",sprite.direction_for(facing),7)
	var feedback := HitFeedback.new()
	feedback.hub = hub
	feedback.amount = damage
	feedback.heading = from
	feedback.position = position
	hub.world.add_child(feedback)
	if not active:
		var fall := create_tween()
		fall.tween_property(sprite,"rotation",-.18 if from.x<0 else .18,.22)
	queue_redraw()
	return true

func receive_parry() -> void:
	if not active: return
	windup = 0
	swing = 0
	stagger = 1.25
	cooldown = 1.55
	poise_hits = 0
	combo_step = 1
	knockback = Vector2(-facing.x,-facing.y*GROUND_Y)*110
	intent = Vector2.ZERO
	route.clear()
	state = "hurt"
	_update_animation(0,0)
	if journey_stagger!=null: journey_stagger.break_for(1.25)

func receive_strike(source: Node2D, move: Resource) -> bool:
	if not active or hub.paused or hub.transitioning: return false
	var accepted := receive_hit(source.facing,move.damage,130.0,source)
	if accepted and journey_stagger!=null: journey_stagger.pressure(move.poise_damage)
	return accepted

func _update_animation(delta: float, distance: float) -> void:
	var heading: String = sprite.direction_for(facing)
	if stagger>0:
		sprite.set_pose("hurt",heading,7)
	elif windup>0:
		sprite.set_pose("windup",heading,4)
	elif swing>0:
		sprite.set_pose("strike" if state=="attack" else "recover",heading,5 if state=="attack" else 6)
	else:
		sprite.tick(delta,distance,facing)
	direction = sprite.facing_direction

func _draw() -> void:
	if not active or not is_instance_valid(sprite):
		return
	draw_set_transform(Vector2(0,-2),0,Vector2(1,GROUND_Y))
	draw_circle(Vector2.ZERO,19,Color(.09,.13,.13,.20))
	if windup>0:
		var strength := 1.0-windup/float(profile().warning)
		var tint := Color("eaaa57") if variant=="mauler" else Color("f07d66")
		if attack_kind=="lunge":
			var normal := facing.orthogonal()*30
			var tip := facing*210
			var area := PackedVector2Array([-normal,normal,tip+normal,tip+facing*22,tip-normal])
			draw_colored_polygon(area,Color(tint,.13+strength*.10))
			var outline := area.duplicate()
			outline.append(area[0])
			draw_polyline(outline,Color(tint,.80),2,true)
		else:
			var angle := facing.angle()
			var spread := acos(float(profile().cosine))
			var area := PackedVector2Array([Vector2.ZERO])
			for i in 25:
				area.append(Vector2.from_angle(angle-spread+i*spread/12.0)*float(profile().reach))
			draw_colored_polygon(area,Color(tint,.12+strength*.12))
			draw_arc(Vector2.ZERO,profile().reach,angle-spread,angle+spread,40,Color(tint,.85),2.5,true)
		draw_arc(Vector2.ZERO,22,-PI/2,-PI/2+TAU*strength,32,Color(tint,.95),3,true)
	draw_set_transform(Vector2.ZERO)
	if defence_flash>0:
		draw_string_outline(ThemeDB.fallback_font,Vector2(-45,-sprite.display_height-49),"ARMORED",HORIZONTAL_ALIGNMENT_CENTER,90,11,3,Color("293b33"))
		draw_string(ThemeDB.fallback_font,Vector2(-45,-sprite.display_height-49),"ARMORED",HORIZONTAL_ALIGNMENT_CENTER,90,11,Color("f2c67b"))
	if not captain:
		EnemyHealth.mob(self,Vector2(0,-sprite.display_height-12),level,health,maximum_health)
		if journey_stagger!=null and not (hub.has_method("uses_turn_based_combat") and hub.uses_turn_based_combat()): journey_stagger.draw_on(self,Rect2(-29,-sprite.display_height-4,58,3))
	if windup>0 and defence_flash<=0:
		draw_string_outline(ThemeDB.fallback_font,Vector2(-26,-sprite.display_height-39),attack_kind.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,11,3,Color("353d3a"))
		draw_string(ThemeDB.fallback_font,Vector2(-26,-sprite.display_height-39),attack_kind.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("fce5ae"))
