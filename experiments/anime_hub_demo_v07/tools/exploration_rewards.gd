extends Node2D
## Authored, one-time discoveries. Dungeon mechanisms keep their existing flags.
const Catalog := preload("res://experiments/anime_hub_demo_v07/assets/exploration_rewards_v01/reward_catalog.gd")
const Prop := preload("res://experiments/anime_hub_demo_v07/assets/exploration_rewards_v01/reward_prop.gd")
const SITES := {
 "trail_redbloom_west":{"zone":"trail","art":"herb_redbloom","at":Vector2(660,650),"width":44.0,"item":"healing_draught","amount":1},
 "trail_redbloom_east":{"zone":"trail","art":"herb_redbloom","at":Vector2(1410,765),"width":44.0,"item":"healing_draught","amount":1},
 "river_redbloom":{"zone":"river","art":"herb_redbloom","at":Vector2(610,730),"width":46.0,"item":"healing_draught","amount":1},
 "forest_moonleaf_west":{"zone":"moonlight_forest","art":"herb_moonleaf","at":Vector2(1130,970),"width":46.0,"item":"wind_tonic","amount":1},
 "forest_moonleaf_east":{"zone":"moonlight_forest","art":"herb_moonleaf","at":Vector2(2160,720),"width":46.0,"item":"wind_tonic","amount":1},
 "cistern_moonstone_west":{"zone":"moonlight_cistern","art":"ore_moonstone","at":Vector2(670,650),"width":54.0,"coins":12},
 "cistern_moonstone_east":{"zone":"moonlight_cistern","art":"ore_moonstone","at":Vector2(2430,1120),"width":54.0,"coins":12},
 "ivykeep_iron_west":{"zone":"region","art":"ore_iron","at":Vector2(-102,304),"width":1.5,"coins":6},
 "ivykeep_iron_south":{"zone":"region","art":"ore_iron","at":Vector2(-100,333),"width":1.5,"coins":6},
 "ivykeep_rootstone":{"zone":"region","art":"relic_roots","at":Vector2(-87,345),"width":1.08,"coins":18}
}
var hub: Node2D
var records := {}
var placement_errors: Array[String]=[]

static func valid_claims(value: Variant) -> bool:
 if not value is Array or value.size()>SITES.size(): return false
 var seen := {}
 for id in value:
  if not id is String or not SITES.has(id) or seen.has(id): return false
  seen[id]=true
 return true

static func grant(state: Node, id: String) -> Dictionary:
 if not SITES.has(id) or state.exploration_claims.has(id): return {"ok":false,"text":"Already collected."}
 var site: Dictionary=SITES[id]
 if state.coins+int(site.get("coins",0))>999999: return {"ok":false,"text":"Your purse is full. This discovery will wait here."}
 var description := ""
 if site.has("item"):
  if state.count(site.item)+int(site.amount)>999 or not state.add_item(site.item,int(site.amount)):
   return {"ok":false,"text":"Your supply stack is full. This patch will wait here."}
  description=str(site.amount)+" "+state.definitions[site.item].name+" packed in your satchel."
 else:
  state.coins+=int(site.coins)
  description=str(site.coins)+" coins recovered."
 state.exploration_claims[id]=true
 state.changed.emit()
 return {"ok":true,"text":description}

static func build(game: Node2D) -> Node2D:
 var area: Node2D = load("res://experiments/anime_hub_demo_v07/tools/exploration_rewards.gd").new()
 area.hub=game
 game.zone_root.add_child(area)
 for id in SITES:
  var site: Dictionary=SITES[id]
  if site.zone!=game.zone or game.state.exploration_claims.has(id): continue
  area.place(id,site)
 return area

func place(id: String, site: Dictionary) -> void:
 var asset: Resource=Catalog.find(site.art)
 var position: Vector2=site.at
 if not hub.is_walkable(position,18):
  placement_errors.append(id)
  push_error("Discovery is outside walkable ground: "+id)
  return
 var prop := Prop.new()
 prop.asset=asset
 prop.placement_id=id
 prop.width_override=site.width
 prop.collision_enabled=false
 prop.position=position
 hub.world.add_child(prop)
 var polygon := PackedVector2Array()
 var body: StaticBody2D
 if asset.footprint.has_area():
  var rect := Rect2(asset.footprint.position*float(site.width),asset.footprint.size*float(site.width))
  for corner in [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]: polygon.append(position+corner)
  body=hub._solid(polygon)
 records[id]={"prop":prop,"polygon":polygon,"body":body}
 var at := position+Vector2(0,24 if asset.category!="herb" else 8)
 hub.interactables["explore:"+id]={"name":asset.display_name+" · "+asset.action_label,"at":at,"height":30.0,"range":125.0}
 if body!=null: hub.interactables["explore:"+id].body=body

func use(id: String) -> bool:
 if not records.has(id): return false
 var result := grant(hub.state,id)
 if not result.ok:
  hub._say("Discovery",result.text)
  return false
 var record: Dictionary=records[id]
 record.prop.interact()
 if is_instance_valid(record.body):
  hub.blockers.erase(record.polygon)
  record.body.get_parent().remove_child(record.body)
  record.body.queue_free()
  hub._build_navigation()
 hub.interactables.erase("explore:"+id)
 hub.nearest=""
 hub._say(Catalog.find(SITES[id].art).display_name,result.text)
 hub.queue_autosave()
 hub._update_hud()
 return true
