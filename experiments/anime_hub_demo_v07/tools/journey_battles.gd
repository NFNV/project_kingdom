extends Node
## One transactional bridge: visible world encounters -> shared JRPG scene -> world.
const Arena := preload("res://experiments/turn_based_lab_v01/arena.tscn")
const Rules := preload("res://experiments/turn_based_lab_v01/battle.gd")
const Party := preload("res://experiments/anime_hub_demo_v07/tools/turn_party.gd")
var hub: Node2D
var battle: Node2D
var layer: CanvasLayer
var busy := false
var pending := false
var cooldown := 0.0
var actors: Array = []
var initial_items := {}
var host: Node2D
var stoneback: RefCounted
var saved := {}

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
 if not busy: cooldown = maxf(0,cooldown-delta)

func supported() -> bool:
 return hub.zone=="wilds" or hub.zone in hub.Moonlight.ZONES

func can_start() -> bool:
 return not busy and not pending and cooldown<=0 and supported() and not hub.paused and not hub.transitioning and not hub.title_active and not hub.resting and hub.player.active

func enemy_tick(enemy: Node2D, delta: float) -> void:
 if hub.paused or hub.transitioning or not enemy.active: return
 enemy.windup = 0
 enemy.swing = 0
 enemy.knockback = Vector2.ZERO
 # This bridge bypasses _enemy_intent(), which normally advances navigation.
 # Without this timer, the first path is reused forever, even after arrival.
 enemy.path_timer = maxf(0,enemy.path_timer-delta)
 var before: Vector2 = enemy.position
 var distance: float = enemy.ground_vector(enemy.position-hub.player.position).length()
 var direction := Vector2.ZERO
 if enemy.enemy and hub.combat_active:
  var chasing: bool = distance<280 and hub.clear_line(enemy.position,hub.player.position)
  if chasing!=enemy.alerted:
   enemy.route.clear()
   enemy.path_timer = 0
  if chasing:
   enemy.alerted = true
   enemy.state = "chase"
   direction = walk_toward(enemy,hub.player.position,.2)
   if distance<135 and can_start():
    pending = true
    begin_encounter.call_deferred(enemy)
  else:
   enemy.alerted = false
   enemy.state = "patrol"
   enemy.patrol_wait = maxf(0,enemy.patrol_wait-delta)
   if not enemy.patrol.is_empty() and enemy.patrol_wait<=0:
    var goal: Vector2 = enemy.patrol[enemy.patrol_index%enemy.patrol.size()]
    if enemy.position.distance_to(goal)<18:
     enemy.patrol_index = (enemy.patrol_index+1)%enemy.patrol.size()
     enemy.patrol_wait = 1.0
     enemy.route.clear()
     enemy.path_timer = 0
    else: direction = walk_toward(enemy,goal,.4)
 if direction.length()>.01: enemy.facing = direction.normalized()
 enemy.intent = direction
 enemy.velocity = Vector2(direction.x,direction.y*.65)*90
 enemy.move_and_slide()
 enemy.moved_distance = enemy.ground_vector(enemy.position-before).length()
 enemy._update_animation(delta,enemy.moved_distance)
 enemy.sprite.modulate = hub.actor_tint
 enemy.queue_redraw()

func walk_toward(enemy: Node2D, goal: Vector2, refresh: float) -> Vector2:
 if enemy.path_timer<=0:
  enemy.path_timer = refresh
  enemy.route = hub.find_path(enemy.position,goal)
  # Grid paths end at a cell centre, which can sit outside the waypoint's
  # arrival radius. Finish at the authored point when that last join is safe.
  if not enemy.route.is_empty() and hub._can_join_navigation(enemy.route[-1],goal):
   enemy.route.append(goal)
 return enemy.follow_route()

func group_for(enemy: Node2D) -> Array:
 var result: Array = [enemy]
 for other in hub.dogs:
  if other==enemy or not other.active or not other.enemy: continue
  var same: bool = hub.zone==hub.Moonlight.CHAPEL
  if hub.zone=="wilds": same = other.resident_id.get_slice("_",2)==enemy.resident_id.get_slice("_",2)
  elif not same: same = other.home.distance_to(enemy.home)<300 and hub.clear_line(other.position,enemy.position)
  if same and result.size()<3: result.append(other)
 return result

func party_members(model: RefCounted) -> Array:
 Party.sync(hub.state)
 var result: Array = []
 var primary := Party.primary(hub.state.appearance)
 for identity in Party.roster(hub.state.appearance):
  var id: String = identity.id
  var data: Dictionary = hub.state.turn_party.members[id]
  var member: Dictionary = model.profile_fighter(id,identity.art)
  member.max_hp = data.max_hp
  member.hp = data.hp
  member.mp = data.mp
  member.name = identity.name
  member.appearance = identity.appearance.duplicate()
  member.weapon = "travel_sword"
  member.shield = "trail_shield"
  member.charm = ""
  if id==primary:
   member.weapon = hub.state.equipped_id("weapon")
   member.shield = hub.state.equipped_id("shield")
   member.charm = hub.state.equipped_id("charm")
   member.appearance = hub.state.appearance.duplicate()
   member.name = hub.state.appearance.name
   var equipment := Party.battle_stats(hub.state)
   member.attack = equipment.attack
   member.defence = equipment.defence
   member.magic_bonus = equipment.magic_bonus
  result.append(member)
 return result

func enemy_member(model: RefCounted, enemy: Node2D, slot: String) -> Dictionary:
 var art: String = enemy.archetype if enemy.get("archetype")!=null else enemy.variant
 var title: String = {"ashen_vanguard":"Ashen guard","briar_spearman":"Briar guard","gloam_arbalist":"Gloam scout","blackthorn_captain":"Blackthorn Captain","raider":"Briarwood raider","mauler":"Briarwood mauler"}.get(art,"Forest guard")
 if enemy.get("captain")==true: title = "Rook, the club captain"
 var boss: bool = art=="blackthorn_captain"
 var maximum: int = 145 if boss else (45 if enemy.get("captain")==true else (38 if art in ["mauler","ashen_vanguard"] else 32))
 var profile: Resource = model.Catalog.profile(art)
 var member: Dictionary = model.fighter(slot,title,"enemy",art,maximum,0,profile.attack,profile.defence,8,[])
 member.world_id = enemy.resident_id
 return member

func begin_encounter(enemy: Node2D) -> bool:
 pending = false
 if not can_start() or not is_instance_valid(enemy) or not enemy.active or not enemy.enemy: return false
 actors = group_for(enemy)
 actors.sort_custom(func(a,b): return int(a.get("archetype")=="blackthorn_captain")<int(b.get("archetype")=="blackthorn_captain"))
 # A boss keeps the centre slot; otherwise use a centred single-enemy formation.
 if actors.size()==3 and actors[-1].get("archetype")=="blackthorn_captain":
  var boss: Node = actors.pop_back()
  actors.insert(1,boss)
 var rules := Rules.new()
 var foes: Array = []
 for i in actors.size(): foes.append(enemy_member(rules,actors[i],"center" if actors.size()==1 else ["left","center","right"][i]))
 var scenery: String = {hub.Moonlight.FOREST:"forest",hub.Moonlight.PASSAGE:"corridor",hub.Moonlight.CISTERN:"undercroft",hub.Moonlight.CHAPEL:"chapel"}.get(hub.zone,"briarwood")
 return begin(hub,scenery,hub.zone_title(),foes)

func begin_stoneback(overworld: Node2D, guardian: RefCounted) -> bool:
 if busy or cooldown>0 or overworld.transitioning or overworld.paused or overworld.region_map: return false
 actors.clear()
 stoneback = guardian
 var model := Rules.new()
 var foe := model.profile_fighter("center","stoneback")
 return begin(overworld,"ivykeep","Ivykeep Ruins",[foe])

func begin(source: Node2D, scenery: String, title: String, foes: Array) -> bool:
 busy = true
 host = source
 Party.provision(hub.state)
 var rules := Rules.new()
 var party := party_members(rules)
 # A fallen field leader must not make exploration unusable. An inn revives all;
 # a surviving companion can still command the encounter until that rest.
 initial_items = {}
 for action in Party.ITEMS: initial_items[action] = hub.state.count(Party.ITEMS[action])
 saved = {"paused":hub.paused,"mode":source.process_mode,"title":get_window().title}
 hub.player.stop_motion()
 hub.combat.reset_transients()
 hub.controller.clear_state()
 hub.set_paused(true)
 hub.pause_overlay.hide()
 hub.ui.hide()
 if source==hub:
  hub.zone_root.process_mode = Node.PROCESS_MODE_DISABLED
  hub.zone_root.hide()
 else:
  source.process_mode = Node.PROCESS_MODE_DISABLED
  source.hide()
 source.transitioning = true
 hub.camera.enabled = false
 layer = CanvasLayer.new()
 layer.layer = 65
 get_tree().root.add_child(layer)
 battle = Arena.instantiate()
 battle.journey_request = {"title":title,"intro":title+" · Choose an action for each ally.","party":party,"enemies":foes,"items":initial_items,"encounter":"journey"}
 if scenery in ["forest","briarwood"]:
  battle.journey_request.lighting = {"scenery":hub.backgrounds[0].modulate if scenery=="forest" else hub.actor_tint,"actor":hub.actor_tint,"night":hub.Mill.night_weight(hub.clock)}
 elif scenery=="ivykeep":
  battle.journey_request.lighting = {"scenery":source.light_tint,"actor":source.light_tint,"night":source.night_weight}
 battle.environment_id = scenery
 battle.journey_return_requested.connect(finish,CONNECT_DEFERRED)
 battle.journey_sound_changed.connect(func(enabled: bool): hub.audio.set_muted(not enabled,false))
 layer.add_child(battle)
 battle.set_sound(not hub.audio.muted)
 battle.play_entry()
 return true

func finish(outcome: String) -> void:
 if not busy or not is_instance_valid(battle) or outcome!=battle.model.phase or outcome not in ["victory","defeat"]: return
 var won := outcome=="victory"
 var source := host
 Party.commit(hub.state,battle.model.party,battle.model.items,initial_items)
 hub.audio.set_muted(not battle.sound_enabled,hub.autosave_enabled)
 battle.battle_token+=1
 layer.get_parent().remove_child(layer)
 layer.queue_free()
 battle = null
 layer = null
 if source==hub:
  hub.zone_root.process_mode = Node.PROCESS_MODE_INHERIT
  hub.zone_root.show()
 else:
  source.show()
  source.process_mode = saved.mode
 hub.set_paused(saved.paused)
 hub.pause_overlay.hide()
 if source==hub:
  hub.ui.show()
  hub.camera.enabled = true
  hub.camera.make_current()
  hub.camera.reset_smoothing()
  hub.camera.force_update_scroll()
 source.transitioning = false
 if won:
  for actor in actors:
   if not is_instance_valid(actor) or not actor.active: continue
   actor.active = false
   actor.health = 0
   actor.collision_layer = 0
   hub.actor_yielded(actor)
  if is_instance_valid(stoneback):
   stoneback.phase = "idle"
   stoneback.health = stoneback.HEALTH
   if hub.state.collect_stoneback_relic(): source.journey_loot_claimed.emit()
   source.notice = "Stoneback defeated · Ivykeep Seal recovered. Return to Rowan." if hub.state.stoneback_stage==hub.state.StonebackStage.RETURN else "Stoneback defeated · The guardian rests."
   source.notice_left = 7
  if source==hub: hub.ui.show_notice("Victory · HP, MP and supplies carry over. Rest to restore the party.")
 else:
  Party.rest(hub.state)
  busy = false
  if source==hub:
   var destination: String = hub.state.moonlight.checkpoint if hub.zone in hub.Moonlight.ZONES else "wilds"
   if hub.zone=="wilds": hub.forest_recoveries+=1
   hub._load_zone(destination,"checkpoint" if destination in hub.Moonlight.ZONES else "river")
   hub.ui.show_notice("The party recovered at a safe checkpoint. Supplies used in battle stay spent.")
  else:
   source.notice = "The party recovered outside Ivykeep. Supplies used in battle stay spent."
   source.notice_left = 7
 if source!=hub: source.update_camera()
 get_window().title = saved.title if source!=hub else "Project Kingdom — "+hub.zone_title()
 hub.controller.clear_state()
 hub.player.route.clear()
 hub.player.velocity = Vector2.ZERO
 hub.player.grace = 2.0
 hub.travel_cooldown = 1.2
 cooldown = 2.5
 actors.clear()
 stoneback = null
 host = null
 busy = false
 hub._update_hud()
 hub.queue_autosave()

func _exit_tree() -> void:
 if is_instance_valid(layer): layer.queue_free()

func use_field_item(id: String) -> bool:
 if busy or hub.transitioning or hub.shopping or hub.title_active or not hub.player.active or (hub.paused and not hub.backpack_open): return false
 if not hub.state.definitions.has(id) or hub.state.definitions[id].get("kind")!="food" or hub.state.count(id)<=0: return false
 Party.sync(hub.state)
 var primary := Party.primary(hub.state.appearance)
 var target := Party.field_target(hub.state,id)
 if target.is_empty():
  hub.ui.show_notice("No party member needs that item right now.")
  return false
 if not hub.state.remove_item(id): return false
 if id=="revival_leaf": target.hp = mini(20,target.max_hp)
 elif id=="wind_tonic": target.mp = mini(18,target.mp+8)
 else:
  var healing: int = 30 if id=="healing_draught" else roundi(float(hub.state.definitions[id].get("heal",1))*target.max_hp/3.0)
  target.hp = mini(target.max_hp,target.hp+healing)
  if hub.state.definitions[id].get("refresh_skill",false): target.mp = mini(18,target.mp+8)
 var lead: Dictionary = hub.state.turn_party.members[primary]
 hub.state.health = clampi(ceili(lead.hp*hub.state.maximum_health/float(lead.max_hp)),1,hub.state.maximum_health)
 hub.state.turn_party.world_health = hub.state.health
 hub.ui.show_notice(hub.state.definitions[id].name+" used · Party resources restored.")
 hub.ui.refresh_satchel()
 hub._update_hud()
 hub.queue_autosave()
 return true
