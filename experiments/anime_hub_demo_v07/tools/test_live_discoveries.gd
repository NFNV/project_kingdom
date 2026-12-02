extends SceneTree
const Rewards := preload("res://experiments/anime_hub_demo_v07/tools/exploration_rewards.gd")
const Moon := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_forest.gd")
var game: Node2D
var checks := 0
var failures: Array[String]=[]
var captures := false
func _initialize() -> void: run.call_deferred()
func check(ok: bool, words: String) -> void:
 checks+=1
 if not ok:
  failures.append(words)
  push_error(words)
func quiet() -> void:
 for enemy in game.dogs: enemy.process_mode=Node.PROCESS_MODE_DISABLED
 game.player.stop_motion()
 game.dialogue_left=0
 game.talk_panel.hide()
func enter(zone: String) -> void:
 game._load_zone(zone,"start")
 quiet()
func shot(id: String, at: Vector2) -> void:
 if not captures: return
 game.player.position=at
 game.player.reset_physics_interpolation()
 game.camera.reset_smoothing()
 game.camera.force_update_scroll()
 quiet()
 for i in 3: await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_discovery_"+id+".png")
func run() -> void:
 captures="--capture-discoveries" in OS.get_cmdline_user_args()
 await process_frame
 if is_instance_valid(current_scene):
  var boot_scene: Node=current_scene
  current_scene=null
  root.remove_child(boot_scene)
  boot_scene.queue_free()
  await process_frame
 game=load("res://experiments/anime_hub_demo_v07/demo.tscn").instantiate()
 game.save_path="/tmp/kingdom-live-discoveries.json"
 root.add_child(game)
 game.autosave_enabled=false
 game.auto_clock=false
 await process_frame
 var fresh: Dictionary=game.make_save_document()
 check(game.saves.validate(fresh),"New journey serializes empty discovery claims")
 var old: Dictionary=fresh.duplicate(true)
 old.version=11
 old.state.erase("exploration_claims")
 var restored: Dictionary=game.saves.upgrade(old)
 check(game.saves.validate(restored) and restored.state.turn_party==old.state.turn_party and restored.state.items==old.state.items,"Version eleven migration preserves resources and adds no discoveries")
 for mutation in [["unknown"],["trail_redbloom_west","trail_redbloom_west"],[true]]:
  var broken: Dictionary=fresh.duplicate(true)
  broken.state.exploration_claims=mutation
  check(not game.saves.validate(broken),"Unknown, duplicate or invalid discovery IDs are rejected")
 for zone in ["trail","river",Moon.FOREST,Moon.CISTERN]:
  enter(zone)
  var area: Node2D=game.exploration_rewards
  check(area.placement_errors.is_empty(),zone+": all authored discoveries fit walkable ground")
  for id in Rewards.SITES:
   var site: Dictionary=Rewards.SITES[id]
   if site.zone!=zone: continue
   check(area.records.has(id),id+": live placement exists")
   if not area.records.has(id): continue
   var record: Dictionary=area.records[id]
   var at: Vector2=record.prop.position
   check(not record.prop.collision_enabled,id+": shared navigation owns the physical footprint")
   check(not game.find_path(game.player.position,game.interactables["explore:"+id].at).is_empty(),id+": interaction point is reachable")
   await shot(id,at+Vector2(50,80))
   var coins: int=game.coins
   var amount: int=game.state.count(site.get("item","wind_tonic"))
   game.interact("explore:"+id)
   check(game.state.exploration_claims.has(id) and record.prop.claimed,id+": interaction records and hides the discovery")
   if site.has("item"): check(game.state.count(site.item)==amount+int(site.amount),id+": grants the usable supply")
   else: check(game.coins==coins+int(site.coins),id+": grants its coin value")
   check(not Rewards.grant(game.state,id).ok,id+": duplicate collection cannot grant again")
   if not record.polygon.is_empty(): check(game.is_walkable(at,0),id+": collection removes collision and navigation footprint")
  enter(zone)
  check(game.exploration_rewards.records.is_empty(),zone+": collected props stay absent on reentry")
 # Full inventory stacks cannot consume a patch or set its save flag.
 enter("trail")
 var id := "trail_redbloom_west"
 game.state.exploration_claims.erase(id)
 game.state.add_item("healing_draught",999-game.state.count("healing_draught"))
 enter("trail")
 game.interact("explore:"+id)
 check(not game.state.exploration_claims.has(id) and not game.exploration_rewards.records[id].prop.claimed,"A full supply stack leaves the herb available")
 game.state.remove_item("healing_draught",1)
 game.interact("explore:"+id)
 check(game.state.exploration_claims.has(id),"The same herb can be collected after making room")
 # Existing mechanisms and rewards use the new artwork and their old flags.
 enter(Moon.PASSAGE)
 var area: Node2D=game.moonlight_area
 check(area.supply_chests.passage_cache.asset.asset_id=="loot_cloth","Archive supplies use the painted bundle")
 var coins: int=game.coins
 game.state.remove_item("healing_draught",10)
 game.interact("moon_passage_cache")
 check(area.supply_chests.passage_cache.claimed and game.state.owned("family_moonroot_sword")==1,"Taking the bundle keeps its existing equipment reward")
 game.interact("moon_passage_cache")
 check(game.coins==coins+8,"Supply reward remains one-time")
 await shot("archive",area.point("ArchiveCache")+Vector2(60,100))
 enter(Moon.CISTERN)
 area=game.moonlight_area
 check(area.lever.current_asset().asset_id=="switch_rest","Lever starts in its resting painting")
 game.interact("moon_winch")
 check(area.lever.current_asset().asset_id=="switch_active" and game.state.moonlight.winch and area.cistern_detail.door_open,"Lever artwork, saved winch and chapel door agree")
 game.interact("moon_winch")
 check(area.lever.activated and game.state.moonlight.winch,"Repeating a permanent unlock cannot close the route")
 await shot("lever",area.point("Winch")+Vector2(-50,110))
 enter(Moon.CISTERN)
 check(game.moonlight_area.lever.activated and game.moonlight_area.lever.current_asset().asset_id=="switch_active","Lever restores its active painting on reentry")
 enter(Moon.CHAPEL)
 area=game.moonlight_area
 check(area.sealed_coffer.locked and not is_instance_valid(area.chest),"Coffer is visible but locked during the boss encounter")
 coins=game.coins
 game.interact("moon_locked_coffer")
 check(game.coins==coins and not game.state.moonlight.vault_claimed,"Locked interaction grants no treasure")
 await shot("locked_vault",area.point("Chest")+Vector2(90,100))
 var boss: Node2D
 for enemy in game.dogs:
  if enemy.resident_id=="vault_keeper": boss=enemy
 boss.active=false
 boss.health=0
 boss.collision_layer=0
 boss.process_mode=Node.PROCESS_MODE_INHERIT
 area.yielded(boss)
 for i in 25: await process_frame
 check(not area.chest.locked and is_instance_valid(area.relic),"Captain defeat unlocks the coffer and reveals the moon relic")
 game.state.add_item("healing_draught",999-game.state.count("healing_draught"))
 game.interact("moon_relic")
 check(not area.chest.opened and not area.relic.claimed and not game.state.moonlight.vault_claimed,"A full supply stack leaves vault treasure and relic unclaimed")
 game.state.remove_item("healing_draught",3)
 game.interact("moon_relic")
 check(area.chest.opened and area.chest.current_asset().asset_id=="container_open" and area.relic.claimed,"Recovering the relic opens the coffer and clears its painting")
 check(game.state.owned("family_moonroot_charm")==1 and game.state.moonlight.vault_claimed,"Vault preserves the unique equipment and existing reward state")
 await shot("open_vault",area.point("Chest")+Vector2(90,100))
 check(game.save_game() and game.load_game(),"Discovery claims, lever and dungeon rewards save and reload")
 check(game.moonlight_area.sealed_coffer.opened and not game.moonlight_area.sealed_coffer.locked,"Previously looted coffer restores its open painting even during a boss rematch")
 # Painted bandit pouches retain existing badge identity and collection logic.
 enter("wilds")
 var enemy: Node2D=game.dogs[0]
 enemy.active=false
 enemy.health=0
 enemy.collision_layer=0
 enemy.process_mode=Node.PROCESS_MODE_INHERIT
 game.actor_yielded(enemy)
 var key: String="loot:"+enemy.resident_id
 check(game.interactables.has(key) and game.interactables[key].anchor.Catalog.find("loot_leather")!=null,"Bandit defeat produces the painted pouch")
 for i in 25: await process_frame
 await shot("bandit_pouch",enemy.position+Vector2(80,70))
 game.player.position=game.interactables[key].at+Vector2(0,40)
 check(game.collect_loot(enemy.resident_id),"Painted pouch still grants its actual bandit badge")
 # Projected Ivykeep discoveries share the very same persistent grant function.
 var region: Node2D=load("res://experiments/overworld_2d_v01/world.tscn").instantiate()
 game.hide()
 game.ui.hide()
 game.camera.enabled=false
 root.canvas_transform=Transform2D.IDENTITY
 region.journey_loadout=game.state
 region.linked_journey=true
 root.add_child(region)
 await process_frame
 check(region.exploration_rewards.placement_errors.is_empty() and region.exploration_rewards.items.size()==3,"All Ivykeep ore and relic placements have safe regional ground")
 for item in region.exploration_rewards.items.duplicate():
  var at: Vector2=item.p
  if captures:
   region.player=at-Vector2(0,12)
   region.camera_ground=region.player-region.camera_forward()*region.CAMERA_LEAD
   for i in 3: await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("/tmp/kingdom_discovery_"+item.reward_id+".png")
  region.player=at+Vector2(0,2)
  check(region.exploration_rewards.nearest(region)==item.reward_id,"Regional prompt identifies the nearby discovery")
  check(region.exploration_rewards.use_nearest(region) and game.state.exploration_claims.has(item.reward_id),"F interaction grants the regional discovery once")
  check(region.can_stand(at),"Regional collection clears the physical footprint")
 region.queue_free()
 await process_frame
 game.show()
 game.ui.show()
 game.camera.enabled=true
 game.camera.make_current()
 check(game.state.exploration_claims.size()==Rewards.SITES.size(),"Every authored discovery has one persistent claim")
 check(game.save_game() and game.load_game() and game.state.exploration_claims.size()==Rewards.SITES.size(),"Regional claims also survive a complete journey save and reload")
 game.queue_free()
 await process_frame
 var report := {"checks":checks,"passed":checks-failures.size(),"failures":failures}
 FileAccess.open("/tmp/kingdom_live_discoveries_results.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print("LIVE DISCOVERIES ",JSON.stringify(report))
 quit(0 if failures.is_empty() else 1)
