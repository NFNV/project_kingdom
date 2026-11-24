extends "res://experiments/anime_hub_demo_v07/tools/cat_sword.gd"
## Raised ready carry for the lab. Attack drawings keep their existing blade.
const Occlusion := preload("res://experiments/combat_lab_v01/equipment_occlusion.gd")
var body_overlay: Node2D

func _ready() -> void:
	body_overlay = Occlusion.new()
	add_child(body_overlay)

func sync_pose() -> void:
	if actor.sprite.is_dog() and actor.swing>0:
		if is_instance_valid(body_overlay): body_overlay.hide()
		super.sync_pose()
		return
	var was_visible := visible
	visible = actor.active and actor.is_in_combat() and actor.hub.state.equipped_id("weapon")!="" and actor.swing<=0 and actor.roll_left<=0
	if not visible: return
	var facing: String = actor.sprite.facing_direction
	hand_anchor = Pose.hand(actor,"weapon")
	# Follow the drawn wrist, with the blade upright outside the shoulder.
	# Mirrored dog views have different near hands from the cat drawings.
	var outward := signf(hand_anchor.x)
	if is_zero_approx(outward): outward = 1 if actor.sprite.facing_direction in ["n","ne","nw"] else -1
	var length: float = actor.sprite.display_height*.38
	var direction := Vector2(outward,-1).normalized()
	rotation = direction.angle()+PI*.5
	scale = Vector2.ONE*length/40.0
	position = hand_anchor-Vector2(0,-2).rotated(rotation)*scale
	near_hand = not actor.sprite.is_dog() and facing in ["e","se","s","ne"] and Pose.measured(actor,"weapon")
	var in_front: bool = facing not in ["n","nw"] if actor.sprite.is_dog() else near_hand
	Pose.order(actor,self,not in_front)
	modulate = actor.sprite.modulate
	var key: String = actor.sprite.animation+"/"+str(actor.sprite.frame)
	if not was_visible or key!=pose_key: reset_physics_interpolation()
	pose_key = key
	if is_instance_valid(body_overlay):
		body_overlay.visible = in_front
		body_overlay.sync(actor,near_hand,hand_anchor)
	queue_redraw()
