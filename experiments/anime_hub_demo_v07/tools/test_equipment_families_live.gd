extends SceneTree
const Moon := preload("res://experiments/anime_hub_demo_v07/tools/moonlight_forest.gd")
const Rules := preload("res://experiments/turn_based_lab_v01/battle.gd")
const Figure := preload("res://experiments/turn_based_lab_v01/figure.gd")
const Art := preload("res://experiments/anime_hub_demo_v07/tools/equipment_art.gd")
const SLOT := "/tmp/kingdom-family-live-test.json"
var game: Node2D
var checks := 0
var failures: Array[String] = []
var capture := false
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
 checks+=1
 if not ok:
  failures.append(label)
  push_error(label)
func quiet() -> void:
 for enemy in game.dogs: enemy.process_mode=Node.PROCESS_MODE_DISABLED
 game.dialogue_left=0
 game.talk_panel.hide()
 game.player.stop_motion()
func enter(zone: String) -> void:
 game._load_zone(zone,"start")
 quiet()
func shot(id: String) -> void:
 if not capture: return
 for i in 3: await process_frame
 game.queue_redraw()
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/kingdom_family_live_"+id+".png")
func until(condition: Callable) -> void:
 for i in 1000:
  if condition.call(): return
  await process_frame
 check(false,"Live family equipment action completes")
func pointer(at: Vector2, pressed: bool) -> void:
 var event := InputEventMouseButton.new()
 event.position=at
 event.global_position=at
 event.button_index=MOUSE_BUTTON_LEFT
 event.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
 event.pressed=pressed
 root.push_input(event,true)
 await process_frame
func motion(at: Vector2, relative: Vector2, held := false) -> void:
 var event := InputEventMouseMotion.new()
 event.position=at
 event.global_position=at
 event.relative=relative
 event.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
 root.push_input(event,true)
 await process_frame
func drag_gear(view: Control, id: String, slot: String) -> void:
 var matches: Array=view.grid.filter(func(cell): return cell.item_id==id)
 check(not matches.is_empty(),id+": item is available for a real pointer drag")
 if matches.is_empty(): return
 var cell: Control=matches[0]
 var start: Vector2=cell.get_global_transform_with_canvas()*(cell.size*.5)
 var end: Vector2=view.slots[slot].get_global_transform_with_canvas()*(view.slots[slot].size*.5)
 await motion(start,Vector2.ZERO)
 await pointer(start,true)
 await motion(start+Vector2(30,0),Vector2(30,0),true)
 await process_frame
 check(root.gui_is_dragging(),id+": actual drag starts")
 var preview: Control=root.find_child("EquipmentDragPreview",true,false)
 check(preview!=null,id+": drag preview exists")
 if preview!=null:
  check(preview.size.is_equal_approx(Vector2(72,72)) and preview.get_child(0).size.is_equal_approx(preview.size),id+": tall source painting stays inside the icon-sized drag box")
  await shot("drag_"+id)
 await motion(end,end-start,true)
 await pointer(end,false)
 await process_frame
 check(game.state.equipped_id(slot)==id,id+": pointer drop equips the item")
 check(view.character_image.visible and not view.character_preview.visible,id+": equipping preserves the handcrafted character illustration")
func run() -> void:
 capture="--capture" in OS.get_cmdline_user_args()
 game=load("res://experiments/anime_hub_demo_v07/demo.tscn").instantiate()
 game.save_path=SLOT+(".native" if capture else "")
 root.add_child(game)
 game.autosave_enabled=false
 game.auto_clock=false
 await process_frame
 enter("forge")
 game.coins=500
 game.open_forge()
 var shop: Control=game.ui.forge_view
 check(shop.buy_buttons.size()==14 and shop.stock_tabs.size()==4,"Workshop stock and all nine new shop pieces fit four tabs")
 check(not game.state.buy_equipment("family_moonroot_sword"),"Dungeon gear cannot be bought through a hidden shop request")
 for group in ["greenwood","hearthsteel","tideglass"]:
  shop.stock_tabs[group].pressed.emit()
  check(shop.stock_group==group and shop.stock_cards.values().filter(func(c): return c.visible).size()==3,group+": tab shows exactly its matching family")
  await shot("shop_"+group)
  for type in ["sword","staff","charm"]:
   var id: String="family_"+group+"_"+type
   var coins: int=game.coins
   check(shop.buy_buttons[id].is_visible_in_tree() and not shop.buy_buttons[id].disabled,id+": actual purchase button is available")
   shop.buy_buttons[id].pressed.emit()
   check(game.state.count(id)==1 and game.coins==coins-int(game.state.definitions[id].price),id+": UI charges once and puts real GLoot gear in the bag")
   var paid: int=game.coins
   check(not game.buy_forge(id) and game.coins==paid and shop.buy_buttons[id].disabled,id+": repeat purchase cannot charge or duplicate")
 game.coins=0
 check(not game.buy_forge("reinforced_vest") and game.state.count("reinforced_vest")==0,"Unaffordable purchases grant nothing and create no debt")
 game.coins=300
 # A genuine historical inventory gains zero-count definitions, preserving
 # exact persistent party resources rather than reinitializing the party.
 game.state.turn_party.members.aster.hp=31
 game.state.turn_party.members.aster.mp=7
 var old: Dictionary=game.make_save_document()
 old.version=10
 old.state.erase("equipment_rewards")
 for id in game.state.EquipmentFamilies.Catalog.ids(): old.state.items.erase(id)
 var upgraded: Dictionary=game.saves.upgrade(old)
 check(not upgraded.is_empty() and game.saves.validate(upgraded),"Real version-ten saves migrate to the new item schema")
 check(upgraded.state.turn_party==old.state.turn_party and upgraded.state.coins==old.state.coins,"Migration preserves exact HP, MP and money")
 check(upgraded.state.equipment_rewards.is_empty() and game.state.EquipmentFamilies.Catalog.ids().all(func(id): return upgraded.state.items[id]==0),"Migration grants no free shop gear or unearned reward claims")
 var partial: Dictionary=old.duplicate(true)
 partial.state.items.family_greenwood_staff=0
 check(game.saves.upgrade(partial).is_empty(),"Partial old-version gear lists are rejected")
 var malformed: Dictionary=old.duplicate(true)
 malformed.state.equipment=[]
 check(game.saves.upgrade(malformed).is_empty(),"Malformed historical equipment is rejected without a script error")
 malformed=old.duplicate(true)
 malformed.state.equipment_rewards=false
 check(game.saves.upgrade(malformed).is_empty(),"Malformed historical reward records are rejected")
 var corrupt: Dictionary=upgraded.duplicate(true)
 corrupt.state.equipment_rewards.vault=true
 check(not game.saves.validate(corrupt),"Forged reward claims cannot enter a save")
 corrupt=upgraded.duplicate(true)
 corrupt.state.items.family_moonroot_staff=1
 check(not game.saves.validate(corrupt),"Unearned dungeon gear cannot enter a save")
 game.close_shop()
 # All three caches use real controller interactions and independent grants.
 for pair in [[Moon.PASSAGE,"passage_cache","family_moonroot_sword"],[Moon.CISTERN,"cistern_cache","family_moonroot_staff"]]:
  enter(pair[0])
  check(game.state.claim_equipment_reward(pair[1]).is_empty(),"Cannot claim "+pair[1]+" before opening its chest")
  var before: int=game.coins
  game.interact("moon_"+pair[1])
  check(game.state.owned(pair[2])==1 and game.state.equipment_rewards.has(pair[1]),pair[1]+": live cache grants its matching item once")
  game.interact("moon_"+pair[1])
  check(game.state.owned(pair[2])==1 and game.coins==before+8,pair[1]+": reopening cannot repeat gear or coins")
 game.state.moonlight.defeated.append("vault_keeper")
 enter(Moon.CHAPEL)
 game.moonlight_area.show_chest()
 game.interact("moon_chest")
 check(game.state.owned("family_moonroot_charm")==1 and game.state.equipment_rewards.has("vault"),"Chapel vault grants the matching Moonroot pendant")
 var coins: int=game.coins
 game.interact("moon_chest")
 check(game.coins==coins and game.state.owned("family_moonroot_charm")==1,"Vault equipment is one-time alongside its existing reward")
 # Revisit an already-opened old cache: award only the newly introduced gear.
 game.state.remove_item("family_moonroot_sword",1)
 game.state.equipment_rewards.erase("passage_cache")
 enter(Moon.PASSAGE)
 coins=game.coins
 var bottles: int=game.state.count("healing_draught")
 game.interact("moon_passage_cache")
 check(game.state.owned("family_moonroot_sword")==1 and game.coins==coins and game.state.count("healing_draught")==bottles,"Returning explorers recover new gear without duplicate old supplies")
 enter("town")
 game.toggle_backpack()
 var view: Control=game.ui.satchel
 var portrait: Texture2D=view.character_image.texture
 for id in ["family_greenwood_sword","family_greenwood_staff","family_greenwood_charm"]:
  await drag_gear(view,id,game.state.definitions[id].slot)
 check(view.character_image.texture==portrait,"Dragging and equipping never replace the handcrafted portrait texture")
 for species in ["cat","dog"]:
  var appearance: Dictionary=game.state.appearance.duplicate()
  appearance.species=species
  game.state.appearance=appearance
  game.player.set_appearance(appearance)
  view.refresh()
  var illustrated: bool=view.character_image.visible
  var customized: bool=view.character_preview.visible
  for family in ["greenwood","hearthsteel","moonroot","tideglass"]:
   var staff: String="family_"+family+"_staff"
   var charm: String="family_"+family+"_charm"
   view.equip(staff,"weapon")
   view.equip(charm,"charm")
   view.refresh()
   check(game.state.equipped_id("weapon")==staff and game.state.equipped_id("charm")==charm,species+" equips "+family+" through actual inventory commands")
   check(view.character_image.visible==illustrated and view.character_preview.visible==customized,"Equipping gear preserves the existing portrait presentation")
   check(view.slots.weapon.icon==Art.icon(staff) and view.character_image.texture==portrait,"Equipped slot shows the correct weapon while the illustration remains intact")
   check(game.state.TurnParty.battle_stats(game.state).magic_bonus>=int(game.state.definitions[staff].magic),"Staff bonus reaches actual turn-based Magic")
   var model := Rules.new()
   var member: Dictionary=game.turn_battles.party_members(model)[0]
   check(member.art==species and member.weapon==staff and member.charm==charm,"Journey bridge carries exact equipped IDs and stats")
   var figure := Figure.new()
   figure.member=member
   figure.height=205
   figure.heading=Vector2(1,1).normalized()
   root.add_child(figure)
   figure.set_process(false)
   check(figure.equipment.sword.is_staff and figure.equipment.sword.texture==Art.icon(staff),"Ready staff uses the inventory painting in combat")
   for action in ["attack","fire" if species=="dog" else "dart"]:
    figure.begin(action,Vector2(300,300))
    figure.action_time=figure.choreography.release-.05
    figure._process(0)
    check(figure.blade.visible and figure.blade.texture==Art.icon(staff),"Staff remains visible during "+species+" "+action)
    var grip: Vector2=figure.combat.dog_grip if species=="dog" else figure.combat.source_point(figure.combat.weapon_pose.grip)
    check((figure.blade.transform*Vector2(0,-2)).distance_to(grip)<.001,"Staff grip tracks the real combat paw")
    check(figure.body.scale==Vector2.ONE,"New gear cannot resize the character")
   figure.queue_free()
  await shot("inventory_"+species)
 # Persist an equipped staff and charm plus the independent cache grants.
 check(game.save_game(),"Equipped staff, charm and all cache grants save successfully")
 var weapon: String=game.state.equipped_id("weapon")
 var charm: String=game.state.equipped_id("charm")
 game.state.unequip_item("weapon")
 check(game.load_game() and game.state.equipped_id("weapon")==weapon and game.state.equipped_id("charm")==charm,"Reload restores exact equipped items")
 check(game.state.equipment_rewards.size()==3 and game.state.owned("family_moonroot_staff")==1,"Reward claims and unique gear survive reloading")
 var invalid: Dictionary=game.make_save_document()
 invalid.state.equipment_rewards.vault=1
 check(not game.saves.validate(invalid),"Reward claim flags must be booleans")
 # A full bag of distinct types needs pagination, with no unreachable gear.
 if not game.backpack_open: game.toggle_backpack()
 for id in game.state.FORGE_STOCK:
  if game.state.owned(id)==0: game.state.add_item(id)
 for slot in game.state.SLOTS: game.state.unequip_item(slot)
 for id in ["bread","tea","honey","healing_draught","wind_tonic","revival_leaf"]:
  if game.state.count(id)==0: game.state.add_item(id)
 view=game.ui.satchel
 view.filter="all"
 view.bag_page=0
 view.refresh()
 var seen := {}
 for cell in view.grid:
  if cell.item_id!="": seen[cell.item_id]=true
 check(not view.page_next.disabled,"A full satchel exposes a next page")
 view.page_next.pressed.emit()
 for cell in view.grid:
  if cell.item_id!="": seen[cell.item_id]=true
 check(game.state.item_counts().keys().filter(func(id): return game.state.count(id)>0).all(func(id): return seen.has(id)),"Every owned item type remains accessible across pages")
 check(view.bag_page==1 and not view.page_previous.disabled,"Page controls show the current page correctly")
 game.toggle_backpack()
 # Actual world encounter: choose and resolve a staff attack, then its spell.
 game.state.equip_item("family_moonroot_staff")
 game.state.equip_item("family_moonroot_charm")
 game.state.TurnParty.rest(game.state)
 enter("wilds")
 var enemy: Node2D=game.dogs[0]
 game.player.position=enemy.position+Vector2(30,0)
 game.turn_battles.cooldown=0
 game.turn_battles.begin_encounter(enemy)
 await until(func(): return is_instance_valid(game.turn_battles.battle) and not game.turn_battles.battle.entering)
 var arena: Node2D=game.turn_battles.battle
 arena.speed=2
 arena.set_sound(false)
 var hero: String=arena.current_hero
 var hp: int=arena.model.enemies[0].hp
 arena.choose_action("attack")
 arena.pick_target(arena.model.enemies[0].id)
 await until(func(): return arena.model.enemies[0].hp<hp)
 check(arena.effects.get_children().any(func(f): return f.kind=="impact_spark" and not f.words.is_empty()),"Real staff attack resolves with painted impact and one damage amount")
 await until(func(): return not arena.input_locked)
 check(arena.model.unit(hero).weapon=="family_moonroot_staff","Real encounter uses the saved equipped staff")
 await shot("battle")
 arena.reset_battle()
 hero=arena.current_hero
 var spell: String="fire" if arena.model.unit(hero).art=="dog" else "dart"
 var before_mp: int=arena.model.unit(hero).mp
 arena.choose_action(spell)
 arena.pick_target(arena.model.enemies[0].id)
 await until(func(): return arena.figures[hero].stage=="windup" and arena.figures[hero].blade.visible)
 check(arena.figures[hero].blade.is_staff and arena.model.unit(hero).mp==before_mp,"Staff is held through spell anticipation before MP is spent")
 await shot("casting")
 await until(func(): return not arena.input_locked)
 check(arena.model.unit(hero).mp==before_mp-int(Rules.ACTIONS[spell].cost),"Staff spell resolves once at the established MP cost")
 game.queue_free()
 await process_frame
 var report := {"checks":checks,"passed":checks-failures.size(),"failures":failures}
 FileAccess.open("/tmp/kingdom_family_live_results.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print("LIVE EQUIPMENT FAMILIES ",JSON.stringify(report))
 quit(0 if failures.is_empty() else 1)
