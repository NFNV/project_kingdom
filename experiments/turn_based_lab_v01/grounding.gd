extends RefCounted
## Arena-only foot registration, measured from opaque boot pixels in original art.
## Keeps the shared sprite frames, scales, palettes and action animations intact.
static var images: Dictionary = {}
static var measurements: Dictionary = {}

static func pixels(texture: Texture2D) -> Dictionary:
 var path := texture.resource_path
 if not images.has(path):
  var image := Image.load_from_file(ProjectSettings.globalize_path(path))
  if image.get_format()!=Image.FORMAT_RGBA8: image.convert(Image.FORMAT_RGBA8)
  images[path] = {"width":image.get_width(),"data":image.get_data()}
 return images[path]

static func soles(texture: Texture2D, region: Rect2, pivot: Vector2, reference_height: float, warm_boots := false) -> Array:
 var key := "%s:%s:%.2f:%.2f:%.2f:%s" % [texture.resource_path,region,pivot.x,pivot.y,reference_height,warm_boots]
 if measurements.has(key): return measurements[key]
 var image := pixels(texture)
 var data: PackedByteArray = image.data
 var x0 := maxi(0,floori(pivot.x-reference_height*.28))
 var x1 := mini(int(region.size.x)-1,ceili(pivot.x+reference_height*.28))
 var y0 := maxi(0,floori(pivot.y-reference_height*.15))
 # Ignore translucent painted shadows and everything below the authored foot line.
 var y1 := mini(int(region.size.y)-1,floori(pivot.y))
 var columns: Array[Vector2] = []
 var bottom := -INF
 for x in range(x0,x1+1):
  for y in range(y1,y0-1,-1):
   var index := ((int(region.position.y)+y)*int(image.width)+int(region.position.x)+x)*4+3
   var opaque: bool = index>=3 and index<data.size() and data[index]>=225
   # Hero sheets include opaque, nearly grey cast shadows below the brown boots.
   # Use the leather fill to identify the soles rather than anchoring that shadow.
   if opaque and warm_boots:
    opaque = int(data[index-3])-int(data[index-2])>=6 and int(data[index-3])-int(data[index-1])>=10
   if opaque:
    columns.append(Vector2(x,y+1))
    bottom = maxf(bottom,y+1)
    break
 var groups: Array = []
 var run: Array[Vector2] = []
 for column in columns:
  if column.y<bottom-maxf(6,reference_height*.055): continue
  if not run.is_empty() and column.x-run[-1].x>2:
   groups.append(run)
   run = []
  run.append(column)
 if not run.is_empty(): groups.append(run)
 groups = groups.filter(func(g): return g.size()>=maxi(3,floori(reference_height*.025)))
 groups.sort_custom(func(a,b): return a.size()>b.size())
 var result: Array = []
 for group in groups.slice(0,2):
  var sole_y := -INF
  for point in group: sole_y = maxf(sole_y,point.y)
  var sum_x := 0.0
  var count := 0
  for point in group:
   if point.y>=sole_y-2:
    sum_x+=point.x+.5
    count+=1
  result.append({"point":Vector2(sum_x/maxi(1,count),sole_y),"width":float(group[-1].x-group[0].x+1)})
 if result.is_empty() and warm_boots: result = soles(texture,region,pivot,reference_height,false)
 if result.is_empty(): result.append({"point":pivot,"width":reference_height*.14})
 measurements[key] = result
 return result

static func sprite_contacts(sprite: Node2D, display_height: float, warm_boots := false) -> Array:
 var texture: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame) if sprite is AnimatedSprite2D else sprite.texture
 var atlas := texture as AtlasTexture
 if atlas==null: return []
 var centered := -texture.get_size()*.5 if sprite.centered else Vector2.ZERO
 var pivot: Vector2 = -sprite.offset-centered-atlas.margin.position
 if sprite.flip_h: pivot.x = texture.get_width()+sprite.offset.x+centered.x-atlas.margin.position.x
 var source_height := display_height/absf(sprite.scale.y)
 var result: Array = []
 for foot in soles(atlas.atlas,atlas.region,pivot,source_height,warm_boots):
  var point: Vector2 = atlas.margin.position+foot.point
  if sprite.flip_h: point.x = texture.get_width()-point.x
  if sprite.flip_v: point.y = texture.get_height()-point.y
  point+=sprite.offset+centered
  result.append({"point":sprite.transform*point,"width":foot.width*absf(sprite.scale.x)})
 return result

static func combat_contacts(combat: Polygon2D) -> Array:
 var entry: Dictionary = combat.active_data
 if entry.is_empty(): return []
 var kind: String = combat.current_key.get_slice("/",0)
 var region := Rect2(entry.region[0],entry.region[1],entry.region[2],entry.region[3])
 var pivot := Vector2(entry.foot_x,entry.foot_y)
 var factor: float = combat.display_head_width/float(entry.head_width)
 var result: Array = []
 for foot in soles(combat.sheets[kind],region,pivot-region.position,region.size.y,true):
  # The shared attack renderer preserves this boot band without torso deformation.
  var point: Vector2 = (region.position+foot.point-pivot)*factor
  result.append({"point":combat.transform*point,"width":foot.width*factor})
 return result
