extends Node2D
## The forest and its undercroft share the live journey, combat and inventory.
const FOREST := "moonlight_forest"
const PASSAGE := "moonlight_passage"
const CISTERN := "moonlight_cistern"
const CHAPEL := "moonlight_chapel"
const ZONES := [FOREST,PASSAGE,CISTERN,CHAPEL]
const ROOT := "res://experiments/anime_hub_demo_v07/assets/moonlight/"
const SIZE := Vector2i(3072,1728)
const CASTLE_BOUNDS := Rect2(1100,260,880,320)
const BRIDGE := Rect2(1770,765,200,210)
const STONES := Rect2(2340,805,150,125)
const Rewards := preload("res://experiments/anime_hub_demo_v07/tools/exploration_rewards.gd")
const LAYOUT := preload("res://experiments/anime_hub_demo_v07/assets/moonlight/layout.tscn")
const LANTERN_LIGHT := preload("res://experiments/anime_hub_demo_v07/assets/moonlight/lantern_light.tscn")
const Dressing := preload("res://experiments/anime_hub_demo_v07/tools/dungeon_dressing.gd")
const Quest := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_quest.gd")
const ENEMIES := ["glade_1","glade_2","creek_1","creek_2","cistern_1","cistern_2","chapel_1","chapel_2","vault_keeper","passage_1","passage_2","passage_3","cistern_3","cistern_4"]
const RESPAWN_SECONDS := 300.0
const ROOM_ENEMIES := {PASSAGE:["passage_1","passage_2","passage_3"],CISTERN:["cistern_1","cistern_2","cistern_3","cistern_4"]}
const FOREST_LIGHT := [Color("d3bfb2"),Color("f2fff3"),Color("bd8ca2"),Color("344c79")]
const FOREST_ACTOR_LIGHT := [Color("fff0da"),Color.WHITE,Color("f2c4c2"),Color("8da9dc")]
# Retired chapel shortcut and moonwell reward flags remain readable in old saves.
const FLAGS := ["forest_shortcut","chapel_shortcut","winch","moonwell_claimed","vault_claimed"]
var hub: Node2D
var layout: Node2D
var chest: Node2D
var gates: Dictionary = {}
var recovering := false
var cistern_detail: Node2D
var forest_detail: Node2D
var lantern_lights: Array[Node2D] = []
var supply_chests: Dictionary = {}
var dungeon_props: Array[Node2D] = []
var reward_bodies := {}
var lever: Node2D
var sealed_coffer: Node2D
var relic: Node2D

static func fresh_progress() -> Dictionary:
 return {"defeated":[],"forest_shortcut":false,"chapel_shortcut":false,"winch":false,"moonwell_claimed":false,"vault_claimed":false,"checkpoint":FOREST,"respawn_at":{},"adventure":Quest.fresh()}

static func progress_valid(data: Variant) -> bool:
 # Older journeys have seven fields and permanently cleared room enemies.
 if not data is Dictionary or data.size()<7 or data.size()>9: return false
 var allowed := FLAGS+["defeated","checkpoint","respawn_at","adventure"]
 for key in data:
  if key not in allowed: return false
 if data.has("adventure") and not Quest.valid(data.adventure): return false
 if data.get("adventure",{}).get("rewarded",false) and not data.get("vault_claimed",false): return false
 if data.has("respawn_at"):
  if not data.respawn_at is Dictionary: return false
  for room in data.respawn_at:
   var deadline: Variant = data.respawn_at[room]
   if room not in ROOM_ENEMIES or typeof(deadline) not in [TYPE_INT,TYPE_FLOAT]: return false
   if not is_finite(float(deadline)) or float(deadline)<0: return false
 for flag in FLAGS:
  if not data.get(flag) is bool: return false
 if data.get("checkpoint") not in [FOREST,CISTERN]: return false
 if not data.get("defeated") is Array or data.defeated.size()>ENEMIES.size(): return false
 var seen := {}
 for id in data.defeated:
  if id not in ENEMIES or seen.has(id): return false
  seen[id] = true
 return not data.vault_claimed or "vault_keeper" in data.defeated

static func refresh_encounter(progress: Dictionary, room: String, now := -1.0) -> bool:
 if room not in ROOM_ENEMIES: return false
 if now<0: now = Time.get_unix_time_from_system()
 var timers: Dictionary = progress.get("respawn_at",{})
 if float(timers.get(room,0))>now: return false
 # Only rebuild on entry: no enemies materialize around an occupied room.
 # Missing timers migrate old permanent clears into a populated encounter.
 var changed := timers.has(room)
 for id in ROOM_ENEMIES[room]:
  if id in progress.defeated:
   progress.defeated.erase(id)
   changed = true
 timers.erase(room)
 progress.respawn_at = timers
 return changed

static func files_for(zone: String) -> Array:
 return [ROOT+{FOREST:"forest_crossing.png",PASSAGE:"castle_passage_v02.png",CISTERN:"undercroft.png",CHAPEL:"chapel.png"}[zone]]

static func floor_for(zone: String) -> PackedVector2Array:
 if zone==FOREST:
  return PackedVector2Array([Vector2(310,440),Vector2(900,300),Vector2(2200,300),Vector2(2750,540),Vector2(2810,1420),Vector2(2530,1590),Vector2(520,1590),Vector2(270,1280)])
 if zone==CISTERN:
  return PackedVector2Array([Vector2(320,580),Vector2(700,435),Vector2(2400,435),Vector2(2770,680),Vector2(2800,1530),Vector2(340,1530)])
 if zone==PASSAGE:
  # Continue north down from the castle; the lower landing opens east.
  # The separate eastern flight climbs north into the Undercroft.
  return PackedVector2Array([Vector2(450,1040),Vector2(1260,1040),Vector2(1310,960),Vector2(1760,960),Vector2(1810,1040),Vector2(2310,1040),Vector2(2450,620),Vector2(2710,620),Vector2(2710,680),Vector2(2600,1180),Vector2(2790,1280),Vector2(2790,1470),Vector2(1020,1470),Vector2(1020,1640),Vector2(280,1640),Vector2(280,1520)])
 return PackedVector2Array([Vector2(400,660),Vector2(760,460),Vector2(2280,460),Vector2(2710,660),Vector2(2740,1540),Vector2(340,1540)])

static func exits_for(zone: String) -> Dictionary:
 if zone==FOREST:
  return {"overworld":{"at":Vector2(1536,1520),"to":"overworld","entry":FOREST,"sign":"The Greenshire","label":"Forest trail → The Greenshire"},"castle":{"at":Vector2(1536,595),"to":PASSAGE,"entry":FOREST,"sign":"Castle stairs","label":"Enter the castle's lower passages","automatic":false}}
 if zone==PASSAGE:
  return {"castle":{"at":Vector2(570,1570),"to":FOREST,"entry":PASSAGE,"sign":"Castle courtyard","label":"Back up the entrance stairs → Moonlight Forest","automatic":false},"undercroft":{"at":Vector2(2580,650),"to":CISTERN,"entry":PASSAGE,"sign":"Undercroft stairs","label":"Climb the far stairs → The Undercroft","automatic":false}}
 if zone==CISTERN:
  return {"stairs":{"at":Vector2(560,1430),"to":PASSAGE,"entry":CISTERN,"sign":"Castle passages","label":"Down the stairs → Castle passages","automatic":false},"chapel":{"at":Vector2(1536,500),"to":CHAPEL,"entry":CISTERN,"sign":"Root Chapel","label":"Through the chapel doors","automatic":false}}
 return {"cistern":{"at":Vector2(1536,1480),"to":CISTERN,"entry":CHAPEL,"sign":"Undercroft","label":"Return to the cistern","automatic":false}}

static func arrival(zone: String, entry: String) -> Vector2:
 if zone==FOREST: return Vector2(1536,710) if entry in [PASSAGE,CISTERN] else Vector2(1536,1390)
 if zone==PASSAGE: return Vector2(2550,790) if entry==CISTERN else Vector2(570,1460)
 if zone==CISTERN: return Vector2(1536,610) if entry==CHAPEL else Vector2(610,1340)
 return Vector2(1536,1350)

static func passage_stonework() -> Dictionary:
 # Cover the projected faces as well as the caps: the artwork is a floor
 # painting, so these raised surfaces cannot occlude an actor standing on it.
 return {
  "EntranceWestPost":PackedVector2Array([Vector2(145,1355),Vector2(250,1355),Vector2(250,1670),Vector2(145,1670)]),
  "EntranceEastRail":PackedVector2Array([Vector2(780,1140),Vector2(880,1140),Vector2(1040,1670),Vector2(900,1670)]),
  "EntranceEastPost":PackedVector2Array([Vector2(910,1355),Vector2(1040,1355),Vector2(1040,1670),Vector2(910,1670)]),
  "UndercroftWestRail":PackedVector2Array([Vector2(2390,595),Vector2(2460,595),Vector2(2290,1220),Vector2(2180,1220)]),
  "UndercroftWestPost":PackedVector2Array([Vector2(2180,990),Vector2(2290,990),Vector2(2290,1220),Vector2(2180,1220)]),
  "UndercroftEastRail":PackedVector2Array([Vector2(2680,595),Vector2(2740,595),Vector2(2690,1220),Vector2(2590,1220)]),
  "UndercroftEastPost":PackedVector2Array([Vector2(2590,1000),Vector2(2690,1000),Vector2(2690,1220),Vector2(2590,1220)])
 }

static func build(game: Node2D) -> Node2D:
 if Quest.note_visit(game.state.moonlight,game.zone): game.queue_autosave()
 if refresh_encounter(game.state.moonlight,game.zone): game.queue_autosave()
 var area: Node2D = load("res://experiments/anime_hub_demo_v07/tools/moonlight_forest.gd").new()
 area.hub = game
 game.zone_root.add_child(area)
 area.layout = LAYOUT.instantiate()
 game.zone_root.add_child(area.layout)
 game._solid(floor_for(game.zone),true)
 if game.zone==FOREST: area.build_forest()
 elif game.zone==PASSAGE: area.build_passage()
 elif game.zone==CISTERN: area.build_cistern()
 else: area.build_chapel()
 area.dungeon_props = Dressing.build(game)
 area.bind_dungeon_dressing.call_deferred()
 game.combat_active = game.dogs.any(func(dog): return dog.active)
 return area

func bind_dungeon_dressing() -> void:
 for prop in dungeon_props: prop.occlusion_target = hub.player

func point(id: String) -> Vector2:
 return layout.get_node(hub.zone+"/"+id).position

func interactable(id: String, title: String, at: Vector2, words: String) -> void:
 hub.interactables[id] = {"name":title,"at":at,"height":35.0,"text":words,"range":130.0}

func enemy(id: String, at: Vector2, heavy := false) -> void:
 if id in hub.state.moonlight.defeated: return
 var dog = hub._actor(false,at,"mauler" if heavy else "raider")
 dog.resident_id = id
 dog.enemy = true
 dog.home = at
 dog.patrol = PackedVector2Array([at,at+Vector2(65,30),at+Vector2(-55,35)])
 dog.maximum_health = 7 if heavy else 4
 dog.level = 5 if heavy else 3
 dog.health = dog.maximum_health
 dog.patrol_wait = .5
 hub.dogs.append(dog)

func guard(id: String, role: String) -> void:
 # Boss defeat records journey history, not the state of a fresh room visit.
 if id!="vault_keeper" and id in hub.state.moonlight.defeated: return
 var soldier = load("res://experiments/anime_hub_demo_v07/assets/moonlight_guard/"+role+"_enemy.tscn").instantiate()
 soldier.hub = hub
 soldier.enemy = true
 soldier.resident_id = id
 soldier.position = point("Keeper" if id=="vault_keeper" else id)
 soldier.home = soldier.position
 var stride := Vector2(0,45) if id in ["cistern_1","cistern_3"] else Vector2(55,0)
 soldier.patrol = PackedVector2Array([soldier.home,soldier.home+stride,soldier.home-stride])
 hub.world.add_child(soldier)
 hub.dogs.append(soldier)

func region_prop(path: String, at: Vector2, height: float) -> void:
 var texture: Texture2D = load(path)
 var image := texture.get_image()
 var used := image.get_used_rect()
 var cropped := AtlasTexture.new()
 cropped.atlas = texture
 cropped.region = Rect2(used)
 var anchor := Node2D.new()
 anchor.position = at
 hub.world.add_child(anchor)
 var sprite := Sprite2D.new()
 sprite.texture = cropped
 sprite.position = Vector2(0,-height*.5+6)
 sprite.scale = Vector2.ONE*height/cropped.get_height()
 anchor.add_child(sprite)
 hub.pieces.append(sprite)

func rect_solid(rect: Rect2) -> StaticBody2D:
 return hub._solid(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]))

func supply_cache(id: String, at: Vector2, title: String) -> void:
 var box := reward_piece("loot_cloth",at,54)
 supply_chests[id] = box
 interactable("moon_"+id,title,at+Vector2(0,35),"A bundle of provisions, set aside from the main route.")
 sync_supply(id)

func reward_piece(id: String, at: Vector2, width: float) -> Node2D:
 var prop := Rewards.Prop.new()
 prop.asset=Rewards.Catalog.find(id)
 prop.collision_enabled=false
 prop.position=at
 prop.width_override=width
 hub.world.add_child(prop)
 var footprint: Rect2=prop.asset.footprint
 if footprint.has_area():
  var polygon := PackedVector2Array()
  for p in [footprint.position,Vector2(footprint.end.x,footprint.position.y),footprint.end,Vector2(footprint.position.x,footprint.end.y)]: polygon.append(at+p*width)
  reward_bodies[prop.get_instance_id()]={"polygon":polygon,"body":hub._solid(polygon)}
 return prop

func sync_supply(id: String) -> void:
 var spent: bool=Quest.data(hub.state.moonlight)[id] and hub.state.equipment_rewards.has(id)
 var prop: Node2D=supply_chests[id]
 prop.claimed=spent
 if not spent: return
 hub.interactables.erase("moon_"+id)
 var body: Dictionary=reward_bodies.get(prop.get_instance_id(),{})
 if not body.is_empty() and is_instance_valid(body.body):
  hub.blockers.erase(body.polygon)
  body.body.get_parent().remove_child(body.body)
  body.body.queue_free()
  reward_bodies.erase(prop.get_instance_id())
  if is_instance_valid(hub.player) and hub.zone_root.is_ancestor_of(hub.player): hub._build_navigation()

func build_forest() -> void:
 var detail := preload("res://experiments/anime_hub_demo_v07/assets/moonlight/forest_detail.gd").new()
 forest_detail = detail
 detail.name = "ForestDetail"
 detail.z_index = -9
 hub.zone_root.add_child(detail)
 for bank in [Rect2(250,805,BRIDGE.position.x-250,125),Rect2(BRIDGE.end.x,805,STONES.position.x-BRIDGE.end.x,125),Rect2(STONES.end.x,805,2860-STONES.end.x,125)]:
  hub._solid(PackedVector2Array([bank.position,Vector2(bank.end.x,bank.position.y),bank.end,Vector2(bank.position.x,bank.end.y)]))
 for marker in layout.get_node(FOREST+"/Trees").get_children():
  hub._piece("willow_tree" if marker.name.begins_with("Willow") else "elm_tree",marker.position,270)
  hub._solid(hub._ellipse(marker.position,Vector2(25,17)))
 # Keep the facade and rear solid. Entry is through the front stair interaction.
 region_prop(ROOT+"castle_straight_stairs.png",Vector2(1536,575),520)
 hub._solid(PackedVector2Array([CASTLE_BOUNDS.position,Vector2(CASTLE_BOUNDS.end.x,CASTLE_BOUNDS.position.y),CASTLE_BOUNDS.end,Vector2(CASTLE_BOUNDS.position.x,CASTLE_BOUNDS.end.y)]))
 for id in ["CampLamp","CastleLamp"]:
  hub._piece("street_lamp",point(id),150)
  var light: Node2D = LANTERN_LIGHT.instantiate()
  light.position = point(id)
  hub.zone_root.add_child(light)
  lantern_lights.append(light)
 region_prop("res://experiments/overworld_2d_v01/art/region/coastal_rocks.png",point("Inscription"),85)
 hub._solid(hub._ellipse(point("Inscription"),Vector2(38,22)))
 interactable("moon_inscription","Moonlit waystone · Read",point("Inscription")+Vector2(0,55),"A worn crescent is carved above an old promise.")
 for id in ["glade_1","glade_2","creek_1","creek_2"]:
  enemy(id,point(id),id=="creek_2")

func update_forest_lighting(phase: float) -> void:
 var base := int(floorf(phase))%4
 var next := (base+1)%4
 var weight := smoothstep(.35,1.0,fposmod(phase,1.0))
 var tint: Color = FOREST_LIGHT[base].lerp(FOREST_LIGHT[next],weight)
 hub.backgrounds[0].modulate = tint
 # The nine high-detail panels cover the base painting and must share its grade.
 forest_detail.modulate = tint
 hub.actor_tint = FOREST_ACTOR_LIGHT[base].lerp(FOREST_ACTOR_LIGHT[next],weight)
 var night: float = hub.Mill.night_weight(phase)
 for light in lantern_lights: light.night_weight = night

func build_passage() -> void:
 var detail := preload("res://experiments/anime_hub_demo_v07/assets/moonlight/forest_detail.gd").new()
 detail.name = "CastlePassageDetail"
 detail.panel_root = ROOT+"passage_panels_v02/"
 detail.z_index = -9
 hub.zone_root.add_child(detail)
 for id in passage_stonework():
  var body: StaticBody2D = hub._solid(passage_stonework()[id])
  body.name = id
 var alcove := Sprite2D.new()
 alcove.texture = load(ROOT+"adventure_v01/archive_alcove.png")
 alcove.centered = false
 alcove.scale = Vector2.ONE*(500.0/alcove.texture.get_height())
 alcove.position = Vector2(1536,1150)-Vector2(375,500)
 alcove.z_index = -8
 hub.zone_root.add_child(alcove)
 for face in [Rect2(1200,920,110,235),Rect2(1760,920,110,235),Rect2(1355,935,210,55),Rect2(1630,935,70,60)]: rect_solid(face)
 interactable("moon_archive","Castle archive · Read the ledger",point("ArchiveBook"),"The last keeper's record survives beneath the roots.")
 supply_cache("passage_cache",point("ArchiveCache"),"Archive supplies · Search")
 for id in ["passage_1","passage_2","passage_3"]:
  guard(id,{"passage_1":"ashen_vanguard","passage_2":"briar_spearman","passage_3":"gloam_arbalist"}[id])

func build_cistern() -> void:
 cistern_detail = preload("res://experiments/anime_hub_demo_v07/assets/moonlight/forest_detail.gd").new()
 cistern_detail.name = "UndercroftDetail"
 cistern_detail.panel_root = ROOT+"cistern_panels/"
 cistern_detail.animate_water = true
 cistern_detail.door_open = hub.state.moonlight.winch
 cistern_detail.z_index = -9
 hub.zone_root.add_child(cistern_detail)
 var winch := point("Winch")+Vector2(55,-30)
 lever=reward_piece("switch_rest",winch,50)
 lever.activated=hub.state.moonlight.winch
 var water_material := ShaderMaterial.new()
 water_material.shader = load(ROOT+"cistern_water.gdshader")
 hub.backgrounds[0].material = water_material
 hub._solid(PackedVector2Array([Vector2(885,680),Vector2(2145,680),Vector2(2145,1235),Vector2(885,1235)]))
 # Follow the plinths in the painting as well as the water's stone rim.
 for pillar in [Vector2(300,1060),Vector2(2770,1160)]:
  hub._solid(hub._ellipse(pillar,Vector2(115,65)))
 hub._solid(hub._ellipse(Vector2(2075,545),Vector2(80,45)))
 interactable("moon_entry","Entry Hall · Rest",point("Checkpoint"),"The sheltered landing is a safe place to rest.")
 interactable("moon_winch","Cistern winch",point("Winch"),"Turn the winch to open the chapel doors.")
 if not hub.state.moonlight.winch:
  gates["grate"] = hub._solid(PackedVector2Array([Vector2(1410,530),Vector2(1665,530),Vector2(1665,563),Vector2(1410,563)]))
 for id in ["cistern_1","cistern_2","cistern_3","cistern_4"]:
  guard(id,{"cistern_1":"briar_spearman","cistern_2":"ashen_vanguard","cistern_3":"gloam_arbalist","cistern_4":"ashen_vanguard"}[id])
 supply_cache("cistern_cache",point("SupplyCache"),"Cistern supplies · Search")

func build_chapel() -> void:
 var detail := preload("res://experiments/anime_hub_demo_v07/assets/moonlight/forest_detail.gd").new()
 detail.name = "ChapelDetail"
 detail.panel_root = ROOT+"chapel_panels/"
 detail.z_index = -9
 hub.zone_root.add_child(detail)
 sealed_coffer=reward_piece("container_locked",point("Chest"),76)
 sealed_coffer.opened=hub.state.moonlight.vault_claimed
 sealed_coffer.locked=not sealed_coffer.opened
 interactable("moon_locked_coffer","Vault coffer · Empty" if sealed_coffer.opened else "Sealed coffer · Locked",point("Chest")+Vector2(0,30),"Blackthorn's seal holds the vault shut.")
 for id in ["chapel_1","chapel_2"]: guard(id,"ashen_vanguard" if id=="chapel_1" else "briar_spearman")
 guard("vault_keeper","blackthorn_captain")

func show_chest() -> void:
 if is_instance_valid(chest): return
 chest = sealed_coffer if is_instance_valid(sealed_coffer) else reward_piece("container_locked",point("Chest"),76)
 chest.unlock()
 chest.opened=hub.state.moonlight.vault_claimed
 hub.interactables.erase("moon_locked_coffer")
 interactable("moon_chest","Sealed Vault · Treasure chest",chest.position+Vector2(0,30),"A chest left beneath the roots.")
 if not hub.state.moonlight.vault_claimed:
  relic=reward_piece("relic_moon",point("Chest")+Vector2(-65,0),33)
  interactable("moon_relic","Moonlit relic · Recover",relic.position+Vector2(0,22),"The chapel relic rests beside the unlocked coffer.")

func can_use_safe_point() -> bool:
 return not hub.dogs.any(func(dog): return dog.active and dog.alerted and dog.position.distance_to(hub.player.position)<400)

func use(id: String) -> void:
 var progress: Dictionary = hub.state.moonlight
 match id:
  "moon_locked_coffer":
   if progress.vault_claimed: hub._say("The empty coffer","The vault's treasure has already been collected.")
   else: hub._say("The sealed coffer","Defeat Blackthorn Captain to break the seal.")
  "moon_relic":
   use("moon_chest")
   return
  "moon_inscription":
   Quest.record(progress,"castle")
   hub._say("The moonlit waystone","The old guard swore to keep the relic beneath the roots. The castle stairs descend to the lower halls; beyond them, the eastern cistern winch opens Root Chapel.")
  "moon_archive":
   Quest.ensure(progress).archive_read = true
   hub._say("The keeper's ledger","The eastern stairs rise to the Undercroft. Follow the dry aisles to the eastern winch; it opens the path to Root Chapel. Blackthorn still guards the relic there.")
  "moon_passage_cache","moon_cistern_cache":
   var key := id.trim_prefix("moon_")
   var quest := Quest.ensure(progress)
   if quest[key]:
    var gear: String = hub.state.claim_equipment_reward(key)
    sync_supply(key)
    hub._say("Equipment recovered" if gear!="" else "Supplies collected",gear+" packed safely. I opens your equipment." if gear!="" else "These supplies have already been collected.")
    if gear!="": hub.queue_autosave()
    return
   if hub.state.count("healing_draught")>997:
    hub._say("Supplies kept safe","Use a draught before collecting these two bottles.")
    return
   quest[key] = true
   hub.coins += 8
   hub.state.add_item("healing_draught",2)
   var gear: String = hub.state.claim_equipment_reward(key)
   sync_supply(key)
   hub._say("Supplies recovered","8 coins, two healing draughts"+(" and "+gear if gear!="" else "")+" collected. This cache stays empty when the guards return.")
  "moon_entry":
   if not can_use_safe_point():
    hub._say("Catch your breath","Draw the nearby enemies away before resting.")
    return
   progress.checkpoint = hub.zone
   hub.state.TurnParty.rest(hub.state)
   hub._say("A quiet moment","Party HP and MP restored. Your checkpoint is now here.")
  "moon_winch":
   Quest.record(progress,"winch")
   progress.winch = true
   lever.activated = true
   cistern_detail.set_door_open(true)
   if gates.has("grate"):
    var body: StaticBody2D = gates.grate
    hub.blockers.erase(body.get_child(0).polygon)
    body.get_parent().remove_child(body)
    body.queue_free()
    gates.erase("grate")
    hub._build_navigation()
   hub.audio.play_event("door",hub.player.position,-5)
   hub._say("The chapel doors open","The path into Root Chapel is open.")
  "moon_chest":
   if not is_instance_valid(chest): return
   if not progress.vault_claimed and (hub.state.count("healing_draught")>996 or hub.coins>999899):
    hub._say("Treasure kept safe","Make room for three healing draughts and 100 coins before collecting the vault treasure.")
    return
   var recovered := Quest.record(progress,"relic")
   if progress.vault_claimed:
    var gear: String = hub.state.claim_equipment_reward("vault")
    if not recovered:
     hub._say("Equipment recovered" if gear!="" else "An empty chest",gear+" packed safely. I opens your equipment." if gear!="" else "You have collected the vault treasure.")
     if gear!="": hub.queue_autosave()
     return
    hub._say("The moonlit relic",(gear+" packed safely. " if gear!="" else "")+"The relic for Mallow is recovered. Return through the castle passages to Moonlight Forest, then travel to Garden Square.")
   else:
    progress.vault_claimed = true
    hub.coins += 100
    hub.state.add_item("healing_draught",3)
    var gear: String = hub.state.claim_equipment_reward("vault")
    hub.audio.play_event("victory",hub.player.position,-5)
    hub._say("The Sealed Vault",("The moonlit relic is recovered. " if recovered else "")+"100 coins, three healing draughts"+(" and "+gear if gear!="" else "")+" collected. Return through the castle passages to Moonlight Forest.")
   chest.opened = true
   if is_instance_valid(relic):
    relic.claimed=true
    hub.interactables.erase("moon_relic")
    var body: Dictionary=reward_bodies.get(relic.get_instance_id(),{})
    if not body.is_empty() and is_instance_valid(body.body):
     hub.blockers.erase(body.polygon)
     body.body.get_parent().remove_child(body.body)
     body.body.queue_free()
     reward_bodies.erase(relic.get_instance_id())
    hub._build_navigation()
 hub.queue_autosave()
 hub._update_hud()
 queue_redraw()

func quest_target() -> Dictionary:
 var progress: Dictionary = hub.state.moonlight
 var quest := Quest.data(progress)
 if not quest.accepted or quest.rewarded: return {}
 var exit_id := ""
 if hub.zone==FOREST:
  if "relic" in quest.steps: exit_id = "overworld"
  elif not Quest.found_castle(progress): return hub.interactables.moon_inscription
  else: exit_id = "castle"
 elif hub.zone==PASSAGE:
  exit_id = "castle" if "relic" in quest.steps else "undercroft"
 elif hub.zone==CISTERN:
  if "relic" in quest.steps: exit_id = "stairs"
  elif "winch" not in quest.steps: return hub.interactables.moon_winch
  else: exit_id = "chapel"
 elif hub.zone==CHAPEL:
  if "relic" in quest.steps: exit_id = "cistern"
  elif hub.interactables.has("moon_chest"): return hub.interactables.moon_chest
 return {"at":hub.exits[exit_id].at,"height":40.0} if exit_id!="" else {}

func yielded(actor: Node2D) -> void:
 if actor==hub.player:
  if recovering: return
  recovering = true
  hub.transitioning = true
  recover.call_deferred()
  return
 if actor.resident_id not in hub.state.moonlight.defeated:
  hub.state.moonlight.defeated.append(actor.resident_id)
 if hub.zone in ROOM_ENEMIES and actor.resident_id in ROOM_ENEMIES[hub.zone]:
  if not hub.state.moonlight.has("respawn_at"): hub.state.moonlight.respawn_at = {}
  hub.state.moonlight.respawn_at[hub.zone] = Time.get_unix_time_from_system()+RESPAWN_SECONDS
 var fade := actor.create_tween()
 fade.tween_property(actor.sprite,"modulate:a",0.0,.35)
 fade.tween_callback(actor.hide)
 hub.combat_active = hub.dogs.any(func(dog): return dog.active)
 if actor.resident_id=="vault_keeper":
  Quest.record(hub.state.moonlight,"captain")
  show_chest()
  hub._say("The vault falls silent","Blackthorn Captain has yielded. Open the chest beneath the roots.")
 hub.queue_autosave()

func recover() -> void:
 var checkpoint: String = hub.state.moonlight.checkpoint
 var game := hub
 game.state.TurnParty.rest(game.state)
 game._travel.call_deferred(checkpoint,"checkpoint")
