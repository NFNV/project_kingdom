extends Node2D
## Reuses the painted spell sheets; caller owns timing and lifetime.
const SkillArt := preload("res://experiments/combat_lab_v01/skill_art.gd")
const Sheets := preload("res://experiments/combat_lab_v01/spell_vfx.gd").SHEETS
const Numbers := preload("res://experiments/turn_based_lab_v01/painted_numbers.gd")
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
var number_height := 0.0
var number_style := "damage"
var annotation := ""
var annotation_ink := Color("f5db9c")
var freeze_left := 0.0
var feedback: Node2D

func _ready() -> void:
 texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 if not words.is_empty() and mode=="impact": duration = maxf(duration,.95)
 feedback = FloatingFeedback.new()
 feedback.effect = self
 feedback.z_index = 20 # Combat numbers/labels stay readable above enemy plates.
 add_child(feedback)

func hold(seconds: float) -> void:
 freeze_left = maxf(freeze_left,seconds)

func _process(delta: float) -> void:
 delta*=playback_speed
 var frozen := minf(delta,freeze_left)
 freeze_left-=frozen
 elapsed+=delta-frozen
 if elapsed>=duration: queue_free()
 queue_redraw()
 if is_instance_valid(feedback): feedback.queue_redraw()

func _draw() -> void:
 var t := elapsed/duration
 var alpha := 1.0-smoothstep(.55,1,t)
 var center := Vector2(0,-anchor_height)
 if kind in ["stone_hit","stone_quake","stone_sweep","stone_guard"]:
  draw_stone(t,alpha,center)
  return
 if mode=="gather":
  var glow := Color("a9d7ef") if kind=="dart" else (Color("f8c17c") if kind in ["blast","charge"] else Color("b4e6bc"))
  var pulse := sin(t*PI)
  for i in 3:
   draw_arc(Vector2.ZERO,18+i*9+pulse*8,-PI*.8+t*2,PI*.6+t*2,40,Color(glow,pulse*.7),2,true)
  if kind in ["dart","wind","blast"]:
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
 # Floating numbers linger longer; existing spell/contact paintings keep
 # their original playback speed and fade instead of slowing down with them.
 t = clampf(elapsed/minf(duration,.65),0,1)
 alpha = 1.0-smoothstep(.55,1,t)
 if kind in ["dart","wind","blast"]:
  var sheet: Texture2D = Sheets[kind]
  var cell := sheet.get_size()/2
  var frame := mini(3,int(t*4))
  var extent := Vector2(290,290)*size_factor
  if kind=="blast": extent*=1.3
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

func draw_stone(t: float, alpha: float, center: Vector2) -> void:
 var gathering := mode=="gather"
 var radius := (95+35*sin(t*PI)) if gathering else lerpf(25,620 if kind=="stone_quake" else 165,t)
 var dust := Color("c7af7c")
 if kind=="stone_hit": radius = lerpf(12,65,t)
 var flatten := .55 if kind=="stone_quake" else (.8 if kind=="stone_hit" else .32)
 draw_set_transform(center,0,Vector2(1,flatten))
 for ring in 3:
  var strength := sin(t*PI)*.55 if gathering else alpha*(.8-ring*.18)
  var start := -PI*.85 if kind=="stone_sweep" else .08
  var finish := PI*.12 if kind=="stone_sweep" else TAU-.08
  draw_arc(Vector2.ZERO,radius+ring*14,start,finish,64,Color(.30,.23,.16,strength*.65),5-ring*.6,true)
  draw_arc(Vector2.ZERO,radius+ring*14,start,finish,64,Color(dust,strength),3-ring*.6,true)
 if kind=="stone_quake" and not gathering:
  for i in 9:
   var axis := Vector2.from_angle(i*TAU/9+.3)
   var crack := PackedVector2Array([axis*radius*.45,axis*radius*.68+axis.orthogonal()*11,axis*radius*.80-axis.orthogonal()*7,axis*radius])
   draw_polyline(crack,Color(.30,.23,.16,alpha*.4),1.8,true)
 draw_set_transform(Vector2.ZERO)
 for i in 12:
  var axis := Vector2.from_angle(i*TAU/12+.19)
  var at := center+axis*Vector2(radius,radius*flatten)
  var lift := sin(t*PI)*(7 if gathering else 22)
  at.y-=lift
  var shard := PackedVector2Array([at+Vector2(-4,2),at+Vector2(-2,-4),at+Vector2(4,-2),at+Vector2(5,3)])
  draw_colored_polygon(shard,Color(dust,alpha*.65))
  draw_line(shard[0],shard[1],Color("635445",alpha*.8),1.3,true)
func draw_feedback(canvas: CanvasItem) -> void:
 if mode!="impact": return
 if not words.is_empty() or not annotation.is_empty():
  var number_t := elapsed/duration
  var point := Vector2(0,-(number_height if number_height>0 else anchor_height+50)-smoothstep(0,1,number_t)*42)
  var number_alpha := 1.0-smoothstep(.60,1,number_t)
  if not words.is_empty(): Numbers.draw(canvas,words,number_style,point,elapsed,number_alpha)
  if not annotation.is_empty():
   var at := point+Vector2(-120,15)
   canvas.draw_string_outline(ThemeDB.fallback_font,at,annotation,HORIZONTAL_ALIGNMENT_CENTER,240,16,4,Color("35291f",number_alpha))
   canvas.draw_string(ThemeDB.fallback_font,at,annotation,HORIZONTAL_ALIGNMENT_CENTER,240,16,Color(annotation_ink,number_alpha))

class FloatingFeedback extends Node2D:
 var effect: Node2D
 func _draw() -> void:
  if is_instance_valid(effect): effect.draw_feedback(self)
