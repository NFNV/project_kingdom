@tool
extends Path2D

@export_enum("Packed earth:0","Shell gravel:1","Stone paving:2","Forest dirt:3") var surface := 0:
	set(value):
		surface = value
		queue_redraw()
@export_range(0.0,1.0,.05) var wear := .7
@export_range(0.0,.15,.01) var width_variation := .06
@export_range(1.0,20.0,.25) var width := 8.0:
	set(value):
		width = value
		queue_redraw()

func _ready() -> void:
	if Engine.is_editor_hint() and curve!=null:
		curve.changed.connect(queue_redraw)

func _draw() -> void:
	if Engine.is_editor_hint() and curve!=null and curve.point_count>1:
		var color: Color = [Color("d4ac73"),Color("f0d7a9"),Color("bbb8a2"),Color("ab8a5d")][surface]
		draw_polyline(curve.get_baked_points(),color,width,true)
