extends Node2D
## Shared battle presentation. Journey host owns persistence and world rewards.
signal journey_return_requested(outcome: String)
signal journey_sound_changed(enabled: bool)
var journey_request: Dictionary = {}
var journey_returned := false
var journey_mode: bool:
	get: return not journey_request.is_empty()
const Battle := preload("res://experiments/turn_based_lab_v01/battle.gd")
const Figure := preload("res://experiments/turn_based_lab_v01/figure.gd")
const HUD := preload("res://experiments/turn_based_lab_v01/hud.gd")
const Effect := preload("res://experiments/turn_based_lab_v01/effect.gd")
const StatusVisuals := preload("res://experiments/turn_based_lab_v01/status_visuals.gd")
const Render := preload("res://experiments/anime_hub_demo_v07/tools/render_settings.gd")
const ROOT := "res://experiments/anime_hub_demo_v07/"
const ALL_ENEMIES := "all_enemies"
const Battlefield := preload("res://experiments/turn_based_lab_v01/environments/environment.gd")
const Entry := preload("res://experiments/turn_based_lab_v01/battle_entry.gd")
var entry: Control
var entering := false
@export_enum("forest","corridor","chapel") var environment_id := "forest"
var environment: Node2D
var model := Battle.new()
var figures := {}
var world: Node2D
var effects: Node2D
var status_visuals: Node2D
var ui: Control
var current_hero := "aster"
var menu_mode := "command"
var pending_action := ""
var speed := 1.0
var input_locked := false
var acting_id := ""
var battle_token := 0
var sound_enabled := true
var music: AudioStreamPlayer
var voices: Array[AudioStreamPlayer] = []
var clips := {}
var target_buttons: Array[Button] = []
var seed_value := 1
var battle_log: Array[String] = []

func _ready() -> void:
	if not journey_mode: Render.configure(get_window())
	# The project binds keyboard accept/cancel; add mapped pad buttons at runtime.
	for binding in [["ui_accept",JOY_BUTTON_A],["ui_cancel",JOY_BUTTON_B]]:
		var event := InputEventJoypadButton.new()
		event.device = -1
		event.button_index = binding[1]
		if not InputMap.action_has_event(binding[0],event): InputMap.action_add_event(binding[0],event)
	if not journey_mode:
		get_window().size = Vector2i(1280,720)
		get_window().title = "Project Kingdom — Turn-based Arena"
	scale = Vector2.ONE*Render.SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	Effect.Art.prepare()
	set_environment(environment_id)
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	effects = Node2D.new()
	effects.z_index = 4
	add_child(effects)
	status_visuals = StatusVisuals.new()
	status_visuals.z_index = 5
	add_child(status_visuals)
	ui = HUD.new()
	ui.arena = self
	ui.z_index = 10
	add_child(ui)
	setup_audio()
	reset_battle("patrol")

func set_environment(id: String) -> void:
	if id not in Battlefield.IDS and id not in Battlefield.JOURNEY_IDS: return
	if is_instance_valid(environment):
		remove_child(environment)
		environment.queue_free()
	environment_id = id
	if Battlefield.SCENES.has(id): environment = load(Battlefield.SCENES[id]).instantiate()
	else:
		environment = Battlefield.new()
		environment.environment_id = id
	environment.z_index = -20
	add_child(environment)
	if journey_mode and journey_request.has("lighting"): environment.apply_journey_lighting(journey_request.lighting)
	get_window().title = "Project Kingdom — "+environment.profile().name+(" · Battle" if journey_mode else " · Turn-based Arena")
	for figure in figures.values(): figure.modulate = environment.actor_tint()
	if is_instance_valid(ui):
		if id in Battlefield.IDS: ui.environment_picker.select(Battlefield.IDS.find(id))
		ui.title.text = environment.profile().title
		if not input_locked and model.phase=="planning" and model.round_number==1 and model.commands.is_empty() and menu_mode=="command":
			ui.message.text = battle_intro()

func battle_intro() -> String:
	if journey_mode: return journey_request.get("intro","The party faces a new encounter.")
	return "Blackthorn watches. Choose your commands." if model.encounter=="captain" else environment.profile().intro


func setup_audio() -> void:
	for id in ["music_battle","sword_0","hit_0","wind_release","ui_confirm","ui_error","victory","defeat"]:
		var stream := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(ROOT+"assets/audio/"+id+".wav"))
		if id=="music_battle":
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = int(stream.get_length()*stream.mix_rate)
		clips[id] = stream
	music = AudioStreamPlayer.new()
	if journey_mode: music.bus = "KingdomMusic"
	music.stream = clips.music_battle
	music.volume_db = -24
	add_child(music)
	music.play()
	for i in 5:
		var voice := AudioStreamPlayer.new()
		if journey_mode: voice.bus = "KingdomEffects"
		voice.volume_db = -12
		add_child(voice)
		voices.append(voice)

func set_sound(enabled: bool) -> void:
	sound_enabled = enabled
	ui.sound_button.text = "Sound on" if enabled else "Sound off"
	music.volume_db = -24 if enabled else -80
	if not enabled:
		for voice in voices: voice.stop()
	if journey_mode: journey_sound_changed.emit(enabled)

func sound(id: String) -> void:
	if not sound_enabled: return
	for voice in voices:
		if not voice.playing:
			voice.stream = clips[id]
			voice.play()
			break

func can_restore_party_resources() -> bool:
	return not input_locked and not entering and not journey_returned and model.phase=="planning" and model.side_turn=="party"

func restore_party_resources() -> bool:
	if not can_restore_party_resources(): return false
	# A previously skipped fallen hero waits until next round. Restoring resources
	# must not move the current turn backward or grant an extra action.
	for index in model.party.size():
		if model.party[index].id==current_hero:
			model.party_turn_index = maxi(model.party_turn_index,index)
	for hero in model.party:
		hero.hp = hero.max_hp
		hero.mp = hero.max_mp
		figures[hero.id]._process(0)
	menu_mode = "command"
	pending_action = ""
	ui.message.text = "Party HP and MP restored."
	sound("ui_confirm")
	refresh()
	return true

func reset_battle(kind := "patrol") -> void:
	if is_instance_valid(entry):
		entry.hide()
		entry.queue_free()
	entry = null
	entering = false
	if is_instance_valid(ui): ui.show()
	battle_token+=1
	seed_value+=1
	if journey_mode: model.setup_journey(journey_request,seed_value)
	else: model.setup(kind,seed_value)
	input_locked = false
	acting_id = ""
	current_hero = model.next_hero()
	menu_mode = "command"
	pending_action = ""
	battle_log.clear()
	status_visuals.clear()
	for node in world.get_children():
		world.remove_child(node)
		node.queue_free()
	for node in effects.get_children():
		effects.remove_child(node)
		node.queue_free()
	for control in target_buttons:
		control.get_parent().remove_child(control)
		control.queue_free()
	target_buttons.clear()
	figures.clear()
	for member in model.enemies+model.party:
		var figure := Figure.new()
		figure.member = member
		figure.modulate = environment.actor_tint()
		var marker: String = {"left":"EnemyLeft","center":"EnemyCenter","right":"EnemyRight","aster":"PartyLeft","bramble":"PartyRight"}[member.id]
		if member.art in ["blackthorn_captain","stoneback"]: marker = "BossCenter"
		figure.home = get_node("Formation/"+marker).position
		figure.position = figure.home
		figure.height = 245 if member.art in ["blackthorn_captain","stoneback"] else (205 if member.side=="party" else 185)
		figure.heading = Vector2(.45,-1).normalized() if member.id=="aster" else Vector2(-.45,-1).normalized()
		if member.side=="enemy": figure.heading = (Vector2(960,790)-figure.home).normalized()
		world.add_child(figure)
		figures[member.id] = figure
		var target := Button.new()
		target.position = figure.home-Vector2(143,figure.height+20)
		target.size = Vector2(286,figure.height+120)
		target.flat = true
		target.focus_mode = Control.FOCUS_NONE
		for state in ["normal","hover","pressed"]: target.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		target.pressed.connect(pick_target.bind(member.id))
		target.mouse_entered.connect(highlight_target.bind(member.id))
		target.set_meta("id",member.id)
		ui.add_child(target)
		target_buttons.append(target)
	ui.encounter_picker.select(1 if kind=="captain" else 0)
	ui.make_plates()
	if journey_mode: ui.title.text = journey_request.title
	ui.message.text = battle_intro()
	refresh()

func play_entry() -> bool:
	if entering or input_locked or model.phase!="planning": return false
	entering = true
	input_locked = true
	ui.hide()
	entry = Entry.new()
	entry.party = model.party
	entry.enemies = model.enemies
	entry.location = journey_request.get("title",environment.profile().title)
	entry.scenery = environment.source.get_node("BasePainting").texture
	entry.z_index = 100
	entry.finished.connect(finish_entry.bind(battle_token),CONNECT_DEFERRED)
	add_child(entry)
	sound("wind_release")
	return true

func finish_entry(token: int) -> void:
	if token!=battle_token or not entering: return
	if is_instance_valid(entry):
		entry.hide()
		entry.queue_free()
	entry = null
	entering = false
	input_locked = false
	ui.show()
	refresh()

func refresh() -> void:
	sync_status_visuals()
	for figure in figures.values():
		figure.selected = not input_locked and model.phase=="planning" and figure.member.id==current_hero
		figure.is_target = false
	for control in target_buttons:
		control.visible = menu_mode=="target" and model.phase=="planning" and model.valid_targets(current_hero,pending_action).any(func(t): return t.id==control.get_meta("id"))
	for id in ui.cards:
		ui.cards[id].target_button.visible = menu_mode=="target" and model.phase=="planning" and model.valid_targets(current_hero,pending_action).any(func(t): return t.id==id)
	ui.highlight_target("")
	ui.render()

func sync_status_visuals() -> void:
	status_visuals.sync(model.enemies+model.party,figures,model.phase not in ["victory","defeat"] and not journey_returned,speed)

func highlight_target(id: String) -> void:
	var all: bool = Battle.ACTIONS.get(pending_action,{}).get("all",false)
	var eligible := model.valid_targets(current_hero,pending_action) if menu_mode=="target" else []
	var active: bool = id==ALL_ENEMIES or eligible.any(func(t): return t.id==id)
	for figure in figures.values():
		figure.is_target = active and menu_mode=="target" and eligible.any(func(t): return t.id==figure.member.id) and (all or figure.member.id==id)
	var highlighted: String = (ALL_ENEMIES if all else id) if active else ""
	ui.highlight_target(highlighted)
	if not highlighted.is_empty(): ui.focus_target(highlighted)

func target_choices() -> Array[Dictionary]:
	if Battle.ACTIONS.get(pending_action,{}).get("all",false):
		return [{"id":ALL_ENEMIES,"name":"All enemies"}]
	return model.valid_targets(current_hero,pending_action)

func open_menu(mode: String) -> void:
	if input_locked or model.phase!="planning": return
	menu_mode = mode
	sound("ui_confirm")
	refresh()

func choose_action(id: String) -> void:
	if input_locked or model.phase!="planning": return
	if not model.available(current_hero,id):
		ui.message.text = "Not enough MP, supplies, or a valid target."
		sound("ui_error")
		return
	pending_action = id
	var action: Dictionary = Battle.ACTIONS[id]
	if action.side=="self": commit("")
	else:
		menu_mode = "target"
		ui.message.text = action.name+" · "+("Confirm all enemies" if action.get("all",false) else ("Choose an ally" if action.side=="party" else "Choose an enemy"))
		sound("ui_confirm")
		refresh()

func pick_target(id: String) -> void:
	if menu_mode!="target" or input_locked or model.phase!="planning": return
	var eligible := model.valid_targets(current_hero,pending_action)
	if Battle.ACTIONS[pending_action].get("all",false):
		if id!=ALL_ENEMIES and not eligible.any(func(t): return t.id==id): return
		id = ALL_ENEMIES
	elif not eligible.any(func(t): return t.id==id): return
	commit(id)

func commit(target_id: String) -> void:
	if not model.submit_action(current_hero,pending_action,target_id):
		ui.message.text = "That command is unavailable. Choose another."
		sound("ui_error")
		return
	sound("ui_confirm")
	input_locked = true
	acting_id = current_hero
	menu_mode = "command"
	pending_action = ""
	battle_log.clear()
	refresh()
	resolve_actions.call_deferred(battle_token)

func back() -> void:
	if ui.options.visible:
		ui.toggle_options()
		return
	if input_locked or model.phase!="planning": return
	if menu_mode=="target":
		menu_mode = "magic" if pending_action in model.unit(current_hero).spells else ("items" if Battle.ACTIONS[pending_action].get("item",false) else "command")
	elif menu_mode!="command": menu_mode = "command"
	else: return
	sound("ui_confirm")
	refresh()

func wait(seconds: float, token: int) -> bool:
	var elapsed := 0.0
	while elapsed<seconds and token==battle_token:
		await get_tree().process_frame
		elapsed+=get_process_delta_time()*speed
	return token==battle_token

func effect(at: Vector2, kind: String, words := "", ink := Color("fff0c5")) -> Node2D:
	var flash := Effect.new()
	flash.position = at
	flash.kind = kind
	flash.words = words
	flash.ink = ink
	flash.playback_speed = speed
	effects.add_child(flash)
	return flash

func target_effect(target: Node2D, kind: String, words := "", ink := Color("fff0c5")) -> Node2D:
	var flash := effect(target.position,kind,words,ink)
	flash.follow_target = target
	flash.anchor_height = target.height*.52
	flash.number_height = target.height+18
	flash.size_factor = clampf(target.height/185.0,1,1.35)
	return flash

func resolve_actions(token: int) -> void:
	while token==battle_token and model.phase=="resolving":
		var command: Dictionary = model.turn_queue[0]
		acting_id = command.actor
		var figure: Node2D = figures[command.actor]
		var actor: Dictionary = model.unit(command.actor)
		var target_unit: Dictionary = model.unit(command.target)
		var candidates := model.valid_targets(command.actor,command.action)
		if target_unit.is_empty() or not candidates.any(func(candidate): return candidate.id==target_unit.id):
			if not candidates.is_empty():
				target_unit = model.enemy_target(actor) if actor.art=="gloam_arbalist" and actor.side=="enemy" else candidates[0]
				if not Battle.ACTIONS[command.action].get("all",false): command.target = target_unit.id
		var target_at: Vector2 = figures[target_unit.id].position if not target_unit.is_empty() else figure.home
		var timing: Dictionary = figure.Presentation.for_action(command.action,actor.side=="party",actor.art)
		if actor.hp>0:
			figure.begin(command.action,target_at)
			ui.message.text = actor.name+" · "+Battle.ACTIONS[command.action].name
			ui.render()
			if actor.art=="stoneback" and command.action in ["charge","stone_quake","stone_guard"]:
				var tell := effect(figure.home,"stone_guard" if command.action=="stone_guard" else "stone_quake")
				tell.mode = "gather"
				tell.anchor_height = 0
				tell.duration = timing.release
			if timing.cast:
				var gathering := effect(figure.cast_origin(),timing.projectile if not timing.projectile.is_empty() else Battle.ACTIONS[command.action].effect)
				gathering.mode = "gather"
				gathering.duration = timing.release
			if not await wait(timing.release,token): return
			if not timing.projectile.is_empty() and timing.travel>0:
				var projectile := effect(figure.cast_origin(),timing.projectile)
				projectile.mode = "travel"
				projectile.duration = timing.travel
				var target_height: float = figures[target_unit.id].height if not target_unit.is_empty() else 185.0
				projectile.destination = target_at-Vector2(0,target_height*.52)-projectile.position
				sound("wind_release")
			if timing.travel>0 and not await wait(timing.travel,token): return
			figure.contact()
		var event: Dictionary = model.resolve_next()
		sync_status_visuals()
		if not event.skipped:
			ui.message.text = event.text
			battle_log.append(event.text)
			if battle_log.size()>3: battle_log.pop_front()
			if event.action in ["defend","charge"]:
				var ward := target_effect(figure,"guard" if event.action=="defend" else ("stone_guard" if actor.art=="stoneback" else "charge"))
				ward.anchor_height = figure.height*.50
			if event.action in ["stone_recover","stone_stagger"]:
				var dust := effect(figure.position,"stone_dust")
				dust.anchor_height = 0
			if event.action in ["stone_quake","stone_sweep","quake"]:
				var ground_wave := effect(figure.position,"stone_sweep" if event.action=="stone_sweep" else "stone_quake")
				ground_wave.anchor_height = 0
			for result in event.targets:
				var target: Node2D = figures[result.id]
				var healing: bool = result.type in ["heal","mp","revive"]
				var damaging: bool = result.type=="damage"
				var words := (("+" if healing else "−")+str(result.amount)+( " MP" if result.type=="mp" else "")) if healing or damaging else ""
				var impact := target_effect(target,Battle.ACTIONS[event.action].effect,words,Color("b3edc3") if healing else Color("fff0cc"))
				if event.action=="attack" and is_instance_valid(figure.blade) and figure.blade.is_staff: impact.kind = "impact_spark"
				impact.number_style = "healing" if healing else "damage"
				var annotations: Array[String] = []
				if float(result.get("affinity",1))>1: annotations.append("WEAK!")
				elif float(result.get("affinity",1))<1: annotations.append("RESISTED")
				var status: String = result.get("status","")
				if status!="": annotations.append({"burn":"BURN","defence_down":"DEFENCE ↓","attack_up":"ATTACK ↑"}.get(status,model.Catalog.status(status).display_name.to_upper()))
				if result.has("notice"): annotations.append(result.notice)
				impact.annotation = " · ".join(annotations)
				if event.action in ["dart","moon_shot"]: impact.kind = "dart_hit"
				if damaging:
					target.hurt(figure.position)
					target.hold(timing.pause)
					impact.hold(timing.pause)
					if impact.kind!="impact_spark" and event.action in ["attack","armour_break","cleave","stone_bash"]:
						var spark := target_effect(target,"impact_spark")
						spark.size_factor*=.6
						spark.hold(timing.pause)
			for tick in event.get("status_ticks",[]):
				var burned: Node2D = figures[tick.id]
				var status_id: String = tick.get("status","burn")
				var ember := target_effect(burned,StatusVisuals.ART.get(status_id,"impact_spark"),"−"+str(tick.amount))
				ember.size_factor*=.35
				ember.annotation = model.Catalog.status(status_id).display_name.to_upper()
				burned.hurt()
			var staff_attack: bool = event.action=="attack" and is_instance_valid(figure.blade) and figure.blade.is_staff
			sound("sword_0" if not staff_attack and event.action in ["attack","armour_break","cleave"] else ("ui_confirm" if event.action in ["defend","potion","ether","revive","mend","rally"] else "hit_0"))
			ui.render()
			figure.hold(timing.pause)
			if timing.pause>0 and not await wait(timing.pause,token): return
			if not await wait(timing.recovery+timing["return"],token): return
		figure.rest()
		if not await wait(.12,token): return
	if token!=battle_token: return
	input_locked = false
	acting_id = ""
	current_hero = model.next_hero()
	menu_mode = "command"
	if model.phase=="planning": ui.message.text = model.unit(current_hero).name+" · choose a command."
	else:
		ui.message.text = "Victory! The battle is won." if model.phase=="victory" else "The party has fallen. Try a different plan."
		sound("victory" if model.phase=="victory" else "defeat")
	refresh()

func _process(_delta: float) -> void:
	for figure in figures.values(): figure.playback_speed = speed
	for flash in effects.get_children(): flash.playback_speed = speed
	if is_instance_valid(status_visuals): sync_status_visuals()

func return_to_journey() -> void:
	if not journey_mode or journey_returned or input_locked or model.phase not in ["victory","defeat"]: return
	journey_returned = true
	status_visuals.clear()
	journey_return_requested.emit(model.phase)

func _unhandled_input(event: InputEvent) -> void:
	if entering: return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_R:
		if not journey_mode: reset_battle(model.encounter)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		back()
		get_viewport().set_input_as_handled()
