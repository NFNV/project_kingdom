extends SceneTree
## Real world physics: patrols must keep walking after their first navigation path.
const Moon := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_forest.gd")
var game: Node2D
var checks := 0
var failures: Array[String] = []

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures.append(label)
  push_error(label)

func ticks(count: int) -> void:
 for i in count: await physics_frame

func pursuit_point(enemy: Node2D, away_from := Vector2.ZERO) -> Vector2:
 for i in 16:
  var heading := Vector2.from_angle(i*TAU/16.0)
  if not away_from.is_zero_approx() and heading.dot(away_from)>.1: continue
  var point := enemy.position+Vector2(heading.x,heading.y*.65)*240
  if game.is_walkable(point) and game.clear_line(enemy.position,point): return point
 return Vector2.INF

func check_pursuit(zone: String) -> void:
 # Leave one real actor running; the grace period prevents a battle while we
 # verify pursuit of two different destinations, rather than a cached path.
 var enemy: Node2D = game.dogs[0]
 for other in game.dogs: other.set_physics_process(other==enemy)
 game.turn_battles.cooldown = 1000
 var target := pursuit_point(enemy)
 check(target!=Vector2.INF,zone+": has an unobstructed approach")
 if target==Vector2.INF: return
 game.player.position = target
 var initial: float = enemy.ground_vector(enemy.position-target).length()
 await ticks(60)
 check(enemy.alerted and enemy.state=="chase",zone+": notices the approaching player")
 check(enemy.ground_vector(enemy.position-target).length()<initial-25,zone+": walks toward the player")
 target = pursuit_point(enemy,enemy.facing)
 check(target!=Vector2.INF,zone+": has room to change direction")
 if target==Vector2.INF: return
 game.player.position = target
 initial = enemy.ground_vector(enemy.position-target).length()
 await ticks(60)
 check(enemy.ground_vector(enemy.position-target).length()<initial-25,zone+": updates pursuit when the player moves")
 check(enemy.sprite.state=="walk",zone+": pursuit uses walking animation")
 check(not game.turn_battles.busy,zone+": contact grace period remains effective")
 var before: Vector2 = enemy.position
 game.set_paused(true)
 await ticks(20)
 check(enemy.position==before,zone+": pausing freezes enemy movement")
 game.set_paused(false)
 game.player.position = Vector2(-1000,-1000)
 await ticks(120)
 check(not enemy.alerted and enemy.state=="patrol",zone+": resumes patrol after losing sight")

func run() -> void:
 game = load("res://experiments/anime_hub_demo_v07/demo.tscn").instantiate()
 game.save_path = "/tmp/kingdom-encounter-movement-test.json"
 root.add_child(game)
 game.autosave_enabled = false
 game.auto_clock = false
 game.player.automated = true
 for zone in ["wilds",Moon.FOREST,Moon.PASSAGE,Moon.CISTERN,Moon.CHAPEL]:
  game._load_zone(zone,"start")
  game.dialogue_left = 0
  game.talk_panel.hide()
  # Keep the player out of sight while the authored patrols run naturally.
  game.player.set_physics_process(false)
  game.player.position = Vector2(-1000,-1000)
  var tracked: Array = []
  for enemy in game.dogs:
   if enemy.active:
    tracked.append({"actor":enemy,"last":enemy.position,"late_distance":0.0,"poses":{},"waypoints":{}})
  check(not tracked.is_empty(),zone+": living patrols are present")
  for frame in 900:
   await physics_frame
   for record in tracked:
    var enemy: Node2D = record.actor
    if frame>450: record.late_distance += enemy.ground_vector(enemy.position-record.last).length()
    record.last = enemy.position
    record.waypoints[enemy.patrol_index] = true
    if enemy.sprite.state=="walk": record.poses[enemy.sprite.pose_index] = true
  for record in tracked:
   var id: String = zone+"/"+record.actor.resident_id
   check(record.late_distance>25,id+": keeps moving after its first path")
   check(record.waypoints.size()>1,id+": advances through patrol waypoints")
   check(record.poses.size()>1,id+": plays multiple walking poses")
  check(not game.turn_battles.busy,zone+": distant patrols do not open combat")
  await check_pursuit(zone)
 # Finally let actual proximity open an encounter through normal physics.
 var enemy: Node2D = game.dogs[0]
 var target := pursuit_point(enemy)
 check(target!=Vector2.INF,"Contact test has a clear approach")
 if target!=Vector2.INF:
  game.player.position = enemy.position.lerp(target,.35)
  game.turn_battles.cooldown = 0
  await ticks(10)
  check(game.turn_battles.busy and is_instance_valid(game.turn_battles.battle),"Walking encounters still open the shared turn-based battle")
  check(game.paused and game.zone_root.process_mode==Node.PROCESS_MODE_DISABLED,"Entering battle stops world movement")
 var report := {"checks":checks,"passed":checks-failures.size(),"failures":failures}
 FileAccess.open("/tmp/kingdom_encounter_movement_results.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print(JSON.stringify(report))
 game.queue_free()
 await process_frame
 quit(0 if failures.is_empty() else 1)
