@tool
extends Resource
## One authored source for terrain, collision, maps and shoreline placement.
var _pond_bounds: Array[Rect2] = []
var _stream_bounds: Array[Rect2] = []
var _paths: Array[PackedVector2Array] = []
@export var pond_names: PackedStringArray
@export var ponds: Array[Vector4] = []:
 set(value):
  ponds = value
  invalidate()
@export var stream_names: PackedStringArray
@export var streams: Array[PackedVector2Array] = []:
 set(value):
  streams = value
  invalidate()
@export var stream_widths: PackedFloat32Array:
 set(value):
  stream_widths = value
  invalidate()

func invalidate() -> void:
 _pond_bounds.clear()
 _stream_bounds.clear()
 _paths.clear()
 emit_changed()

func prepare() -> void:
 if _pond_bounds.size()==ponds.size() and _stream_bounds.size()==streams.size() and _paths.size()==streams.size(): return
 _pond_bounds.clear()
 _stream_bounds.clear()
 _paths.clear()
 for pond in ponds:
  var radius := Vector2(pond.z,pond.w)*1.09
  _pond_bounds.append(Rect2(Vector2(pond.x,pond.y)-radius,radius*2).grow(3))
 for index in streams.size():
  var controls: PackedVector2Array = streams[index]
  var curve := Curve2D.new()
  curve.bake_interval = .75
  for at in controls.size():
   var previous := controls[maxi(0,at-1)]
   var next := controls[mini(controls.size()-1,at+1)]
   var tangent := (next-previous)/6.0
   curve.add_point(controls[at],-tangent,tangent)
  var line := curve.get_baked_points()
  _paths.append(line)
  if line.is_empty():
   _stream_bounds.append(Rect2())
   continue
  var bounds := Rect2(line[0],Vector2.ZERO)
  for point in line: bounds = bounds.expand(point)
  _stream_bounds.append(bounds.grow(stream_widths[index]*.5+3))

func stream_path(index: int) -> PackedVector2Array:
 prepare()
 return _paths[index]

func pond_edge(angle: float, index: int) -> float:
 var phase := index*1.73
 return 1.0+.055*sin(angle*3+phase)+.025*sin(angle*5-phase)

func pond_distance(point: Vector2, index: int) -> float:
 var pond := ponds[index]
 var radius := Vector2(pond.z,pond.w)
 var offset := (point-Vector2(pond.x,pond.y))/radius
 return (offset.length()-pond_edge(offset.angle(),index))*minf(radius.x,radius.y)

func segment_distance(point: Vector2, a: Vector2, b: Vector2) -> float:
 var axis := b-a
 if axis.length_squared()<.0001: return point.distance_to(a)
 return point.distance_to(a+axis*clampf((point-a).dot(axis)/axis.length_squared(),0,1))

func signed_distance(point: Vector2) -> float:
 prepare()
 var distance := 32.0
 for index in ponds.size():
  if _pond_bounds[index].has_point(point): distance = minf(distance,pond_distance(point,index))
 for index in streams.size():
  if not _stream_bounds[index].has_point(point): continue
  var line: PackedVector2Array = _paths[index]
  for at in range(1,line.size()):
   distance = minf(distance,segment_distance(point,line[at-1],line[at])-stream_widths[index]*.5)
 return distance

func pond_outline(index: int, steps := 64) -> PackedVector2Array:
 var result := PackedVector2Array()
 var pond := ponds[index]
 for i in steps:
  var angle := i*TAU/steps
  result.append(Vector2(pond.x,pond.y)+Vector2(cos(angle)*pond.z,sin(angle)*pond.w)*pond_edge(angle,index))
 return result

func bake_mask(bounds: Rect2, resolution: int) -> Image:
 prepare()
 var image := Image.create_empty(roundi(bounds.size.x*resolution),roundi(bounds.size.y*resolution),false,Image.FORMAT_RF)
 image.fill(Color(32,0,0,1))
 for index in ponds.size():
  stamp(image,bounds,resolution,_pond_bounds[index],index)
 for index in streams.size():
  var line: PackedVector2Array = _paths[index]
  for at in range(1,line.size()):
   var region := Rect2(line[at-1],Vector2.ZERO).expand(line[at]).grow(stream_widths[index]*.5+3)
   stamp(image,bounds,resolution,region,-1,line[at-1],line[at],stream_widths[index]*.5)
 return image

func stamp(image: Image, bounds: Rect2, resolution: int, region: Rect2, pond_index: int, a := Vector2.ZERO, b := Vector2.ZERO, half_width := 0.0) -> void:
 var start := Vector2i(((region.position-bounds.position)*resolution).floor())
 var finish := Vector2i(((region.end-bounds.position)*resolution).ceil())
 var pixels := Rect2i(start,finish-start).intersection(Rect2i(Vector2i.ZERO,image.get_size()))
 for y in range(pixels.position.y,pixels.end.y):
  for x in range(pixels.position.x,pixels.end.x):
   var point := bounds.position+(Vector2(x,y)+Vector2(.5,.5))/resolution
   var distance := pond_distance(point,pond_index) if pond_index>=0 else segment_distance(point,a,b)-half_width
   if distance<image.get_pixel(x,y).r: image.set_pixel(x,y,Color(distance,0,0,1))
