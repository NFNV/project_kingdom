extends Node2D
## Painted wind / blast presentation, with a single timed detonation.
const SpellVFX := preload("res://experiments/combat_lab_v01/spell_vfx.gd")
const Flask := preload("res://experiments/combat_lab_v01/assets/skills/moonfire.png")
var lab: Node2D
var source: Node2D
var kind := "wind"
var elapsed := 0.0
var start := Vector2.ZERO
var goal := Vector2.ZERO
var heading := Vector2.RIGHT
var detonated := false
var hits := 0
var visual: Node2D

func _ready() -> void:
	visual = SpellVFX.new()
	visual.kind = "blast" if kind=="bomb" else "wind"
	add_child(visual)
	update_visual()

func update_visual() -> void:
	visual.visible = kind=="wind" or detonated
	visual.present(elapsed if kind=="wind" else maxf(0,elapsed-1.1),heading)

func _physics_process(delta: float) -> void:
	if lab.transitioning or not is_instance_valid(source) or not source.active or not lab.player.active:
		queue_free()
		return
	if lab.paused or lab.hit_stop>0: return
	elapsed += delta
	if kind=="bomb":
		position = start.lerp(goal,clampf(elapsed/.5,0,1))
		if elapsed>=1.1 and not detonated:
			detonated = true
			for target in lab.dogs:
				if target.active and source.ground_vector(target.position-position).length()<=95 and lab.clear_line(position,target.position):
					lab.tool_hit(source,target,"bomb")
					hits += 1
			lab.impact(position,"MOONFIRE",Color("edc785"),.065)
		if elapsed>1.6: queue_free()
	elif elapsed>.5: queue_free()
	update_visual()
	queue_redraw()

func _draw() -> void:
	if kind=="bomb" and elapsed<1.1:
		var height := sin(clampf(elapsed/.5,0,1)*PI)*55
		draw_set_transform(Vector2.ZERO,0,Vector2(1,.65))
		draw_circle(Vector2.ZERO,95,Color("d0a565",.06+elapsed*.05))
		draw_arc(Vector2.ZERO,95,-PI/2,-PI/2+TAU*clampf(elapsed/1.1,0,1),48,Color("dbbf80",.65),1.5,true)
		draw_set_transform(Vector2(0,-12-height),elapsed*TAU*.7)
		draw_texture_rect(Flask,Rect2(-14,-19,28,28),false)
