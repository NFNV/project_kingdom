extends "res://experiments/combat_lab_v01/controller.gd"
## Journey controls never expose arena reset/debug shortcuts.
func can_act() -> bool:
	return super.can_act() and not lab.transitioning and not lab.shopping and not lab.title_active

func handle(event: InputEvent) -> bool:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion): return false
	if event is InputEventJoypadMotion: return super.handle(event)
	if device<0 and event.pressed: device = event.device
	if event.device!=device: return true
	using_pad = true
	var was_pressed: bool = buttons.get(event.button_index,false)
	buttons[event.button_index] = event.pressed
	if not event.pressed or was_pressed: return true
	if lab.title_active: return false
	if lab.has_method("retry") and lab.boss.phase in ["idle","defeated"]:
		if event.button_index==JOY_BUTTON_A and lab.boss.phase=="idle":
			lab.retry.call_deferred()
			return true
		if event.button_index==JOY_BUTTON_B:
			lab.transitioning = true
			lab.return_requested.emit()
			return true
	if event.button_index==JOY_BUTTON_START:
		if lab.get("map_open")==true: lab.toggle_map()
		elif lab.get("journal_open")==true: lab.toggle_journal()
		elif lab.get("backpack_open")==true: lab.toggle_backpack()
		elif lab.shopping and lab.has_method("close_shop"): lab.close_shop()
		else: lab.set_paused(not lab.paused)
		return true
	if event.button_index==JOY_BUTTON_TOUCHPAD and lab.has_method("toggle_map"):
		lab.toggle_map()
		return true
	if event.button_index==JOY_BUTTON_BACK and lab.has_method("toggle_journal"):
		lab.toggle_journal()
		return true
	if not can_act(): return true
	aim_player()
	match event.button_index:
		JOY_BUTTON_RIGHT_SHOULDER: lab.player.try_attack()
		JOY_BUTTON_LEFT_SHOULDER: lab.player.try_parry()
		JOY_BUTTON_B: lab.player.try_roll()
		JOY_BUTTON_RIGHT_STICK: lab.player.toggle_lock()
		JOY_BUTTON_A:
			if lab.has_method("interact") and (lab.peaceful_mode or not lab.nearest.is_empty() or not lab.near_exit.is_empty()): lab.interact()
			elif lab.has_method("near_chest") and lab.near_chest(): lab.open_reward()
			else: lab.player.use_tool("projectile")
		JOY_BUTTON_X,JOY_BUTTON_DPAD_RIGHT: lab.player.use_tool("wind")
		JOY_BUTTON_Y,JOY_BUTTON_DPAD_DOWN: lab.player.use_tool("bomb")
		JOY_BUTTON_DPAD_UP: lab.player.use_tool("projectile")
		JOY_BUTTON_DPAD_LEFT:
			if lab.has_method("use_item"): lab.use_item("bread")
	return true
