extends Control
## Compact ink icons with remaining affected turns; no new character artwork.
var statuses := {}
func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE
func _draw() -> void:
 var index := 0
 var start := maxf(10,(size.x-(36+maxi(0,statuses.size()-1)*54))*.5+10)
 for id in statuses:
  var at := Vector2(start+index*54,10)
  var ink := Color("e7b465") if id=="burn" else (Color("e98b70") if id=="defence_down" else Color("b9d294"))
  draw_circle(at,10,Color("43311f"),true,-1,true)
  draw_arc(at,10,0,TAU,24,Color("c6a569"),1,true)
  if id=="burn":
   draw_colored_polygon(PackedVector2Array([at+Vector2(-5,5),at+Vector2(-6,0),at+Vector2(-1,-8),at+Vector2(0,-1),at+Vector2(4,-5),at+Vector2(6,2),at+Vector2(3,6)]),ink)
  elif id=="defence_down":
   draw_polyline(PackedVector2Array([at+Vector2(-5,-6),at+Vector2(-6,2),at+Vector2(-1,7),at+Vector2(2,2),at+Vector2(-1,-1),at+Vector2(4,-6)]),ink,2,true)
  elif id=="granite_guard":
   draw_polyline(PackedVector2Array([at+Vector2(-6,-5),at+Vector2(0,-7),at+Vector2(6,-5),at+Vector2(5,2),at+Vector2(0,7),at+Vector2(-5,2),at+Vector2(-6,-5)]),ink,2,true)
  else:
   draw_line(at+Vector2(0,7),at+Vector2(0,-6),ink,2,true)
   draw_polyline(PackedVector2Array([at+Vector2(-5,-1),at+Vector2(0,-6),at+Vector2(5,-1)]),ink,2,true)
  draw_string(ThemeDB.fallback_font,at+Vector2(15,5),str(statuses[id].turns),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("493423"))
  index+=1
