extends Node2D
## Reusable native wind / blast presentation, with a single timed detonation.
var lab: Node2D
var source: Node2D
var kind := "wind"
var elapsed := 0.0
var start := Vector2.ZERO
var goal := Vector2.ZERO
var heading := Vector2.RIGHT
var detonated := false
var hits := 0

func _physics_process(delta: float) -> void:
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
	queue_redraw()

func _draw() -> void:
	if kind=="bomb" and elapsed<1.1:
		var height := sin(clampf(elapsed/.5,0,1)*PI)*55
		draw_set_transform(Vector2.ZERO,0,Vector2(1,.65))
		draw_circle(Vector2.ZERO,95,Color("d0a565",.06+elapsed*.05))
		draw_arc(Vector2.ZERO,95,-PI/2,-PI/2+TAU*clampf(elapsed/1.1,0,1),48,Color("dbbf80",.65),1.5,true)
		draw_set_transform(Vector2(0,-12-height))
		draw_circle(Vector2.ZERO,9,Color("253e39"))
		draw_circle(Vector2.ZERO,9,Color("bd9e61"),false,2,true)
		draw_line(Vector2(2,-7),Vector2(5,-15),Color("ecd597"),2,true)
		draw_circle(Vector2(5,-15),2.5,Color("fff0ab"))
	else:
		var t := elapsed if kind=="wind" else elapsed-1.1
		var ink := Color("b3f3d8") if kind=="wind" else Color("f3cd89")
		var radius := (180.0 if kind=="wind" else 95.0)*clampf(t/.3,0,1)
		var alpha := 1.0-clampf(t/.5,0,1)
		draw_set_transform(Vector2(0,-12),0,Vector2(1,.65))
		for i in 3:
			var begin := heading.angle()-1.30 if kind=="wind" else float(i)
			var end := heading.angle()+1.30 if kind=="wind" else float(i)+TAU*.8
			draw_arc(Vector2.ZERO,maxf(1,radius-i*9),begin,end,48,Color(ink,alpha*.55),2,true)
		for i in 12:
			var angle := heading.angle()-1.25+float(i)*2.5/11 if kind=="wind" else float(i)*TAU/12+t*2
			var axis := Vector2.from_angle(angle)
			draw_line(axis*radius*.7,axis*(radius+12),Color(ink,alpha),2,true)
