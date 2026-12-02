extends Node2D
## Presentation adapter for existing painted heroes and Moonlight Guard sprites.
const Motion := preload("res://experiments/anime_hub_demo_v07/tools/motion_sprite.gd")
const Combat := preload("res://experiments/turn_based_lab_v01/armed_cat_combat.gd")
const EnemyArt := preload("res://experiments/anime_hub_demo_v07/assets/moonlight_guard/enemy_art.gd")
const JourneyEnemyArt := preload("res://experiments/turn_based_lab_v01/journey_enemy_art.gd")
const DogArt := preload("res://experiments/anime_hub_demo_v07/tools/dog_art.gd")
const Look := preload("res://experiments/anime_hub_demo_v07/tools/hero_look.gd")
const Grounding := preload("res://experiments/turn_based_lab_v01/grounding.gd")
const Presentation := preload("res://experiments/turn_based_lab_v01/presentation.gd")
const Sword := preload("res://experiments/turn_based_lab_v01/painted_sword.gd")
const Equipment := preload("res://experiments/turn_based_lab_v01/battle_equipment.gd")
const DogBattlePose := preload("res://experiments/turn_based_lab_v01/dog_battle_pose.gd")
var member: Dictionary
var body: Node2D
var motion: AnimatedSprite2D
var combat: Polygon2D
var blade: Node2D
var sword_paw: Polygon2D
var dog_pose: Node2D
var equipment: Node2D
var battle_ready := true
var height := 200.0
var heading := Vector2(1,-1).normalized()
var home := Vector2.ZERO
var playback_speed := 1.0
var elapsed := 0.0
var action_time := 0.0
var action_duration := .60
var current_action := "idle"
var selected := false
var acting := false
var is_target := false
var reacting := 0.0
var ground_contacts: Array = []
var ground_center := Vector2.ZERO
var choreography := {}
var idle_heading := Vector2.ZERO
var strike_at := Vector2.ZERO
var freeze_left := 0.0
var recoil := Vector2.ZERO
var stage := "idle"

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	body = Node2D.new()
	add_child(body)
	if member.side=="party":
		motion = Motion.new()
		body.add_child(motion)
		motion.configure("cat",height)
		var look: Dictionary = member.get("appearance",Look.DEFAULT).duplicate()
		look.species = member.art
		motion.set_appearance(look)
		motion.heading_angle = heading.angle()
		motion.tick(0,0,heading)
		combat = Combat.new()
		body.add_child(combat)
		combat.configure_reference(motion.metadata,height)
		combat.set_appearance(look)
		combat.hide()
		if member.art=="dog":
			dog_pose = DogBattlePose.new()
			combat.add_child(dog_pose)
		blade = Sword.new()
		body.add_child(blade)
		blade.hide()
		sword_paw = Polygon2D.new()
		sword_paw.z_index = 2
		body.add_child(sword_paw)
		sword_paw.hide()
		equipment = Equipment.new()
		equipment.figure = self
		body.add_child(equipment)
	else:
		var enemy: Node2D = JourneyEnemyArt.new() if member.art in ["raider","mauler","stoneback"] else EnemyArt.new()
		enemy.archetype = member.art
		enemy.display_height = height
		enemy.facing = "se" if home.x<960 else "sw"
		body.add_child(enemy)
		body.set_meta("enemy_art",enemy)
	_process(0)

static func portrait(species: String) -> Texture2D:
	var texture := AtlasTexture.new()
	if species=="dog":
		var entry := DogArt.cel("motion","se",0)
		var source: AtlasTexture = entry.texture
		texture.atlas = source.atlas
		texture.region = Rect2(source.region.position+Vector2(entry.head[0],entry.head[1]),Vector2(entry.head[2],entry.head[3]))
	else:
		var frames: SpriteFrames = load("res://experiments/anime_hub_demo_v07/assets/motion/cat_frames.tres")
		var source := frames.get_frame_texture("idle_s",0) as AtlasTexture
		texture.atlas = source.atlas
		texture.region = Rect2(source.region.position,Vector2(source.region.size.x,146))
	texture.filter_clip = true
	return texture

func begin(action: String, target_at := Vector2.INF) -> void:
	idle_heading = heading
	current_action = action
	choreography = Presentation.for_action(action,member.side=="party",member.art)
	action_duration = choreography.duration
	action_time = 0
	freeze_left = 0
	acting = true
	strike_at = home
	if target_at.is_finite() and target_at.distance_to(home)>1:
		heading = (target_at-home).normalized()
		if choreography.approach>0:
			strike_at = target_at-heading*120 if member.side=="party" else home+heading*22
			if member.art=="stoneback":
				strike_at = target_at-heading*145 if action=="stone_bash" else home+heading*85
	if member.side=="party": motion.heading_angle = heading.angle()
	_process(0)

func rest() -> void:
	acting = false
	current_action = "idle"
	stage = "idle"
	position = home
	freeze_left = 0
	if idle_heading!=Vector2.ZERO: heading = idle_heading
	if member.side=="party": motion.heading_angle = heading.angle()
	if member.side=="enemy": body.get_meta("enemy_art").play_action("idle")
	_process(0)

func contact() -> void:
	action_time = choreography.impact
	_process(0)

func hold(seconds: float) -> void:
	freeze_left = maxf(freeze_left,seconds)

func cast_origin() -> Vector2:
	return position+Vector2(heading.x*height*.18,-height*.57)

func hurt(from := Vector2.INF) -> void:
	reacting = .32
	recoil = (home-from).normalized()*12 if from.is_finite() and home.distance_to(from)>1 else Vector2(0,6)
	if member.side=="enemy": body.get_meta("enemy_art").play_action("hurt")

func _process(delta: float) -> void:
	delta*=playback_speed
	if freeze_left>0:
		var frozen := minf(delta,freeze_left)
		freeze_left-=frozen
		delta-=frozen
	elapsed+=delta
	if acting: action_time+=delta
	reacting = maxf(0,reacting-delta)
	var fallen: bool = member.hp<=0
	var previous := position
	position = home
	var pose_time := 0.0
	stage = "idle"
	if acting:
		if action_time<choreography.approach:
			stage = "approach"
			position = home.lerp(strike_at,smoothstep(0,choreography.approach,action_time))
		elif action_time<choreography.release:
			stage = "windup"
			position = strike_at
			pose_time = lerpf(.02,.27,smoothstep(choreography.approach,choreography.release,action_time))
		elif action_time<choreography.impact:
			stage = "release"
			position = strike_at
			pose_time = .29
		elif action_time<choreography.impact+choreography.recovery:
			stage = "recover"
			position = strike_at
			pose_time = lerpf(.27,.60,clampf((action_time-choreography.impact)/choreography.recovery,0,1))
		else:
			stage = "return"
			position = strike_at.lerp(home,smoothstep(choreography.impact+choreography.recovery,action_duration,action_time))
	if reacting>0: position+=recoil*sin(PI*(1-reacting/.32))
	if acting and current_action=="stone_bash":
		var shove := 0.0
		if stage=="release": shove = smoothstep(choreography.release,choreography.impact,action_time)
		elif stage=="recover": shove = 1.0
		elif stage=="return": shove = 1.0-smoothstep(choreography.impact+choreography.recovery,action_duration,action_time)
		position+=heading*26*shove
	if member.side=="enemy": body.get_meta("enemy_art").art.speed_scale = 0 if freeze_left>0 or fallen else playback_speed
	body.modulate = Color("828a99") if fallen else (Color("ffdebb") if reacting>0 else Color.WHITE)
	if member.art=="stoneback" and not fallen and reacting<=0 and member.get("boss_state",{}).get("phase",1)==2: body.modulate = Color("ffe0bf")
	body.modulate.a = .22 if fallen else 1.0
	body.position.x = sin(reacting*75)*reacting*4 if reacting>0 else 0.0
	body.position.y = 0.0
	var waiting: bool = battle_ready and not acting and reacting<=0 and not fallen
	var phase := float(posmod(hash(member.id+member.art),997))/997.0*TAU
	var breath := sin(elapsed*1.6+phase)
	body.rotation = -.14 if fallen else (breath*.018 if waiting else 0.0)
	if waiting: body.position.x+=sin(elapsed*.8+phase)*height*.004
	if member.art=="stoneback" and not fallen:
		if waiting:
			position.x+=sin(elapsed*.85+phase)*4
			body.rotation = breath*.009
		elif acting and current_action in ["stone_quake","stone_bash","stone_sweep"]:
			body.rotation = -.045*sin(PI*clampf(action_time/choreography.release,0,1)) if stage=="windup" else (.035 if stage=="release" else 0.0)
	if member.side=="party":
		var posing: bool = acting and stage in ["windup","release","recover"] and (current_action in ["attack","armour_break"] or choreography.cast)
		motion.visible = not posing
		combat.visible = posing
		blade.equip(member.get("weapon","travel_sword"))
		blade.visible = posing and (current_action in ["attack","armour_break"] or (blade.is_staff and choreography.get("cast",false))) and blade.texture!=null
		sword_paw.visible = blade.visible and member.art=="cat"
		if posing:
			if choreography.cast:
				var charge := .12+.12*clampf((action_time-choreography.approach)/choreography.windup,0,1)
				if action_time>=choreography.release: charge = lerpf(.30,.72,clampf((action_time-choreography.release)/(choreography.travel+choreography.recovery),0,1))
				combat.pose(heading,charge/.72,true)
			else: combat.pose(heading,pose_time/.60,false)
			if member.art=="dog":
				normalize_dog_strike()
				blade.rotation = combat.dog_blade_angle
				blade.z_index = 1 if combat.dog_weapon_in_front else -1
				blade.scale = Vector2.ONE*height/73.0*.82
				blade.position = combat.dog_grip-Vector2(0,-2).rotated(blade.rotation)*blade.scale
			elif not combat.weapon_pose.is_empty():
				sync_cat_sword()
		else:
			motion.tick(0 if fallen else delta,position.distance_to(previous) if stage in ["approach","return"] else 0.0,heading,member.art!="dog")
			if member.art=="dog": normalize_dog_motion()
		equipment.sync()
	elif reacting<=0:
		var action := "idle"
		if acting:
			action = {"approach":"walk","windup":"windup","release":"strike","recover":"recover","return":"walk"}.get(stage,"idle")
			if current_action in ["defend","charge"]: action = "windup" if stage=="windup" else "idle"
			if current_action in ["stone_recover","stone_stagger"]: action = "recover" if current_action=="stone_recover" else "hurt"
			elif current_action=="stone_guard": action = "windup"
			elif current_action=="stone_bash" and stage=="release": action = "bash"
		elif member.art=="stoneback" and member.statuses.has("granite_guard"): action = "windup"
		var enemy: Node2D = body.get_meta("enemy_art")
		enemy.facing = ("se" if heading.x>=0 else "sw") if heading.y>=0 else ("ne" if heading.x>=0 else "nw")
		if enemy is JourneyEnemyArt: enemy.playback_speed = playback_speed
		enemy.play_action(action)
	plant_feet()
	queue_redraw()

func sync_cat_sword() -> void:
	var grip: Vector2 = combat.source_point(combat.weapon_pose.grip)
	var tip: Vector2 = combat.source_point(combat.weapon_pose.tip)
	blade.rotation = (tip-grip).angle()+PI/2
	blade.z_index = 1
	blade.scale = Vector2.ONE*height/73.0*.82
	blade.position = grip-Vector2(0,-2).rotated(blade.rotation)*blade.scale
	# Repaint original fingers over the handle with the body's UV deformation;
	# the weapon itself retains its painted inventory colours.
	var uv := PackedVector2Array()
	var points := PackedVector2Array()
	for i in 16:
		var source: Vector2 = combat.weapon_pose.grip+Vector2.from_angle(TAU*i/16)*11
		uv.append(source)
		points.append(combat.source_point(source))
	sword_paw.uv = uv
	sword_paw.polygon = points
	sword_paw.texture = combat.texture
	sword_paw.material = combat.material

func dog_reference(direction: String) -> float:
	var reference := DogArt.cel("motion",direction,0)
	return height*float(reference.head[2])/float(reference.height)

func normalize_dog_motion() -> void:
	var factor := dog_reference(motion.facing_direction)/float(motion.dog_cel.head[2])
	motion.scale = Vector2.ONE*factor

func normalize_dog_strike() -> void:
	var entry := DogArt.cel("combat",combat.current_direction,combat.current_pose)
	var factor := dog_reference(combat.current_direction)/float(entry.head[2])
	combat.dog_body.scale = Vector2.ONE*factor
	dog_pose.sync(combat.dog_body,combat.current_direction,combat.current_pose,motion.direction_for(heading) in ["e","w"])
	combat.dog_grip = dog_pose.point(DogArt.vector(entry.weapon))*factor

func pose_contacts() -> Array:
	if member.side=="party":
		if combat.visible:
			return dog_pose.contacts(height) if member.art=="dog" else Grounding.combat_contacts(combat)
		return Grounding.sprite_contacts(motion,height,true)
	if member.art in ["raider","mauler"]: return body.get_meta("enemy_art").bandit_contacts()
	return Grounding.sprite_contacts(body.get_meta("enemy_art").art,height)

func plant_feet() -> void:
	var contacts := pose_contacts()
	if contacts.is_empty(): return
	var lowest := -INF
	body.position.y = 0
	for foot in contacts: lowest = maxf(lowest,(body.transform*foot.point).y)
	body.position.y = -lowest
	ground_contacts.clear()
	ground_center = Vector2.ZERO
	for foot in contacts:
		var point: Vector2 = body.transform*foot.point
		ground_contacts.append({"point":point,"width":foot.width})
		ground_center+=point
	ground_center/=ground_contacts.size()

func shadow(at: Vector2, radius: float, flatten: float, opacity: float) -> void:
	draw_set_transform(at,0,Vector2(1,flatten))
	# Concentric low-opacity ellipses give a soft edge without a new bitmap asset.
	for ring in 8:
		draw_circle(Vector2.ZERO,radius*(1.0-ring*.09),Color(.035,.045,.055,opacity),true,-1,true)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var opacity := .45 if member.hp<=0 else 1.0
	shadow(ground_center+Vector2(0,1),height*.29,.27,.038*opacity)
	for foot in ground_contacts:
		shadow(foot.point+Vector2(0,.7),maxf(height*.045,foot.width*.58),.25,.105*opacity)
	if member.art=="stoneback" and member.hp>0:
		var state: Dictionary = member.get("boss_state",{})
		if state.get("plan","")=="stone_quake":
			draw_set_transform(ground_center,0,Vector2(1,.32))
			for ring in 2:
				var radius: float = height*(.60+ring*.16)+sin(elapsed*3+ring)*4
				draw_arc(Vector2.ZERO,radius,.12,TAU-.12,64,Color(.91,.66,.32,.48+sin(elapsed*3)*.12),2.2,true)
			draw_set_transform(Vector2.ZERO)
		if state.get("exposed",false):
			draw_arc(Vector2(0,-height*.55),height*.36,PI*.08,PI*.92,32,Color(.91,.77,.52,.65),2,true)
	if selected or is_target:
		draw_set_transform(ground_center,0,Vector2(1,.32))
		draw_arc(Vector2.ZERO,height*.38,0,TAU,64,Color("e7c984") if not is_target else Color("fff0b9"),4,true)
		draw_arc(Vector2.ZERO,height*.42,0,TAU,64,Color(.85,.73,.44,.32),1.5,true)
		draw_set_transform(Vector2.ZERO)
	if is_target:
		var y := -height-30+sin(elapsed*5)*4
		draw_colored_polygon(PackedVector2Array([Vector2(-10,y),Vector2(10,y),Vector2(0,y+13)]),Color("ffe5a2"))
	if member.defending and member.hp>0:
		draw_arc(Vector2(0,-height*.42),height*.38,-PI*.82,-PI*.18,30,Color(.65,.89,.86,.75),4,true)
