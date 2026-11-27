extends Node2D
## Registered painted equipment: its clock is driven by the actor's physics.
const Pose := preload("res://experiments/anime_hub_demo_v07/tools/equipment_pose.gd")
const SHEET := preload("res://experiments/combat_lab_v01/assets/shields/leaf_shield_views.png")
const HEIGHT_RATIO := .30
const Occlusion := preload("res://experiments/combat_lab_v01/equipment_occlusion.gd")
static var views: Array = []
static var textures: Array[AtlasTexture] = []
var actor: CharacterBody2D
var image: Sprite2D
var body_overlay: Node2D
var equipped := ""
var hand_anchor := Vector2.ZERO
var pose_key := ""
var guard_blend := 0.0
var reaction_left := 0.0
var reaction_duration := .24
var reaction_kind := ""
var view_index := 1
var phase := "carry"

func _ready() -> void:
	if views.is_empty():
		views = JSON.parse_string(FileAccess.get_file_as_string("res://experiments/combat_lab_v01/assets/shields/registration.json")).views
		for view in views:
			var texture := AtlasTexture.new()
			texture.atlas = SHEET
			texture.region = Rect2(view.region[0],view.region[1],view.region[2],view.region[3])
			texture.filter_clip = true
			textures.append(texture)
	image = Sprite2D.new()
	image.centered = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(image)
	body_overlay = Occlusion.new()
	add_child(body_overlay)
	sync_pose()

func tick(delta: float) -> void:
	guard_blend = move_toward(guard_blend,1.0 if actor.guarding else 0.0,delta/(.12 if actor.guarding else .18))
	reaction_left = maxf(0,reaction_left-delta)
	sync_pose()

func react(kind: String) -> void:
	reaction_kind = kind
	reaction_duration = .40 if kind=="break" else .24
	reaction_left = reaction_duration
	if kind in ["parry","block"]: guard_blend = maxf(guard_blend,.85)
	sync_pose()

func contact_point() -> Vector2:
	var view: Dictionary = views[view_index]
	var center := Vector2(view.region[2],view.region[3])*.5+image.offset
	return actor.get_parent().to_local(image.to_global(center))

func sync_pose() -> void:
	if not is_instance_valid(image): return
	# JourneyPlayer inherits the old rig for movement; its shield is no longer
	# part of the turn-based game's presentation. Keep the node for that rig's
	# existing callbacks, and prevent saved gear/timers from drawing it again.
	if actor.hub.get("turn_based_enabled")==true:
		hide()
		return
	equipped = actor.hub.state.equipped_id("shield")
	var was_visible := visible
	visible = actor.active and actor.is_in_combat() and equipped!="" and actor.swing<=0 and actor.roll_left<=0 and actor.cast_left<=0 and not actor.charging
	if not visible: return
	var facing: String = actor.sprite.facing_direction
	var rear := facing in ["n","ne","nw"]
	var mirrored := facing in ["w","sw","nw"]
	var side := -1.0 if mirrored else 1.0
	var open := guard_blend
	var swipe := 0.0
	phase = "guard" if actor.guarding else ("lowering" if guard_blend>0 else "carry")
	if actor.parry_left>0:
		var time: float = actor.PARRY_DURATION-actor.parry_left
		if time<actor.PARRY_START:
			phase = "parry_windup"
			swipe = -.30*smoothstep(0,actor.PARRY_START,time)
			open = .5*smoothstep(0,actor.PARRY_START,time)
		elif time<=actor.PARRY_END:
			phase = "parry_active"
			swipe = lerpf(-.30,.55,smoothstep(actor.PARRY_START,actor.PARRY_END,time))
			open = 1
		else:
			phase = "parry_recovery"
			var recover := smoothstep(actor.PARRY_END,actor.PARRY_DURATION,time)
			swipe = .55*(1.0-recover)
			open = 1.0-recover
	var recoil := 0.0
	var light := .15 if phase=="parry_active" else 0.0
	if reaction_left>0:
		var age := reaction_duration-reaction_left
		recoil = cos(age*42)*exp(-age*14)*(.50 if reaction_kind=="break" else .22)
		light = maxf(light,reaction_left/reaction_duration*(.30 if reaction_kind=="parry" else .18))
		phase = "guard_break" if reaction_kind=="break" else ("parry_success" if reaction_kind=="parry" else "block_recoil")
	# An angled face gives the resting side view thickness; the edge painting
	# alone reads as a stick hanging from the hand.
	view_index = 3 if rear else (0 if open>.7 else 1)
	var view: Dictionary = views[view_index]
	image.texture = textures[view_index]
	image.flip_h = mirrored
	var grip := Vector2(view.grip[0],view.grip[1])
	image.offset = Vector2(grip.x-float(view.region[2]) if mirrored else -grip.x,-grip.y)
	image.scale = Vector2.ONE*(actor.sprite.display_height*HEIGHT_RATIO)/float(view.region[3])
	if facing in ["e","w"]: image.scale.x *= lerpf(.60,.85,open)
	image.rotation = 0
	rotation = side*(lerpf(-.10,.035,guard_blend)+swipe+recoil)
	hand_anchor = Pose.hand(actor,"shield")
	# The painted rear handle stays exactly on the drawn palm. Do not translate
	# the shield to clear the face: that disconnects the grip from the arm.
	position = hand_anchor
	Pose.order(actor,self,facing in ["n","ne"] or not Pose.measured(actor,"shield"))
	var ink: Color = actor.sprite.modulate
	if equipped=="ironleaf_shield": ink *= Color("e1edf1")
	image.modulate = ink.lerp(Color("d2fff1") if reaction_kind=="parry" or phase=="parry_active" else Color("fff0c9"),light)
	var key: String = actor.sprite.animation+"/"+str(actor.sprite.frame)
	if not was_visible or key!=pose_key: reset_physics_interpolation()
	pose_key = key
	# On the visible rear face, the original painted paw overlaps the leather
	# handle. Front views correctly hide that paw behind the shield face.
	# The head overlaps the rim naturally in a tucked sprint. Keep equipment
	# size and grip stable rather than shrinking it or pushing it off the arm.
	body_overlay.sync(actor,view_index==3 and Pose.measured(actor,"shield"),hand_anchor)
