extends RefCounted
## The same roster follows on mounts, in map space and in the scenery depth sort.
const Party := preload("res://experiments/anime_hub_demo_v07/tools/turn_party.gd")
const Trail := preload("res://experiments/anime_hub_demo_v07/tools/party_trail.gd")
const Rider := preload("res://experiments/overworld_2d_v01/mounted_rider.gd")
const GAP := 4.8
var world: Node2D
var members: Array[Dictionary] = []
var trail := Trail.new()
func sync_roster() -> void:
 if not world.linked_journey or not is_instance_valid(world.journey_loadout):
  members.clear()
  return
 var roster := Party.roster(world.journey_loadout.appearance)
 world.mounted_rider.set_appearance(roster[0].appearance)
 if members.size()==roster.size()-1 and members[0].id==roster[1].id and members[0].appearance==roster[1].appearance: return
 members.clear()
 for index in range(1,roster.size()):
  var rider := Rider.new()
  rider.set_appearance(roster[index].appearance)
  members.append({"id":roster[index].id,"appearance":roster[index].appearance.duplicate(),"p":world.player,"facing":world.facing,"progress":0.0,"rider":rider})
func clear_segment(a: Vector2, b: Vector2) -> bool:
 var steps := maxi(1,ceili(a.distance_to(b)/.2))
 for index in range(1,steps+1):
  if not world.can_stand(a.lerp(b,index/float(steps))): return false
 return true
func reset() -> void:
 sync_roster()
 if members.is_empty(): return
 trail.retained = GAP*(members.size()+3)+16
 trail.teleport_distance = 18
 var path := PackedVector2Array([world.player])
 var rear: Vector2 = -world.facing.normalized()
 for length in [GAP*members.size(),GAP*.6,1.0]:
  for angle in [0.0,PI*.25,-PI*.25,PI*.5,-PI*.5,PI*.75,-PI*.75,PI]:
   var candidate: Vector2 = world.player+rear.rotated(angle)*length
   if world.can_stand(candidate) and clear_segment(candidate,world.player):
    path = PackedVector2Array([candidate,world.player])
    break
  if path.size()>1: break
 trail.seed(path)
 for index in members.size():
  var member: Dictionary = members[index]
  member.progress = maxf(0,trail.total-GAP*(index+1))
  member.p = trail.sample(member.progress)
  member.facing = world.facing
  member.rider.reset()
  member.rider.set_direction(world.view_vector(member.facing))
func tick(delta: float) -> void:
 if members.is_empty(): return
 if not trail.append(world.player):
  reset()
  return
 for index in members.size():
  var member: Dictionary = members[index]
  var desired := maxf(trail.distances[0],trail.total-GAP*(index+1))
  var budget := (maxf(9,world.velocity.length())*1.2)*delta
  var moved := Vector2.ZERO
  for step in 12:
   var next := trail.next_stop(member.progress,minf(desired,member.progress+budget))
   var goal := trail.sample(next)
   # The trail is the route already traversed by the leader, never a shortcut.
   if not clear_segment(member.p,goal): break
   moved+=goal-Vector2(member.p)
   member.p = goal
   budget-=next-float(member.progress)
   member.progress = next
   if budget<.00001 or desired-float(member.progress)<.00001: break
  if moved.length()>.00001: member.facing = moved.normalized()
  member.rider.set_direction(world.view_vector(member.facing))
  member.rider.step(delta,moved.length())
func record(at: Vector2) -> void:
 if not members.is_empty() and not trail.append(at): reset()
func append_visible(result: Array[Dictionary], limit: float) -> void:
 for member in members:
  if world.view_point(member.p).y>1 and world.camera_ground.distance_to(member.p)<limit:
   member.rider.light_tint = world.light_tint.lerp(Color("d0caab"),world.night_weight*.16)
   result.append({"p":member.p,"kind":"party_rider","member":member})
func draw(canvas: CanvasItem, item: Dictionary) -> void:
 var member: Dictionary = item.member
 var depth: float = world.view_point(member.p).y
 var at: Vector2 = world.project(member.p,world.RiverbendBridge.deck_height(member.p,world.bridge_center))
 member.rider.draw(canvas,at,world.FOCAL/depth*.021)
