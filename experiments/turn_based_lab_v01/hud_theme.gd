extends RefCounted
## Painted arena skin; live labels, bars, input and battle rules remain native UI.
const ROOT := "res://experiments/turn_based_lab_v01/assets/hud/parchment_painted_v01/"
const PAPER := Color("efd3a0")
const INK := Color("392718")
const MUTED := Color("705238")
const GREEN := Color("294734")
const BRASS := Color("b78b43")
static var textures: Dictionary = {}

static func texture(id: String) -> Texture2D:
 if not textures.has(id): textures[id] = load(ROOT+id+".png")
 return textures[id]

# Backing styles supply margins only. Illustrated CanvasItems supply the surfaces.
static func paper(_selected := false, _targeted := false) -> StyleBoxFlat:
 var box := StyleBoxFlat.new()
 box.bg_color = Color.TRANSPARENT
 return box

static func option(_active := false, _disabled := false) -> StyleBoxFlat:
 var box := paper()
 box.content_margin_left = 16
 box.content_margin_right = 10
 return box

static func popup(active := false) -> StyleBoxTexture:
 var box := StyleBoxTexture.new()
 box.texture = texture("button_selected" if active else "button")
 box.content_margin_left = 18
 box.content_margin_right = 18
 box.content_margin_top = 10
 box.content_margin_bottom = 10
 return box

static func nine_patch(canvas: CanvasItem, image: Texture2D, rect: Rect2, source: Vector4, target: Vector4, tint := Color.WHITE) -> void:
 var pixels := image.get_size()
 var sx := [0.0,source.x,pixels.x-source.z,pixels.x]
 var sy := [0.0,source.y,pixels.y-source.w,pixels.y]
 var dx := [0.0,target.x,rect.size.x-target.z,rect.size.x]
 var dy := [0.0,target.y,rect.size.y-target.w,rect.size.y]
 for y in 3:
  for x in 3:
   var destination := Rect2(rect.position+Vector2(dx[x],dy[y]),Vector2(dx[x+1]-dx[x],dy[y+1]-dy[y]))
   var region := Rect2(Vector2(sx[x],sy[y]),Vector2(sx[x+1]-sx[x],sy[y+1]-sy[y]))
   if destination.has_area(): canvas.draw_texture_rect_region(image,destination,region,tint)

class PaperArt extends Control:
 var selected := false
 var book := false
 var kind := "panel"
 func _draw() -> void:
  var rect := Rect2(Vector2.ZERO,size)
  if selected:
   var active := StyleBoxFlat.new()
   active.bg_color = Color.TRANSPARENT
   active.border_color = Color("355843")
   active.set_border_width_all(5)
   active.set_corner_radius_all(16)
   draw_style_box(active,rect.grow(3))
  if book:
   draw_texture_rect(load_texture("book"),rect,false)
  elif kind=="card":
   draw_texture_rect(load_texture("card"),rect,false)
  elif kind=="banner":
   var image := load_texture("banner")
   # Separate source and destination margins keep the painted endcaps crisp.
   var left := minf(70,size.x*.19)
   nine_patch(self,image,rect,Vector4(280,55,280,55),Vector4(left,12,left,12))
  else:
   var image := load_texture("card")
   var horizontal := minf(60,size.x*.16)
   var vertical := minf(27,size.y*.33)
   nine_patch(self,image,rect,Vector4(300,125,300,125),Vector4(horizontal,vertical,horizontal,vertical))
  if selected:
   for x in range(14,int(size.x)-14,10):
    draw_line(Vector2(x,-1),Vector2(x+4,-1),Color("eed09a"),1,true)
    draw_line(Vector2(x,size.y+1),Vector2(x+4,size.y+1),Color("eed09a"),1,true)
   var arrow := load_texture("pointer")
   draw_set_transform(Vector2(5,5),PI*.25)
   draw_texture_rect(arrow,Rect2(Vector2(-11,-11),Vector2(22,22)),false)
   draw_set_transform(Vector2.ZERO)
 func load_texture(id: String) -> Texture2D:
  return load("res://experiments/turn_based_lab_v01/hud_theme.gd").texture(id)
 func nine_patch(canvas: CanvasItem, image: Texture2D, rect: Rect2, source: Vector4, target: Vector4) -> void:
  load("res://experiments/turn_based_lab_v01/hud_theme.gd").nine_patch(canvas,image,rect,source,target)

class PaintedSurface extends Control:
 var active := false
 func _draw() -> void:
  var button := get_parent() as BaseButton
  var on := active or (button!=null and (button.has_focus() or button.is_hovered() or button.button_pressed))
  var image: Texture2D = load("res://experiments/turn_based_lab_v01/hud_theme.gd").texture("button_selected" if on else "button")
  var tint := Color(.85,.82,.75,.65) if button!=null and button.disabled else Color.WHITE
  load("res://experiments/turn_based_lab_v01/hud_theme.gd").nine_patch(self,image,Rect2(Vector2.ZERO,size),Vector4(100,70,100,70),Vector4(12,9,12,9),tint)

class Medallion extends Control:
 var portrait: Texture2D
 var portrait_tint := Color.WHITE
 func _draw() -> void:
  var center := size*.5
  var radius := minf(size.x,size.y)*.5
  draw_circle(center,radius*.79,Color("304c35"),true,-1,true)
  if portrait:
   var points := PackedVector2Array()
   var uv := PackedVector2Array()
   var fitted := portrait.get_size()*(radius*1.58/minf(portrait.get_width(),portrait.get_height()))
   for i in 64:
    var axis := Vector2.from_angle(i*TAU/64)
    points.append(center+axis*radius*.79)
    uv.append(Vector2(.5,.5)+axis*radius*.79/fitted)
   draw_colored_polygon(points,portrait_tint,uv,portrait)
  var ring: Texture2D = load("res://experiments/turn_based_lab_v01/hud_theme.gd").texture("medallion")
  draw_texture_rect(ring,Rect2(Vector2.ZERO,size),false)

class PaintedCursor extends Control:
 func _draw() -> void:
  var image: Texture2D = load("res://experiments/turn_based_lab_v01/hud_theme.gd").texture("pointer")
  var extent := image.get_size()*(28.0/maxf(image.get_width(),image.get_height()))
  draw_texture_rect(image,Rect2((Vector2(31,28)-extent)*.5,extent),false)

class CommandIcon extends Control:
 var kind := "attack"
 func _draw() -> void:
  var button := get_parent() as Button
  var image: Texture2D = load("res://experiments/turn_based_lab_v01/hud_theme.gd").texture(kind)
  var extent := image.get_size()*(36.0/maxf(image.get_width(),image.get_height()))
  var tint := Color(1,1,1,.4) if button.disabled else Color.WHITE
  draw_texture_rect(image,Rect2(-extent*.5,extent),false,tint)

static func decorate(panel: Control, book := false, kind := "panel") -> PaperArt:
 var art := PaperArt.new()
 art.size = panel.size
 art.book = book
 art.kind = kind
 art.mouse_filter = Control.MOUSE_FILTER_IGNORE
 panel.add_child(art)
 return art

static func paint_surface(control: Control, active := false) -> PaintedSurface:
 var art := PaintedSurface.new()
 art.size = control.size
 art.active = active
 art.mouse_filter = Control.MOUSE_FILTER_IGNORE
 art.show_behind_parent = true
 control.add_child(art)
 for signal_name in ["mouse_entered","mouse_exited","focus_entered","focus_exited","resized"]:
  control.connect(signal_name,func():
   art.size = control.size
   art.queue_redraw())
 return art
