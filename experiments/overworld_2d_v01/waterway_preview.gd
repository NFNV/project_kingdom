@tool
extends Node2D
## Edit the shared Resource in the Inspector; terrain and collision use it too.
@export var waterways: Resource = preload("res://experiments/overworld_2d_v01/regional_water.tres")
func _ready() -> void:
 if Engine.is_editor_hint() and not waterways.changed.is_connected(queue_redraw): waterways.changed.connect(queue_redraw)
 queue_redraw()
func _draw() -> void:
 if not Engine.is_editor_hint(): return
 for index in waterways.ponds.size():
  var points := PackedVector2Array()
  for point in waterways.pond_outline(index): points.append(Vector2(point.x,-point.y))
  draw_colored_polygon(points,Color("5795a0"))
  points.append(points[0])
  draw_polyline(points,Color("a8a071"),1.0,true)
 for index in waterways.streams.size():
  var points := PackedVector2Array()
  for point in waterways.stream_path(index): points.append(Vector2(point.x,-point.y))
  draw_polyline(points,Color("a8a071"),waterways.stream_widths[index]+1.4,true)
  draw_polyline(points,Color("5795a0"),waterways.stream_widths[index],true)
