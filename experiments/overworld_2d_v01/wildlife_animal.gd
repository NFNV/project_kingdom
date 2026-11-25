extends Node2D
## Decorative, non-blocking wildlife. All simulation uses map units, never pixels.
@export_enum("bunny", "bird", "gull", "crab") var species := "bunny"
@export var sheet: Texture2D
## One scale for the entire sheet; never resize individual poses to their bounds.
@export var cell_height := 1.65
@export var alert_radius := 7.0
@export var flight_height := 2.8
var world: Node2D
var ground := Vector2.ZERO
var center := Vector2.ZERO
var home := Vector2.ZERO
var radius := 4.0
var state := "sleep"
var elapsed := 0.0
var state_time := 0.0
var wait_left := 0.0
var opacity := 0.0
var elevation := 0.0
var heading := 1.0
var target := Vector2.ZERO
var move_start := Vector2.ZERO
var travel_duration := 1.0
var resting_pose := 0
var retiring := false
var retire_time := 0.0
var random := RandomNumberGenerator.new()
var frames: Array[Texture2D] = []

func configure(owner_world: Node2D, at: Vector2, shelter: Vector2, territory: Vector2, reach: float, seed_value: int) -> void:
	world = owner_world
	ground = at
	home = shelter
	center = territory
	radius = reach
	elevation = ground_height(ground)
	random.seed = seed_value
	heading = -1.0 if random.randf()<.5 else 1.0
	for index in 6:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2((index%3)*512,(index/3)*512,512,512)
		atlas.filter_clip = true
		frames.append(atlas)
	elapsed = random.randf()*10
	wait_left = random.randf_range(1,4)
	if activity(world.day_phase)>.05:
		state = "rest"
		opacity = activity(world.day_phase)
	else:
		ground = home

static func activity(phase: float) -> float:
	phase = fposmod(phase,4.0)
	return smoothstep(.02,.16,phase)*(1.0-smoothstep(1.80,2.0,phase))

func is_bird() -> bool:
	return species in ["bird","gull"]

func ground_valid(at: Vector2) -> bool:
	return world.can_stand(at)

func ground_height(_at: Vector2) -> float:
	return 0.0

func can_travel_to(candidate: Vector2, fleeing: bool) -> bool:
	if not is_bird(): return safe_path(ground,candidate) and safe_path(home,candidate)
	return fleeing or safe_path(ground,candidate)

func move_state(fleeing: bool) -> String:
	if is_bird(): return "flight" if fleeing else "step"
	if fleeing: return "flee"
	return "scuttle" if species=="crab" else "hop"

func safe_path(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(1,ceili(a.distance_to(b)/.25))
	for i in range(steps+1):
		if not ground_valid(a.lerp(b,float(i)/steps)): return false
	return true

func goal_around(origin: Vector2, fleeing := false) -> Vector2:
	var away: Vector2 = (ground-world.player).normalized()
	if away.is_zero_approx(): away = Vector2.RIGHT
	for attempt in 24:
		var direction: Vector2 = away.rotated(random.randf_range(-.9,.9)) if fleeing else Vector2.from_angle(random.randf()*TAU)
		var distance := random.randf_range(1.5,3.5) if fleeing else random.randf_range(.7,2.6)
		var candidate: Vector2 = origin+direction*distance
		var reach := radius+4.0 if fleeing and is_bird() else radius
		if candidate.distance_to(center)>reach or not ground_valid(candidate): continue
		if fleeing and candidate.distance_to(world.player)<ground.distance_to(world.player)+.5: continue
		if not can_travel_to(candidate,fleeing): continue
		return candidate
	return ground

func begin_move(destination: Vector2, next_state: String) -> void:
	move_start = ground
	target = destination
	state = next_state
	state_time = 0
	var speed := 6.0 if next_state in ["flee","flight"] else 2.2
	if is_bird(): speed = 7.0 if next_state=="flight" else 1.5
	elif species=="crab": speed = 4.2 if next_state=="flee" else 1.8
	travel_duration = maxf(.3,ground.distance_to(target)/speed)
	if absf(target.x-ground.x)>.1: heading = signf(target.x-ground.x)

func rest() -> void:
	state = "rest"
	state_time = 0
	elevation = ground_height(ground)
	resting_pose = random.randi_range(0,2) if is_bird() else [0,1,5][random.randi_range(0,2)]
	wait_left = random.randf_range(1.3,4.5)

func tick(delta: float, phase: float) -> void:
	elapsed += delta
	state_time += delta
	var daylight := activity(phase)
	var winding_down := fposmod(phase,4.0)>=1.80 or fposmod(phase,4.0)<.02
	# A journey can enter the overworld at midnight or skip time at a bed.
	# Never flash a daytime population during that first night frame.
	if daylight<=.001:
		if state!="sleep": sleep_at_home()
		return
	if state=="sleep":
		if winding_down: return
		wait_left -= delta
		if wait_left>0: return
		ground = home
		rest()
	if winding_down:
		retire_time += delta
		if not retiring:
			retiring = true
			begin_move(home,move_state(true) if is_bird() else move_state(false))
	else:
		retiring = false
		retire_time = 0
	opacity = move_toward(opacity,daylight,delta*.8)
	if retire_time>9:
		sleep_at_home()
		return
	if retiring and state=="rest": return
	if not retiring and state=="rest" and ground.distance_to(world.player)<alert_radius:
		var escape := goal_around(ground,true)
		if escape!=ground:
			begin_move(escape,move_state(true))
	if state=="rest":
		wait_left -= delta
		if wait_left<=0:
			var destination := goal_around(center if ground.distance_to(center)>radius else ground)
			if destination==ground: rest()
			else: begin_move(destination,move_state(false))
		return
	var t := clampf(state_time/travel_duration,0,1)
	var next := move_start.lerp(target,t)
	if (not is_bird() or state=="step") and not safe_path(ground,next):
		rest()
		return
	ground = next
	if state=="flight": elevation = lerpf(ground_height(move_start),ground_height(target),t)+sin(t*PI)*flight_height
	elif species=="bunny": elevation = absf(sin(state_time*PI*3.4))*(.30 if state=="flee" else .18)
	else: elevation = 0
	if t>=1: rest()

func sleep_at_home() -> void:
	state = "sleep"
	ground = home
	elevation = 0
	opacity = 0
	wait_left = random.randf_range(.2,3.0)

func frame_index() -> int:
	if state=="flight": return 3+[0,1,2,1][int(elapsed*12)%4]
	if species=="crab" and state in ["scuttle","flee"]: return [2,3,4,3][int(state_time*12)%4]
	if state in ["hop","flee"]: return [2,3,4,0][int(state_time*10)%4]
	if state=="step": return 0
	return resting_pose

func draw_projected(canvas: Node2D) -> void:
	var depth: float = world.view_point(ground).y
	if depth<4 or opacity<=.001: return
	var size: float = world.FOCAL*cell_height/depth
	var shade: Color = world.light_tint.lerp(world.lighting.haze,smoothstep(80,330,depth)*.7)
	var limit: float = world.horizon_radius()
	shade.a = opacity*(1.0-smoothstep(limit-6,limit,ground.distance_to(world.camera_ground)))
	var at: Vector2 = world.project(ground)
	var shadow_width: float = world.FOCAL*(.46 if species=="bunny" else (.34 if species in ["gull","crab"] else .22))/depth
	canvas.draw_set_transform(at,world.surface_rotation(ground),Vector2(shadow_width,shadow_width*.32))
	canvas.draw_circle(Vector2.ZERO,1,Color(0.08,.13,.07,shade.a*.24/(1+elevation)))
	canvas.draw_set_transform(world.project(ground,elevation),world.surface_rotation(ground),Vector2(heading,1))
	# Common cell/foot registration preserves body size in all animation poses.
	canvas.draw_texture_rect(frames[frame_index()],Rect2(-size*.5,-size*.85,size,size),false,shade)
	canvas.draw_set_transform(Vector2.ZERO)
