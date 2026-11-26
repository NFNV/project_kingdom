@tool
extends Node2D
## Foot-registered painted gates. Add to the actor's Y-sorted world layer.
const ATLAS := preload("res://experiments/anime_hub_demo_v07/assets/moonlight/adventure_v01/gates_and_charm.png")
@export_range(0,4,1) var frame := 0:
	set(value):
		frame = value
		queue_redraw()
@export var draw_height := 220.0:
	set(value):
		draw_height = value
		queue_redraw()

func _draw() -> void:
	var source := Rect2((frame%3)*512,(frame/3)*512,512,512)
	draw_texture_rect_region(ATLAS,Rect2(-draw_height*.5,-draw_height*.90,draw_height,draw_height),source)
