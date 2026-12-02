extends Node2D

const ART := "res://experiments/anime_hub_assets_v06/"
const ROOT := "res://experiments/anime_hub_demo_v07/"
const Actor := preload("res://experiments/anime_hub_demo_v07/tools/actor.gd")
const JourneyPlayer := preload("res://experiments/anime_hub_demo_v07/tools/journey_player.gd")
const JourneyCombat := preload("res://experiments/anime_hub_demo_v07/tools/journey_combat.gd")
const JourneyController := preload("res://experiments/anime_hub_demo_v07/tools/journey_controller.gd")
const TurnBattles := preload("res://experiments/anime_hub_demo_v07/tools/journey_battles.gd")
var turn_battles: Node
const PartyFollowers := preload("res://experiments/anime_hub_demo_v07/tools/party_followers.gd")
var party_followers: Node
@export var turn_based_enabled := true
var combat: Node2D
var controller: Node
var hit_stop := 0.0
var tuned := true
const Bandit := preload("res://experiments/anime_hub_demo_v07/tools/bandit.gd")
const Map := preload("res://experiments/anime_hub_demo_v07/tools/woodland_map.gd")
const Exploration := preload("res://experiments/anime_hub_demo_v07/tools/exploration_rewards.gd")
var exploration_rewards: Node2D
const Resident := preload("res://experiments/anime_hub_demo_v07/tools/resident_motion.gd")
const Human := preload("res://experiments/anime_hub_demo_v07/tools/human_resident.gd")
const HUMAN_ART := "res://experiments/anime_hub_assets_v08_humans/"
const Bakery := preload("res://experiments/anime_hub_demo_v07/tools/bakery_room.gd")
const FountainFX := preload("res://experiments/anime_hub_demo_v07/tools/fountain_fx.gd")
const Hud := preload("res://experiments/anime_hub_demo_v07/tools/hud.gd")
const Style := preload("res://experiments/anime_hub_demo_v07/tools/art_style.gd")
const Soundscape := preload("res://experiments/anime_hub_demo_v07/tools/soundscape.gd")
const GameState := preload("res://experiments/anime_hub_demo_v07/tools/game_state.gd")
const SaveStore := preload("res://experiments/anime_hub_demo_v07/tools/save_store.gd")
const Loot := preload("res://experiments/anime_hub_demo_v07/tools/loot_drop.gd")
const Forge := preload("res://experiments/anime_hub_demo_v07/tools/forge_room.gd")
const OverworldTravel := preload("res://experiments/anime_hub_demo_v07/tools/overworld_travel.gd")
const Mill := preload("res://experiments/anime_hub_demo_v07/tools/windsong_mill.gd")
const Lighthouse := Map.Lighthouse
const Moonlight := Map.Moonlight
var moonlight_area: Node2D
const NightFireflies := preload("res://experiments/anime_hub_demo_v07/assets/moonlight_guard/fireflies.tscn")
var night_fireflies: Node2D
const RenderSettings := preload("res://experiments/anime_hub_demo_v07/tools/render_settings.gd")
var overworld_travel: Node
var state: Node
var saves := SaveStore.new()
var save_path := SaveStore.DEFAULT_PATH
var backpack_open := false
var journal_open := false
var map_open := false
var title_active := false
var autosave_enabled := false
var autosave_queued := false
var autosave_delay := 0.0
const CYCLE_SECONDS := 1200.0
# Dawn gate briefing, daylight posts, then the evening watch.
const CROWD_HOURS := {
	"linn": Vector2(7, 19),
	"tansy": Vector2(8, 20),
	"rowan": Vector2(10, 21),
	"fennel": Vector2(11, 18),
	"bookseller": Vector2(7, 22),
}
const WARDEN_FABRIC := {
	"guard_west": Vector3(0.43, 0.94, 0.59),
	"guard_east": Vector3(1.24, 0.40, 0.53),
}
const WARDEN_POSTS := {
	"warden": [Vector2(1296, 944), Vector2(1104, 784), Vector2(656, 944)],
	"guard_east": [Vector2(1360, 944), Vector2(1264, 848), Vector2(1328, 880)],
}
const SIZE := Vector2i(1920,1080)
const TIMES := ["Dawn","Noon","Dusk","Night"]
const TINTS := Style.LIGHTING
const PLAZA_FOUNTAIN := Vector2(970,675)
var FLOOR := PackedVector2Array([Vector2(760,465),Vector2(1150,460),Vector2(1315,570),Vector2(1590,735),Vector2(1360,835),Vector2(1460,990),Vector2(1270,1060),Vector2(410,1060),Vector2(500,925),Vector2(370,770),Vector2(350,720),Vector2(290,695),Vector2(245,635),Vector2(245,555),Vector2(330,550),Vector2(380,610),Vector2(465,630),Vector2(650,580)])
var town_floor := FLOOR.duplicate()
const OBJECTIVES := [
	"Visit Pippa at the blue bakery cart.",
	"Take the warm bread to Elder Mallow by the bench.",
	"Pick up a fruit basket from Moss beside the apothecary.",
	"Bring the fruit basket to Pip, the courier.",
	"Post Pip's letter in the red postbox.",
	"Morning rounds complete! Explore Mosswood through the southeast gate."
]
const QUEST_TARGETS := ["baker","elder","grocer","courier","postbox","warden"]
var zone := "town"
var zone_root: Node2D
var exits: Dictionary = {}
var near_exit := ""
var lighthouse_glow: Sprite2D
var discoveries: Dictionary:
	get: return state.discoveries
var transitioning := false
var travel_cooldown := 0.0
var peaceful_mode := true
var forest_defeated: Dictionary:
	get: return state.forest_defeated
var forest_recoveries: int:
	get: return state.forest_recoveries
	set(value): state.forest_recoveries = value
var district_places: Dictionary:
	get: return state.district_places
var world_size := SIZE
var trail_effects: Node2D
var catalog: Dictionary
var world: Node2D
var player: CharacterBody2D
var dogs: Array = []
var residents: Array[Node2D] = []
var humans: Array[Node2D] = []
var human_catalog: Dictionary
var pieces: Array[CanvasItem] = []
var occluders: Array[Sprite2D] = []
var interactables: Dictionary = {}
var blockers: Array[PackedVector2Array] = []
var navigation := AStarGrid2D.new()
var backgrounds: Array[Sprite2D] = []
var actor_tint := Color.WHITE
var audio: Node2D
var ui
var objective: Label
var time_label: Label
var status_label: Label
var help_label: Label
var talk_panel: Panel
var talk_name: Label
var talk_text: Label
var prompt: Panel
var prompt_text: Label
var quest_marker: Label
var pause_overlay: Control
var paused := false
var combat_active := false
var challenge_won := false
var quest_stage: int:
	get: return state.delivery_stage
	set(value): state.delivery_stage = value
var nearest := ""
var conversation_actor := ""
var heard_gate_briefing := -1
var clock: float:
	get: return state.clock
	set(value): state.clock = value
var clock_target := -1.0
var auto_clock := true
var dialogue_left := 0.0
var elapsed := 0.0
var hud_timer := 0.0
var spawn := Vector2(840,905)
var ripples: Node2D
var victory_count := 0
var camera: Camera2D
var bakery_room: Node2D
var shopping := false
var inn_bed := ""
var resting := false
var coins: int:
	get: return state.coins
	set(value): state.coins = value
var inventory: Dictionary:
	get: return state.item_counts()
const GOODS := [
	{"id":"bread","name":"Warm sourdough","description":"Restore 2 hearts. H to eat a loaf on the trail.","price":2},
	{"id":"tea","name":"Meadow tea","description":"Restore two thirds of an ally’s HP and 8 MP outside battle.","price":3},
	{"id":"honey","name":"Valley honey","description":"Restore 3 hearts. Wildflowers from Mosswood.","price":4}
]


const POTIONS := [
	{"id":"healing_draught","name":"Rosehip Draught","description":"Restores 30 HP to one ally. Use it from your satchel.","price":6},
	{"id":"wind_tonic","name":"Windmint Tonic","description":"Restores 8 MP to one ally.","price":5},
	{"id":"revival_leaf","name":"Revival leaf","description":"Revives a fallen ally with 20 HP.","price":8}
]


var starting_appearance := GameState.HeroLook.DEFAULT.duplicate()

func _ready() -> void:
	get_window().title = "Project Kingdom — Garden Square"
	RenderSettings.configure(get_window())
	get_window().size = Vector2i(1280,720)
	Engine.max_fps = 60
	if OS.get_name()=="macOS" and DisplayServer.get_name()!="headless":
		# The engine cap provides pacing. Metal VSync showed long waits during
		# focus changes on the development Mac; keep gameplay responsive there.
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.physics_ticks_per_second = 60
	get_tree().physics_interpolation = true
	state = GameState.new()
	state.appearance = starting_appearance.duplicate()
	state.name = "Journey"
	add_child(state)
	audio = Soundscape.new()
	audio.hub = self
	add_child(audio)
	controller = JourneyController.new()
	controller.lab = self
	add_child(controller)
	combat = JourneyCombat.new()
	combat.game = self
	add_child(combat)
	turn_battles = TurnBattles.new()
	turn_battles.hub = self
	add_child(turn_battles)
	party_followers = PartyFollowers.new()
	party_followers.hub = self
	add_child(party_followers)
	_install_input()
	catalog = JSON.parse_string(FileAccess.get_file_as_string(ART+"catalog.json"))["assets"]
	human_catalog = JSON.parse_string(FileAccess.get_file_as_string(HUMAN_ART+"catalog.json"))["assets"]
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_load_zone("town","start")
	_build_ui()
	_update_lighting()
	_update_hud()
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_move_to_foreground()
	_say("Welcome to Garden Square", "Speak to Bram for a forest quest. Look for his quest marker in the square. I opens your satchel; H eats bread. F5 saves your journey, F9 continues a saved one. The southeast gate leads to Mosswood; the southwest road opens the Greenshire overworld.")
	if "--night" in OS.get_cmdline_user_args():
		clock = 3.0
	if "--bakery" in OS.get_cmdline_user_args():
		_load_zone("bakery","town")
	elif "--fountain" in OS.get_cmdline_user_args():
		player.position = Vector2(970,810)
		player.reset_physics_interpolation()
		camera.reset_smoothing()
		camera.force_update_scroll()
	elif "--trail" in OS.get_cmdline_user_args():
		_load_zone("trail","town")
	elif "--district" in OS.get_cmdline_user_args():
		_load_zone("district","town")
		_say("Welcome to Northgate", "The northern town opens into streets, wide sidewalks, Sunstone Plaza and Linden Park. E to chat; the southern avenue returns to Garden Square.")
	elif "--wilds" in OS.get_cmdline_user_args():
		_load_zone("wilds","river")
		_say("Briarwood Wilds", "Approach a bandit patrol to begin a turn-based battle. Choose an action and target for each ally; enemies respond afterward. HP, MP and supplies carry between fights. The west trail leads to safety.")
	elif "--river" in OS.get_cmdline_user_args():
		_load_zone("river","trail")
	if "--capture" in OS.get_cmdline_user_args():
		_capture.call_deferred()
	if "--continue" in OS.get_cmdline_user_args() and get_parent()==get_tree().root:
		load_game.call_deferred()
	if "--forge" in OS.get_cmdline_user_args():
		_load_zone("forge","district")
	if "--moonlight" in OS.get_cmdline_user_args():
		_load_zone(Moonlight.FOREST,"overworld")
		dialogue_left = 0
		talk_panel.hide()
	if "--mill" in OS.get_cmdline_user_args():
		_load_zone("mill_garden","overworld")
	_activate_direct_session.call_deferred()

func _activate_direct_session() -> void:
	if get_tree().current_scene==self:
		autosave_enabled = true


func _install_input() -> void:
	var bindings := {"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],"run":[KEY_SHIFT],"attack":[KEY_SPACE],"skill":[KEY_Q],"interact":[KEY_E],"time":[KEY_T],"pause":[KEY_ESCAPE],"restart":[KEY_R],"fullscreen":[KEY_F11],"journal":[KEY_J],"map":[KEY_M],"debug":[KEY_F3],"mute":[KEY_N],"bag":[KEY_I],"food":[KEY_H],"save":[KEY_F5],"load":[KEY_F9]}
	bindings.guard = [KEY_F]
	bindings.roll = [KEY_V,KEY_CTRL]
	for action in bindings:
		var name := "hub_"+str(action)
		if not InputMap.has_action(name):
			InputMap.add_action(name)
			for key in bindings[action]:
				var event := InputEventKey.new()
				event.physical_keycode = key
				InputMap.action_add_event(name,event)


func zone_title() -> String:
	return Map.NAMES[zone]


func _load_zone(destination: String, entry: String) -> void:
	if is_instance_valid(turn_battles) and turn_battles.busy: return
	if is_instance_valid(combat) and is_instance_valid(player): combat.reset_transients()
	if is_instance_valid(player):
		player.get_parent().remove_child(player)
	if is_instance_valid(zone_root):
		remove_child(zone_root)
		zone_root.queue_free()
	shopping = false
	if is_instance_valid(ui):
		ui.merchant.hide()
		ui.forge_view.hide()
		ui.inn_dialog.hide()
	inn_bed = ""
	zone = destination
	world_size = Map.world_size(zone)
	peaceful_mode = zone!="wilds" and zone not in Moonlight.ZONES
	combat_active = false
	backgrounds.clear()
	pieces.clear()
	occluders.clear()
	dogs.clear()
	residents.clear()
	humans.clear()
	interactables.clear()
	blockers.clear()
	ripples = null
	trail_effects = null
	bakery_room = null
	lighthouse_glow = null
	moonlight_area = null
	exploration_rewards = null
	night_fireflies = null
	nearest = ""
	near_exit = ""
	conversation_actor = ""
	zone_root = Node2D.new()
	add_child(zone_root)
	var files: Array = []
	if zone=="town":
		FLOOR = town_floor.duplicate()
		for time in TIMES:
			files.append(ART+"backgrounds/plaza_"+time.to_lower()+".png")
	elif zone in ["bakery","forge"]:
		FLOOR = Forge.floor_polygon() if zone=="forge" else Bakery.floor_polygon()
	elif zone=="mill_loft":
		FLOOR = Map.Inn.floor_polygon()
		files = [Mill.ROOT+"mill_inn_day_v2.png"]
	elif zone in ["mill_garden","mill_room"]:
		FLOOR = Mill.floor_for(zone=="mill_room")
		files = [Mill.ROOT+("mill_interior_v2.png" if zone=="mill_room" else "mill_garden_v2.png")]
	elif zone in Moonlight.ZONES:
		FLOOR = Moonlight.floor_for(zone)
		files = Moonlight.files_for(zone)
	elif zone in Lighthouse.ZONES:
		FLOOR = Map.floor_for(zone)
		files = Lighthouse.files_for(zone)
	elif zone=="district":
		FLOOR = Map.District.floor_polygon()
	elif zone=="wilds":
		FLOOR = Map.floor_for(zone)
		files = [ROOT+"assets/forest/briarwood_ground.png"]
	else:
		FLOOR = Map.floor_for(zone)
		var id := "mosswood" if zone=="trail" else "riverbend"
		files = [ROOT+"assets/forest/"+id+"_day.png",ROOT+"assets/forest/"+id+"_night.png"]
	for file in files:
		var plate := Sprite2D.new()
		plate.texture = load(file)
		plate.centered = false
		plate.scale = Vector2(world_size)/plate.texture.get_size()
		plate.z_index = -10+backgrounds.size()
		if zone=="wilds":
			var ground_material := ShaderMaterial.new()
			ground_material.shader = load(ROOT+"assets/forest/forest_floor.gdshader")
			plate.material = ground_material
		zone_root.add_child(plate)
		backgrounds.append(plate)
	world = Node2D.new()
	world.y_sort_enabled = true
	zone_root.add_child(world)
	if zone=="town":
		_build_plaza()
	elif zone=="bakery":
		_build_bakery()
	elif zone=="forge":
		bakery_room = Forge.build(self)
	elif zone=="mill_loft":
		bakery_room = Map.Inn.build(self)
	elif zone in ["mill_garden","mill_room"]:
		bakery_room = Mill.build(self,zone=="mill_room")
	elif zone in Moonlight.ZONES:
		moonlight_area = Moonlight.build(self)
	elif zone in Lighthouse.ZONES:
		lighthouse_glow = Lighthouse.build(self)
	elif zone=="district":
		Map.District.build(self)
	elif zone=="wilds":
		Map.Wilds.build(self)
		for id in state.pending_loot:
			_add_loot(id)
	else:
		_build_forest()
	exits = Map.exits_for(zone)
	exploration_rewards = Exploration.build(self)
	_build_navigation()
	if zone in ["town","district","trail","river","wilds","mill_garden",Lighthouse.COAST,Moonlight.FOREST]:
		night_fireflies = NightFireflies.instantiate()
		night_fireflies.area = Rect2(Vector2.ZERO,Vector2(world_size))
		night_fireflies.boundary = FLOOR
		night_fireflies.amount = 120
		if zone==Moonlight.FOREST:
			night_fireflies.amount = 240
			night_fireflies.insect_size = Vector2(10,17)
			night_fireflies.ground_glow = .45
		night_fireflies.z_index = 3
		zone_root.add_child(night_fireflies)
	if zone == "town":
		_update_warden_routines(true)
		_update_square_crowd()
	if not is_instance_valid(player):
		player = _actor(true,Map.arrival(zone,entry))
	else:
		world.add_child(player)
		player.position = Map.arrival(zone,entry)
	player.active = true
	player.collision_layer = 2
	player.grace = 1.5 if not peaceful_mode else 0.0
	player.cooldown = 0
	player.swing = 0
	player.attack_kind = "light"
	player.attack_duration = Actor.Timing.LIGHT_DURATION
	player.skill_buffer = 0
	player.light_buffer = 0
	player.buffered_aim = Vector2.ZERO
	player.skill_launched = false
	player.windup = 0
	player.knockback = Vector2.ZERO
	player.stamina = Actor.MAX_STAMINA
	player.stamina_delay = 0
	player.guard_break = 0
	player.roll_cooldown = 0
	player.parry_rearm = 0
	player.guard_requested = Input.is_action_pressed("hub_guard")
	player.riposte_left = 0
	player.combat_left = 0
	player.defence_flash = 0
	player.sprite.modulate.a = 1
	player.intent = Vector2.ZERO
	player.velocity = Vector2.ZERO
	player.route.clear()
	player.stop_motion()
	if peaceful_mode: player.bombs = 3
	if zone==Moonlight.PASSAGE:
		player.facing = Vector2.DOWN if entry==Moonlight.CISTERN else Vector2.UP
		player.sprite.tick(0,0,player.facing)
	elif zone==Moonlight.FOREST and entry==Moonlight.PASSAGE:
		player.facing = Vector2.DOWN
		player.sprite.tick(0,0,player.facing)
	elif zone==Moonlight.CISTERN and entry==Moonlight.PASSAGE:
		player.facing = Vector2.UP
		player.sprite.tick(0,0,player.facing)
	elif zone==Moonlight.CISTERN and entry==Moonlight.CHAPEL:
		player.facing = Vector2.DOWN
		player.sprite.tick(0,0,player.facing)
	elif zone==Moonlight.CHAPEL or (zone==Moonlight.FOREST and entry=="overworld"):
		player.facing = Vector2.UP
		player.sprite.tick(0,0,player.facing)
	player.reset_physics_interpolation()
	if not is_instance_valid(camera):
		camera = Camera2D.new()
		camera.name = "FollowCamera"
		camera.zoom = Vector2(1.5,1.5)
		camera.position = Vector2(0,-55)
		camera.position_smoothing_enabled = false
		camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = SIZE.x
		camera.limit_bottom = SIZE.y
		player.add_child(camera)
	camera.zoom = Vector2.ONE*(1.0 if zone in ["mill_garden",Lighthouse.COAST] else 1.5)*RenderSettings.SCALE
	camera.position = Vector2(0,-220 if zone=="mill_garden" else -55)
	camera.limit_right = world_size.x
	camera.limit_bottom = world_size.y
	camera.enabled = true
	camera.make_current()
	camera.reset_physics_interpolation()
	camera.reset_smoothing()
	camera.force_update_scroll()
	travel_cooldown = 1.2
	var markings := Node2D.new()
	markings.z_index = -1
	zone_root.add_child(markings)
	markings.draw.connect(_draw_exit_marks.bind(markings))
	markings.queue_redraw()
	party_followers.rebuild()
	_update_lighting()
	_update_hud()
	get_window().title = "Project Kingdom — "+zone_title()
	audio.bind_player(player)
	audio.enter_zone(zone)


func _build_forest() -> void:
	_solid(FLOOR,true)
	interactables = Map.landmarks(zone)
	if zone=="trail":
		_solid(_ellipse(Map.point(1100,540),Map.point(110,70)))
		_solid(_ellipse(Map.point(456,453),Map.point(47,37)))
		_piece("elm_tree",Vector2(-10,1040),350)
		_piece("willow_tree",Vector2(1970,765),300)
	else:
		_solid(_ellipse(Map.point(1085,540),Map.point(93,65)))
		_piece("elm_tree",Vector2(1910,1075),330)
		_piece("willow_tree",Vector2(-10,900),290)
	trail_effects = Node2D.new()
	trail_effects.z_index = 2
	zone_root.add_child(trail_effects)
	trail_effects.draw.connect(_draw_forest_air)


func _draw_exit_marks(node: Node2D) -> void:
	for id in exits:
		var at: Vector2 = exits[id]["at"]
		node.draw_set_transform(at,0,Vector2(1,.48))
		node.draw_arc(Vector2.ZERO,31,0,TAU,32,Color(.13,.25,.17,.7),6,true)
		node.draw_arc(Vector2.ZERO,31,0,TAU,32,Color(1,.86,.5,.95),2,true)
		node.draw_set_transform(Vector2.ZERO)
		var arrow := Vector2(1,.65).normalized() if id in ["southeast","river","wilds"] else Vector2(-1,-.2).normalized()
		if zone=="wilds":
			arrow = Vector2(-1,0)
		elif id=="wilds":
			arrow = Vector2(1,-.65).normalized()
		elif id=="southwest":
			arrow = Vector2(-1,.65).normalized()
		elif id=="north":
			arrow = Vector2(0,-1)
		elif zone=="district":
			arrow = Vector2(-1,-.5).normalized() if id=="forge" else Vector2(0,1)
		elif zone==Moonlight.PASSAGE:
			arrow = Vector2.DOWN if id=="castle" else Vector2.UP
		elif zone==Moonlight.CISTERN and id=="stairs":
			arrow = Vector2.DOWN
		elif zone in ["bakery","forge"]:
			arrow = Vector2(0,1)
		elif zone in Lighthouse.ZONES:
			arrow = Vector2.RIGHT if id==Lighthouse.LANTERN else (Vector2.UP if zone==Lighthouse.COAST and id==Lighthouse.KEEPER else Vector2.DOWN)
		node.draw_line(at-arrow*14,at+arrow*16,Color("ffedb6"),3,true)
		node.draw_line(at+arrow*16,at+arrow.rotated(2.6)*13,Color("ffedb6"),3,true)
		node.draw_line(at+arrow*16,at+arrow.rotated(-2.6)*13,Color("ffedb6"),3,true)
		var sign := StyleBoxFlat.new()
		sign.bg_color = Color("294236")
		sign.border_color = Color("c4ab72")
		sign.set_border_width_all(1)
		sign.set_corner_radius_all(5)
		var label_y := -150.0 if id=="bakery" else -57.0
		node.draw_style_box(sign,Rect2(at+Vector2(-59,label_y),Vector2(118,23)))
		node.draw_string(ThemeDB.fallback_font,at+Vector2(-54,label_y+16),exits[id].get("sign","Mosswood" if zone=="town" else ("Garden Square" if id=="town" else ("Riverbend" if id=="river" else "Mosswood"))),HORIZONTAL_ALIGNMENT_CENTER,108,12,Color("fff1cb"))


func _draw_forest_air() -> void:
	if not is_instance_valid(trail_effects):
		return
	var night := clampf(1.0-actor_tint.g,0,1)
	for i in (75 if zone=="wilds" else 18):
		var at := Vector2(fposmod(i*173.7+elapsed*(7+i%3),world_size.x-80)+40,120+fposmod(i*167.3,world_size.y-240)+sin(elapsed*.7+i)*13)
		if night>.25:
			var alpha := (.35+.3*sin(elapsed*1.6+i))*night
			trail_effects.draw_circle(at,5,Color(.9,1,.4,alpha*.14))
			trail_effects.draw_circle(at,1.6,Color(.95,1,.52,alpha))
		else:
			trail_effects.draw_set_transform(at,sin(elapsed*.5+i)*.7,Vector2(1,.4))
			trail_effects.draw_circle(Vector2.ZERO,3,Color(.81,.82,.38,.38))
	trail_effects.draw_set_transform(Vector2.ZERO)


func request_travel(exit_id: String) -> void:
	if paused or shopping or transitioning or not exits.has(exit_id):
		return
	if zone==Moonlight.CISTERN and exit_id=="chapel" and not state.moonlight.winch:
		_say("The chapel doors", "Turn the winch in the eastern alcove to open this passage.")
		return
	if exit_id in ["bakery","forge","mill_room","mill_loft",Lighthouse.KEEPER] or zone in ["bakery","forge","mill_room","mill_loft",Lighthouse.KEEPER,Lighthouse.LANTERN]:
		audio.play_event("door",player.position,-5)
	transitioning = true
	var target: Dictionary = exits[exit_id]
	if target.to=="overworld":
		if not is_instance_valid(overworld_travel):
			overworld_travel = OverworldTravel.new()
			overworld_travel.hub = self
			add_child(overworld_travel)
		overworld_travel.begin.call_deferred(zone)
		return
	_travel.call_deferred(target["to"],target["entry"])


func _travel(destination: String, entry: String) -> void:
	var tween := create_tween()
	tween.tween_property(ui.fade,"modulate:a",1.0,.22)
	await tween.finished
	if destination=="wilds": state.begin_forest_visit()
	_load_zone(destination,entry)
	dialogue_left = 0
	talk_panel.hide()
	if destination=="wilds":
		_say("Briarwood Wilds", "Dog bandits guard four woodland clearings. Approach an enemy to begin turn-based combat. Party HP and MP carry between encounters; rest to recover. Follow the western trail home.")
	if destination in Moonlight.ZONES and entry=="checkpoint":
		player.grace = 3.0
		_say("Safe by the lantern", "You return to your checkpoint. Your progress and coins are safe.")
	await get_tree().physics_frame
	tween = create_tween()
	tween.tween_property(ui.fade,"modulate:a",0.0,.28)
	await tween.finished
	transitioning = false
	queue_autosave()


func _piece(id: String, at: Vector2, height: float) -> Node2D:
	var anchor := Node2D.new()
	anchor.position = at
	world.add_child(anchor)
	var sprite := Sprite2D.new()
	sprite.texture = load(ROOT+"assets/town/"+id+".tres" if id=="potion_counter" else ART+"godot/"+id+".tres")
	sprite.centered = false
	sprite.offset = Vector2(-sprite.texture.get_width()/2.0,-sprite.texture.get_height())
	sprite.scale = Vector2.ONE*height/sprite.texture.get_height()
	anchor.add_child(sprite)
	pieces.append(sprite)
	if id.ends_with("tree"):
		occluders.append(sprite)
		sprite.material = load(ART+"godot/"+("elm_wind.tres" if id=="elm_tree" else "willow_wind.tres"))
	return anchor


func _actor(controlled: bool, at: Vector2, bandit_role := ""):
	var actor := CharacterBody2D.new()
	actor.set_script(JourneyPlayer if controlled else (Bandit if not bandit_role.is_empty() else Actor))
	if not bandit_role.is_empty():
		actor.variant = bandit_role
	actor.hub = self
	actor.controlled = controlled
	actor.position = at
	world.add_child(actor)
	return actor


func _ellipse(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	for i in 32:
		polygon.append(center+Vector2(cos(i*TAU/32),sin(i*TAU/32))*radius)
	return polygon


func _solid(polygon: PackedVector2Array, boundary := false) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionPolygon2D.new()
	shape.polygon = polygon
	if boundary:
		shape.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
	else:
		blockers.append(polygon)
	body.add_child(shape)
	zone_root.add_child(body)
	return body


func _animated_resident(id: String, asset: String, at: Vector2, height: float) -> Node2D:
	var anchor := Resident.new()
	anchor.hub = self
	anchor.asset = asset
	anchor.resident_id = id
	anchor.height = height*Actor.ANIMAL_SCALE
	anchor.position = at
	world.add_child(anchor)
	residents.append(anchor)
	pieces.append(anchor.sprite)
	return anchor


func _resident(id: String, name_text: String, asset: String, at: Vector2, height := 108.0) -> void:
	var anchor := _animated_resident(id,asset,at,height)
	var body := _solid(_ellipse(at+Vector2(0,-5),Vector2(21,13)))
	interactables[id] = {"name":name_text,"at":at,"anchor":anchor,"body":body,"height":anchor.height}


func _stroller(id: String, name_text: String, asset: String, stops: PackedVector2Array, height: float, palette := Color.WHITE) -> void:
	var anchor := _animated_resident(id, asset, stops[0], height)
	anchor.stops = stops
	anchor.rest_left = 0.8 + float(absi(hash(id)) % 18) * 0.14
	anchor.modulate = palette
	interactables[id] = {"name":name_text,"at":anchor.position,"anchor":anchor,"height":anchor.height}


func _human_resident(id: String, name_text: String, asset: String, at: Vector2, facing: String) -> void:
	var human := Human.new()
	human.name = id
	human.hub = self
	human.asset = asset
	human.resident_id = id
	human.data = human_catalog[asset]
	human.position = at
	human.facing_direction = facing
	world.add_child(human)
	humans.append(human)
	pieces.append(human.sprite)
	var body := _solid(_ellipse(at+Vector2(0,-5),Vector2(22,14)))
	interactables[id] = {"name":name_text,"at":at,"anchor":human,"body":body,"height":human.height}


func _build_plaza() -> void:
	_solid(FLOOR,true)
	_piece("fountain",PLAZA_FOUNTAIN+Vector2(0,25),235)
	_solid(_ellipse(PLAZA_FOUNTAIN,Vector2(139,48)))
	_piece("bakery_stall",Vector2(560,625),205)
	_solid(_ellipse(Vector2(560,604),Vector2(90,28)))
	var counter_at := Vector2(1350,641)
	var counter := _piece("potion_counter",counter_at,158)
	# Match the planter's diagonal without tilting the counter's upright posts.
	var counter_alignment := Transform2D(Vector2(1,0.14),Vector2.DOWN,Vector2.ZERO)
	var counter_sprite := counter.get_child(0) as Sprite2D
	counter_sprite.transform = counter_alignment * counter_sprite.transform
	var counter_footprint := _ellipse(Vector2(0,-17),Vector2(112,25))
	for index in counter_footprint.size():
		counter_footprint[index] = counter_at + counter_alignment * counter_footprint[index]
	_solid(counter_footprint)
	_resident("baker","Pippa · Baker","cat_baker",Vector2(485,694))
	_resident("grocer","Moss · Orchard keeper","dog_grocer",Vector2(1430,707))
	_resident("elder","Elder Mallow","cat_elder",Vector2(660,850),104)
	_stroller("bookseller","Sage · Bookseller","cat_bookseller",[Vector2(1200,752),Vector2(1136,848),Vector2(1200,816)],108)
	_stroller("courier","Pip · Courier","dog_courier",[Vector2(1360,848),Vector2(1456,816),Vector2(1488,912)],108)
	_stroller("linn","Linn · Bookbinder","cat_bookseller",[Vector2(432,784),Vector2(528,720),Vector2(656,720)],101,Color("efd1ef"))
	_stroller("tansy","Tansy · Bakery runner","cat_baker",[Vector2(816,816),Vector2(912,880),Vector2(816,944)],95,Color("e0ebc5"))
	_stroller("rowan","Rowan · Orchard keeper","dog_grocer",[Vector2(1584,752),Vector2(1456,720),Vector2(1520,848)],112,Color("ead2aa"))
	_stroller("fennel","Fennel · Apprentice courier","dog_courier",[Vector2(976,944),Vector2(1040,880),Vector2(1136,944)],86,Color("c8e5ef"))
	_human_resident("rhea","Rhea · Wayfarer","human_wayfarer",Vector2(1085,980),"nw")
	_human_resident("alden","Captain Alden · Town Warden","human_warden",Vector2(1185,575),"sw")
	_human_resident("iris","Iris · Apothecary","human_herbalist",counter_at + counter_alignment * Vector2(-32,-50),"se")
	interactables.iris.anchor.tracks_player = false
	interactables.iris.approach = counter_at + counter_alignment * Vector2(0,36)
	interactables.iris.at = interactables.iris.approach
	_human_resident("tomas","Nico · Smith's apprentice","human_smith",Vector2(740,760),"se")
	_piece("bench",Vector2(590,829),80)
	_solid(_ellipse(Vector2(590,815),Vector2(57,17)))
	_piece("postbox",Vector2(1430,785),108)
	var post_body := _solid(_ellipse(Vector2(1430,777),Vector2(19,13)))
	interactables["postbox"] = {"name":"Postbox","at":Vector2(1430,785),"height":108,"body":post_body}
	var board_at := Vector2(1020,476)
	var board := _piece("notice_board",board_at,142)
	var board_sprite := board.get_child(0) as Sprite2D
	board_sprite.flip_h = true
	board.draw.connect(func():
		for foot in [Vector2(-43,-20),Vector2(39,-2)]:
			board.draw_set_transform(foot,0.22,Vector2(1.0,0.36))
			board.draw_circle(Vector2.ZERO,16,Color(0.10,0.08,0.07,0.19),true,-1.0,true)
			board.draw_circle(Vector2.ZERO,11,Color(0.10,0.08,0.07,0.17),true,-1.0,true)
	)
	var board_footprint := _ellipse(Vector2.ZERO,Vector2(57,13))
	for index in board_footprint.size():
		board_footprint[index] = board_at + Vector2(0,-10) + board_footprint[index].rotated(0.22)
	var board_body := _solid(board_footprint)
	var reading_spot := board_at + Vector2(0,45)
	interactables.quest_board = {"name":"Quest board","at":reading_spot,"approach":reading_spot,"anchor":board,"height":142,"body":board_body,"range":94.0}
	_piece("street_lamp",Vector2(365,715),235)
	_piece("elm_tree",Vector2(90,940),480)
	_piece("willow_tree",Vector2(1930,960),500)
	_piece("flower_planter",Vector2(1240,1020),78)
	_solid(_ellipse(Vector2(1240,1007),Vector2(52,16)))
	for item in [["warden","Bram · Warden",Vector2(1150,850)],["guard_west","Oak · Warden",Vector2(760,545)],["guard_east","Fern · Warden",Vector2(1300,910)]]:
		var warden = _actor(false,item[2])
		warden.resident_id = item[0]
		if WARDEN_FABRIC.has(item[0]):
			var uniform: ShaderMaterial = warden.sprite.material.duplicate()
			uniform.set_shader_parameter("blue_fabric", WARDEN_FABRIC[item[0]])
			warden.sprite.material = uniform
		warden.patrol_wait = 1.0+dogs.size()*1.7
		if item[0] == "guard_west":
			warden.patrol = PackedVector2Array([Vector2(760,545),Vector2(870,545),Vector2(820,590)])
		dogs.append(warden)
		interactables[item[0]] = {"name":item[1],"at":warden.position,"anchor":warden,"height":warden.sprite.display_height}
	# Animated water highlights are drawn over the painted water, using native 2D.
	ripples = FountainFX.new()
	ripples.hub = self
	ripples.position = Vector2(970,700)
	world.add_child(ripples)


func _update_square_crowd() -> void:
	var hour := fposmod((clock + 1.0) * 6.0, 24.0)
	for id in CROWD_HOURS:
		var hours: Vector2 = CROWD_HOURS[id]
		var resident = interactables[id].anchor
		var present := hour >= hours.x and hour < hours.y
		if resident.in_square and dialogue_left > 0 and conversation_actor == id:
			present = true
		if resident.in_square != present:
			resident.in_square = present
			resident.visible = present
			if not present and nearest == id:
				nearest = ""


func _update_warden_routines(placing := false) -> void:
	var shift := mini(int(fposmod(clock, 4.0)), 2)
	if shift != 0:
		heard_gate_briefing = -1
	if zone != "town":
		return
	for id in WARDEN_POSTS:
		var warden = interactables[id].anchor
		var goal: Vector2 = WARDEN_POSTS[id][shift]
		if warden.routine_goal != goal:
			warden.routine_goal = goal
			warden.routine_repath = 0.0
			warden.route.clear()
		if placing:
			warden.position = goal
			interactables[id].at = goal
			warden.reset_physics_interpolation()
	if not placing and shift == 0 and not transitioning and not shopping and not title_active:
		_try_gate_briefing()


func _try_gate_briefing() -> void:
	var progress := int(state.rewarded)
	if dialogue_left > 0 or heard_gate_briefing == progress:
		return
	var bram = interactables.warden.anchor
	var fern = interactables.guard_east.anchor
	if bram.position.distance_to(bram.routine_goal) >= 16 or fern.position.distance_to(fern.routine_goal) >= 16:
		return
	var midpoint: Vector2 = (bram.position + fern.position) * 0.5
	if Actor.ground_vector(midpoint - player.position).length() > 260 or not clear_line(player.position, midpoint):
		return
	heard_gate_briefing = progress
	bram.facing = Actor.ground_vector(fern.position - bram.position).normalized()
	fern.facing = -bram.facing
	var lines := "Bram: The traveller brought back the badges. The trail is safer now.\nFern: Good. I'll tell the early traders they can head out together."
	if not state.rewarded:
		lines = "Bram: Bandits were spotted past Riverbend. Keep the early traders close.\nFern: I'll ask them to wait here until they have company."
	_say("Overheard at the southeast gate", lines)


func _furniture(id: String, at: Vector2, height: float) -> Node2D:
	var anchor := Node2D.new()
	anchor.name = id
	anchor.position = at
	world.add_child(anchor)
	var sprite := Sprite2D.new()
	sprite.texture = load(ROOT+"assets/bakery/"+id+".tres")
	sprite.centered = false
	sprite.offset = Vector2(-sprite.texture.get_width()/2.0,-sprite.texture.get_height())
	sprite.scale = Vector2.ONE*height/sprite.texture.get_height()
	anchor.add_child(sprite)
	pieces.append(sprite)
	return anchor


func _build_bakery() -> void:
	bakery_room = Bakery.new()
	bakery_room.hub = self
	bakery_room.z_index = -10
	zone_root.add_child(bakery_room)
	_solid(FLOOR,true)
	_furniture("bakery_shelf",Bakery.iso(.9,2.2),230)
	_solid(_ellipse(Bakery.iso(.9,2.2)+Vector2(0,-15),Vector2(88,31)))
	_furniture("bakery_oven",Bakery.iso(6.0,.9),205)
	_solid(PackedVector2Array([Vector2(1264,454),Vector2(1361,512),Vector2(1454,478),Vector2(1367,418)]))
	var vendor_at := Bakery.iso(4.3,1.55)
	var vendor := _animated_resident("shop_vendor","cat_baker",vendor_at,118)
	vendor.face_towards(Bakery.iso(4.5,4.2))
	var body := _solid(_ellipse(vendor_at,Vector2(20,12)))
	interactables["shop_vendor"] = {"name":"Clover · Bakery keeper","at":Bakery.iso(4.5,4.2),"anchor":vendor,"body":body,"height":vendor.height}
	_furniture("bakery_counter",Bakery.iso(4.6,3.25),186)
	_solid(PackedVector2Array([Vector2(939,464),Vector2(1155,551),Vector2(1204,504),Vector2(992,414)]))
	_furniture("bakery_table",Bakery.iso(2.5,5.8),150)
	_solid(_ellipse(Bakery.iso(2.5,5.8)+Vector2(0,-12),Vector2(94,37)))
	trail_effects = Node2D.new()
	trail_effects.z_index = 2
	zone_root.add_child(trail_effects)
	trail_effects.draw.connect(bakery_room.draw_air.bind(trail_effects))


func shop_stock() -> Array:
	return POTIONS if zone == "town" else GOODS


func open_shop() -> void:
	var apothecary := zone == "town"
	shopping = true
	player.stop_motion()
	interactables["iris" if apothecary else "shop_vendor"].anchor.greet()
	dialogue_left = 0
	talk_panel.hide()
	prompt.hide()
	ui.configure_shop(apothecary)
	ui.merchant.show()
	ui.refresh_shop("Take a bottle for the road. Use it from your satchel." if apothecary else "Welcome in! Everything was baked this morning.")


func close_shop() -> void:
	shopping = false
	ui.merchant.hide()
	ui.forge_view.hide()
	audio.play_event("ui_open",player.position,-12,.80)


func close_inn() -> void:
	ui.inn_dialog.hide()
	shopping = false
	inn_bed = ""


func buy(index: int) -> bool:
	var stock := shop_stock()
	if not shopping or not ui.merchant.visible or zone not in ["town","bakery"] or index<0 or index>=stock.size():
		return false
	var product: Dictionary = stock[index]
	if coins<int(product["price"]):
		audio.play_event("ui_error",player.position,-10)
		ui.refresh_shop("A little short of coins for that one. Try something smaller.")
		return false
	if not state.add_item(product.id):
		ui.refresh_shop("Your satchel already holds plenty of that item.")
		return false
	coins -= int(product["price"])
	audio.play_event("ui_confirm",player.position,-8)
	ui.refresh_shop("%s tucked into your satchel. Thank you!" % product["name"])
	_update_hud()
	queue_autosave()
	return true


func open_forge() -> void:
	shopping = true
	player.stop_motion()
	dialogue_left = 0
	talk_panel.hide()
	prompt.hide()
	interactables.forge_smith.anchor.greet()
	ui.forge_view.show()
	ui.forge_view.refresh("Welcome to Emberforge. A good tool deserves a steady hand.")

func buy_forge(id: String) -> bool:
	if zone!="forge" or not shopping:
		return false
	if not state.buy_equipment(id):
		ui.forge_view.refresh("That piece is already yours, or you need a few more coins.")
		audio.play_event("ui_error",player.position,-10)
		return false
	ui.forge_view.refresh(state.definitions[id].name+" packed safely. I opens your equipment.")
	audio.play_event("ui_confirm",player.position,-8)
	queue_autosave()
	_update_hud()
	return true

func smith_quest_action() -> bool:
	if zone!="forge" or not shopping:
		return false
	if not state.smith_accepted:
		state.accept_smith_quest()
		ui.forge_view.refresh("Rook took my favourite tools. Find his southeast clearing in Briarwood, and bring them home.")
	elif state.claim_smith_reward():
		ui.forge_view.refresh("My tools! Here is your Embersteel sword and twelve coins. Open I to equip your new blade.")
		audio.play_event("victory",player.position,-5)
	else:
		return false
	queue_autosave()
	_update_hud()
	return true

func equip_item(id: String, destination: String) -> bool:
	if not backpack_open or player.swing>0 or not state.equip_item(id,destination):
		return false
	player.skill_cooldown = minf(player.skill_cooldown,float(state.stats().recharge))
	ui.show_notice(state.definitions[id].name+" equipped")
	queue_autosave()
	_update_hud()
	return true

func unequip_item(slot: String) -> bool:
	if not backpack_open or player.swing>0 or not state.unequip_item(slot):
		return false
	queue_autosave()
	_update_hud()
	return true

func queue_autosave() -> void:
	if autosave_enabled and not title_active:
		autosave_queued = true
		autosave_delay = .7

func return_to_title() -> void:
	if turn_battles.busy: return
	if get_parent().has_method("return_to_title"):
		get_parent().return_to_title.call_deferred()
	elif not transitioning and player.active:
		if saves.write_document(make_save_document(),save_path+".auto"):
			get_tree().change_scene_to_file(ROOT+"title.tscn")
		else:
			ui.show_notice(saves.last_error)

func toggle_journal(board := false) -> void:
	if transitioning or shopping or title_active or not player.active:
		return
	close_map()
	if backpack_open:
		backpack_open = false
		ui.satchel.hide()
	journal_open = not journal_open
	set_paused(journal_open)
	pause_overlay.hide()
	ui.journal_view.visible = journal_open
	if journal_open:
		player.stop_motion()
		ui.journal_view.open(board)

func close_map() -> void:
	map_open = false
	ui.area_map.hide()

func toggle_map() -> void:
	if transitioning or shopping or title_active or not player.active:
		return
	if map_open:
		close_map()
		set_paused(false)
		return
	backpack_open = false
	journal_open = false
	ui.satchel.hide()
	ui.journal_view.hide()
	map_open = true
	set_paused(true)
	player.stop_motion()
	pause_overlay.hide()
	ui.area_map.show()

func _add_loot(id: String) -> void:
	var key := "loot:"+id
	if interactables.has(key):
		return
	var coords: Array = state.pending_loot[id].position
	var at := Vector2(coords[0],coords[1])
	var drop := Loot.new()
	drop.hub = self
	drop.position = at
	world.add_child(drop)
	interactables[key] = {"name":"Collect badge & stolen tools" if id==GameState.CAPTAIN_ID and not state.tools_recovered else "Collect bandit badge","at":at,"height":18.0,"anchor":drop}


func collect_loot(id: String) -> bool:
	var key := "loot:"+id
	if paused or transitioning or zone!="wilds" or not player.active or not interactables.has(key):
		return false
	if Actor.ground_vector(interactables[key].at-player.position).length()>150 or not clear_line(player.position,interactables[key].at):
		return false
	if not state.collect_loot(id):
		return false
	interactables[key].anchor.queue_free()
	interactables.erase(key)
	nearest = ""
	audio.play_event("coin",player.position,-9)
	ui.show_notice("Tomas's stolen tools recovered!" if id==GameState.CAPTAIN_ID else "Bandit badge collected  ·  %d in your satchel" % state.count("bandit_badge"))
	_update_hud()
	queue_autosave()
	return true


func toggle_backpack() -> void:
	if transitioning or shopping or title_active or not player.active:
		return
	close_map()
	if journal_open:
		journal_open = false
		ui.journal_view.hide()
	backpack_open = not backpack_open
	set_paused(backpack_open)
	if backpack_open:
		player.stop_motion()
		pause_overlay.hide()
	ui.satchel.visible = backpack_open
	if backpack_open:
		ui.satchel.open()


func use_item(id: String) -> bool:
	if turn_based_enabled: return turn_battles.use_field_item(id)
	if transitioning or shopping or (paused and not backpack_open) or not player.active or player.swing>0 or not state.definitions.has(id) or state.count(id)<=0:
		return false
	var item: Dictionary = state.definitions[id]
	if item.get("kind")!="food":
		return false
	var refresh: bool = bool(item.get("refresh_skill",false)) and player.skill_cooldown>0
	if player.health>=player.maximum_health and not refresh:
		ui.show_notice("You are already rested. Save that for the trail.")
		return false
	if not state.remove_item(id):
		return false
	player.health = mini(player.maximum_health,player.health+int(item.heal)*GameState.Hearts.UNITS_PER_HEART)
	if refresh:
		player.skill_cooldown = 0
	ui.show_notice("%s  ·  %s / %s hearts" % [item.name,GameState.Hearts.amount(player.health),GameState.Hearts.amount(player.maximum_health)])
	audio.play_event("ui_confirm",player.position,-8)
	ui.refresh_satchel()
	_update_hud()
	queue_autosave()
	return true


func toggle_charm() -> void:
	if not backpack_open:
		return
	if state.charm.get_item()!=null:
		state.unequip_charm()
	else:
		state.equip_charm()
	ui.refresh_satchel()
	_update_hud()


func make_save_document() -> Dictionary:
	var document := {"format":"project_kingdom","version":SaveStore.VERSION,"state":state.snapshot(),
		"player":{"zone":zone,"position":[player.position.x,player.position.y],"health":player.health,
		"facing":[player.facing.x,player.facing.y],"skill_cooldown":player.skill_cooldown,"combat":player.combat_snapshot()}}
	if zone=="mill_garden": document.player.mill_garden_layout = Mill.GARDEN_LAYOUT
	if zone=="mill_room": document.player.mill_room_layout = Mill.ROOM_LAYOUT
	return document


func save_game(automatic := false) -> bool:
	if turn_battles.busy: return false
	if transitioning or not player.active or player.swing>0 or player.windup>0 or player.roll_left>0 or player.guarding or player.guard_break>0 or player.charging or player.parry_left>0 or player.cast_left>0:
		ui.show_notice("Finish your action before saving.")
		return false
	var result := saves.write_document(make_save_document(),save_path+".auto" if automatic else save_path)
	ui.show_notice(("Journey autosaved" if automatic else "Journey saved  ·  F9 to continue") if result else saves.last_error)
	ui.refresh_save_controls()
	return result


func load_game() -> bool:
	if turn_battles.busy: return false
	if transitioning:
		return false
	var document := saves.latest_document(save_path)
	if document.is_empty():
		ui.show_notice(saves.last_error)
		return false
	backpack_open = false
	journal_open = false
	close_map()
	autosave_queued = false
	ui.satchel.hide()
	ui.journal_view.hide()
	set_paused(false)
	state.restore(document.state,int(document.player.health))
	_load_zone(document.player.zone,"start")
	player.set_appearance(state.appearance)
	var coords: Array = document.player.position
	var at := Vector2(coords[0],coords[1])
	if zone=="mill_garden" and not document.player.has("mill_garden_layout"):
		# The first mill garden was 2400x1600. Preserve old saved positions in
		# the compact layout before checking newly enlarged building collision.
		at *= Vector2(Mill.GARDEN_SIZE)/Vector2(2400,1600)
	if zone=="mill_room" and not document.player.has("mill_room_layout"):
		at *= Vector2(Mill.ROOM_SIZE)/Vector2(1920,1080)
	if zone==Moonlight.FOREST and Moonlight.CASTLE_BOUNDS.grow(15).has_point(at):
		at = Moonlight.arrival(Moonlight.FOREST,Moonlight.CISTERN)
	if not is_walkable(at,14):
		# An NPC may now occupy the saved spot, or geometry may have changed.
		var cell := _nav_cell(at)
		at = navigation.get_point_position(cell) if cell.x>=0 else Map.arrival(zone,"start")
	player.position = at
	player.facing = Vector2(document.player.facing[0],document.player.facing[1]).normalized()
	player.sprite.tick(0,0,player.facing)
	player.skill_cooldown = float(document.player.skill_cooldown)
	player.restore_combat(document.player.get("combat",{}))
	player.grace = .75
	player.reset_physics_interpolation()
	camera.reset_smoothing()
	camera.force_update_scroll()
	party_followers.reset_following()
	clock_target = -1
	dialogue_left = 0
	talk_panel.hide()
	_update_lighting()
	_update_hud()
	ui.show_notice("Journey restored from the backup save." if saves.used_backup else "Welcome back  ·  Your journey has been restored.")
	return true


func is_walkable(point: Vector2, padding := 20.0) -> bool:
	if not Geometry2D.is_point_in_polygon(point,FLOOR):
		return false
	for polygon in [FLOOR]+blockers:
		if polygon!=FLOOR and Geometry2D.is_point_in_polygon(point,polygon):
			return false
		for i in polygon.size():
			if point.distance_to(Geometry2D.get_closest_point_to_segment(point,polygon[i],polygon[(i+1)%polygon.size()]))<padding:
				return false
	return true


func _build_navigation() -> void:
	var cell_size := 8.0 if zone=="mill_loft" else (16.0 if zone in ["mill_garden","mill_room"] + Lighthouse.ZONES else 32.0)
	var grid_size := Vector2i(ceili(world_size.x/cell_size),ceili(world_size.y/cell_size))
	navigation.region = Rect2i(Vector2i.ZERO,grid_size)
	navigation.cell_size = Vector2.ONE*cell_size
	navigation.offset = Vector2.ONE*cell_size*.5
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	if zone in ["wilds","district"]:
		Map.Wilds.build_navigation(self)
		return
	for x in grid_size.x:
		for y in grid_size.y:
			var cell := Vector2i(x,y)
			navigation.set_point_solid(cell,not is_walkable(navigation.get_point_position(cell),18.0 if zone=="mill_loft" else 20.0))


func _nav_cell(point: Vector2) -> Vector2i:
	var center := Vector2i((point-navigation.offset)/navigation.cell_size)
	var best := Vector2i(-1,-1)
	var best_distance := INF
	for x in range(maxi(0,center.x-5),mini(navigation.region.size.x,center.x+6)):
		for y in range(maxi(0,center.y-5),mini(navigation.region.size.y,center.y+6)):
			var cell := Vector2i(x,y)
			if not navigation.is_point_solid(cell):
				var distance := navigation.get_point_position(cell).distance_squared_to(point)
				if distance<best_distance:
					best_distance = distance
					best = cell
	return best


func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var start := _nav_cell(from)
	var end := _nav_cell(to)
	if start.x<0 or end.x<0:
		return PackedVector2Array()
	var path := navigation.get_point_path(start,end)
	if not path.is_empty() and clear_line(from,navigation.get_point_position(start)):
		return path
	# Padding can leave tiny disconnected pockets next to solid NPCs/props. The
	# geometrically closest free cell may belong to one of those pockets. Try
	# nearby joins, preserving physical clearance from the actor's actual feet.
	var starts := _nearby_nav_cells(from)
	var ends := _nearby_nav_cells(to)
	for alternative_start in starts:
		var join := navigation.get_point_position(alternative_start)
		if not _can_join_navigation(from,join):
			continue
		for alternative_end in ends:
			path = navigation.get_point_path(alternative_start,alternative_end)
			if not path.is_empty():
				return path
	return PackedVector2Array()


func _nearby_nav_cells(point: Vector2) -> Array[Vector2i]:
	var center := Vector2i((point-navigation.offset)/navigation.cell_size)
	var cells: Array[Vector2i] = []
	for x in range(maxi(0,center.x-3),mini(navigation.region.size.x,center.x+4)):
		for y in range(maxi(0,center.y-3),mini(navigation.region.size.y,center.y+4)):
			var cell := Vector2i(x,y)
			if not navigation.is_point_solid(cell):
				cells.append(cell)
	cells.sort_custom(func(a: Vector2i,b: Vector2i): return navigation.get_point_position(a).distance_squared_to(point)<navigation.get_point_position(b).distance_squared_to(point))
	return cells.slice(0,12)


func _can_join_navigation(from: Vector2, to: Vector2) -> bool:
	if not clear_line(from,to):
		return false
	var steps := maxi(1,int(ceilf(from.distance_to(to)/8.0)))
	for i in range(steps+1):
		if not is_walkable(from.lerp(to,float(i)/steps),14):
			return false
	return true


func clear_line(from: Vector2, to: Vector2, exclude: Array[RID] = []) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(from,to,1,exclude)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _physics_process(_delta: float) -> void:
	if paused or shopping or transitioning or not is_instance_valid(player) or not player.active:
		return
	near_exit = ""
	if travel_cooldown<=0:
		for id in exits:
			var offset: Vector2 = exits[id]["at"]-player.position
			var automatic: bool = exits[id].get("automatic",true)
			if Actor.ground_vector(offset).length()<(130 if automatic else 80):
				near_exit = id
				if offset.length()<33 and automatic:
					request_travel(id)
					return
	nearest = ""
	var distance := 150.0
	for id in interactables:
		if combat_active and id=="warden":
			continue
		var item: Dictionary = interactables[id]
		if item.has("anchor") and (zone == "town" or item.anchor is CharacterBody2D):
			if not item.anchor.visible:
				continue
			item["at"] = item.get("approach", item.anchor.position)
		var candidate: float = Actor.ground_vector(item["at"]-player.position).length()
		var quest_target: bool = zone=="town" and quest_stage<5 and id==QUEST_TARGETS[quest_stage]
		if candidate<float(item.get("range",150.0)) and (candidate<distance or quest_target):
			var excluded: Array[RID] = []
			if item.has("body"):
				excluded.append(item["body"].get_rid())
			if clear_line(player.position,item["at"],excluded):
				distance = candidate
				nearest = id
				if quest_target:
					break


func interact(id := "") -> void:
	if paused or transitioning:
		return
	if id.is_empty() and near_exit!="":
		request_travel(near_exit)
		return
	if id.is_empty():
		id = nearest
	if id.is_empty():
		return
	if id.begins_with("loot:"):
		collect_loot(id.trim_prefix("loot:"))
		return
	if not interactables.has(id) or (interactables[id].has("anchor") and not interactables[id].anchor.visible):
		return
	if id.begins_with("explore:"):
		exploration_rewards.use(id.trim_prefix("explore:"))
		return
	audio.play_event("ui_open",player.position,-12)
	if zone == "town" and id == "quest_board":
		toggle_journal(true)
		return
	if zone=="town" and id=="elder" and state.can_claim_moonlight():
		if state.claim_moonlight_reward():
			_say("Elder Mallow","You brought the moonlit relic home. Those roots remember our oldest promises. Take this Moonroot charm and 30 coins for the journey.")
			queue_autosave()
			_update_hud()
		return
	if zone in Moonlight.ZONES and id.begins_with("moon_"):
		moonlight_area.use(id)
		return
	if zone in Lighthouse.ZONES:
		interact_lighthouse(id)
		return
	if zone == "town" and id == "iris":
		open_shop()
		return
	if interactables[id].has("anchor") and interactables[id]["anchor"].has_method("greet"):
		interactables[id]["anchor"].greet()
	var lines := {
		"baker":"The oven's warm and the square is waking up. Good to see you!",
		"linn":"I'm taking Sage's order book back to the bindery. That old spine has seen a few winters.",
		"tansy":"The second batch is still warm. I'm taking a basket to the gardeners before they finish up.",
		"rowan":"The south orchard got rain last night. The apples should be good this year.",
		"fennel":"Pip says a good courier learns the quiet streets first. I'm trying the long way around today.",
		"elder":"A quiet bench, a warm breeze. A fine place to spend the morning.",
		"grocer":"Fresh apples from the valley. Even the wardens stop by for a bite.",
		"courier":"One square, a hundred stories. That's what I love about my rounds.",
		"bookseller":"This town was built around its spring. Some say the water remembers every wish.",
		"postbox":"A sturdy red postbox. Today's collection hasn't gone yet.",
		"rhea":"I've just come back from Mosswood. Take the southeast gate and follow the trail past the meadow. The river is worth the walk.",
		"alden":"Small paws or long strides, everyone is welcome here. Bram and I keep the square peaceful. Enjoy your visit.",
		"tomas":"Tomas is working inside Emberforge in Northgate's Market Lane. Take the northern passage, then follow the road toward the shops. Look for the Emberforge doorway. He has equipment to sell, and a job for a brave traveller."
	}
	if zone=="bakery":
		if id=="shop_vendor":
			open_shop()
		return
	if zone=="forge":
		if id=="forge_smith":
			open_forge()
		return
	if zone=="district":
		if id.begins_with("north_place_"):
			district_places[id] = true
		_say(interactables[id]["name"],interactables[id]["text"])
		_update_hud()
		return
	if zone=="mill_loft" and Map.Inn.BEDS.has(id):
		bakery_room.open_bed(id)
		return
	if zone=="mill_room" and id=="mill_keeper":
		var speaker: String = interactables[id].name
		if state.stoneback_stage == GameState.StonebackStage.AVAILABLE:
			if conversation_actor == id and dialogue_left > 0 and state.accept_stoneback_quest():
				queue_autosave()
				_say(speaker,"Thank you, friend. Find Ivykeep Ruins on your Greenshire map. Open Stoneback's chest once you've won.")
			else:
				_say(speaker,"The kettle is on, friend. Stoneback guards the old wayfarer's seal at Ivykeep Ruins. Bring it back from his chest and I'll pay you %d coins. Press E again to accept." % GameState.STONEBACK_REWARD)
				conversation_actor = id
				dialogue_left = 15.0
		elif state.claim_stoneback_reward():
			queue_autosave()
			audio.play_event("victory",player.position,-5)
			_say(speaker,"You brought back the Ivykeep Seal! This used to hang by our door to welcome travellers. Here are your %d coins. Stay by the fire as long as you like." % GameState.STONEBACK_REWARD)
		elif state.stoneback_stage == GameState.StonebackStage.ACCEPTED:
			_say(speaker,"Look for Ivykeep Ruins on your Greenshire map. Stoneback's chest holds the seal. Mind that shield of his.")
		else:
			_say(speaker,interactables[id].text)
		return
	if zone in ["mill_garden","mill_room","mill_loft"]:
		_say(interactables[id].name,interactables[id].text)
		return
	if zone!="town":
		var landmark: Dictionary = interactables[id]
		discoveries[id] = true
		_say(landmark["name"],landmark["memory"])
		_update_hud()
		return
	if id in ["warden","guard_west","guard_east"]:
		if id=="warden":
			if not state.accepted:
				state.accept_quest()
				queue_autosave()
				_say("Bram · Town warden","A few bandits are troubling Briarwood. Recover three of their badges and bring them to me: ten coins and a warden's charm are yours. Take the southeast gate, cross Riverbend, then follow the path beyond the bridge.")
			elif state.claim_reward():
				queue_autosave()
				audio.play_event("victory",player.position,-5)
				_say("Bram · Town warden","Three badges, just as promised! Here are ten coins and a warden's charm. Open your satchel with I and equip it for an extra heart. Clover sells healing food inside the blue-awning bakery.")
			else:
				var reply: String = "I'll make sure Fern and the early traders hear what you did. You earned a rest." if state.rewarded else state.quest_text()
				_say("Bram · Town warden",reply)
			conversation_actor = id
			_update_hud()
			return
		var greeting := "Safe travels, friend. The southeast gate leads into Mosswood. Follow the path to the river."
		if id == "guard_east":
			greeting = "Bram told me about the badges you brought back. The traders are grateful, and so am I." if state.rewarded else "I'm keeping watch for traders coming from Riverbend. Bram has the latest word on the bandits."
		_say(interactables[id]["name"],greeting)
		conversation_actor = id
		return
	var text: String = lines.get(id,"")
	if quest_stage<5 and id==QUEST_TARGETS[quest_stage]:
		text = [
			"Could you take this warm loaf to Elder Mallow? She's waiting by the bench. Bread collected!",
			"What a lovely surprise! Thank you. Moss has a fruit basket for Pip; could you help him next?",
			"Here's Pip's basket. You'll find the little courier near the red postbox. Fruit collected!",
			"My lunch! You're a lifesaver. Would you post this last letter for me? Letter collected!",
			"The letter slips into the box. Morning rounds complete! Everyone sends their thanks."
		][quest_stage]
		quest_stage += 1
		queue_autosave()
	_update_hud()
	_say(interactables[id]["name"],text)
	conversation_actor = id


func interact_lighthouse(id: String) -> void:
	var stages := GameState.LighthouseStage
	var speaker: String = interactables[id].name
	var reply := ""
	match id:
		Lighthouse.KEEPER_ID:
			if state.advance_lighthouse_quest(stages.ACCEPTED):
				reply = "You came about the notice! I cleaned the lens, but the old drive is stuck. Take the stairs and pull the brass lever beneath the lens. Come back and tell me when it catches."
			elif state.advance_lighthouse_quest(stages.RESTORED):
				reply = "Look at that light! The boats have a bearing again. Here are your %d coins, and my thanks." % GameState.LIGHTHOUSE_REWARD
				audio.play_event("victory",player.position,-5)
			elif state.lighthouse_stage==stages.AVAILABLE:
				reply = "The lamp has gone out. I put a notice on the board in Garden Square. Take the job there if you have time to help."
			elif state.lighthouse_stage==stages.BRIEFED:
				reply = "Upstairs, pull the brass lever beneath the lens."
			else:
				reply = "Even on a moonless night, the boats can find their way home now."
		Lighthouse.BEACON_ID:
			if state.advance_lighthouse_quest(stages.BRIEFED):
				audio.play_event("victory",player.position,-5)
				_update_lighting()
				reply = "The gears turn, and gold light fills the glass. Tell Iona the beacon is working."
			elif state.lighthouse_stage>=stages.RESTORED:
				reply = "The lens turns steadily. Its light reaches far out to sea."
			else:
				reply = "The mechanism is still. Speak to Iona downstairs before working the controls."
		_:
			reply = "Waves break on the pale rocks below. From here you can watch boats come in along the coast."
	_say(speaker,reply)
	queue_autosave()
	_update_hud()


func lighthouse_quest_target() -> Dictionary:
	if state.tracked_quest!=GameState.LIGHTHOUSE_QUEST:
		return {}
	var stages := GameState.LighthouseStage
	var stage: int = state.lighthouse_stage
	if stage==stages.COMPLETE:
		return {}
	if zone=="town" and stage==stages.AVAILABLE:
		return interactables.quest_board
	if stage==stages.AVAILABLE:
		return {}
	if zone==Lighthouse.KEEPER and stage!=stages.BRIEFED:
		return interactables[Lighthouse.KEEPER_ID]
	if zone==Lighthouse.LANTERN and stage==stages.BRIEFED:
		return interactables[Lighthouse.BEACON_ID]
	var exit_id: String = {
		"town":"southwest",
		Lighthouse.COAST:Lighthouse.KEEPER,
		Lighthouse.KEEPER:Lighthouse.LANTERN,
		Lighthouse.LANTERN:Lighthouse.KEEPER
	}.get(zone,"")
	return {"at":exits[exit_id].at,"height":40.0} if exits.has(exit_id) else {}


func start_challenge() -> void:
	if not peaceful_mode:
		return
	# Kept as a compatibility guard: conversations can never start combat.
	combat_active = false
	for dog in dogs:
		dog.enemy = false
		dog.windup = 0
		dog.swing = 0


func actor_yielded(actor_node) -> void:
	if zone in Moonlight.ZONES:
		moonlight_area.yielded(actor_node)
		return
	if zone!="wilds":
		return
	if actor_node==player:
		transitioning = true
		_recover_in_forest.call_deferred()
		return
	var returning: bool = actor_node.get_meta("returning_patrol",false)
	if returning:
		if not state.record_patrol_defeat(actor_node.resident_id): return
	else:
		if not state.record_defeat(actor_node.resident_id,actor_node.position): return
		_add_loot(actor_node.resident_id)
		audio.play_event("coin",actor_node.position,-12)
	var fade: Tween = actor_node.create_tween()
	fade.tween_property(actor_node.sprite,"modulate:a",0.0,.35)
	combat_active = dogs.any(func(dog): return dog.active)
	if not combat_active:
		audio.play_event("victory",player.position,-5)
		_say("The forest is quiet", "This patrol has fled. Explore the clearings or take the western trail home. Another patrol will arrive on your next visit; your quest rewards and progress are kept.")
	_update_hud()
	queue_autosave()


func _recover_in_forest() -> void:
	var fade := create_tween()
	fade.tween_property(ui.fade,"modulate:a",1.0,.3)
	await fade.finished
	forest_recoveries += 1
	state.TurnParty.rest(state)
	_load_zone("wilds","river")
	await get_tree().physics_frame
	_say("A moment to catch your breath", "You return to the sheltered western trail with full health. Defeated bandits stay defeated, and your coins are safe. Try drawing one pack away from the others.")
	fade = create_tween()
	fade.tween_property(ui.fade,"modulate:a",0.0,.3)
	await fade.finished
	transitioning = false


func advance_time() -> void:
	clock_target = floorf(clock)+1.0


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	if autosave_queued and not title_active and not turn_battles.busy:
		autosave_delay -= delta
		var safe := peaceful_mode or not dogs.any(func(dog): return dog.active and dog.alerted and dog.position.distance_to(player.position)<500)
		if autosave_delay<=0 and safe and not transitioning and player.active and player.swing<=0 and not player.charging and player.parry_left<=0 and player.cast_left<=0 and player.roll_left<=0 and not player.guarding and player.guard_break<=0:
			autosave_queued = false
			save_game(true)
	if not paused and not resting:
		elapsed += delta
		travel_cooldown = maxf(0,travel_cooldown-delta)
		if clock_target>=0 and inn_bed.is_empty():
			clock = move_toward(clock,clock_target,delta/2.0)
			if is_equal_approx(clock,clock_target):
				clock = fposmod(clock,4.0)
				clock_target = -1.0
		elif auto_clock and inn_bed.is_empty():
			clock = fposmod(clock+delta*4.0/CYCLE_SECONDS,4.0)
		dialogue_left = maxf(0,dialogue_left-delta)
		_update_warden_routines()
		if zone == "town":
			_update_square_crowd()
		talk_panel.visible = dialogue_left>0
		if is_instance_valid(ripples):
			ripples.queue_redraw()
		if is_instance_valid(trail_effects):
			trail_effects.queue_redraw()
		_update_lighting()
		_update_prompt()
	hud_timer += delta
	if hud_timer>=0.25:
		hud_timer = 0
		_update_hud()


func _blend_phase_backgrounds(base: int, next: int, weight: float) -> void:
	for i in backgrounds.size():
		backgrounds[i].visible = i==base or (i==next and weight>0)
		backgrounds[i].modulate.a = weight if i==next else 1.0
		backgrounds[i].z_index = -9 if i==next else -10


func _update_lighting() -> void:
	if is_instance_valid(night_fireflies):
		night_fireflies.night_weight = Mill.night_weight(clock)
	var base := int(floorf(clock))%4
	var next := (base+1)%4
	var weight := smoothstep(0.35,1.0,fposmod(clock,1.0))
	actor_tint = TINTS[base].lerp(TINTS[next],weight)
	if zone=="town":
		_blend_phase_backgrounds(base,next,weight)
	elif zone in ["bakery","forge"]:
		actor_tint = Color("fff1db").lerp(Color("c7b99e"),clampf(1.0-actor_tint.g,0,1)*.6)
		if is_instance_valid(bakery_room):
			bakery_room.queue_redraw()
	elif zone in ["mill_garden","mill_room","mill_loft"]:
		if zone in ["mill_room","mill_loft"]:
			actor_tint = Color("fff1db").lerp(Color("c6c4d2"),Mill.night_weight(clock))
			backgrounds[0].modulate = Color.WHITE
			if is_instance_valid(bakery_room): bakery_room.update_lighting(clock)
		else:
			backgrounds[0].modulate = actor_tint
	elif zone in Moonlight.ZONES:
		if zone==Moonlight.FOREST:
			moonlight_area.update_forest_lighting(clock)
		else:
			actor_tint = Color("e3dcef")
			backgrounds[0].modulate = Color.WHITE
	elif zone in Lighthouse.ZONES:
		var night := Mill.night_weight(clock)
		if zone==Lighthouse.LANTERN:
			_blend_phase_backgrounds(base,next,weight)
			actor_tint = Lighthouse.LANTERN_TINTS[base].lerp(Lighthouse.LANTERN_TINTS[next],weight)
		else:
			backgrounds[1].modulate.a = night
			if zone==Lighthouse.KEEPER:
				actor_tint = Color("fff1db").lerp(Color("c6c4d2"),night)
		if is_instance_valid(lighthouse_glow):
			lighthouse_glow.visible = state.lighthouse_stage>=GameState.LighthouseStage.RESTORED
			var intensity := .88 if zone==Lighthouse.COAST else .62
			lighthouse_glow.modulate.a = intensity*lerpf(.4,1.0,night)*(.96+.04*sin(elapsed*2.3))
	elif zone=="district":
		pass
	elif zone=="wilds":
		backgrounds[0].modulate = Color.WHITE.lerp(actor_tint,.85)
	else:
		var night_weights := [0.16,0.0,0.24,1.0]
		backgrounds[0].modulate = Color.WHITE.lerp(actor_tint,0.20)
		backgrounds[1].modulate.a = lerpf(night_weights[base],night_weights[next],weight)
	for piece in pieces:
		piece.modulate = Color.WHITE if piece.get_meta("mill_room_painting",false) else actor_tint
	for foliage in occluders:
		for actor in [player]+party_followers.followers:
			if is_instance_valid(actor) and actor.position.y<foliage.get_parent().position.y:
				var local_point := foliage.to_local(actor.global_position-Vector2(0,60))
				if foliage.get_rect().has_point(local_point):
					foliage.modulate.a = .34
					break
	if is_instance_valid(ripples):
		ripples.modulate.a = clampf(actor_tint.g,0.4,1.0)
	if is_instance_valid(ui):
		ui.clock_dial.set_phase(clock)


func _build_ui() -> void:
	ui = Hud.new()
	ui.hub = self
	add_child(ui)
	objective = ui.objective
	status_label = ui.status_label
	talk_panel = ui.talk_panel
	talk_name = ui.talk_name
	talk_text = ui.talk_text
	prompt = ui.prompt
	prompt_text = ui.prompt_text
	quest_marker = ui.quest_marker
	pause_overlay = ui.pause_overlay


func _say(speaker: String, text: String) -> void:
	conversation_actor = ""
	talk_name.text = speaker
	talk_text.text = text
	dialogue_left = 7.0
	talk_panel.visible = true


func _update_hud() -> void:
	if is_instance_valid(ui):
		ui.refresh()


func _update_prompt() -> void:
	var dungeon_interaction := zone in Moonlight.ZONES and nearest.begins_with("moon_")
	prompt.visible = (not nearest.is_empty() or not near_exit.is_empty()) and (not combat_active or near_exit!="" or nearest.begins_with("loot:") or dungeon_interaction) and not shopping and not transitioning and not paused
	if prompt.visible:
		var offset_y := -165.0 if dialogue_left>0 else 25.0
		prompt.position = (ui.world_to_ui(player.global_position)+Vector2(-140,offset_y)).clamp(Vector2(15,170),Vector2(1620,940))
		prompt_text.text = "E   "+("Enter bakery" if near_exit=="bakery" else ("Go to "+exits[near_exit].get("sign","the next path") if near_exit!="" else interactables[nearest]["name"]))
		if near_exit.is_empty() and nearest=="mill_keeper":
			if state.stoneback_stage==GameState.StonebackStage.RETURN:
				prompt_text.text = "E   Return the Ivykeep Seal"
			elif state.stoneback_stage==GameState.StonebackStage.AVAILABLE and conversation_actor==nearest and dialogue_left>0:
				prompt_text.text = "E   Accept quest"
	var target: Dictionary = {}
	if state.tracked_quest=="morning_rounds" and zone=="town" and quest_stage<5:
		target = interactables[QUEST_TARGETS[quest_stage]]
	elif state.tracked_quest=="briarwood_patrol" and zone=="town" and (not state.accepted or state.can_claim()):
		target = interactables.warden
	elif state.tracked_quest=="emberforge_tools":
		if zone=="forge" and not state.smith_rewarded:
			target = interactables.forge_smith.duplicate()
			target.at = target.anchor.position
		elif zone=="district" and (not state.smith_accepted or state.can_claim_smith()):
			target = {"at":exits.forge.at,"height":40.0}
	if zone=="mill_room" and (state.stoneback_stage == GameState.StonebackStage.AVAILABLE or state.stoneback_stage == GameState.StonebackStage.RETURN):
		target = interactables.mill_keeper
	if state.tracked_quest==GameState.LIGHTHOUSE_QUEST:
		target = lighthouse_quest_target()
	elif state.tracked_quest==GameState.MoonQuest.ID:
		if zone in Moonlight.ZONES:
			target = moonlight_area.quest_target()
		elif zone=="town" and not GameState.MoonQuest.data(state.moonlight).rewarded:
			if state.can_claim_moonlight(): target = interactables.elder
			elif not GameState.MoonQuest.data(state.moonlight).accepted: target = interactables.quest_board
			else: target = {"at":exits.southwest.at,"height":40.0}
	quest_marker.visible = not target.is_empty() and not transitioning and not paused
	if quest_marker.visible:
		var at: Vector2 = target.anchor.position if target.has("anchor") else target.at
		var point: Vector2 = ui.world_to_ui(at+Vector2(0,-target["height"]-24))
		quest_marker.position = point+Vector2(-14,-18+sin(elapsed*2.3)*5)
		quest_marker.visible = Rect2(20,190,1880,760).has_point(point)


func set_paused(value: bool) -> void:
	paused = value
	audio.set_paused(value)
	pause_overlay.visible = value
	if value:
		controller.clear_state()
		player.charging = false
		player.queued = false
		player.parry_left = 0
		player.set_guard(false)
		player.parry_rearm = maxf(player.parry_rearm,.55)
		prompt.hide()
		quest_marker.hide()
	for actor in [player]+dogs:
		if is_instance_valid(actor):
			actor.sprite.speed_scale = 0.0


func _input(event: InputEvent) -> void:
	if is_instance_valid(turn_battles) and turn_battles.busy: return
	if not is_node_ready():
		return
	if resting:
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(ui) and is_instance_valid(ui.inn_dialog) and ui.inn_dialog.visible:
		if event.is_action_pressed("hub_pause") or event.is_action_pressed("hub_interact"):
			close_inn()
		elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ENTER:
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button and ui.inn_dialog.is_ancestor_of(focused):
				focused.pressed.emit()
			else:
				bakery_room.rest(inn_bed)
		# Let mouse clicks and keyboard focus reach the inn buttons.
		if event is InputEventKey and event.physical_keycode not in [KEY_TAB,KEY_SPACE]:
			get_viewport().set_input_as_handled()
		return
	if event.is_echo() or title_active:
		return
	# Preserve all menu and interaction keys; only consume actual combat bindings.
	if combat.handle_input(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("hub_map") or (map_open and event.is_action_pressed("hub_pause")):
		toggle_map()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_released("hub_guard"):
		player.set_guard(false)
	if event.is_action_pressed("hub_guard"):
		player.set_guard(true)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("hub_roll"):
		player.try_roll()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("hub_journal") or (journal_open and (event.is_action_pressed("hub_pause") or (ui.journal_view.board_mode and event.is_action_pressed("hub_interact")))):
		toggle_journal()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("hub_save"):
		save_game()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("hub_load"):
		load_game()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("hub_bag") or (backpack_open and event.is_action_pressed("hub_pause")):
		toggle_backpack()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("hub_food"):
		use_item("bread")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("hub_mute") and not event.is_echo():
		audio.set_muted(not audio.muted)
		get_viewport().set_input_as_handled()
		return
	# Skill input must not disappear into a GUI control or an in-progress slash.
	if event.is_action_pressed("hub_skill") and not event.is_echo():
		if player.try_skill():
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(turn_battles) and turn_battles.busy: return
	if not is_node_ready() or resting:
		return
	if title_active:
		return
	if event is InputEventKey and event.echo:
		return
	if shopping:
		if event.is_action_pressed("hub_pause") or event.is_action_pressed("hub_interact"):
			close_shop()
		elif event is InputEventKey and event.pressed:
			var index: int = event.physical_keycode-KEY_1
			buy(index)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("hub_pause"):
		set_paused(not paused)
	elif event.is_action_pressed("hub_restart"):
		return_to_title()
	elif event.is_action_pressed("hub_fullscreen"):
		get_window().mode = Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	elif event.is_action_pressed("hub_debug"):
		ui.debug_visible = not ui.debug_visible
	elif not paused and not transitioning:
		if event.is_action_pressed("hub_skill"):
			player.try_skill()
		elif event.is_action_pressed("hub_interact"):
			interact()
		elif event.is_action_pressed("hub_time"):
			advance_time()
		elif event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_LEFT:
				player.try_attack(get_global_mouse_position()-player.position)
			elif event.button_index==MOUSE_BUTTON_RIGHT:
				var goal := get_global_mouse_position()
				if is_walkable(goal,16):
					player.route = find_path(player.position,goal)
					dialogue_left = 0


func uses_turn_based_combat() -> bool:
	return turn_based_enabled

func uses_journey_combat() -> bool:
	return true

func can_begin_attack(actor: Node2D) -> bool:
	return combat.can_begin_attack(actor)

func spawn_projectile(source: Node2D, at: Vector2, heading: Vector2, hostile: bool) -> Node2D:
	return combat.spawn_projectile(source,at,heading,hostile)

func wind_burst(source: Node2D) -> void:
	combat.wind_burst(source)

func throw_bomb(source: Node2D) -> Node2D:
	return combat.throw_bomb(source)

func tool_hit(source: Node2D, target: Node2D, kind: String) -> bool:
	return combat.tool_hit(source,target,kind)

func announce(words: String, ink := Color("e7d5a4")) -> void:
	combat.announce(words,ink)

func impact(at: Vector2, words: String, ink: Color, pause_time: float, contact := Vector2.INF) -> void:
	combat.impact(at,words,ink,pause_time,contact)

func strike_contact(source: Node2D, target: Node2D, move: Resource) -> void:
	combat.strike_contact(source,target,move)

func _capture() -> void:
	await get_tree().create_timer(3.0).timeout
	dialogue_left = 0
	talk_panel.hide()
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT+"previews"))
	var filename := zone+("_night.png" if "--night" in OS.get_cmdline_user_args() else "_day.png")
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(ROOT+"previews/"+filename))
	print("Playable hub captured: ",filename)
	if "--quit-after-capture" in OS.get_cmdline_user_args():
		get_tree().quit()
