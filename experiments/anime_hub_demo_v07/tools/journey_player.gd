extends "res://experiments/combat_lab_v01/player.gd"
## The arena's tested swordplay with journey scale, equipment, menus and travel.
const FamilyView := preload("res://experiments/anime_hub_demo_v07/tools/family_equipment_view.gd")
var family_view: Node2D

func _ready() -> void:
	super._ready()
	sprite.configure("cat",108.0*ANIMAL_SCALE,0)
	sprite.appearance = {}
	combat_art.configure_reference(sprite.metadata,sprite.display_height)
	set_appearance(hub.state.appearance)
	family_view=FamilyView.new()
	family_view.motion=sprite
	family_view.state=hub.state
	family_view.height=sprite.display_height
	family_view.draw_weapon=false
	add_child(family_view)
	collision_mask = 1 # Preserve navigation around NPCs and existing scenery.

func can_fight() -> bool:
	if hub.has_method("uses_turn_based_combat") and hub.uses_turn_based_combat(): return false
	return can_defend() and not hub.peaceful_mode and int(hub.state.stats().attack)>0

func busy() -> bool:
	return super.busy() or hub.shopping or hub.title_active

func try_attack(aim := Vector2.ZERO) -> bool:
	return super.try_attack(aim) if can_fight() else false

func begin_heavy(aim := Vector2.ZERO) -> bool:
	return super.begin_heavy(aim) if can_fight() else false

func start_move(next: Resource) -> bool:
	if not can_fight(): return false
	route.clear()
	return super.start_move(next)

func try_roll() -> bool:
	if hub.has_method("uses_turn_based_combat") and hub.uses_turn_based_combat(): return false
	return super.try_roll()

func try_parry() -> bool:
	return super.try_parry() if can_fight() and float(hub.state.stats().guard)>0 else false

func set_guard(held: bool) -> bool:
	return super.set_guard(held and can_fight() and float(hub.state.stats().guard)>0)

func use_tool(kind: String) -> bool:
	if not can_fight(): return false
	if kind=="wind" and skill_cooldown>0: return false
	if kind=="wind": wind_cooldown = skill_cooldown
	var accepted := super.use_tool(kind)
	if accepted:
		route.clear()
		if kind=="wind":
			wind_cooldown = float(hub.state.stats().recharge)
			skill_cooldown = wind_cooldown
			skill_casts += 1
	return accepted

func try_skill() -> bool:
	return use_tool("wind")

func toggle_lock() -> void:
	if can_fight(): super.toggle_lock()

func lock_candidates() -> Array:
	return super.lock_candidates().filter(func(target): return target.enemy)

func movement_speed() -> float:
	var running: bool = Input.is_action_pressed("hub_run") or hub.controller.buttons.get(JOY_BUTTON_LEFT_STICK,false)
	return (325.0 if running else 210.0)*float(hub.state.stats().speed)

func blocking_cost(damage: int) -> float:
	return 24.0*damage/maxf(.1,float(hub.state.stats().guard))

func strike_for(_target: Node2D) -> Resource:
	var strike := move.duplicate()
	# Keep journey weapon upgrades meaningful without importing arena health pools.
	strike.damage = int(hub.state.stats().attack)+move.damage-2
	return strike

func _physics_process(delta: float) -> void:
	read_input = not automated
	if busy() and (hub.shopping or hub.title_active):
		velocity = Vector2.ZERO
		return
	if read_input:
		var manual := Input.get_vector("hub_left","hub_right","hub_up","hub_down")
		if manual.length()>.1 or hub.controller.movement().length()>.1: route.clear()
		elif not route.is_empty():
			read_input = false
			intent = follow_route()
	if not hub.paused and not hub.transitioning and hub.hit_stop<=0:
		skill_cooldown = maxf(0,skill_cooldown-delta)
		wind_cooldown = skill_cooldown
	super._physics_process(delta)

func receive_hit(from: Vector2, damage := 1, force := 170.0, source: Node2D = null) -> bool:
	return super.receive_hit(from,damage,force,source) if can_defend() and not hub.peaceful_mode else false

func stop_motion() -> void:
	swing = 0
	windup = 0
	charging = false
	charge_time = 0
	queued = false
	queue_time = 0
	move = null
	next_combo = 0
	combo_memory = 0
	locked_target = null
	parry_left = 0
	cast_left = 0
	hurt_left = 0
	knockback = Vector2.ZERO
	weak_roll = false
	exhausted = stamina<=0
	super.stop_motion()
	if is_instance_valid(dodge_art): dodge_art.hide()

func combat_snapshot() -> Dictionary:
	return {"dart":projectile_cooldown,"moonfire":throw_cooldown,"throws":bombs}

func restore_combat(data: Dictionary) -> void:
	projectile_cooldown = float(data.get("dart",0))
	throw_cooldown = float(data.get("moonfire",0))
	bombs = int(data.get("throws",3))
	wind_cooldown = skill_cooldown
