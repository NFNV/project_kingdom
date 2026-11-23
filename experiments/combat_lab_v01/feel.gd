extends RefCounted
## Cumulative travel keeps a short planted step independent of the physics rate.
const Timing := preload("res://experiments/anime_hub_demo_v07/tools/combat_timing.gd")
# Largest connected orange-fur patch in idle frame 0, measured in source
# pixels using alpha >= 220, hue .045–.15, saturation > .32, value > .6.
# Combat's head_width uses this patch; locomotion's older measurements do not.
# Keep this correction local to the study; do not alter the campaign sheets.
const HEAD_WIDTHS := {"e":109.0,"se":125.0,"s":150.0,"sw":132.0,"w":113.0,"nw":105.0,"n":114.0,"ne":129.0}

static func travel(move: Resource, elapsed: float) -> float:
	var start: float = maxf(0,move.contact-.075)
	var end: float = minf(move.contact_end,move.contact+.055)
	return move.step_distance*smoothstep(start,end,elapsed)

static func pose_progress(move: Resource, elapsed: float) -> float:
	var power: bool = move.art=="overhead"
	var duration := Timing.WIND_DURATION if power else Timing.LIGHT_DURATION
	var contact := Timing.WIND_RELEASE if power else Timing.LIGHT_CONTACT
	var end := .42 if power else Timing.LIGHT_END_CONTACT
	var time: float
	if elapsed<move.contact:
		# A charged cleave is already raised: do not redraw the sheathing pose
		# when the charge button is released.
		time = lerpf(.10 if power else .025,contact,clampf(elapsed/move.contact,0,1))
	elif elapsed<move.contact_end:
		time = lerpf(contact,end,(elapsed-move.contact)/(move.contact_end-move.contact))
	else:
		time = lerpf(end,duration,clampf((elapsed-move.contact_end)/(move.duration-move.contact_end),0,1))
	return time/duration

static func view_reference(sprite: AnimatedSprite2D, facing: Vector2) -> Dictionary:
	# Combat has four drawn views; locomotion has eight. Match the incoming
	# view's head size and ground registration instead of imposing a diagonal's.
	var direction: String = sprite.direction_for(facing)
	var entry: Dictionary = sprite.metadata[direction]
	var idle: Dictionary = entry.body_registration.idle
	var factor: float = sprite.display_height/float(entry.height)
	return {"width":float(HEAD_WIDTHS[direction])*float(idle.poses[0].scale)*factor,
		"height":float(idle.head_ground_height)*factor}
