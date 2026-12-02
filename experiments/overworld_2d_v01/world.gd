extends Node2D
signal return_requested
signal mill_requested
signal moonlight_requested
signal coast_requested
signal save_requested
signal journey_clock_changed(phase: float)
signal journey_loot_claimed
var linked_journey := false
var transitioning := false
var gate_cooldown := .25
# All geometry is CanvasItem drawing. Logical positions are 2D map coordinates.
const Stoneback := preload("res://experiments/overworld_2d_v01/stoneback.gd")
var boss := Stoneback.new()
const IvykeepArena := preload("res://experiments/overworld_2d_v01/ivykeep_arena.gd")
var arena: IvykeepArena
var journey_loadout: Node
var journey_audio: Node
var journey_battles: Node
var arena_fade: ColorRect

const Atmosphere := preload("res://experiments/overworld_2d_v01/atmosphere.gd")
const RenderSettings := preload("res://experiments/anime_hub_demo_v07/tools/render_settings.gd")
const FieldMap := preload("res://experiments/anime_hub_demo_v07/tools/field_map.gd")
const Dressing := preload("res://experiments/overworld_2d_v01/region_dressing.gd")
const NatureDressing := preload("res://experiments/overworld_2d_v01/nature_dressing.gd")
const ExplorationRewards := preload("res://experiments/overworld_2d_v01/exploration_rewards.gd")
var exploration_rewards := ExplorationRewards.new()
const VillageDressing := preload("res://experiments/overworld_2d_v01/village_dressing.gd")
const CourtyardFountain := preload("res://experiments/overworld_2d_v01/courtyard_fountain.gd")
const GreenshireScene := preload("res://experiments/overworld_2d_v01/greenshire_layout.tscn")
const ClockDial := preload("res://experiments/anime_hub_demo_v07/tools/celestial_clock.gd")
const NightFireflies := preload("res://experiments/overworld_2d_v01/projected_fireflies.gd")
const DaytimeWildlife := preload("res://experiments/overworld_2d_v01/daytime_wildlife.gd")
var daytime_wildlife: Node2D
var night_fireflies: Node2D
const CYCLE_SECONDS := Atmosphere.CYCLE_SECONDS
var day_phase := 1.0
var auto_clock := true
var clock_target := -1.0
var lighting: Dictionary = Atmosphere.sample(1.0)
var light_tint := Color.WHITE
var night_weight := 0.0
var lamp_weight := 0.0
var sky_material: ShaderMaterial
var celestial_layer: Node2D
var moon_texture: Texture2D
var sun_texture: Texture2D
var clock_dial: Control
var dressed_props: Array[Dictionary] = []
const City := preload("res://experiments/overworld_2d_v01/city.gd")
const Rider := preload("res://experiments/overworld_2d_v01/mounted_rider.gd")
const Map := preload("res://experiments/overworld_2d_v01/layout.gd")
const RiverbendBridge := preload("res://experiments/overworld_2d_v01/riverbend_bridge.gd")
const STONE_ROAD_ART := "res://experiments/overworld_2d_v01/art/stone_road_kit_v01/"
const STONE_ROAD_TEXTURES := {"limestone":"cobblestone_base.png","worn_stone":"cobblestone_worn.png","curb_stone":"curb_strip.png","stone_decals":"weathering_decals.png"}
const ROOT := "res://experiments/overworld_2d_v01/"
const FOCAL := 900.0
const CAMERA_HEIGHT := 14.0
const HORIZON := 245.0
const DEFAULT_BEND := .0014
const MAX_BEND := .003
const CAMERA_LEAD := 28.0
var mounted_rider: RefCounted
const OverworldParty := preload("res://experiments/overworld_2d_v01/overworld_party.gd")
var world_party: RefCounted
var hop_study := false
var player := Map.START
var camera_yaw := 0.0
var camera_spin := 0.0
var sky_tiles: Array[TextureRect] = []
var camera_ground := player-Vector2(0,28)
var velocity := Vector2.ZERO
var facing := Vector2(0,1)
var clock := 0.0
var stride := 0.0
var curvature := DEFAULT_BEND
var curved := true
var grid := false
var paused := false
var diagnostics := false
var automated := false
var show_map := true
var region_map := false
var prop_grid: Dictionary = {}
var region_layout: Node2D
var nature_details := NatureDressing.new()
var village_details := VillageDressing.new()
var fortifications: Node2D
var mill_neighborhood: Node2D
var bridge_center := Map.bridge_center()
var near_landmark := ""
var notice := "Explore Mosswood and the northern routes. M opens your region map."
var notice_left := 6.0
var props: Array[Dictionary] = []
var visible_props: Array[Dictionary] = []
var bridge_pieces: Array[Dictionary] = []
var textures: Dictionary = {}
var texture_cache: Dictionary = {}
var ground_contacts: Dictionary = {}
var texture_feet: Dictionary = {}
var texture_crops: Dictionary = {}
var light_emitters: Dictionary = {}
var terrain: ColorRect
var scenery: Node2D
var hud: Node2D
var font: Font
var distance_walked := 0.0
var intent := Vector2.ZERO
var bound_hint := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	RenderSettings.configure(get_window())
	scale = Vector2.ONE*RenderSettings.SCALE
	get_window().title = "Project Kingdom — 2D overworld laboratory"
	Engine.max_fps = 60
	font = ThemeDB.fallback_font
	ground_contacts = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"art/ground_contacts.json")).assets
	mounted_rider = Rider.new()
	world_party = OverworldParty.new()
	world_party.world = self
	if is_instance_valid(journey_loadout):
		mounted_rider.set_appearance(journey_loadout.appearance)
	moon_texture = cache_texture(ROOT+"art/sky/moon_full_v1.png")
	sun_texture = cache_texture(ROOT+"art/sky/sun_painted_v1.png")
	var sky := TextureRect.new()
	sky.texture = load(ROOT+"art/sky/sky_day_v1.png")
	sky.size = Vector2(1920,1080)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_material = ShaderMaterial.new()
	sky_material.shader = load(ROOT+"sky.gdshader")
	sky_material.set_shader_parameter("focal",FOCAL)
	sky_material.set_shader_parameter("day_sky",sky.texture)
	sky_material.set_shader_parameter("night_sky",load(ROOT+"art/sky/sky_night_v1.png"))
	sky.material = sky_material
	add_child(sky)
	sky_tiles.append(sky)
	celestial_layer = Node2D.new()
	celestial_layer.draw.connect(func(): Atmosphere.draw_celestials(self,celestial_layer))
	add_child(celestial_layer)
	terrain = ColorRect.new()
	terrain.size = Vector2(1920,1080)
	terrain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := ShaderMaterial.new()
	shader.shader = load(ROOT+"ground.gdshader")
	terrain.material = shader
	add_child(terrain)
	region_layout = GreenshireScene.instantiate()
	region_layout.hide()
	add_child(region_layout)
	shader.set_shader_parameter("packed_earth",load(Dressing.PALESTONE_ART+"road_packed_earth.png"))
	shader.set_shader_parameter("shell_gravel",load(Dressing.PALESTONE_ART+"path_shell_gravel.png"))
	for slot in STONE_ROAD_TEXTURES:
		shader.set_shader_parameter(slot,load(STONE_ROAD_ART+STONE_ROAD_TEXTURES[slot]))
	shader.set_shader_parameter("bridge_half",Map.BRIDGE_HALF)
	shader.set_shader_parameter("bridge_half_length",Map.BRIDGE_HALF_LENGTH)
	for id in ["bush","house","clocktower"]:
		textures[id] = load(ROOT+"art/"+id+".svg")
	# Cache modest gameplay textures with mipmaps; keep original PNGs untouched.
	for id in Dressing.CATALOG:
		if not textures.has(id):
			textures[id] = cache_texture(Dressing.CATALOG[id],Dressing.ATLAS_REGIONS.get(id,Rect2i()))
		if id in Dressing.MILL_KINDS:
			texture_feet[textures[id].get_instance_id()] = Dressing.PROP_ANCHORS.get(id,Vector2(.5,.95))
	for asset in Dressing.reusable_assets():
		var id: String = asset.asset_id
		textures[id] = cache_texture(asset.texture.resource_path,asset.source_rect)
		texture_feet[textures[id].get_instance_id()] = asset.anchor_uv()
	if linked_journey:
		var crop: Rect2i = texture_crops[textures.lighthouse.get_instance_id()]
		textures["lighthouse_unlit"] = cache_texture(ROOT+"art/region/lighthouse_unlit.png",crop)
	light_emitters = Dressing.EMITTERS.duplicate(true)
	for kind in Dressing.EMITTER_PIXELS:
		var crop: Rect2i = texture_crops[textures[kind].get_instance_id()]
		var points: Array[Vector2] = []
		for pixel in Dressing.EMITTER_PIXELS[kind]:
			points.append((pixel-Vector2(crop.position))/Vector2(crop.size))
		light_emitters[kind] = points
	build_region()
	daytime_wildlife = DaytimeWildlife.new()
	daytime_wildlife.name = "DaytimeWildlife"
	add_child(daytime_wildlife)
	daytime_wildlife.setup(self)
	scenery = Node2D.new()
	scenery.draw.connect(draw_scene)
	add_child(scenery)
	night_fireflies = NightFireflies.new()
	night_fireflies.world = self
	night_fireflies.area = Map.BOUNDS
	night_fireflies.amount = 256
	night_fireflies.insect_size = Vector2(6,11)
	add_child(night_fireflies)
	hud = Node2D.new()
	hud.draw.connect(draw_hud)
	add_child(hud)
	clock_dial = ClockDial.new()
	clock_dial.position = Vector2(848,7)
	clock_dial.scale = Vector2(.8,.8)
	add_child(clock_dial)
	world_party.reset()
	update_lighting()
	update_shader()
	update_visible()
	if "--city" in OS.get_cmdline_user_args():
		visit(3)

func cache_texture(path: String, source_rect := Rect2i()) -> Texture2D:
	var key := path+("#"+str(source_rect) if source_rect.has_area() else "")
	if texture_cache.has(key): return texture_cache[key]
	var source: Texture2D = load(path)
	var image := source.get_image()
	var crop := source_rect if source_rect.has_area() else image.get_used_rect()
	image = image.get_region(crop)
	if image.get_height()>768:
		image.resize(roundi(image.get_width()*768.0/image.get_height()),768,Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	texture_cache[key] = texture
	texture_crops[texture.get_instance_id()] = crop
	if ground_contacts.has(path):
		var point: Array = ground_contacts[path].contact_pixel
		texture_feet[texture.get_instance_id()] = (Vector2(point[0],point[1])-Vector2(crop.position))/Vector2(crop.size)
	return texture

func update_lighting() -> void:
	lighting = Atmosphere.sample(day_phase)
	light_tint = lighting.tint
	night_weight = lighting.night
	if is_instance_valid(night_fireflies): night_fireflies.night_weight = night_weight
	lamp_weight = lighting.lamps
	mounted_rider.light_tint = light_tint.lerp(Color("d0caab"),night_weight*.16)
	clock_dial.set_phase(day_phase)

func advance_day(delta: float) -> void:
	if clock_target>=0:
		day_phase = move_toward(day_phase,clock_target,delta*.5)
		if is_equal_approx(day_phase,clock_target):
			day_phase = fposmod(day_phase,4)
			clock_target = -1
	elif auto_clock:
		day_phase = fposmod(day_phase+delta*4.0/CYCLE_SECONDS,4)
	if linked_journey: journey_clock_changed.emit(day_phase)

func bend() -> float:
	return curvature if curved else 0.0

func camera_right() -> Vector2:
	return Vector2(cos(camera_yaw),-sin(camera_yaw))

func camera_forward() -> Vector2:
	return Vector2(sin(camera_yaw),cos(camera_yaw))

func view_vector(vector: Vector2) -> Vector2:
	return Vector2(vector.dot(camera_right()),vector.dot(camera_forward()))

func view_point(p: Vector2) -> Vector2:
	return view_vector(p-camera_ground)

func world_vector(vector: Vector2) -> Vector2:
	return camera_right()*vector.x+camera_forward()*vector.y

func update_camera() -> void:
	# The current scenery has one authored angle. Keep that composition fixed.
	camera_yaw = 0.0
	camera_ground = player-camera_forward()*CAMERA_LEAD

func rotate_camera(_axis: float, _delta: float) -> void:
	# Retained for existing preview callers; camera orbit is disabled.
	update_camera()
	mounted_rider.set_direction(view_vector(facing))

func project(p: Vector2, height := 0.0) -> Vector2:
	var relative := view_point(p)
	if relative.y<=.5:
		return Vector2(-100000,-100000)
	var drop := bend()*(relative.length_squared()-CAMERA_LEAD*CAMERA_LEAD)
	return Vector2(960+FOCAL*relative.x/relative.y,HORIZON+FOCAL*(CAMERA_HEIGHT-height+drop)/relative.y)

func inverse_ground(screen: Vector2) -> Vector2:
	var t := (screen.y-HORIZON)/FOCAL
	var slope := (screen.x-960)/FOCAL
	var effective_height := CAMERA_HEIGHT-bend()*CAMERA_LEAD*CAMERA_LEAD
	var discriminant := t*t-4*bend()*(1+slope*slope)*effective_height
	if t<=0 or discriminant<0:
		return Vector2(INF,INF)
	var depth := 2*effective_height/(t+sqrt(discriminant))
	return camera_ground+world_vector(Vector2((screen.x-960)*depth/FOCAL,depth))

func build_region() -> void:
	region_layout.bake()
	fortifications = region_layout.get_node("Fortifications")
	fortifications.bake(region_layout)
	mill_neighborhood = region_layout.get_node("MillNeighborhood")
	mill_neighborhood.bake(region_layout)
	bridge_center = region_layout.bridge_site()
	bridge_pieces = RiverbendBridge.pieces(bridge_center)
	var shader := terrain.material as ShaderMaterial
	var bounds: Rect2 = region_layout.mask_bounds
	shader.set_shader_parameter("layout_bounds",Vector4(bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y))
	shader.set_shader_parameter("regional_water",ImageTexture.create_from_image(Map.WATERWAYS.bake_mask(bounds,4)))
	shader.set_shader_parameter("has_regional_water",true)
	region_layout.mask.generate_mipmaps()
	shader.set_shader_parameter("layout_mask",ImageTexture.create_from_image(region_layout.mask))
	region_layout.road_detail.generate_mipmaps()
	shader.set_shader_parameter("road_detail",ImageTexture.create_from_image(region_layout.road_detail))
	shader.set_shader_parameter("stone_layout",ImageTexture.create_from_image(region_layout.stone_layout))
	shader.set_shader_parameter("bridge_center",bridge_center)
	var millrace: Dictionary = mill_neighborhood.water_runs[0]
	shader.set_shader_parameter("millrace_start",millrace.a)
	shader.set_shader_parameter("millrace_end",millrace.b)
	shader.set_shader_parameter("millrace_half",millrace.half_width)
	props.clear()
	prop_grid.clear()
	dressed_props.clear()
	for item in region_layout.woodland:
		if scenery_ground(item) and not region_layout.reserved(item.at) and not fortifications.blocks(item.at,item.radius):
			var prop := Dressing.make_prop(item.kind,item.at,item.height,item.radius,item.tint)
			prop.placement_name = item.placement_name
			props.append(prop)
	for item in region_layout.props:
		if item.kind!="city_illustration" and scenery_ground(item):
			var prop := Dressing.make_prop(item.kind,item.at,item.height,item.radius,item.tint)
			prop.placement_name = item.placement_name
			if item.has("footprint"):
				prop.footprint = item.footprint
				prop.footprint_offset = item.footprint_offset
			dressed_props.append(prop)
	props.append_array(dressed_props)
	props.append_array(City.props())
	rebuild_prop_grid()
	props.append_array(nature_details.build(self))
	rebuild_prop_grid()
	props.append_array(village_details.build(self))
	rebuild_prop_grid()
	props.append_array(exploration_rewards.build(self))
	rebuild_prop_grid()

func rebuild_prop_grid() -> void:
	prop_grid.clear()
	for item in props:
		item["lod"] = posmod(hash(item.p),4)
		var cell := grid_cell(item.p)
		if not prop_grid.has(cell): prop_grid[cell] = []
		prop_grid[cell].append(item)

func scenery_ground(item: Dictionary) -> bool:
	return Map.safe_ground(item.at,bridge_center.x) and (item.kind not in Dressing.TREE_KINDS or Map.coastal_grass(item.at,maxf(1.5,item.height*.22)))

func grid_cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x/16),floori(p.y/16))

func can_stand(p: Vector2) -> bool:
	if not Map.safe_ground(p,bridge_center.x) or Map.bridge_rail_blocks(p,bridge_center.x): return false
	if fortifications.blocks(p): return false
	if mill_neighborhood.blocks(p): return false
	if p.distance_to(Stoneback.SITE)<2.7: return false
	var cell := grid_cell(p)
	for x in range(cell.x-1,cell.x+2):
		for y in range(cell.y-1,cell.y+2):
			for item in prop_grid.get(Vector2i(x,y),[]):
				if not item.get("blocking",true): continue
				if item.kind=="city_building":
					if City.blocks(item,p): return false
				elif item.has("footprint"):
					var offset: Vector2 = (p-item.p-item.footprint_offset).abs()
					if offset.x<item.footprint.x*.5+.65 and offset.y<item.footprint.y*.5+.65: return false
				elif p.distance_squared_to(item.p)<pow(item.radius+.65,2):
					return false
	return true

func ground_height(p: Vector2) -> float:
	return maxf(RiverbendBridge.deck_height(p,bridge_center),Map.NATURE_CROSSINGS.height_at(p))

func move_player(direction: Vector2, delta: float, running := false) -> void:
	var target := direction.limit_length()* (16.0 if running else 9.0)
	velocity = velocity.move_toward(target,delta*48)
	var before := player
	var step := velocity*delta
	# Axis separation permits sliding along tree trunks and riverbanks.
	if can_stand(player+Vector2(step.x,0)):
		player.x += step.x
	world_party.record(player)
	if can_stand(player+Vector2(0,step.y)):
		player.y += step.y
	var travelled := before.distance_to(player)
	distance_walked += travelled
	mounted_rider.step(delta,travelled)
	if travelled>.0001:
		stride += travelled*.83
		facing = (player-before).normalized()
		mounted_rider.set_direction(view_vector(facing))
	if target.length()>0 and travelled<.0001 and bound_hint<=0:
		notice = "Find the bridge to cross the river." if absf(player.y-Map.river_z(player.x))<7 else "Scenery blocks the way. Walk around it."
		if fortifications.blocks(player+direction,1.0):
			notice = "The Greenshire rampart blocks the road."
		notice_left = 2
		bound_hint = 3

func _physics_process(delta: float) -> void:
	if paused or region_map or transitioning:
		return
	clock += delta
	advance_day(delta)
	gate_cooldown = maxf(0,gate_cooldown-delta)
	notice_left = maxf(0,notice_left-delta)
	bound_hint = maxf(0,bound_hint-delta)
	var direction := intent
	update_camera()
	if not automated:
		direction = Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))-float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)))
		direction = world_vector(direction)
	move_player(direction,delta,Input.is_physical_key_pressed(KEY_SHIFT) and not automated)
	world_party.tick(delta)
	update_camera()
	near_landmark = ""
	for marker in Map.landmarks(bridge_center.x):
		if minf(player.distance_to(marker.p),player.distance_to(marker.get("location",marker.p)))<19:
			near_landmark = marker.name
			break
	if linked_journey and gate_cooldown<=0 and player.distance_to(City.GATE)<1.4:
		request_town_entry()

func enter_from_town() -> void:
	player = City.GATE-Vector2(0,8)
	velocity = Vector2.ZERO
	facing = Vector2(0,-1)
	mounted_rider.reset()
	mounted_rider.set_direction(view_vector(facing))
	gate_cooldown = .25
	world_party.reset()
	update_camera()
	update_visible()
	get_window().title = "Project Kingdom — The Greenshire"
	notice = "Garden Square is behind you. Walk into Mosswood's south gate or press F nearby to return. F5 saves."
	notice_left = 9

func can_enter_town() -> bool:
	return linked_journey and not paused and not region_map and not transitioning and gate_cooldown<=0 and player.distance_to(City.GATE)<6

func can_enter_mill() -> bool:
	return not paused and not region_map and not transitioning and gate_cooldown<=0 and player.distance_to(Map.WINDMILL)<22

func request_mill_entry() -> void:
	if not can_enter_mill(): return
	transitioning = true
	velocity = Vector2.ZERO
	if linked_journey: mill_requested.emit()
	else: launch_standalone_mill.call_deferred()

func launch_standalone_mill() -> void:
	# A standalone art study has no live journey to retain. Give its mill visit
	# a separate save slot so it cannot overwrite the main RPG's progress.
	var game := load("res://experiments/anime_hub_demo_v07/demo.tscn").instantiate() as Node2D
	game.save_path = "user://kingdom_mill_preview.json"
	get_tree().root.add_child(game)
	game.clock = day_phase
	game.auto_clock = auto_clock
	game._load_zone("mill_garden","overworld")
	game.dialogue_left = 0
	game.talk_panel.hide()
	game.ui.show_notice("Windsong Mill · Separate preview journey · E to talk or enter.")
	get_tree().current_scene = game
	queue_free()

func enter_from_mill() -> void:
	player = Map.WINDMILL+Vector2(10,-15)
	velocity = Vector2.ZERO
	gate_cooldown = 1.0
	world_party.reset()
	update_camera()
	update_visible()
	notice = "Windsong Mill is behind you. F near the mill visits its garden and hearthroom."
	notice_left = 7
	get_window().title = "Project Kingdom — The Greenshire"

func enter_from_coast() -> void:
	player = Map.COAST
	velocity = Vector2.ZERO
	facing = Vector2(0,-1)
	mounted_rider.reset()
	mounted_rider.set_direction(view_vector(facing))
	gate_cooldown = 1.0
	world_party.reset()
	update_camera()
	update_visible()
	get_window().title = "Project Kingdom — The Greenshire"
	notice = "Palestone Coast · Press F near the lighthouse to return."
	notice_left = 6

func can_enter_moonlight() -> bool:
	return linked_journey and not paused and not region_map and not transitioning and gate_cooldown<=0 and player.distance_to(Map.MOONLIGHT)<18

func request_moonlight_entry() -> void:
	if not can_enter_moonlight(): return
	transitioning = true
	velocity = Vector2.ZERO
	moonlight_requested.emit()

func enter_from_moonlight() -> void:
	player = Map.MOONLIGHT-Vector2(0,12)
	velocity = Vector2.ZERO
	facing = Vector2(0,-1)
	mounted_rider.reset()
	gate_cooldown = 1.0
	world_party.reset()
	update_camera()
	update_visible()
	notice = "Moonlight Forest is behind you. F at the silver woodland entrance returns to the dungeon."
	notice_left = 7
	get_window().title = "Project Kingdom — The Greenshire"

func can_enter_coast() -> bool:
	return linked_journey and not paused and not region_map and not transitioning and gate_cooldown<=0 and player.distance_to(Map.COAST)<18

func request_coast_entry() -> void:
	if not can_enter_coast(): return
	transitioning = true
	velocity = Vector2.ZERO
	coast_requested.emit()

func beacon_restored() -> bool:
	return not is_instance_valid(journey_loadout) or journey_loadout.lighthouse_stage>=journey_loadout.LighthouseStage.RESTORED

func request_town_entry() -> void:
	if not can_enter_town(): return
	transitioning = true
	velocity = Vector2.ZERO
	return_requested.emit()

func _process(_delta: float) -> void:
	if is_instance_valid(arena):
		if is_instance_valid(night_fireflies): night_fireflies.hide()
		return
	if is_instance_valid(night_fireflies): night_fireflies.visible = not region_map and night_weight>.005
	terrain.visible = not region_map
	scenery.visible = not region_map
	for sky in sky_tiles: sky.visible = not region_map
	celestial_layer.visible = not region_map
	clock_dial.visible = not region_map
	if region_map:
		hud.queue_redraw()
		return
	update_lighting()
	celestial_layer.queue_redraw()
	daytime_wildlife.tick(_delta)
	update_shader()
	update_visible()
	scenery.queue_redraw()
	hud.queue_redraw()

func update_shader() -> void:
	sky_material.set_shader_parameter("camera_yaw",camera_yaw)
	sky_material.set_shader_parameter("world_time",clock)
	sky_material.set_shader_parameter("night",night_weight)
	sky_material.set_shader_parameter("twilight",lighting.twilight)
	sky_material.set_shader_parameter("sky_tint",lighting.sky_tint)
	var material := terrain.material as ShaderMaterial
	material.set_shader_parameter("terrain_tint",light_tint)
	material.set_shader_parameter("haze_color",lighting.haze)
	material.set_shader_parameter("night_weight",night_weight)
	var values := {"city_center":Map.TOWN,"camera_ground":camera_ground,"camera_right":camera_right(),"camera_forward":camera_forward(),"focal":FOCAL,"camera_height":CAMERA_HEIGHT,"horizon":HORIZON,"bend":bend(),"camera_lead":CAMERA_LEAD,"world_time":clock,"grid":grid,"river_z":Map.RIVER_Z,"river_wave":Map.RIVER_WAVE,"river_rate":Map.RIVER_RATE,"river_half":Map.RIVER_HALF}
	for key in values:
		material.set_shader_parameter(key,values[key])

func horizon_radius() -> float:
	return minf(355.0,sqrt((CAMERA_HEIGHT-bend()*CAMERA_LEAD*CAMERA_LEAD)/bend())) if bend()>0 else 355.0

func surface_rotation(p: Vector2) -> float:
	# Match the projected east/west ground tangent. The perpendicular points
	# outward from the dome, rather than using the screen's fixed vertical.
	return atan(2.0*bend()*view_point(p).x)

func sprite_height(item: Dictionary, depth: float) -> float:
	var projected_height: float = FOCAL*item.height
	var texture: Texture2D = textures.get(item.kind)
	var size_limit: float = item.get("max_height",INF)
	if texture!=null:
		size_limit = minf(size_limit,item.get("max_width",INF)*texture.get_height()/texture.get_width())
	if item.kind in Dressing.BUILDING_KINDS:
		# Forward depth can increase while the rider closes in from the side.
		# Use rider distance for painted buildings, easing into the size limit.
		var distance := player.distance_to(item.p)
		var clearance := maxf(0.0,projected_height/size_limit-CAMERA_LEAD)
		depth = CAMERA_LEAD+distance
		if clearance>0.0:
			depth += clearance*clearance/(clearance+distance)
	return minf(projected_height/depth,size_limit)

func sprite_scale(item: Dictionary, height: float, dimensions: Vector2) -> Vector2:
	var proportions := City.ART_PROPORTIONS if item.kind=="city_illustration" else Vector2.ONE
	return proportions*(height/dimensions.y)

func foot_uv(item: Dictionary) -> Vector2:
	var texture: Texture2D = textures[item.kind]
	return texture_feet.get(texture.get_instance_id(),item.get("anchor_uv",Vector2(.5,.95 if item.kind=="bush" else .98)))

func ground_clearance(item: Dictionary) -> float:
	if item.kind=="bridge_section": return Map.BRIDGE_HALF+.2
	if item.has("ground_radius"): return item.ground_radius
	# A wide foundation must stay in front of the dome's tangent, not just its
	# center point; otherwise its outer edge hangs over the sky near the rim.
	var broad: bool = item.kind in Dressing.BUILDING_KINDS or item.kind in ["rock","pine","coastal_pine"]
	# The painted floor is seen from above. Its rear corners cover considerably
	# more ground depth than a vertical billboard's center-point collider.
	return maxf(.8,item.height*1.6) if broad else .8

func include_visible(item: Dictionary, limit: float) -> void:
	if item.get("city_geometry",false): return
	var depth: float = view_point(item.p).y
	if (item.get("nature_detail",false) or item.get("village_detail",false)) and depth>100: return
	if depth<4 or depth>355 or (bend()>0 and (item.p-camera_ground).length()+ground_clearance(item)>limit): return
	if not curved and (item.kind in Dressing.TREE_KINDS or item.kind in ["rock","bush"]):
		var lod: int = item.get("lod",0)
		if (lod>1 and depth>110) or (lod==1 and depth>185): return
	var at := project(item.p)
	var height := sprite_height(item,depth)
	var texture: Texture2D = textures.get(item.kind)
	var screen_size := Vector2(height*2.0,height)
	if texture!=null:
		var dimensions := texture.get_size()
		screen_size = dimensions*sprite_scale(item,height,dimensions)
	var half_width := screen_size.x*.5
	if at.x < -half_width or at.x>1920+half_width or at.y-screen_size.y>1080: return
	visible_props.append(item)

func update_visible() -> void:
	visible_props.clear()
	var limit := horizon_radius()
	for item in props: include_visible(item,limit)
	for item in bridge_pieces: include_visible(item,limit)
	fortifications.append_visible(self,visible_props,limit)
	mill_neighborhood.append_visible(self,visible_props,limit)
	if is_instance_valid(daytime_wildlife): daytime_wildlife.append_visible(visible_props,limit)
	include_visible(City.illustration_prop(),limit)
	if view_point(Stoneback.SITE).y > 1 and camera_ground.distance_to(Stoneback.SITE) < limit - 4:
		visible_props.append({"p":Stoneback.SITE,"kind":"stoneback"})
	visible_props.append({"p":player,"kind":"rider","height":3.5})
	world_party.append_visible(visible_props,limit)
	visible_props.sort_custom(func(a: Dictionary,b: Dictionary): return view_point(a.p).y>view_point(b.p).y)

func draw_scene() -> void:
	var limit := horizon_radius()
	# Paint the road beneath the rider. Near parapets remain in the depth sort.
	for item in visible_props:
		if item.get("flat_ground",false):
			nature_details.draw_ground(self,scenery,item)
		if item.kind=="bridge_section":
			var shade := bridge_shade(item)
			RiverbendBridge.draw_piece(self,scenery,item,shade,RiverbendBridge.Layer.DECK_AND_ARCH)
			if item.p.y>player.y:
				RiverbendBridge.draw_piece(self,scenery,item,shade,RiverbendBridge.Layer.PARAPETS)
	for item in visible_props:
		if item.get("flat_ground",false): continue
		var p: Vector2 = item.p
		var at := project(p)
		var depth := view_point(p).y
		if item.kind=="wildlife":
			item.animal.draw_projected(scenery)
			continue
		if item.kind=="stoneback":
			boss.draw_sprite(scenery, at, depth, light_tint)
			continue
		if item.kind=="rider":
			draw_rider(project(p,ground_height(p)))
			continue
		if item.kind=="party_rider":
			world_party.draw(scenery,item)
			continue
		if item.kind=="bridge_section":
			if item.p.y<=player.y:
				RiverbendBridge.draw_piece(self,scenery,item,bridge_shade(item),RiverbendBridge.Layer.PARAPETS)
			continue
		if item.kind=="fortification":
			fortifications.draw_piece(self,scenery,item,limit)
			continue
		if item.kind=="property_boundary":
			mill_neighborhood.draw_piece(self,scenery,item)
			continue
		if item.kind=="exploration_reward":
			exploration_rewards.draw(self,scenery,item,depth)
			continue
		var size: float = sprite_height(item,depth)
		var sway := sin(clock*1.35+item.phase)*.004 if item.kind in Dressing.TREE_KINDS else 0.0
		var tint: Color = item.tint*light_tint
		# A little reflected window light keeps inhabited buildings readable,
		# while trees, terrain and the sky retain their existing moonlit palette.
		if item.kind in Dressing.HOUSE_KINDS or item.kind in ["city_illustration","windmill","watermill","lighthouse"]:
			tint = tint.lerp(Color("f4dbaf"),lamp_weight*(.27 if item.kind=="city_illustration" else .22))
		var shade: Color = tint.lerp(lighting.haze,smoothstep(80,330,depth)*.7)
		if item.get("nature_detail",false) or item.get("village_detail",false): shade.a *= 1.0-smoothstep(60,100,depth)
		if not curved:
			var lod: int = item.get("lod",0)
			if lod>1: shade.a *= 1.0-smoothstep(80,110,depth)
			elif lod==1: shade.a *= 1.0-smoothstep(155,185,depth)
		if bend()>0:
			var rim := horizon_radius()-ground_clearance(item)
			shade.a *= 1.0-smoothstep(rim-3,rim,(p-camera_ground).length())
		# SVG foot anchor is (80,152). Rotate about that foot, including wind,
		# so crowns and roofs lean with the terrain without sliding the base.
		var texture: Texture2D = textures[item.kind]
		if item.kind=="lighthouse" and not beacon_restored():
			texture = textures.lighthouse_unlit
		var dimensions := texture.get_size()
		var foot: Vector2 = dimensions*foot_uv(item)
		var art_scale := sprite_scale(item,size,dimensions)
		var rotation := surface_rotation(p)
		var art_transform := Transform2D(rotation+sway,art_scale,0.0,at)
		if item.kind=="city_illustration":
			draw_city_grounding(at,dimensions*art_scale,rotation,shade.a,false)
		elif texture_feet.has(texture.get_instance_id()):
			var tree: bool = item.kind in Dressing.TREE_KINDS
			var contact_width := size*(.16 if tree else .42)*dimensions.x/dimensions.y
			scenery.draw_set_transform(at,surface_rotation(p),Vector2(contact_width,size*(.025 if tree else .055)))
			Atmosphere.glow(scenery,Vector2.ZERO,1,shade.a*.28,Color("293b25"),false)
			scenery.draw_set_transform(Vector2.ZERO)
		if lamp_weight>.01:
			var pool := 0.0
			var strength := .0
			if item.kind in Dressing.LAMP_KINDS:
				pool = minf(115,FOCAL*4.6/depth)
				strength = .48
			elif item.kind in Dressing.HOUSE_KINDS or item.kind in ["windmill","watermill","lighthouse","city_illustration"]:
				pool = size*(.52 if item.kind=="city_illustration" else .38)
				strength = .22 if item.kind=="city_illustration" else .17
			if pool>0:
				scenery.draw_set_transform(at+Vector2(0,size*.015),surface_rotation(p),Vector2(1,.32))
				Atmosphere.glow(scenery,Vector2.ZERO,pool,lamp_weight*strength*shade.a,Color("ffd292"),false)
				scenery.draw_set_transform(Vector2.ZERO)
		scenery.draw_set_transform_matrix(art_transform)
		scenery.draw_texture_rect(texture,Rect2(-foot,dimensions),false,shade)
		scenery.draw_set_transform(Vector2.ZERO)
		if item.kind=="city_illustration":
			draw_city_grounding(at,dimensions*art_scale,rotation,shade.a,true)
		draw_prop_details(item,art_transform,size,dimensions,foot,shade.a)
	if grid:
		var at := project(player,ground_height(player))
		scenery.draw_line(at-Vector2(15,0),at+Vector2(15,0),Color("f4d386"),2)
		scenery.draw_line(at-Vector2(0,10),at+Vector2(0,10),Color("f4d386"),2)

func bridge_shade(item: Dictionary) -> Color:
	var p: Vector2 = item.p
	var shade := light_tint.lerp(lighting.haze,smoothstep(80,330,view_point(p).y)*.7)
	if bend()>0:
		var rim := horizon_radius()-ground_clearance(item)
		shade.a = 1.0-smoothstep(rim-3,rim,p.distance_to(camera_ground))
	return shade

func draw_city_grounding(at: Vector2, screen_size: Vector2, rotation: float, opacity: float, foreground: bool) -> void:
	# Keep the ground contact attached to the painting's foundation, not a
	# separately projected plaza behind the billboard. The gate path stays clear.
	var width := screen_size.x
	var size := screen_size.y
	if not foreground:
		scenery.draw_set_transform(at+Vector2(0,-size*.07).rotated(rotation),rotation,Vector2(width*.34,size*.11))
		Atmosphere.glow(scenery,Vector2.ZERO,1,opacity*.30,Color("334020"),false)
		scenery.draw_set_transform(Vector2.ZERO)
		return
	var grass := Color("657b3b")*light_tint
	grass.a = opacity*.68
	for side in [-1.0,1.0]:
		for i in 6:
			var t: float = side*(.18+i*.052)
			var base := Vector2(t*width,(.075-.85*t*t)*size)
			var length := clampf(size*.014,2.0,5.0)
			var point := at+base.rotated(rotation)
			for blade in [-1.0,0.0,1.0]:
				var tip := point+Vector2(blade*length*.65,-length*(1.0-absf(blade)*.25)).rotated(rotation)
				scenery.draw_line(point,tip,grass,clampf(size*.004,1.0,1.5),true)

func draw_prop_details(item: Dictionary, art_transform: Transform2D, size: float, dimensions: Vector2, foot: Vector2, opacity: float) -> void:
	if item.kind=="garden_fountain":
		CourtyardFountain.draw(scenery,art_transform,dimensions,foot,clock,light_tint,opacity)
	if lamp_weight>.005 and light_emitters.has(item.kind):
		for uv in light_emitters[item.kind]:
			if item.kind=="lighthouse" and uv.y<.4 and not beacon_restored():
				continue
			var point: Vector2 = art_transform*(uv*dimensions-foot)
			var flicker := .92+.08*sin(clock*1.7+float(item.phase))
			var is_lamp: bool = item.kind in Dressing.LAMP_KINDS
			var radius := clampf(size*(.16 if is_lamp else (.019 if item.kind=="city_illustration" else .065)),2.5,20 if is_lamp else 14)
			Atmosphere.glow(scenery,point,radius,lamp_weight*flicker*opacity)
			if item.kind=="lighthouse" and uv.y<.4:
				var aim := Vector2(1,sin(clock*.65)*.24).rotated(rotation)
				var end := point+aim*minf(220,size*1.7)
				var spread := aim.orthogonal()*size*.1
				scenery.draw_polygon(PackedVector2Array([point,end+spread,end-spread]),PackedColorArray([Color(1,.87,.54,lamp_weight*.32*opacity),Color(1,.87,.54,0),Color(1,.87,.54,0)]))
	if item.kind in Dressing.TREE_KINDS and posmod(hash(item.p),5)==0 and night_weight>.05:
		for i in 2:
			var drift := Vector2(sin(clock*.6+item.phase+i)*11,-8-cos(clock*.4+item.phase+i)*7)
			Atmosphere.glow(scenery,art_transform.origin+drift,minf(3,size*.04),night_weight*opacity*.55,Color("d9ee8f"))
	if item.kind in ["ivy_cottage","balcony_cottage","bakery","watermill"]:
		var uv := Vector2(.73,.07) if item.kind!="watermill" else Vector2(.29,.02)
		var chimney: Vector2 = art_transform*(uv*dimensions-foot)
		for i in 3:
			var age := fposmod(clock*.22+i*.33,1)
			var point := chimney+Vector2(sin(clock*.35+i)*size*.04+age*size*.09,-age*size*.22)
			Atmosphere.glow(scenery,point,maxf(1,size*(.015+age*.025)),(1-age)*.22*opacity,Color(.76,.80,.83),false)

func draw_rider(at: Vector2) -> void:
	mounted_rider.draw(scenery,at,FOCAL/CAMERA_LEAD*.021)

func text(at: Vector2, words: String, size := 20, color := Color("f6edcf")) -> void:
	hud.draw_string(font,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func panel(rect: Rect2, color := Color("203e36")) -> void:
	hud.draw_style_box(panel_style(color),rect)

func panel_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("b9a86f")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	return style

func draw_hud() -> void:
	if is_instance_valid(journey_loadout) and journey_loadout.tracked_quest == journey_loadout.STONEBACK_QUEST:
		var stage: int = journey_loadout.stoneback_stage
		if stage in [journey_loadout.StonebackStage.ACCEPTED, journey_loadout.StonebackStage.RETURN]:
			panel(Rect2(24,24,450,40))
			text(Vector2(40,50),journey_loadout.stoneback_text(),15)
	var discovery: String=exploration_rewards.nearest(self)
	if not discovery.is_empty():
		panel(Rect2(710,184,500,40))
		text(Vector2(728,210),ExplorationRewards.Rewards.Catalog.find(ExplorationRewards.Rewards.SITES[discovery].art).display_name+" · F Recover",16)
	elif player.distance_to(Stoneback.SITE)<19 and boss.phase == "idle":
		panel(Rect2(710,184,500,40))
		text(Vector2(728,210),"IVYKEEP RUINS  ·  F Accept Stoneback's challenge",16)
	elif can_enter_moonlight():
		panel(Rect2(710,184,500,40))
		text(Vector2(728,210),"MOONLIGHT FOREST  ·  F Enter the forest dungeon",16)
	elif can_enter_coast():
		panel(Rect2(710,184,500,40))
		text(Vector2(728,210),"PALESTONE COAST  ·  F Visit the lighthouse",16)
	elif near_landmark!="":
		panel(Rect2(710,184,500,40))
		text(Vector2(728,210),near_landmark+("  ·  F Enter Garden Square" if can_enter_town() else ("  ·  F Visit Windsong Mill" if can_enter_mill() else "  ·  F Inspect")),16)
	panel(Rect2(440,1024,1454,30))
	text(Vector2(454,1044),"WASD / arrows Roam   Shift Run   F Interact   T Time   M Map   1–9 Landmarks   Esc Pause   F11 Screen",14)
	if diagnostics:
		panel(Rect2(24,930,370,66))
		text(Vector2(40,955),"CURVATURE  "+("ON" if curved else "OFF"),14)
		text(Vector2(40,980),"Bend %.0f%%  ·  C toggle · [ / ] strength" % (curvature/MAX_BEND*100),12,Color("c3c9a8"))
	if notice_left>0:
		panel(Rect2(540,882,1040,52),Color("e9dfb9"))
		text(Vector2(562,916),notice,20,Color("294c3e"))
	if show_map:
		draw_minimap()
	if hop_study:
		panel(Rect2(28,340,440,480),Color("e9dfb9"))
		text(Vector2(50,376),"MOUNTED HOP STUDY",20,Color("294c3e"))
		text(Vector2(50,406),mounted_rider.direction_name()+"  ·  "+mounted_rider.stage(),18,Color("53694b"))
		mounted_rider.draw(hud,Vector2(248,731),1.45)
		text(Vector2(50,803),"WASD hop  ·  Shift faster  ·  F4 close",17,Color("53694b"))
	if diagnostics:
		panel(Rect2(28,150,475,128))
		text(Vector2(48,180),"%d FPS  ·  %d visible props" % [Engine.get_frames_per_second(),visible_props.size()],21)
		text(Vector2(48,211),"Position  %.1f, %.1f  ·  Travelled %.1f" % [player.x,player.y,distance_walked],18)
		text(Vector2(48,242),"Fixed north view · 2D projection · no 3D nodes",18)
	if region_map:
		draw_region_map()
	if paused and not region_map:
		panel(Rect2(710,430,500,140),Color("e9dfb9"))
		text(Vector2(856,482),"RESTING",28,Color("294c3e"))
		text(Vector2(786,526),"Press Esc to continue roaming",22,Color("294c3e"))

func map_point(p: Vector2, large := false) -> Vector2:
	return (Vector2(846,535) if large else Vector2(1770,116))+(p-Vector2(0,200))*(Vector2(1.17,-1.17) if large else Vector2(.21,-.21))

func draw_map_contents(large: bool) -> void:
	var scale := 1.17 if large else .21
	# Vegetation washes and sea shape stay in map coordinates, north always up.
	for area in [[Vector2(-80,265),Vector2(100,125)],[Vector2(60,365),Vector2(90,75)]]:
		hud.draw_set_transform(map_point(area[0],large),0,area[1]*scale)
		hud.draw_circle(Vector2.ZERO,1,Color(.33,.49,.31,.18))
		hud.draw_set_transform(Vector2.ZERO)
	var sea := PackedVector2Array([map_point(Vector2(240,110),large),map_point(Vector2(240,480),large)])
	for z in range(480,109,-10): sea.append(map_point(Vector2(Map.coast_x(z),z),large))
	hud.draw_colored_polygon(sea,Color("8ebbb4"))
	var river := PackedVector2Array()
	for x in range(-240,241,5): river.append(map_point(Vector2(x,Map.river_z(x)),large))
	hud.draw_polyline(river,Color("78aaa5"),maxf(3,9*scale),true)
	hud.draw_set_transform(map_point(Map.LAKE,large),0,Map.LAKE_SIZE*scale)
	hud.draw_circle(Vector2.ZERO,1,Color("78aaa5"))
	hud.draw_set_transform(Vector2.ZERO)
	for index in Map.WATERWAYS.ponds.size():
		var outline := PackedVector2Array()
		for point in Map.WATERWAYS.pond_outline(index): outline.append(map_point(point,large))
		hud.draw_colored_polygon(outline,Color("78aaa5"))
	for index in Map.WATERWAYS.streams.size():
		var points := PackedVector2Array()
		for point in Map.WATERWAYS.stream_path(index): points.append(map_point(point,large))
		hud.draw_polyline(points,Color("78aaa5"),maxf(.8,Map.WATERWAYS.stream_widths[index]*scale),true)
	for route in region_layout.routes:
		var points := PackedVector2Array()
		for p in route.points: points.append(map_point(p,large))
		hud.draw_polyline(points,Color("bdab82") if route.surface==1 else Color("b29b68"),maxf(1.5,route.width*.4*scale),true)
	for site in Map.NATURE_CROSSINGS.sites:
		var points := PackedVector2Array()
		for p in site.path: points.append(map_point(p,large))
		hud.draw_polyline(points,Color("8e7650"),2.5 if large else 1.2,true)
	for square in region_layout.squares:
		if square.size()<3: continue
		var points := PackedVector2Array()
		for p in square: points.append(map_point(p,large))
		hud.draw_colored_polygon(points,Color("c2a675"))
	var markers := Map.landmarks(bridge_center.x)
	for i in markers.size():
		var at := map_point(markers[i].get("location",markers[i].p),large)
		hud.draw_circle(at,7 if large else 3,Color("496b48"))
		if large:
			var glyph := {2:"pine",3:"city_illustration",4:"windmill",6:"ruins",7:"rock",8:"moonlight_entrance"}
			if glyph.has(i):
				var texture: Texture2D = textures[glyph[i]]
				var size := Vector2(texture.get_width()*38.0/texture.get_height(),38)
				hud.draw_texture_rect(texture,Rect2(at-Vector2(size.x*.5,39),size),false,Color(1,1,1,.85))
			text(at+Vector2(10,5),str(i+1)+" "+markers[i].short,16,Color("335140"))
	if large:
		for extra in [["watermill",Map.WATERMILL,"Watermill"],["lighthouse",Map.LIGHTHOUSE,"Lighthouse"]]:
			var marker := map_point(extra[1],true)
			var texture: Texture2D = textures[extra[0]]
			var size := Vector2(texture.get_width()*28.0/texture.get_height(),28)
			hud.draw_texture_rect(texture,Rect2(marker-Vector2(size.x*.5,28),size),false,Color.WHITE)
			text(marker+Vector2(8,4),extra[2],13,Color("53694b"))
	if lighthouse_quest_tracked():
		var target: Vector2 = Map.TOWN if journey_loadout.lighthouse_stage==journey_loadout.LighthouseStage.AVAILABLE else Map.COAST
		FieldMap.draw_quest_pin(hud,map_point(target,large)+Vector2(0,-14 if large else -8),9 if large else 5)
	if is_instance_valid(journey_loadout) and journey_loadout.tracked_quest==journey_loadout.MoonQuest.ID:
		var quest: Dictionary = journey_loadout.MoonQuest.data(journey_loadout.moonlight)
		if quest.accepted and not quest.rewarded:
			var target: Vector2 = Map.TOWN if "relic" in quest.steps else Map.MOONLIGHT
			FieldMap.draw_quest_pin(hud,map_point(target,large)+Vector2(0,-14 if large else -8),9 if large else 5)
	var at := map_point(player,large)
	FieldMap.draw_position(hud,at,9 if large else 6)
	hud.draw_line(at,map_point(player+camera_forward()*18,large),Color("9e6543"),2,true)

func lighthouse_quest_tracked() -> bool:
	return is_instance_valid(journey_loadout) and journey_loadout.tracked_quest==journey_loadout.LIGHTHOUSE_QUEST and journey_loadout.lighthouse_stage!=journey_loadout.LighthouseStage.COMPLETE

func draw_minimap() -> void:
	FieldMap.draw_paper(hud,Rect2(1640,22,254,178))
	text(Vector2(1654,45),"THE GREENSHIRE",13,Color("335140"))
	draw_map_contents(false)
	text(Vector2(1856,45),"N ↑",12,Color("335140"))
	text(Vector2(1654,185),("M   "+near_landmark.capitalize()) if not near_landmark.is_empty() else "M   Regional map",12,Color("294538"))

func draw_region_map() -> void:
	hud.draw_rect(Rect2(0,0,1920,1080),Color(.08,.17,.14,1))
	FieldMap.draw_paper(hud,Rect2(360,95,1200,860))
	hud.draw_string(FieldMap.UI.heading_font(),Vector2(450,157),"The Greenshire",HORIZONTAL_ALIGNMENT_LEFT,-1,38,Color("294c3e"))
	FieldMap.draw_position(hud,Vector2(458,183),7)
	text(Vector2(476,189),"You are here · "+("Greenshire roads" if near_landmark.is_empty() else near_landmark.capitalize()),18,Color("294538"))
	text(Vector2(1430,157),"N ↑",24,Color("294c3e"))
	draw_map_contents(true)
	text(Vector2(1215,270),"PLACES TO ROAM",19,Color("294c3e"))
	var markers := Map.landmarks(bridge_center.x)
	for i in markers.size():
		text(Vector2(1215,310+i*46),str(i+1)+"  "+markers[i].short,20,Color("53694b"))
	if lighthouse_quest_tracked():
		FieldMap.draw_quest_pin(hud,Vector2(1224,670),9)
		text(Vector2(1241,676),"Tracked objective",17,Color("294c3e"))
	text(Vector2(450,902),"1–9  Preview a destination     M / Esc  Return to the road",20,Color("294c3e"))

func visit(index: int) -> void:
	var markers := Map.landmarks(bridge_center.x)
	var marker: Dictionary = markers[clampi(index,0,markers.size()-1)]
	player = marker.p
	world_party.reset()
	update_camera()
	velocity = Vector2.ZERO
	stride = 0
	mounted_rider.reset()
	region_map = false
	notice = marker.description
	notice_left = 6

func _unhandled_key_input(event: InputEvent) -> void:
	if transitioning or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_T: clock_target = floorf(day_phase)+1
		KEY_C: curved = not curved
		KEY_G: grid = not grid
		KEY_F3: diagnostics = not diagnostics
		KEY_F4: hop_study = not hop_study
		KEY_TAB: show_map = not show_map
		KEY_M: region_map = not region_map
		KEY_ESCAPE:
			if region_map: region_map = false
			else: paused = not paused
		KEY_BRACKETLEFT: curvature = maxf(.0003,curvature-.0002)
		KEY_BRACKETRIGHT: curvature = minf(MAX_BEND,curvature+.0002)
		KEY_1: visit(0)
		KEY_2: visit(1)
		KEY_3: visit(2)
		KEY_4: visit(3)
		KEY_5: visit(4)
		KEY_6: visit(5)
		KEY_7: visit(6)
		KEY_8: visit(7)
		KEY_9: visit(8)
		KEY_R:
			camera_yaw = 0
			paused = false
			visit(0)
		KEY_F5:
			if linked_journey:
				save_requested.emit()
				get_viewport().set_input_as_handled()
		KEY_F:
			if not paused and not region_map and not transitioning and boss.phase=="idle" and exploration_rewards.use_nearest(self):
				get_viewport().set_input_as_handled()
				return
			if not paused and not region_map and boss.phase == "idle" and player.distance_to(Stoneback.SITE)<19:
				velocity = Vector2.ZERO
				enter_ivykeep.call_deferred()
				get_viewport().set_input_as_handled()
				return
			if can_enter_moonlight():
				request_moonlight_entry()
				get_viewport().set_input_as_handled()
				return
			if can_enter_mill():
				request_mill_entry()
				get_viewport().set_input_as_handled()
				return
			if can_enter_coast():
				request_coast_entry()
				get_viewport().set_input_as_handled()
				return
			if can_enter_town():
				request_town_entry()
				get_viewport().set_input_as_handled()
				return
			notice = "Explore the northern roads. M shows the connected region and its landmarks."
			for marker in Map.landmarks(bridge_center.x):
				if marker.name==near_landmark: notice = marker.description
			notice_left = 5
		KEY_F11: get_window().mode = Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func fade_ivykeep(alpha: float) -> void:
	if not is_instance_valid(arena_fade):
		var layer := CanvasLayer.new()
		layer.layer = 91
		add_child(layer)
		arena_fade = ColorRect.new()
		arena_fade.size = Vector2(RenderSettings.RENDER_SIZE)
		arena_fade.color = Color("10241d")
		arena_fade.modulate.a = 0
		arena_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(arena_fade)
	var tween := create_tween()
	tween.tween_property(arena_fade, "modulate:a", alpha, .22)
	await tween.finished

func enter_ivykeep() -> void:
	if linked_journey and is_instance_valid(journey_battles):
		# The bridge validates first, then owns the transition. Locking the world
		# in the F handler makes its transition guard reject our own request.
		journey_battles.begin_stoneback(self,boss)
		return
	if transitioning or is_instance_valid(arena): return
	transitioning = true
	await fade_ivykeep(1)
	arena = IvykeepArena.new()
	arena.boss = boss
	arena.actor_tint = light_tint
	if is_instance_valid(journey_loadout):
		arena.journey_state = journey_loadout
		arena.state.gear = journey_loadout.equipped_ids()
		arena.state.attributes = journey_loadout.stats()
		arena.state.appearance = journey_loadout.appearance.duplicate()
	if is_instance_valid(journey_audio):
		arena.audio = journey_audio
	arena.return_requested.connect(leave_ivykeep, CONNECT_DEFERRED)
	arena.loot_claimed.connect(journey_loot_claimed.emit)
	hide()
	get_tree().root.add_child(arena)
	get_window().title = "Project Kingdom — Ivykeep Ruins"
	await fade_ivykeep(0)
	arena.transitioning = false
	arena.player.enter_combat()

func leave_ivykeep() -> void:
	await fade_ivykeep(1)
	var won := boss.phase == "defeated"
	boss.set_phase("idle", 0)
	boss.health = Stoneback.HEALTH
	arena.hide()
	arena.queue_free()
	arena = null
	show()
	update_camera()
	update_visible()
	get_window().title = "Project Kingdom — The Greenshire"
	notice = "Stoneback is ready for another duel." if won else "You returned from Ivykeep Ruins."
	notice_left = 5
	await fade_ivykeep(0)
	transitioning = false

func _exit_tree() -> void:
	if is_instance_valid(arena): arena.queue_free()
