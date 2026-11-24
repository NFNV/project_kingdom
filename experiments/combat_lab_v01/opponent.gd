extends "res://experiments/anime_hub_demo_v07/tools/dungeon_guard.gd"
const RaiderArt := preload("res://experiments/anime_hub_demo_v07/tools/bandit_sprite.gd")
const StaggerReadout := preload("res://experiments/combat_lab_v01/stagger_readout.gd")
const POISE_RECOVERY_DELAY := 1.4
const POISE_RECOVERY_RATE := 30.0
const POISE_BREAK_DURATION := 1.15
@export_range(1,300,1) var poise_max := 70.0
@export var shielded := false
@export_enum("swordsman","shieldbearer","spearman","archer") var role := "swordsman"
var guard_meter := 60.0
var guard_max := 60.0
var guard_broken := 0.0
var guard_delay := 0.0
var block_flash := 0.0
var poise_meter := 0.0
var poise_delay := 0.0
var poise_break_left := 0.0
var poise_breaks := 0
var guarded_hits := 0
var guard_breaks := 0
var countered := 0
var vulnerable := 0.0
var opening_left := 0.0
var chain_index := 0
var recovery_duration := 0.0

func _ready() -> void:
	if shielded: role = "shieldbearer"
	shielded = role=="shieldbearer"
	archetype = {"swordsman":"ashen_vanguard","shieldbearer":"ashen_vanguard","spearman":"briar_spearman","archer":"gloam_arbalist"}[role]
	level = {"swordsman":3,"shieldbearer":5,"spearman":4,"archer":3}[role]
	enemy_name = role.capitalize()
	super._ready()
	if role=="swordsman":
		remove_child(sprite)
		sprite.queue_free()
		sprite = RaiderArt.new()
		add_child(sprite)
		sprite.configure("raider",105.0)
		variant = "raider"
	else:
		sprite.configure(archetype,113.0 if shielded else 108.0)
		variant = "mauler" if shielded else "raider"
	maximum_health = {"swordsman":22,"shieldbearer":28,"spearman":20,"archer":16}[role]
	health = maximum_health
	attack_kind = "slash"
	collision_mask = 3
	patrol = PackedVector2Array()
	patrol_wait = 0
	cooldown = .9
	alerted = true

func profile() -> Dictionary:
	if attack_kind=="bolt":
		return {"warning":1.0,"duration":.65,"contact":.14,"end":.25,"reach":490.0,"cosine":.99,"cooldown":1.9,"damage":1}
	if attack_kind=="thrust":
		return {"warning":.80,"duration":.65,"contact":.14,"end":.27,"reach":185.0,"cosine":.94,"cooldown":1.25,"damage":1}
	if attack_kind=="bash":
		return {"warning":.72,"duration":.60,"contact":.16,"end":.28,"reach":120.0,"cosine":.65,"cooldown":1.4,"damage":1}
	return {"warning":.32 if chain_index==1 else .65,"duration":.48,"contact":.14,"end":.25,"reach":115.0,"cosine":.35,"cooldown":1.35,"damage":1}

func begin_pattern() -> void:
	chain_index = 0
	attack_kind = {"swordsman":"slash","shieldbearer":"bash","spearman":"thrust","archer":"bolt"}[role]
	windup = profile().warning
	state = "windup"
	intent = Vector2.ZERO

func _physics_process(delta: float) -> void:
	if hub.paused or hub.transitioning or hub.hit_stop>0 or not active: return
	grace = maxf(0,grace-delta)
	cooldown = maxf(0,cooldown-delta)
	stagger = maxf(0,stagger-delta)
	opening_left = maxf(0,opening_left-delta)
	guard_broken = maxf(0,guard_broken-delta)
	vulnerable = maxf(0,vulnerable-delta)
	guard_delay = maxf(0,guard_delay-delta)
	block_flash = maxf(0,block_flash-delta)
	flash = maxf(0,flash-delta*4)
	defence_flash = maxf(0,defence_flash-delta)
	poise_reset = maxf(0,poise_reset-delta)
	if poise_reset<=0: poise_hits = 0
	_tick_poise(delta)
	if guard_delay<=0 and guard_broken<=0: guard_meter = minf(guard_max,guard_meter+12*delta)
	knockback = knockback.move_toward(Vector2.ZERO,1000*delta)
	intent = Vector2.ZERO
	if hub.passive or not hub.player.active:
		windup = 0
		swing = 0
		state = "hurt" if stagger>0 else "idle"
	elif stagger>0:
		windup = 0
		swing = 0
		chain_index = 2
		state = "hurt"
	elif windup>0:
		state = "windup"
		# Tracking slows during anticipation, then the last .22s and swing lock.
		if windup>.22:
			var desired := ground_vector(hub.player.position-position).angle()
			facing = Vector2.from_angle(rotate_toward(facing.angle(),desired,1.15*delta))
		windup = maxf(0,windup-delta)
		if windup<=0:
			cooldown = 0
			try_attack()
	elif swing>0:
		swing = maxf(0,swing-delta)
		var elapsed := attack_duration-swing
		state = "attack" if elapsed<=float(profile().end) else "recover"
		if elapsed>=float(profile().contact) and elapsed<=float(profile().end): resolve_hits()
		if swing<=0:
			if role=="swordsman" and chain_index==0:
				chain_index = 1
				windup = profile().warning
				state = "windup"
			else:
				opening_left = 1.25 if shielded else .95
				cooldown = opening_left
				state = "recover"
	elif opening_left>0:
		state = "recover"
	else:
		intent = _enemy_intent(delta)
	var speed := 118.0 if shielded else 142.0
	var before := position
	velocity = Vector2(intent.x,intent.y*GROUND_Y)*speed+knockback
	move_and_slide()
	moved_distance = ground_vector(position-before).length()
	_update_animation(delta,moved_distance)
	if opening_left>0 and stagger<=0 and swing<=0: sprite.set_pose("recover",sprite.direction_for(facing),6)
	sprite.rotation = sin(stagger*25)*.07 if stagger>0 else 0
	if windup>0: sprite.rotation = -.06*facing.x
	sprite.position = Vector2.ZERO
	if swing>0:
		var progress := 1.0-swing/attack_duration
		var pulse := sin(progress*PI)
		if attack_kind in ["bash","thrust"]:
			sprite.position = Vector2(facing.x,facing.y*GROUND_Y)*pulse*9
		else:
			sprite.rotation += pulse*.11*(1 if chain_index==0 else -1)*signf(facing.x)
	sprite.modulate = hub.actor_tint.lerp(Color("ffe6b5"),flash*.7)
	queue_redraw()

func _enemy_intent(_delta: float) -> Vector2:
	if hub.passive: return Vector2.ZERO
	var offset := ground_vector(hub.player.position-position)
	var distance := offset.length()
	if distance>.1: facing = offset.normalized()
	state = "chase"
	var reach := 430.0 if role=="archer" else (176.0 if role=="spearman" else 108.0)
	if distance<reach and cooldown<=0 and hub.clear_line(position,hub.player.position) and hub.can_begin_attack(self):
		begin_pattern()
		return Vector2.ZERO
	var movement := Vector2.ZERO
	if role=="archer" and distance<230:
		movement = -facing*.7
	elif distance>reach*.85:
		movement = facing*.72
	elif cooldown>.1:
		movement = facing.orthogonal()*.32
	for other in hub.dogs:
		if other==self or not other.active: continue
		var separation := ground_vector(position-other.position)
		if separation.length()<80 and separation.length()>.1: movement += separation.normalized()*.4
	return movement.limit_length(1)

func attack_contains(point: Vector2) -> bool:
	if attack_kind=="thrust":
		var offset := ground_vector(point-position)
		return offset.dot(facing)>=0 and offset.dot(facing)<=185 and absf(offset.dot(facing.orthogonal()))<=23
	return super.attack_contains(point)

func resolve_hits() -> void:
	if attack_kind!="bolt":
		super.resolve_hits()
		return
	if bolt_released: return
	bolt_released = true
	hub.spawn_projectile(self,position,facing,true)

func shield_is_up() -> bool:
	return shielded and active and guard_broken<=0 and stagger<=0 and windup<=0 and swing<=0 and vulnerable<=0 and opening_left<=0

func _tick_poise(delta: float) -> void:
	if poise_break_left>0:
		poise_break_left = maxf(0,poise_break_left-delta)
		if poise_break_left<=0:
			poise_meter = 0
			poise_delay = 0
		else:
			stagger = maxf(stagger,poise_break_left)
		return
	# Only the part of this tick after the delay expires may recover pressure.
	var recovery_time := maxf(0,delta-poise_delay)
	poise_delay = maxf(0,poise_delay-delta)
	poise_meter = maxf(0,poise_meter-POISE_RECOVERY_RATE*recovery_time)

func _begin_poise_break(duration: float) -> bool:
	if not active or poise_break_left>0: return false
	poise_breaks += 1
	poise_break_left = duration
	poise_meter = poise_max
	poise_delay = POISE_RECOVERY_DELAY
	stagger = maxf(stagger,duration)
	vulnerable = maxf(vulnerable,duration)
	cooldown = maxf(cooldown,duration+.15)
	windup = 0
	swing = 0
	chain_index = 2
	intent = Vector2.ZERO
	state = "hurt"
	_update_animation(0,0)
	queue_redraw()
	return true

func add_poise_pressure(amount: float) -> bool:
	if not active or hub.paused or hub.transitioning or amount<=0 or poise_break_left>0: return false
	poise_meter = minf(poise_max,poise_meter+amount)
	poise_delay = POISE_RECOVERY_DELAY
	if poise_meter<poise_max: return false
	var broken := _begin_poise_break(POISE_BREAK_DURATION)
	if broken:
		hub.impact(position,"",Color("f2ebd7"),.075,position+Vector2(0,-sprite.display_height-7.5))
		hub.announce("Staggered — punish the opening",Color("f2ebd7"))
	return broken

func receive_strike(source: Node2D, move: Resource) -> bool:
	if not active or hub.paused or hub.transitioning: return false
	var incoming := ground_vector(source.position-position).normalized()
	if shield_is_up() and facing.dot(incoming)>.15:
		guarded_hits += 1
		guard_meter = maxf(0,guard_meter-move.guard_damage)
		guard_delay = 2.2
		block_flash = .35
		hub.audio.play_event("hit",position,-7)
		if guard_meter>0:
			knockback = Vector2(source.facing.x,source.facing.y*GROUND_Y)*65
			hub.impact(position,"BLOCK",Color("cbd4dc"),.035)
			return false
		guard_breaks += 1
		guard_broken = 2.0
		vulnerable = 2.0
		stagger = 2.0
		windup = 0
		swing = 0
		cooldown = 2.2
		guard_meter = guard_max
		grace = 0
		super.receive_hit(source.facing,1,100.0,source)
		if active: _begin_poise_break(2.0)
		else:
			poise_meter = 0
			poise_delay = 0
			poise_break_left = 0
		hub.impact(position,"GUARD BROKEN",Color("ffd58a"),.09)
		hub.announce("Guard broken — move in",Color("ffd58a"))
		return true
	var damage: int = move.damage
	if vulnerable>0 and move.art=="thrust": countered += 1
	var accepted := super.receive_hit(source.facing,damage,130.0,source)
	if accepted:
		if stagger>0: chain_index = 2
		if not active:
			poise_meter = 0
			poise_delay = 0
			poise_break_left = 0
		elif poise_break_left>0:
			# Normal hit recoil must not shorten or renew a full stagger opening.
			stagger = poise_break_left
		elif add_poise_pressure(move.poise_damage): return true
		hub.hit_stop = maxf(hub.hit_stop,.045)
	return accepted

func receive_parry() -> void:
	if not active or hub.paused or hub.transitioning or poise_break_left>0: return
	chain_index = 2
	super.receive_parry()
	vulnerable = 1.6
	guard_broken = 1.6
	_begin_poise_break(stagger)

func _draw() -> void:
	super._draw()
	if not active: return
	if opening_left>0 and stagger<=0:
		draw_string_outline(ThemeDB.fallback_font,Vector2(-50,-sprite.display_height-37),"OPEN",HORIZONTAL_ALIGNMENT_CENTER,100,11,3,Color("25382f"))
		draw_string(ThemeDB.fallback_font,Vector2(-50,-sprite.display_height-37),"OPEN",HORIZONTAL_ALIGNMENT_CENTER,100,11,Color("dfc991"))
	if not active: return
	StaggerReadout.draw_on(self,Rect2(-29,-sprite.display_height-9,58,3),poise_meter,poise_max,poise_break_left>0)
	if shielded:
		var at := Vector2(-29,-sprite.display_height-3)
		draw_rect(Rect2(at,Vector2(58,4)),Color("393b39"))
		draw_rect(Rect2(at,Vector2(58*(guard_meter/guard_max if guard_broken<=0 else 0),4)),Color("ddb978"))
	if block_flash>0:
		draw_arc(Vector2(0,-45),30,-PI/2,PI/2,24,Color("efd7a5",block_flash*2.5),2,true)
	if guard_broken>0 or vulnerable>0:
		draw_arc(Vector2(0,-sprite.display_height*.6),39,0,TAU,36,Color("edc16f",.4+sin(Time.get_ticks_msec()*.012)*.15),2,true)
