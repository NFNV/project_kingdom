extends Node2D
## Reusable painted effects and dynamic feedback; caller owns timing and lifetime.
const Art := preload("res://experiments/turn_based_lab_v01/effect_art.gd")
const Numbers := preload("res://experiments/turn_based_lab_v01/painted_numbers.gd")
const Painted := preload("res://experiments/turn_based_lab_v01/painted_skill_effects.gd")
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
var follow_target: Node2D

func _ready() -> void:
 texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 var asset := Art.asset_for(kind)
 if asset!=null: duration = maxf(duration,asset.lifetime())
 if not words.is_empty() and mode=="impact": duration = maxf(duration,.95)
 feedback = FloatingFeedback.new()
 feedback.effect = self
 feedback.z_index = 20 # Combat numbers/labels stay readable above enemy plates.
 add_child(feedback)

func hold(seconds: float) -> void:
 freeze_left = maxf(freeze_left,seconds)

func _process(delta: float) -> void:
 # The parent effects layer shares the battlefield's coordinate space.
 if is_instance_valid(follow_target): position = follow_target.position
 delta*=playback_speed
 var frozen := minf(delta,freeze_left)
 freeze_left-=frozen
 elapsed+=delta-frozen
 if elapsed>=duration: queue_free()
 queue_redraw()
 if is_instance_valid(feedback): feedback.queue_redraw()

func _draw() -> void:
 var center := Vector2(0,-anchor_height)
 Art.draw(self,kind,elapsed,duration,mode,Vector2.ZERO if mode=="gather" else center,size_factor,destination)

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
