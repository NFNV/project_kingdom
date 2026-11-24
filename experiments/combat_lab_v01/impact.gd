extends Node2D
var words := "BLOCK"
var ink := Color("efd29b")
var elapsed := 0.0
var contact_offset := Vector2.INF
var lab: Node2D

func _process(delta: float) -> void:
	if lab.paused: return
	elapsed += delta
	if elapsed>.7: queue_free()
	queue_redraw()

func _draw() -> void:
	var alpha := 1.0-smoothstep(.25,.70,elapsed)
	var center := Vector2(0,-48) if contact_offset==Vector2.INF else contact_offset
	if elapsed<.2:
		for i in 8:
			var axis := Vector2.from_angle(float(i)*TAU/8)
			draw_line(center+axis*(5+elapsed*60),center+axis*(16+elapsed*95),Color(ink,alpha),2,true)
	if words.is_empty(): return
	var at := Vector2(-110,-115-elapsed*22)
	draw_string_outline(ThemeDB.fallback_font,at,words,HORIZONTAL_ALIGNMENT_CENTER,220,15,4,Color("22362f",alpha))
	draw_string(ThemeDB.fallback_font,at,words,HORIZONTAL_ALIGNMENT_CENTER,220,15,Color(ink,alpha))
