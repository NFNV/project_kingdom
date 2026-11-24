extends RefCounted
## Per-enemy pressure. Does not own enemy AI, rewards, or saved defeat IDs.
const Readout := preload("res://experiments/combat_lab_v01/stagger_readout.gd")
var actor: Node2D
var maximum := 70.0
var amount := 0.0
var delay := 0.0
var opening := 0.0
var guard := 60.0
var guard_delay := 0.0
var guard_broken := 0.0

func tick(delta: float) -> void:
	guard_broken = maxf(0,guard_broken-delta)
	guard_delay = maxf(0,guard_delay-delta)
	if guard_delay<=0 and guard_broken<=0: guard = minf(60,guard+12*delta)
	if not actor.active:
		clear()
		return
	if opening>0:
		opening = maxf(0,opening-delta)
		actor.stagger = opening
		if opening<=0: clear()
		return
	var recovery_time := maxf(0,delta-delay)
	delay = maxf(0,delay-delta)
	amount = maxf(0,amount-30*recovery_time)

func clear() -> void:
	amount = 0
	delay = 0
	opening = 0

func break_for(duration: float) -> void:
	if opening>0 or not actor.active: return
	opening = duration
	amount = maximum
	actor.stagger = duration
	actor.windup = 0
	actor.swing = 0
	actor.cooldown = maxf(actor.cooldown,duration+.15)
	actor.combo_step = 1
	actor.intent = Vector2.ZERO
	actor.route.clear()
	actor.state = "hurt"
	actor._update_animation(0,0)

func pressure(value: float) -> void:
	if not actor.active:
		clear()
		return
	if opening>0:
		actor.stagger = opening
		return
	amount = minf(maximum,amount+value)
	delay = 1.4
	if amount>=maximum:
		break_for(.9 if maximum>70 else 1.15)
		actor.hub.impact(actor.position,"",Color("f2ebd7"),.075)

func draw_on(canvas: CanvasItem, rect: Rect2) -> void:
	Readout.draw_on(canvas,rect,amount,maximum,opening>0)
