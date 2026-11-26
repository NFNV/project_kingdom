extends Node2D
## Reuses the painted spell sheets; caller owns timing and lifetime.
const SkillArt := preload("res://experiments/combat_lab_v01/skill_art.gd")
const Sheets := preload("res://experiments/combat_lab_v01/spell_vfx.gd").SHEETS
var kind := "slash"
var playback_speed := 1.0
var elapsed := 0.0
var duration := .65
var words := ""
var ink := Color("fff0c5")
var size_factor := 1.0
var mode := "impact"
var destination := Vector2.ZERO
var anchor_height := 105.0
var freeze_left := 0.0

func hold(seconds: float) -> void:
 freeze_left = maxf(freeze_left,seconds)

func _process(delta: float) -> void:
 delta*=playback_speed
 var frozen := minf(delta,freeze_left)
 freeze_left-=frozen
 elapsed+=delta-frozen
 if elapsed>=duration: queue_free()
 queue_redraw()

func _draw() -> void:
 var t := elapsed/duration
 var alpha := 1.0-smoothstep(.55,1,t)
 var center := Vector2(0,-anchor_height)
 if mode=="gather":
  var glow := Color("a9d7ef") if kind=="dart" else (Color("f8c17c") if kind=="blast" else Color("b4e6bc"))
  var pulse := sin(t*PI)
  for i in 3:
   draw_arc(Vector2.ZERO,18+i*9+pulse*8,-PI*.8+t*2,PI*.6+t*2,40,Color(glow,pulse*.7),2,true)
  var icon: Texture2D = SkillArt.SKILLS[{"dart":0,"wind":1,"blast":2}.get(kind,0)].texture
  draw_texture_rect(icon,Rect2(Vector2(-28,-28),Vector2(56,56)),false,Color(1,1,1,pulse*.8))
  return
 if mode=="travel":
  var point := destination*t
  if kind=="blast":
   point.y-=sin(t*PI)*75
   draw_set_transform(point,-.35+t*1.5)
   draw_texture_rect(SkillArt.SKILLS[2].texture,Rect2(Vector2(-30,-35),Vector2(60,70)),false)
  else:
   draw_set_transform(point,destination.angle())
   var sheet: Texture2D = Sheets[kind]
   var cell := sheet.get_size()/2
   var frame := mini(3,int(t*4))
   var extent := Vector2(160,95) if kind=="dart" else Vector2(180,180)
   draw_texture_rect_region(sheet,Rect2(-extent*.5,extent),Rect2(Vector2(frame%2,frame/2)*cell,cell))
  draw_set_transform(Vector2.ZERO)
  return
 if kind in ["dart","wind","blast"]:
  var sheet: Texture2D = Sheets[kind]
  var cell := sheet.get_size()/2
  var frame := mini(3,int(t*4))
  var extent := Vector2(290,290)*size_factor
  if kind=="dart": extent = Vector2(310,180)*size_factor
  draw_texture_rect_region(sheet,Rect2(center-extent*.5,extent),Rect2(Vector2(frame%2,frame/2)*cell,cell),Color(1,1,1,alpha))
 elif kind in ["slash","dart_hit"]:
  var contact := 1.0-smoothstep(.05,.38,t)
  var tint := Color("f5d99b") if kind=="slash" else Color("b8e7ff")
  if contact>0:
   for i in 8:
    var axis := Vector2.from_angle(i*TAU/8+.2)
    draw_line(center+axis*(6+t*30),center+axis*(17+t*65),Color(tint,contact),2.5,true)
   if kind=="slash":
    var axis := Vector2(.75,-.66)
    var side := axis.orthogonal()*3.5*contact
    draw_colored_polygon(PackedVector2Array([center-axis*42,center+side,center+axis*42,center-side]),Color(1,.97,.83,contact))
   else:
    draw_circle(center,12*contact,Color(.65,.86,1,contact*.35),true,-1,true)
    draw_arc(center,18+t*35,0,TAU,32,Color(tint,contact),2,true)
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
