@tool
extends Marker2D
## Saved map coordinates: east = x, north = -y. Drag these in GreenshireLayout.
@export_enum("bunny", "bird", "gull", "crab") var species := "bunny":
	set(value):
		species = value
		queue_redraw()
@export_range(1, 8, 1) var amount := 2
@export_range(1.0, 12.0, .25) var radius := 4.0:
	set(value):
		radius = value
		queue_redraw()
@export var pattern_seed := 71
## Gulls only: height above the explicitly placed rock at the shelter dot.
@export_range(0.0,3.0,.05) var perch_height := 0.0
## Editor-space offset to the burrow / roost; put it beside shelter.
@export var shelter_offset := Vector2.ZERO:
	set(value):
		shelter_offset = value
		queue_redraw()

func _draw() -> void:
	if not Engine.is_editor_hint(): return
	var color := Color("ecdcb5") if species=="bunny" else Color("b2d8df")
	draw_circle(Vector2.ZERO,radius,Color(color,.08))
	draw_arc(Vector2.ZERO,radius,0,TAU,48,color,.12,true)
	draw_line(Vector2.ZERO,shelter_offset,color,.1,true)
	draw_circle(shelter_offset,.28,color)
	draw_string(ThemeDB.fallback_font,Vector2(radius+.5,0),species+" ×"+str(amount),HORIZONTAL_ALIGNMENT_LEFT,-1,2,color)
