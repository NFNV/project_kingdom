extends SceneTree
const Moon := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_forest.gd")
const Trail := preload("res://experiments/anime_hub_demo_v07/tools/party_trail.gd")
var game: Node2D
var checks := 0
var failures: Array[String] = []
var captures := false
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
 checks+=1
 if not ok:
  failures.append(message)
  push_error(message)
func ticks(n := 3) -> void:
 for i in n: await physics_frame
func quiet() -> void:
 for enemy in game.dogs: enemy.process_mode = Node.PROCESS_MODE_DISABLED
 game.dialogue_left = 0
 game.talk_panel.hide()
 game.player.route.clear()
 game.player.stop_motion()
func enter(zone: String) -> void:
 game._load_zone(zone,"start")
 quiet()
func walk(at: Vector2, label: String, running := false) -> void:
 var path: PackedVector2Array = game.find_path(game.player.position,at)
 check(not path.is_empty(),"Leader has a route: "+label)
 if path.is_empty(): return
 game.player.route = path
 if running: Input.action_press("hub_run")
 var safe := true
 for i in 1000:
  await physics_frame
  for actor in game.party_followers.followers:
   safe = safe and game.is_walkable(actor.position,10)
  if game.player.position.distance_to(at)<24: break
 Input.action_release("hub_run")
 game.player.route.clear()
 game.player.stop_motion()
 check(game.player.position.distance_to(at)<35,"Leader physically reaches "+label)
 check(safe,"Companion stays on walkable terrain throughout "+label)
 await ticks(36)
 var group: Node = game.party_followers
 var goal: Vector2 = group.trail.sample(maxf(group.trail.distances[0],group.trail.total-group.GAP))
 var distance: float = group.trail.distance(group.followers[0].position,goal)
 if distance>=8: print("FOLLOW DEBUG ",label," leader=",game.player.position," follower=",group.followers[0].position," goal=",goal," blocked=",group.followers[0].blocked," progress=",group.followers[0].progress," desired=",group.trail.total-group.GAP)
 check(distance<8,"Companion catches up and stops at its spacing: "+label)
func photograph(label: String) -> void:
 if not captures: return
 game.camera.reset_smoothing()
 game.camera.force_update_scroll()
 await ticks(3)
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_party_"+label+".png")
func run() -> void:
 captures = "--capture-party" in OS.get_cmdline_user_args()
 if not captures: Engine.time_scale = 3
 var trail := Trail.new()
 trail.seed(PackedVector2Array([Vector2.ZERO,Vector2(100,0),Vector2(100,100)]))
 check(trail.sample(150)==Vector2(100,50),"Trail measures actual distance around a corner")
 check(trail.next_stop(90,130)==100,"Follower stops at the bend rather than cutting the corner")
 trail.append(Vector2(0,100))
 trail.append(Vector2(0,0))
 check(trail.total==400 and trail.sample(350)==Vector2(0,50),"Loops and U-turns retain route order")
 check(not trail.append(Vector2(1000,1000)),"Teleports are separated from ordinary walking")
 game = load("res://experiments/anime_hub_demo_v07/demo.tscn").instantiate()
 game.save_path = "/tmp/kingdom-party-followers-test.json"+(".native" if captures else "")
 root.add_child(game)
 game.autosave_enabled = false
 game.auto_clock = false
 game.audio.set_muted(true,false)
 quiet()
 if captures: root.size = Vector2i(1600,900)
 await ticks()
 var group: Node = game.party_followers
 check(group.followers.size()+1==game.state.TurnParty.roster(game.state.appearance).size(),"The whole combat party is represented in town")
 check(group.followers[0].member.id=="bramble" and group.followers[0].member.art=="dog","The cat leader is followed by Bramble")
 check(group.followers[0].get_parent()==game.world and game.world.y_sort_enabled,"Party actors share the world's foreground depth sorting")
 check(group.followers[0].collision_layer==0 and group.followers[0].collision_mask==1,"Followers collide with scenery but cannot block or become a hostile target")
 await walk(Vector2(970,890),"the town square")
 await walk(Vector2(1170,900),"running through the square",true)
 var stationary: Vector2 = group.followers[0].position
 await ticks(40)
 check(group.followers[0].position.distance_to(stationary)<.2 and group.followers[0].sprite.state=="idle","Stopping leaves the companion idle without drifting or orbiting")
 game.set_paused(true)
 var paused_at: Vector2 = group.followers[0].position
 await ticks(8)
 check(group.followers[0].position==paused_at,"Pause freezes party movement")
 game.set_paused(false)
 await photograph("town")
 var detached: CharacterBody2D = group.followers[0]
 detached.position = Vector2(970,890)
 detached.blocked = .4
 detached.repath_left = 0
 var gap_before: float = detached.position.distance_to(game.player.position)
 var previous: Vector2 = detached.position
 var safe_rejoin := true
 for i in 140:
  await physics_frame
  safe_rejoin = safe_rejoin and game.is_walkable(detached.position,10) and detached.position.distance_to(previous)<30
  previous = detached.position
 check(safe_rejoin and detached.position.distance_to(game.player.position)<gap_before,"A separated companion navigates back without warping or crossing scenery")
 # The difficult route deliberately goes around the cistern pool and a corner.
 enter(Moon.CISTERN)
 await walk(Vector2(610,620),"the dry west aisle")
 await walk(Vector2(1536,610),"the corner above the cistern pool",true)
 await walk(Vector2(610,620),"retracing the aisle in a U-turn")
 await photograph("undercroft")
 for zone in ["bakery","mill_room","mill_loft",game.Lighthouse.COAST,Moon.PASSAGE,Moon.CHAPEL]:
  enter(zone)
  await ticks()
  check(group.followers.size()==1 and group.followers[0].get_parent()==game.world,"Exactly one companion travels to "+zone)
  check(game.is_walkable(group.followers[0].position,10),"Safe follower arrival in "+zone)
 # Saving never serializes an old room's trail or changes party resources.
 var facts: Dictionary = game.state.snapshot()
 check(game.save_game() and game.load_game(),"Save and Continue retain the active party")
 await ticks()
 check(game.state.snapshot()==facts and group.followers.size()==1,"Reload reconstructs followers without changing inventory, resources or quests")
 check(group.followers[0].position.distance_to(game.player.position)<100,"Continue regroups companions near the restored leader")
 game.state.appearance.species = "dog"
 game.state.appearance.name = "Amber"
 game.player.set_appearance(game.state.appearance)
 enter("town")
 check(group.followers[0].member.id=="aster" and group.followers[0].member.art=="cat","A dog protagonist is followed by Aster, without duplicating the leader")
 var combat_party: Array = game.turn_battles.party_members(preload("res://experiments/turn_based_lab_v01/battle.gd").new())
 check(combat_party[1].id==group.followers[0].member.id and combat_party[1].appearance==group.followers[0].member.appearance,"World followers and combat use exactly the same roster and appearance")
 await photograph("dog_leader")
 game.overworld_travel = game.OverworldTravel.new()
 game.overworld_travel.hub = game
 game.add_child(game.overworld_travel)
 await game.overworld_travel.begin("town")
 var world: Node2D = game.overworld_travel.overworld
 world.automated = true
 check(world.world_party.members.size()==1 and world.world_party.members[0].id=="aster","The same companion follows on its own overworld mount")
 var old_member: Vector2 = world.world_party.members[0].p
 var crossing: Vector2 = world.Map.bridge_center(world.bridge_center.x)
 world.player = crossing-Vector2(0,12)
 world.facing = Vector2(0,1)
 world.world_party.reset()
 world.update_camera()
 var safe_bridge := true
 world.intent = Vector2(0,1)
 for i in 500:
  await physics_frame
  safe_bridge = safe_bridge and world.can_stand(world.world_party.members[0].p)
  if world.player.y>crossing.y+13: break
 world.intent = Vector2.ZERO
 await ticks(40)
 check(world.player.y>crossing.y+13 and safe_bridge,"Mounted party crosses the bridge without entering the river or rails")
 var mounted: Dictionary = world.world_party.members[0]
 check(mounted.p.distance_to(world.world_party.trail.sample(world.world_party.trail.total-4.8))<.2,"Mounted followers settle at a real map-space distance")
 world.update_visible()
 check(world.visible_props.filter(func(p): return p.kind=="party_rider").size()==1,"Companion is included in the projected scenery depth sort")
 check(mounted.p!=old_member,"The companion changes map position rather than following the screen camera")
 world.paused = true
 var mounted_at: Vector2 = mounted.p
 await ticks(6)
 check(mounted.p==mounted_at,"Overworld pause freezes mounted followers")
 world.paused = false
 if captures:
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("/tmp/kingdom_party_bridge.png")
 world.enter_from_town()
 check(mounted.p.distance_to(world.player)<6 and world.can_stand(mounted.p),"Region teleports regroup the mounted party safely")
 if captures:
  await ticks(3)
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("/tmp/kingdom_party_overworld.png")
 await game.overworld_travel.return_to_town()
 check(group.followers.size()==1 and game.is_walkable(group.followers[0].position,10),"Returning to town restores the walking party")
 enter(Moon.PASSAGE)
 var follower: CharacterBody2D = group.followers[0]
 var before_battle: Vector2 = follower.position
 check(game.turn_battles.begin_encounter(game.dogs[0]),"Party can still enter a normal dungeon battle")
 await ticks(8)
 check(follower.position==before_battle and not game.zone_root.visible,"Companions freeze and hide with the world during the versus reveal")
 var arena: Node2D = game.turn_battles.battle
 arena.entry.elapsed = arena.entry.DURATION
 arena.entry._process(0)
 await ticks()
 for enemy in arena.model.enemies: enemy.hp = 0
 arena.model.phase = "victory"
 arena.refresh()
 arena.return_to_journey()
 await ticks()
 check(not game.turn_battles.busy and group.followers.size()==1 and follower.position==before_battle,"Victory resumes the existing follower without duplicates or a jump")
 var report := {"checks":checks,"passed":checks-failures.size(),"failures":failures}
 FileAccess.open("/tmp/kingdom_party_followers_results.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print("PARTY FOLLOWERS "+JSON.stringify(report))
 game.queue_free()
 await process_frame
 quit(0 if failures.is_empty() else 1)
