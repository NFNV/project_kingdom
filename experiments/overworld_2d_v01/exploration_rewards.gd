extends RefCounted
## Projected discoveries share grant IDs with the connected journey's save.
const Rewards := preload("res://experiments/anime_hub_demo_v07/tools/exploration_rewards.gd")
var items: Array[Dictionary]=[]
var placement_errors: Array[String]=[]
func build(world: Node2D) -> Array[Dictionary]:
 items.clear()
 placement_errors.clear()
 if not is_instance_valid(world.journey_loadout): return items
 for id in Rewards.SITES:
  var site: Dictionary=Rewards.SITES[id]
  if site.zone!="region" or world.journey_loadout.exploration_claims.has(id): continue
  var found := false
  for offset in [Vector2.ZERO,Vector2(-4,0),Vector2(0,4),Vector2(0,-4),Vector2(-4,4),Vector2(4,4),Vector2(-8,0),Vector2(0,8),Vector2(0,-8),Vector2(-8,8),Vector2(8,8),Vector2(-12,0)]:
   var at: Vector2=site.at+offset
   if not world.can_stand(at) or not world.NatureDressing.road_clear(world,at,2.0,false): continue
   var clear := true
   for prop in world.props+items:
    if at.distance_to(prop.p)<float(prop.get("radius",0))+2.0:
     clear=false
     break
   if not clear: continue
   var asset: Resource=Rewards.Catalog.find(site.art)
   var height: float=float(site.width)*asset.source_rect.size.y/asset.reference_width
   items.append({"p":at,"kind":"exploration_reward","reward_id":id,"height":height,"radius":float(site.width)*.28,"blocking":true,"phase":0.0,"ground_radius":float(site.width)*.6,"tint":Color.WHITE})
   found=true
   break
  if not found:
   placement_errors.append(id)
   push_error("No clear discovery position at Ivykeep: "+id)
 return items

func nearest(world: Node2D) -> String:
 if not is_instance_valid(world.journey_loadout): return ""
 var id := ""
 var distance := 4.0
 for item in items:
  var reach: float=world.player.distance_to(item.p)
  if reach<distance and not world.journey_loadout.exploration_claims.has(item.reward_id):
   distance=reach
   id=item.reward_id
 return id

func use_nearest(world: Node2D) -> bool:
 var id := nearest(world)
 if id.is_empty(): return false
 var result := Rewards.grant(world.journey_loadout,id)
 world.notice=result.text
 world.notice_left=5
 if result.ok:
  for item in items.duplicate():
   if item.reward_id==id:
    world.props.erase(item)
    items.erase(item)
  world.rebuild_prop_grid()
  world.journey_loot_claimed.emit()
 return true

func draw(world: Node2D, canvas: CanvasItem, item: Dictionary, depth: float) -> void:
 if world.journey_loadout.exploration_claims.has(item.reward_id): return
 var asset: Resource=Rewards.Catalog.find(Rewards.SITES[item.reward_id].art)
 var factor: float=world.sprite_height(item,depth)/asset.source_rect.size.y
 var offset: Vector2=(Vector2(asset.source_rect.position)-asset.contact_pixel)*factor
 var shade: Color=world.light_tint.lerp(world.lighting.haze,smoothstep(80,330,depth)*.7)
 canvas.draw_set_transform(world.project(item.p),world.surface_rotation(item.p))
 canvas.draw_texture_rect_region(asset.texture,Rect2(offset,Vector2(asset.source_rect.size)*factor),Rect2(asset.source_rect),shade)
 canvas.draw_set_transform(Vector2.ZERO)
