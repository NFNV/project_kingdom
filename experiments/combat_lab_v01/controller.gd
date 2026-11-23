extends Node
## SDL's standard layout covers DualSense without a controller-specific plugin.
## State is per device; this also makes disconnect and trigger edges explicit.
var lab: Node2D
var device := -1
var using_pad := false
var axes := {}
var heavy_held := false
var guard_held := false
var switch_latched := false
var buttons := {}
const DEADZONE := .20
const PRESS := .55
const RELEASE := .35
const ENCOUNTERS := ["swordsman","shieldbearer","spearman","skirmish"]

func _ready() -> void:
	Input.joy_connection_changed.connect(connection_changed)
	var connected := Input.get_connected_joypads()
	if not connected.is_empty(): device = connected[0]

func movement() -> Vector2:
	return stick(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)

func aiming() -> Vector2:
	return stick(JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)

func stick(x: int, y: int) -> Vector2:
	var value := Vector2(axes.get(x,0.0),axes.get(y,0.0))
	var strength := value.length()
	if strength<=DEADZONE: return Vector2.ZERO
	return value.normalized()*clampf((strength-DEADZONE)/(1.0-DEADZONE),0,1)

func keyboard_used(event: InputEvent) -> void:
	if (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed): using_pad = false

func handle(event: InputEvent) -> bool:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion): return false
	var significant: bool = event.pressed if event is InputEventJoypadButton else absf(event.axis_value)>.25
	if device<0 and significant: device = event.device
	if event.device!=device: return true
	if significant: using_pad = true
	if event is InputEventJoypadMotion:
		axes[event.axis] = event.axis_value
		if event.axis==JOY_AXIS_TRIGGER_LEFT:
			if event.axis_value>PRESS: guard_held = true
			elif event.axis_value<RELEASE: guard_held = false
		elif event.axis==JOY_AXIS_TRIGGER_RIGHT:
			if event.axis_value>PRESS and not heavy_held:
				heavy_held = true
				if can_act():
					aim_player()
					lab.player.begin_heavy()
			elif event.axis_value<RELEASE and heavy_held:
				heavy_held = false
				if can_act(): lab.player.release_heavy()
		if event.axis==JOY_AXIS_RIGHT_X:
			if absf(event.axis_value)<.25: switch_latched = false
			elif absf(event.axis_value)>.65 and not switch_latched and can_act() and is_instance_valid(lab.player.locked_target):
				switch_latched = true
				lab.player.cycle_lock(1 if event.axis_value>0 else -1)
		return true
	var was_pressed: bool = buttons.get(event.button_index,false)
	buttons[event.button_index] = event.pressed
	if not event.pressed or was_pressed: return true
	match event.button_index:
		JOY_BUTTON_START: lab.set_paused(not lab.paused)
		JOY_BUTTON_LEFT_STICK: lab.reset_encounter.call_deferred(lab.encounter)
		JOY_BUTTON_DPAD_UP: lab.reset_encounter.call_deferred(ENCOUNTERS[0])
		JOY_BUTTON_DPAD_RIGHT: lab.reset_encounter.call_deferred(ENCOUNTERS[1])
		JOY_BUTTON_DPAD_DOWN: lab.reset_encounter.call_deferred(ENCOUNTERS[2])
		JOY_BUTTON_DPAD_LEFT: lab.reset_encounter.call_deferred(ENCOUNTERS[3])
		JOY_BUTTON_TOUCHPAD: lab.passive = not lab.passive
		JOY_BUTTON_BACK: lab.toggle_feel.call_deferred()
		_:
			if not can_act(): return true
			aim_player()
			match event.button_index:
				JOY_BUTTON_RIGHT_SHOULDER: lab.player.try_attack()
				JOY_BUTTON_LEFT_SHOULDER: lab.player.try_parry()
				JOY_BUTTON_B: lab.player.try_roll()
				JOY_BUTTON_RIGHT_STICK: lab.player.toggle_lock()
				JOY_BUTTON_A: lab.player.use_tool("projectile")
				JOY_BUTTON_X: lab.player.use_tool("wind")
				JOY_BUTTON_Y: lab.player.use_tool("bomb")
	return true

func can_act() -> bool:
	return is_instance_valid(lab.player) and lab.player.active and not lab.paused

func aim_player() -> void:
	if not can_act() or is_instance_valid(lab.player.locked_target): return
	if lab.player.swing>0 or lab.player.roll_left>0 or lab.player.parry_left>0: return
	var aim := aiming()
	var motion := movement()
	if aim.length()>.15: lab.player.facing = aim.normalized()
	elif motion.length()>.1: lab.player.facing = motion.normalized()

func clear_state() -> void:
	axes.clear()
	buttons.clear()
	heavy_held = false
	guard_held = false
	switch_latched = false
	if is_instance_valid(lab.player):
		lab.player.charging = false
		lab.player.queued = false
		lab.player.set_guard(false)
		lab.player.intent = Vector2.ZERO
		lab.player.velocity = Vector2.ZERO
	stop_rumble()

func connection_changed(id: int, connected: bool) -> void:
	if connected:
		if device<0: device = id
	elif id==device:
		var was_in_use := using_pad
		clear_state()
		device = -1
		using_pad = false
		if was_in_use:
			lab.set_paused(true)
			lab.announce("Controller disconnected — reconnect or use the keyboard.")

func rumble(weak: float, strong: float, duration: float) -> void:
	if using_pad and device in Input.get_connected_joypads() and not lab.paused:
		Input.start_joy_vibration(device,weak,strong,duration)

func stop_rumble() -> void:
	if device in Input.get_connected_joypads(): Input.stop_joy_vibration(device)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and using_pad and is_instance_valid(lab):
		clear_state()
		lab.set_paused(true)

func _exit_tree() -> void:
	stop_rumble()
