extends SceneTree
const Battle := preload("res://experiments/turn_based_lab_v01/battle.gd")
const Effect := preload("res://experiments/turn_based_lab_v01/effect.gd")
const StatusVisuals := preload("res://experiments/turn_based_lab_v01/status_visuals.gd")
const Catalog := preload("res://experiments/turn_based_lab_v01/assets/combat_effects_kit_v01/effect_catalog.gd")
var arena: Node2D
var checks := 0
var failures: Array[String] = []

func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
 checks+=1
 if not ok:
  failures.append(label)
  push_error(label)
func until(condition: Callable) -> void:
 for i in 1200:
  if condition.call(): return
  await process_frame
 check(false,"Live effect presentation completes")
func active(kind: String, mode := "impact") -> Node2D:
 for flash in arena.effects.get_children():
  if flash.kind==kind and flash.mode==mode: return flash
 return null
func snap(id: String) -> void:
 if DisplayServer.get_name()=="headless" or "--capture" not in OS.get_cmdline_user_args(): return
 arena.queue_redraw()
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_live_effects_"+id+".png")

func run() -> void:
 for id in Catalog.IDS:
  check(Effect.Art.asset_for(id)==Catalog.find(id),id+": live renderer accepts the shared resource")
 for id in Battle.ACTIONS:
  check(Effect.Art.asset_for(Battle.ACTIONS[id].effect)!=null,id+": existing action is covered by the catalogue")
 arena = load("res://experiments/turn_based_lab_v01/arena.tscn").instantiate()
 root.add_child(arena)
 arena.set_sound(false)
 arena.speed = 2
 # Exercise every new atlas through the actual live effect node, without
 # inventing new elemental skills or applying unsupported gameplay statuses.
 for id in Catalog.IDS:
  var fx: Node2D = arena.target_effect(arena.figures.left,id)
  fx.set_process(false)
  fx._process(.15)
  fx.queue_redraw()
  await process_frame
  check(fx.feedback!=null and not fx.is_queued_for_deletion(),id+": renders through the battle layer")
  fx._process(2)
  check(fx.is_queued_for_deletion(),id+": transient cleans up")
 await process_frame
 arena.choose_action("armour_break")
 arena.pick_target("left")
 await process_frame
 await process_frame
 check(arena.model.enemies[0].hp==38 and arena.model.party[0].mp==18,"Windup cannot apply damage or spend MP")
 await until(func(): return is_instance_valid(active("armour_break")))
 var impact := active("armour_break")
 var spark := active("impact_spark")
 check(impact.follow_target==arena.figures.left and spark!=null,"Sword contact attaches both painting and new impact spark to the chosen target")
 check(spark.words.is_empty() and not impact.words.is_empty(),"Layered contact creates only one damage number")
 check(arena.status_visuals.symbols.has("left:defence_down"),"Armour break appears only after the real status applies")
 var mp: int = arena.model.party[0].mp
 impact.hold(.1)
 var age: float = impact.elapsed
 impact._process(.02)
 check(impact.elapsed==age and arena.model.party[0].mp==mp,"Effect hit hold cannot duplicate cost or rules resolution")
 await until(func(): return not is_instance_valid(impact) or impact.elapsed>=.17)
 await snap("armour_break")
 await until(func(): return not arena.input_locked)
 # Burn must use the actual fire art, never the new poison/bleed symbols.
 arena.reset_battle("patrol")
 arena.choose_action("defend")
 await until(func(): return not arena.input_locked)
 check(arena.status_visuals.symbols.has("aster:defending"),"Guard persists across the opposing turn")
 arena.choose_action("fire")
 arena.pick_target("left")
 await until(func(): return is_instance_valid(active("blast","gather")))
 check(not arena.status_visuals.symbols.has("left:burn"),"Gathering never creates an early burn status")
 await until(func(): return is_instance_valid(active("blast","travel")))
 check(active("blast","travel").Art.asset_for("blast").asset_id=="moonfire","Moonfire projectile uses painted cels instead of a menu icon")
 await until(func(): return is_instance_valid(active("blast")))
 check(arena.status_visuals.symbols.has("left:burn") and arena.status_visuals.symbols["left:burn"].asset.asset_id=="moonfire","Burn loop follows the actual applied status")
 await until(func(): return not is_instance_valid(active("blast")) or active("blast").elapsed>=.17)
 await snap("moonfire")
 await until(func(): return not arena.input_locked)
 # A refreshed status keeps its animation clock rather than restarting every frame.
 var burn: Node2D = arena.status_visuals.symbols.get("left:burn")
 if is_instance_valid(burn):
  var prior: float = burn.elapsed
  arena.refresh()
  check(arena.status_visuals.symbols["left:burn"]==burn and burn.elapsed==prior,"HUD refresh preserves a live status player")
  var home: Vector2 = arena.figures.left.position
  arena.figures.left.position+=Vector2(20,10)
  burn._process(.05)
  check(burn.global_position.is_equal_approx(arena.figures.left.global_position),"Loop follows the moving actor in the scaled battlefield")
  check(burn.playback_speed==arena.speed*.75,"Loop clock respects combat speed")
  arena.figures.left.position = home
  await snap("burn_idle")
 arena.model.enemies[0].statuses.clear()
 arena.refresh()
 check(not arena.status_visuals.symbols.has("left:burn"),"Expiration or cleansing removes the symbol immediately")
 arena.reset_battle("stoneback")
 arena.model.apply_status(arena.model.enemies[0],"granite_guard",3)
 arena.refresh()
 var boss: Node2D = arena.figures.center
 var icon: Node2D = arena.status_visuals.symbols["center:granite_guard"]
 check(icon.follow_target==boss and icon.extent_override.y>52 and icon.anchor_offset.y < -boss.height,"Boss status scales and anchors above the real silhouette")
 var boss_impact: Node2D = arena.target_effect(boss,"stone_hit")
 check(boss_impact.size_factor>1 and boss_impact.anchor_height==boss.height*.52,"Boss impacts scale around the body while numbers stay at head height")
 for i in 12: await process_frame
 await snap("stoneback")
 arena.model.enemies[0].hp = 0
 arena.refresh()
 check(arena.status_visuals.symbols.is_empty(),"Fallen targets cannot retain status art")
 arena.model.phase = "victory"
 arena.refresh()
 check(arena.status_visuals.symbols.is_empty(),"Battle outcome clears persistent art")
 arena.reset_battle("patrol")
 check(arena.status_visuals.symbols.is_empty() and arena.effects.get_child_count()==0,"Restart clears transient and persistent effects")
 # Test future status families against the view in isolation. No combat
 # gameplay status is fabricated, and no visual emits a gameplay callback.
 var members := [{"id":"left","hp":38,"statuses":{"poison":{},"stun":{},"bleed":{}},"defending":false}]
 arena.status_visuals.sync(members,arena.figures,true,2)
 arena.status_visuals.set_process(false)
 for id in ["poison","stun","bleed"]:
  var symbol: Node2D = arena.status_visuals.symbols["left:"+id]
  check(symbol.asset.asset_id==id+"_status" and symbol.looping() and not symbol.auto_free,id+": shared animated symbol is supported by the live state adapter")
  symbol.set_process(false)
  symbol._process(2)
  check(symbol.playing and not symbol.is_queued_for_deletion(),id+": remains while the condition exists")
 arena.status_visuals.sync([],arena.figures,true,2)
 check(arena.status_visuals.symbols.is_empty(),"All status families release when their conditions end")
 arena.queue_free()
 await process_frame
 var report := {"checks":checks,"passed":checks-failures.size(),"failures":failures}
 FileAccess.open("/tmp/kingdom_live_effects_results.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print("LIVE EFFECTS ",JSON.stringify(report))
 quit(0 if failures.is_empty() else 1)
