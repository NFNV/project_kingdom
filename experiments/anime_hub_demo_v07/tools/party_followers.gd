extends Node
## Followers retrace the leader's physical route; they do not create encounters.
const Trail := preload("res://experiments/anime_hub_demo_v07/tools/party_trail.gd")
const Companion := preload("res://experiments/anime_hub_demo_v07/tools/party_companion.gd")
const Party := preload("res://experiments/anime_hub_demo_v07/tools/turn_party.gd")
const GAP := 64.0
var hub: Node2D
var followers: Array[CharacterBody2D] = []
var trail := Trail.new()
func _ready() -> void:
 process_physics_priority = 10
 trail.metric = Vector2(1,1/.65)
func rebuild() -> void:
 for actor in followers:
  if is_instance_valid(actor):
   actor.hide()
   actor.queue_free()
 followers.clear()
 if not hub.turn_based_enabled: return
 var roster := Party.roster(hub.state.appearance)
 for index in range(1,roster.size()):
  var actor := Companion.new()
  actor.member = roster[index]
  actor.hub = hub
  actor.facing = hub.player.facing
  hub.world.add_child(actor)
  followers.append(actor)
 reset_following()
func clear_segment(a: Vector2, b: Vector2) -> bool:
 var steps := maxi(1,ceili(a.distance_to(b)/5))
 for index in range(1,steps+1):
  if not hub.is_walkable(a.lerp(b,index/float(steps)),12): return false
 return true
func initial_path() -> PackedVector2Array:
 var leader: Vector2 = hub.player.position
 var behind: Vector2 = -hub.player.facing.normalized()
 if behind.length_squared()<.1: behind = Vector2.DOWN
 for length in [GAP*followers.size(),GAP*.75,GAP*.5,18.0]:
  for angle in [0.0,PI*.25,-PI*.25,PI*.5,-PI*.5,PI*.75,-PI*.75,PI]:
   var at: Vector2 = leader+behind.rotated(angle)*Vector2(1,.65)*length
   if hub.is_walkable(at,14) and clear_segment(at,leader): return PackedVector2Array([at,leader])
 return PackedVector2Array([leader])
func reset_following() -> void:
 if not is_instance_valid(hub.player): return
 trail.retained = GAP*(followers.size()+2)+256
 trail.seed(initial_path())
 for index in followers.size():
  var actor: CharacterBody2D = followers[index]
  actor.progress = maxf(0,trail.total-GAP*(index+1))
  actor.position = trail.sample(actor.progress)
  actor.facing = hub.player.facing
  actor.velocity = Vector2.ZERO
  actor.route.clear()
  actor.blocked = 0
  actor.repath_left = 0
  actor.animate(0,Vector2.ZERO)
  actor.reset_physics_interpolation()
func _physics_process(delta: float) -> void:
 if followers.is_empty() or not is_instance_valid(hub.player): return
 if hub.paused or hub.transitioning or hub.resting or hub.title_active or hub.shopping:
  for actor in followers:
   actor.velocity = Vector2.ZERO
   if actor.sprite.state!="idle": actor.animate(0,Vector2.ZERO)
  return
 if not trail.append(hub.player.position):
  reset_following()
  return
 for index in followers.size(): follow(followers[index],index,delta)
func follow(actor: CharacterBody2D, index: int, delta: float) -> void:
 var desired := maxf(trail.distances[0],trail.total-GAP*(index+1))
 var remaining := maxf(0,desired-actor.progress)
 var base: float = hub.player.movement_speed()
 var speed := minf(base*1.35,base+maxf(0,remaining-24)*2)
 var moved := Vector2.ZERO
 actor.repath_left = maxf(0,actor.repath_left-delta)
 if actor.progress<trail.distances[0] or actor.blocked>.3 or not actor.route.is_empty():
  var goal := trail.sample(desired)
  if actor.repath_left<=0:
   actor.route = hub.find_path(actor.position,goal)
   if not actor.route.is_empty() and clear_segment(actor.route[-1],goal): actor.route.append(goal)
   actor.repath_left = .65
  while not actor.route.is_empty() and actor.position.distance_to(actor.route[0])<2: actor.route.remove_at(0)
  if not actor.route.is_empty(): moved = actor.move_towards(actor.route[0],speed,delta)
  if trail.distance(actor.position,goal)<2:
   actor.progress = desired
   actor.route.clear()
   actor.blocked = 0
 else:
  var budget := speed*delta
  # Several short breadcrumbs may fit in a single physics step.
  for step in 12:
   var next := trail.next_stop(actor.progress,minf(desired,actor.progress+budget))
   var goal := trail.sample(next)
   var displacement: Vector2 = actor.move_towards(goal,speed,delta)
   moved+=displacement
   if trail.distance(actor.position,goal)>1:
    actor.blocked+=delta
    break
   var spent: float = next-actor.progress
   actor.progress = next
   actor.blocked = 0
   budget-=spent
   if budget<.001 or desired-actor.progress<.001: break
 actor.animate(delta,moved)
