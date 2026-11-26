extends Node2D
## Reuses the painted spell sheets; caller owns timing and lifetime.
const Sheets := preload("res://experiments/combat_lab_v01/spell_vfx.gd").SHEETS
var kind := "slash"
var playback_speed := 1.0
var elapsed := 0.0
var duration := .65
var words := ""
var ink := Color("fff0c5")
var size_factor := 1.0

func _process(delta: float) -> void:
 elapsed+=delta*playback_speed
 if elapsed>=duration: queue_free()
 queue_redraw()

func _draw() -> void:
 var t := elapsed/duration
 var alpha := 1.0-smoothstep(.55,1,t)
 var center := Vector2(0,-105)
 if kind in ["dart","wind","blast"]:
  var sheet: Texture2D = Sheets[kind]
  var cell := sheet.get_size()/2
  var frame := mini(3,int(t*4))
  var extent := Vector2(290,290)*size_factor
  if kind=="dart": extent = Vector2(310,180)*size_factor
  draw_texture_rect_region(sheet,Rect2(center-extent*.5,extent),Rect2(Vector2(frame%2,frame/2)*cell,cell),Color(1,1,1,alpha))
 elif kind=="slash":
  if t<.65:
   var end := center+Vector2(88,-80)*(1.0-t)
   var start := center+Vector2(-80,65)*(1.0-t*.4)
   draw_line(start,end,Color(.95,.86,.62,alpha),13*(1-t),true)
   draw_line(start,end,Color(1,1,1,alpha),4,true)
 elif kind in ["heal","mana","guard","charge"]:
  var glow := Color("9be1bb") if kind=="heal" else (Color("9bcfe8") if kind=="mana" else Color("e2bc78"))
  for i in 3:
   draw_arc(center,25+t*85+i*12,-PI*.8,PI*.8,40,Color(glow,alpha*(1.0-i*.2)),2,true)
  for i in 9:
   var at := center+Vector2.from_angle(i*TAU/9+elapsed)*Vector2(65,85)*(1-t*.4)
   draw_circle(at,2.5,Color(glow,alpha),true,-1,true)
 if not words.is_empty():
  var point := center+Vector2(-110,-50-t*40)
  draw_string_outline(ThemeDB.fallback_font,point,words,HORIZONTAL_ALIGNMENT_CENTER,220,30,5,Color("1d302c",alpha))
  draw_string(ThemeDB.fallback_font,point,words,HORIZONTAL_ALIGNMENT_CENTER,220,30,Color(ink,alpha))
