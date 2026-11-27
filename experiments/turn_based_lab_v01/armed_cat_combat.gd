extends "res://experiments/anime_hub_demo_v07/tools/cat_combat.gd"
## Battle adapter: omit the baked-in steel so inventory gear can replace it.
## Work in source UVs before the original torso/head/foot deformation.
const SwordPoses := preload("res://experiments/turn_based_lab_v01/sword_poses.gd")
static var unarmed_parts := {}
var weapon_pose := {}

func _parts_for(kind: String, direction: String, index: int, data: Dictionary) -> Array:
 var key := kind+"/"+direction+"/"+str(index)+"/"+str(references.get(direction,{}))
 weapon_pose = SwordPoses.entry(kind,direction,index)
 if unarmed_parts.has(key): return unarmed_parts[key]
 var parts: Array = []
 var mask: PackedVector2Array = weapon_pose.mask
 for part in super._parts_for(kind,direction,index,data):
  var uv := PackedVector2Array()
  var faces: Array[PackedInt32Array] = []
  for face in part.faces:
   var triangle := PackedVector2Array([part.uv[face[0]],part.uv[face[1]],part.uv[face[2]]])
   # Subtract a convex silhouette from each source triangle. Splitting at each
   # edge avoids polygon holes (not supported by Polygon2D triangulation).
   var inside := triangle
   for i in mask.size()-1:
    if inside.size()<3: break
    var a := mask[i]
    var b := mask[i+1]
    var outside := half_plane(inside,a,b,false)
    if outside.size()>=3:
     var triangles := Geometry2D.triangulate_polygon(outside)
     if not triangles.is_empty():
      var offset := uv.size()
      uv.append_array(outside)
      for at in range(0,triangles.size(),3): faces.append(PackedInt32Array([offset+triangles[at],offset+triangles[at+1],offset+triangles[at+2]]))
    inside = half_plane(inside,a,b,true)
  if not faces.is_empty(): parts.append({"uv":uv,"faces":faces})
 unarmed_parts[key] = parts
 return parts

static func half_plane(points: PackedVector2Array, a: Vector2, b: Vector2, keep_inside: bool) -> PackedVector2Array:
 var result := PackedVector2Array()
 var edge := b-a
 for i in points.size():
  var p := points[i]
  var q := points[(i+1)%points.size()]
  var dp := edge.cross(p-a)
  var dq := edge.cross(q-a)
  var pin := dp>=0 if keep_inside else dp<=0
  var qin := dq>=0 if keep_inside else dq<=0
  if pin: result.append(p)
  if pin!=qin: result.append(p.lerp(q,dp/(dp-dq)))
 return result

func source_point(point: Vector2) -> Vector2:
 var factor := display_head_width/float(active_data.head_width)
 var source_height := (float(active_data.foot_y)-float(active_data.head_center_y))*factor
 var extension := display_head_height-source_height
 var neck_y := (float(active_data.head_bottom_y)+6-float(active_data.foot_y))*factor
 var local_point := (point-Vector2(active_data.foot_x,active_data.foot_y))*factor
 var weight := clampf((-10-local_point.y)/maxf(1,-10-neck_y),0,1)
 local_point.y-=extension*weight
 return local_point
