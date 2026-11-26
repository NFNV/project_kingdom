extends ProgressBar
## Range values stay authoritative; the painted fraction eases independently.
const Journal := preload("res://experiments/turn_based_lab_v01/hud_theme.gd")
var resource_kind := "hp"
var clock: Node
var displayed_ratio := 0.0
var duration := .22
var _initialized := false
var _from := 0.0
var _target := 0.0
var _elapsed := 0.0

func _ready() -> void:
 show_percentage = false
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_theme_stylebox_override("background",StyleBoxEmpty.new())
 add_theme_stylebox_override("fill",StyleBoxEmpty.new())
 value_changed.connect(_retarget)
 changed.connect(_retarget)
 resized.connect(queue_redraw)

func fraction() -> float:
 if max_value<=min_value: return 0.0
 return clampf((value-min_value)/(max_value-min_value),0,1)

func snap_to_value() -> void:
 displayed_ratio = fraction()
 _target = displayed_ratio
 _from = displayed_ratio
 _elapsed = duration
 _initialized = true
 set_process(false)
 queue_redraw()

func _retarget(_value := 0.0) -> void:
 var next := fraction()
 if not _initialized:
  displayed_ratio = next
  _target = next
  queue_redraw()
  return
 if is_equal_approx(next,_target): return
 _from = displayed_ratio
 _target = next
 _elapsed = 0
 set_process(true)
 queue_redraw()

func _process(delta: float) -> void:
 if not _initialized:
  snap_to_value()
  return
 var speed: float = clock.speed if is_instance_valid(clock) else 1.0
 _elapsed = minf(duration,_elapsed+delta*speed)
 displayed_ratio = lerpf(_from,_target,smoothstep(0,duration,_elapsed))
 queue_redraw()
 if _elapsed>=duration:
  displayed_ratio = _target
  set_process(false)

func fill_bounds() -> Rect2:
 var inset := size.y*.24
 var rim := Rect2(Vector2(inset,size.y*.14),Vector2(maxf(0,size.x-inset*2),size.y*.72))
 return rim.grow(-size.y*.075)

func _draw() -> void:
 var rect := Rect2(Vector2.ZERO,size)
 var track := Journal.texture("resource_track")
 Journal.nine_patch(self,track,rect,Vector4(90,30,90,30),Vector4(size.y*.6,size.y*.23,size.y*.6,size.y*.23))
 var amount := displayed_ratio if _initialized else fraction()
 _draw_fill(fill_bounds(),amount)
 var inset := size.y*.24
 var rim := Rect2(Vector2(inset,size.y*.14),Vector2(maxf(0,size.x-inset*2),size.y*.72))
 var frame := Journal.texture("resource_frame")
 Journal.nine_patch(self,frame,rim,Vector4(65,20,65,20),Vector4(size.y*.35,size.y*.10,size.y*.35,size.y*.10))

func _draw_fill(bounds: Rect2, amount: float) -> void:
 if amount<=0 or not bounds.has_area(): return
 var fill := Journal.texture("resource_"+resource_kind)
 var width := bounds.size.x*clampf(amount,0,1)
 var cap := minf(bounds.size.y*.5,width*.5)
 var source_cap := fill.get_height()*.5
 # Keep the texture grain anchored while revealing more of its middle. Only the
 # curved endcaps compress at very small values; the whole painting never squashes.
 draw_texture_rect_region(fill,Rect2(bounds.position,Vector2(cap,bounds.size.y)),Rect2(0,0,source_cap,fill.get_height()))
 var body_width := width-cap*2
 if body_width>0:
  draw_texture_rect_region(fill,Rect2(bounds.position+Vector2(cap,0),Vector2(body_width,bounds.size.y)),Rect2(source_cap,0,(fill.get_width()-source_cap*2)*amount,fill.get_height()))
 draw_texture_rect_region(fill,Rect2(bounds.position+Vector2(width-cap,0),Vector2(cap,bounds.size.y)),Rect2(fill.get_width()-source_cap,0,source_cap,fill.get_height()))
