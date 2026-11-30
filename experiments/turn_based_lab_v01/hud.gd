extends Control
const UI := preload("res://experiments/anime_hub_demo_v07/tools/rpg_ui.gd")
const Figure := preload("res://experiments/turn_based_lab_v01/figure.gd")
const Battle := preload("res://experiments/turn_based_lab_v01/battle.gd")
const Journal := preload("res://experiments/turn_based_lab_v01/hud_theme.gd")
const PaintedBar := preload("res://experiments/turn_based_lab_v01/resource_bar.gd")
const StatusStrip := preload("res://experiments/turn_based_lab_v01/status_strip.gd")
const INK := Journal.INK
const MUTED := Journal.MUTED
var arena: Node2D
var title: Label
var round_label: Label
var message: Label
var menu: Panel
var menu_content: Control
var cards := {}
var plates := {}
var buttons: Array[Button] = []
var speed_button: Button
var sound_button: Button
var encounter_picker: OptionButton
var environment_picker: OptionButton
var options: Panel
var turn_label: Label
var settings_button: Button
var restore_button: Button
var bar_battle_token := -1

func party_style(choosing := false, targeted := false) -> StyleBoxFlat:
 return Journal.paper(choosing,targeted)

func decorate(panel: Panel) -> void:
 Journal.decorate(panel)

func command_button(words: String, at: Vector2, callback: Callable) -> Button:
 var result := button(menu_content,words,at,Vector2(244,50),callback)
 result.alignment = HORIZONTAL_ALIGNMENT_LEFT
 result.add_theme_font_override("font",UI.heading_font())
 result.add_theme_font_size_override("font_size",18 if words.length()>22 else (20 if words.length()>16 else 24))
 var primary: bool = words in ["Attack","Skills","Items","Defend"]
 for state in ["normal","hover","pressed","focus","disabled"]:
  var style := Journal.option(state in ["focus","hover","pressed"],state=="disabled")
  style.content_margin_left = 69 if primary else 36
  style.content_margin_right = 8
  result.add_theme_stylebox_override(state,style)
 if primary:
  var icon := Journal.CommandIcon.new()
  icon.kind = "magic" if words=="Skills" else words.to_lower()
  icon.position = Vector2(49,24)
  icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
  result.add_child(icon)
  for signal_name in ["mouse_entered","mouse_exited","focus_entered","focus_exited"]:
   result.connect(signal_name,icon.queue_redraw)
 var cursor := Journal.PaintedCursor.new()
 cursor.position = Vector2(-8,11)
 cursor.size = Vector2(31,28)
 cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
 cursor.hide()
 result.add_child(cursor)
 result.set_meta("cursor",cursor)
 result.focus_exited.connect(func(): cursor.hide())
 return result

func label(parent: Node, words: String, at: Vector2, width: float, pixels := 20, ink := INK, serif := false) -> Label:
 return UI.text(parent,words,at,width,pixels,ink,serif)

func button(parent: Node, words: String, at: Vector2, dimensions: Vector2, callback: Callable) -> Button:
 var result := UI.button(parent,words,at,dimensions)
 result.focus_mode = Control.FOCUS_ALL
 result.add_theme_font_size_override("font_size",20)
 result.add_theme_font_override("font",UI.heading_font())
 for state in ["normal","hover","pressed","focus","disabled"]:
  result.add_theme_stylebox_override(state,Journal.option(state in ["focus","hover","pressed"],state=="disabled"))
 for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color"]:
  result.add_theme_color_override(state,Color("9b8c73") if state=="font_disabled_color" else (INK if state=="font_color" else Color("fff0ce")))
 Journal.paint_surface(result)
 result.pressed.connect(callback)
 return result

func bar(parent: Node, at: Vector2, width: float, ink: Color, height := 14.0) -> ProgressBar:
 var result := PaintedBar.new()
 result.position = at
 result.size = Vector2(width,height)
 result.resource_kind = "mp" if ink.b>ink.g else ("enemy" if ink.r>ink.g else "hp")
 result.clock = arena
 parent.add_child(result)
 return result

func picker(parent: Node, at: Vector2, dimensions: Vector2) -> OptionButton:
 var control := OptionButton.new()
 control.position = at
 control.size = dimensions
 control.add_theme_font_override("font",UI.heading_font())
 control.add_theme_font_size_override("font_size",20)
 for state in ["normal","hover","pressed","focus"]:
  control.add_theme_stylebox_override(state,Journal.option(state!="normal"))
 control.add_theme_color_override("font_color",INK)
 for state in ["font_hover_color","font_pressed_color","font_focus_color"]: control.add_theme_color_override(state,Color("fff0ce"))
 var popup := control.get_popup()
 popup.add_theme_stylebox_override("panel",Journal.popup())
 popup.add_theme_stylebox_override("hover",Journal.popup(true))
 popup.add_theme_color_override("font_color",INK)
 popup.add_theme_color_override("font_hover_color",Color("fff0ce"))
 parent.add_child(control)
 Journal.paint_surface(control)
 return control

func toggle_options() -> void:
 options.visible = not options.visible
 if options.visible:
  options.move_to_front()
  environment_picker.grab_focus()
 else: focus_first.call_deferred()

func _ready() -> void:
 size = Vector2(1920,1080)
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 var location := UI.panel(self,Vector2(28,24),Vector2(440,64))
 location.add_theme_stylebox_override("panel",Journal.paper())
 Journal.decorate(location,false,"banner")
 title = label(location,arena.environment.profile().title,Vector2(39,14),362,29,INK,true)
 title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 var turn := UI.panel(self,Vector2(646,24),Vector2(628,64))
 turn.add_theme_stylebox_override("panel",Journal.paper())
 Journal.decorate(turn,false,"banner")
 round_label = label(turn,"Round 1",Vector2(72,17),148,25,INK,true)
 var pill := Panel.new()
 pill.position = Vector2(233,13)
 pill.size = Vector2(310,38)
 pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
 pill.add_theme_stylebox_override("panel",Journal.option(true))
 turn.add_child(pill)
 Journal.paint_surface(pill,true)
 turn_label = label(pill,"PARTY TURN",Vector2(9,6),292,20,Color("fff0ce"),true)
 turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 settings_button = button(self,"≡",Vector2(1834,24),Vector2(58,58),toggle_options)
 settings_button.add_theme_font_size_override("font_size",32)
 settings_button.tooltip_text = "Arena options · scenery, encounter, speed and sound"
 restore_button = button(self,"Restore HP & MP",Vector2(1572,31),Vector2(242,46),arena.restore_party_resources)
 restore_button.tooltip_text = "Refill the entire party's HP and MP, including fallen allies, without spending a turn. Available between actions."
 var announcement := UI.panel(self,Vector2(510,106),Vector2(900,46))
 announcement.add_theme_stylebox_override("panel",Journal.paper())
 Journal.decorate(announcement,false,"banner")
 message = label(announcement,"",Vector2(18,9),864,20,INK,true)
 message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 menu = UI.panel(self,Vector2(28,770),Vector2(550,276))
 menu.add_theme_stylebox_override("panel",Journal.paper())
 Journal.decorate(menu,true)
 menu_content = Control.new()
 menu_content.size = menu.size
 menu_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
 menu.add_child(menu_content)
 label(menu,"Enter / Cross  Confirm     Esc / Circle  Back",Vector2(133,248),350,13,MUTED)
 for i in 2:
  var card := UI.panel(self,Vector2(1450,680+i*184),Vector2(442,174))
  card.add_theme_stylebox_override("panel",party_style())
  var frame := Journal.decorate(card,false,"card")
  var portrait := Journal.Medallion.new()
  portrait.position = Vector2(18,29)
  portrait.size = Vector2(108,108)
  portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
  portrait.portrait_tint = Color(1.25,1.25,1.12) if i==0 else Color.WHITE
  portrait.portrait = ImageTexture.create_from_image(Figure.portrait("cat" if i==0 else "dog").get_image())
  card.add_child(portrait)
  var name_text := label(card,"",Vector2(140,16),190,28,INK,true)
  var stats := label(card,"",Vector2(141,47),281,12,MUTED)
  var badge := UI.panel(card,Vector2(344,22),Vector2(72,25))
  badge.add_theme_stylebox_override("panel",Journal.option())
  Journal.paint_surface(badge)
  label(badge,"Lv 8",Vector2(7,2),58,17,INK,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  label(card,"HP",Vector2(140,65),35,18,MUTED,true)
  label(card,"MP",Vector2(140,104),35,18,MUTED,true)
  var hp := bar(card,Vector2(183,69),137,Color("9fbd70"),20)
  var mp := bar(card,Vector2(183,108),137,Color("7bb0c8"),20)
  var hp_words := label(card,"",Vector2(330,62),96,19,INK)
  var mp_words := label(card,"",Vector2(330,101),96,19,INK)
  var status := StatusStrip.new()
  status.position = Vector2(143,130)
  status.size = Vector2(190,22)
  card.add_child(status)
  var queued := label(card,"",Vector2(27,153),390,11,MUTED)
  var id := "aster" if i==0 else "bramble"
  var target := Button.new()
  target.size = card.size
  target.focus_mode = Control.FOCUS_NONE
  target.hide()
  for state in ["normal","hover","pressed"]: target.add_theme_stylebox_override(state,StyleBoxEmpty.new())
  target.pressed.connect(arena.pick_target.bind(id))
  target.mouse_entered.connect(arena.highlight_target.bind(id))
  card.add_child(target)
  cards[id] = {"panel":card,"frame":frame,"name":name_text,"hp":hp,"mp":mp,"hp_words":hp_words,"mp_words":mp_words,"queued":queued,"target_button":target,"statuses":status,"stats":stats}
 options = UI.panel(self,Vector2(1396,100),Vector2(496,354))
 options.z_index = 30
 options.mouse_filter = Control.MOUSE_FILTER_STOP
 options.add_theme_stylebox_override("panel",Journal.paper())
 decorate(options)
 label(options,"Arena options",Vector2(28,19),430,25,INK,true)
 environment_picker = picker(options,Vector2(22,65),Vector2(452,48))
 for id in arena.Battlefield.IDS: environment_picker.add_item(arena.Battlefield.PROFILES[id].name)
 environment_picker.select(arena.Battlefield.IDS.find(arena.environment_id))
 environment_picker.item_selected.connect(func(index): arena.set_environment(arena.Battlefield.IDS[index]))
 encounter_picker = picker(options,Vector2(22,129),Vector2(452,48))
 encounter_picker.add_item("Castle patrol")
 encounter_picker.add_item("Blackthorn Captain")
 encounter_picker.item_selected.connect(func(index): arena.reset_battle("captain" if index==1 else "patrol"))
 speed_button = button(options,"Speed ×1",Vector2(22,202),Vector2(210,48),func():
  arena.speed = 2.0 if arena.speed==1 else 1.0
  speed_button.text = "Speed ×"+str(int(arena.speed)))
 var restart_button := button(options,"New battle",Vector2(252,202),Vector2(222,48),func(): arena.reset_battle(arena.model.encounter))
 sound_button = button(options,"Sound on",Vector2(22,278),Vector2(210,48),func(): arena.set_sound(not arena.sound_enabled))
 var close_button := button(options,"Close",Vector2(252,278),Vector2(222,48),toggle_options)
 if arena.journey_mode:
  environment_picker.hide()
  encounter_picker.hide()
  restart_button.hide()
  options.size.y = 212
  for child in options.get_children():
   if child is Journal.PaperArt: child.size = options.size
  speed_button.position = Vector2(22,65)
  sound_button.position = Vector2(252,65)
  close_button.position = Vector2(252,139)
 options.hide()

func clear_plates() -> void:
 for entry in plates.values():
  entry.panel.get_parent().remove_child(entry.panel)
  entry.panel.queue_free()
 plates.clear()

func make_plates() -> void:
 clear_plates()
 for enemy in arena.model.enemies:
  var point: Vector2 = arena.figures[enemy.id].home
  var plate := UI.panel(self,point+Vector2(-143,15),Vector2(286,86))
  plate.add_theme_stylebox_override("panel",Journal.paper())
  var frame := Journal.decorate(plate)
  var name_text := label(plate,enemy.name,Vector2(8,9),270,18,INK,true)
  name_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  var hp := bar(plate,Vector2(25,36),168,Color("bd7870"))
  hp.size.y = 7
  var amount := label(plate,"",Vector2(201,27),80,15,MUTED)
  var affinity_text := label(plate,"",Vector2(8,48),270,11,MUTED)
  affinity_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  var status := StatusStrip.new()
  status.position = Vector2(12,60)
  status.size = Vector2(260,22)
  plate.add_child(status)
  var intent_text := label(plate,"",Vector2(7,90),272,13,Color("fae9c8"))
  intent_text.add_theme_color_override("font_outline_color",Color("24382d"))
  intent_text.add_theme_constant_override("outline_size",3)
  intent_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  if enemy.art=="stoneback":
   intent_text.position.x = -117
   intent_text.size = Vector2(520,50)
   intent_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
   intent_text.add_theme_font_size_override("font_size",16)
  plates[enemy.id] = {"panel":plate,"frame":frame,"hp":hp,"amount":amount,"intent":intent_text,"affinity":affinity_text,"statuses":status}

func refresh_members() -> void:
 restore_button.disabled = not arena.can_restore_party_resources()
 var fresh_battle: bool = bar_battle_token!=arena.battle_token
 round_label.text = "Round "+str(arena.model.round_number)
 turn_label.text = "ENEMY TURN" if arena.model.unit(arena.acting_id).get("side","")=="enemy" and arena.input_locked else "PARTY TURN"
 if arena.model.phase in ["victory","defeat"]: turn_label.text = arena.model.phase.to_upper()
 for hero in arena.model.party:
  var card: Dictionary = cards[hero.id]
  card.name.text = hero.name
  card.stats.text = "ATK %d · DEF %d · MAG %d · MDEF %d" % [arena.model.effective_stat(hero,"attack"),arena.model.effective_stat(hero,"defence"),arena.model.effective_stat(hero,"magic"),arena.model.effective_stat(hero,"magic_defence")]
  card.name.add_theme_font_size_override("font_size",clampi(roundi(340.0/maxi(12,hero.name.length())),15,28))
  card.hp.max_value = hero.max_hp
  card.hp.value = hero.hp
  card.mp.max_value = hero.max_mp
  card.mp.value = hero.mp
  if fresh_battle:
   card.hp.snap_to_value()
   card.mp.snap_to_value()
  card.hp_words.text = "%d / %d" % [hero.hp,hero.max_hp]
  card.mp_words.text = "%d / %d" % [hero.mp,hero.max_mp]
  card.statuses.statuses = hero.get("statuses",{})
  card.statuses.queue_redraw()
  card.panel.tooltip_text = arena.model.stats_summary(hero)+"\n"+arena.model.status_summary(hero)
  var selected: bool = not arena.input_locked and arena.model.phase=="planning" and arena.current_hero==hero.id
  card.panel.add_theme_stylebox_override("panel",party_style(selected))
  card.frame.selected = selected
  card.frame.queue_redraw()
  card.queued.text = "Choose a command" if selected else ("Waiting" if hero.hp>0 else "Fallen")
  for command in arena.model.commands:
   if command.actor==hero.id:
    var target_name: String = "All enemies" if command.target==arena.ALL_ENEMIES else arena.model.unit(command.target).get("name","")
    card.queued.text = ("Acting · " if arena.acting_id==hero.id else "Acted · ")+Battle.ACTIONS[command.action].name+(" → "+target_name if command.action!="defend" and not target_name.is_empty() else "")
  if hero.hp<=0: card.queued.text = "Fallen"
  if arena.model.phase=="victory": card.queued.text = "Victorious" if hero.hp>0 else "Fallen"
  elif arena.model.phase=="defeat": card.queued.text = "Fallen"
 for enemy in arena.model.enemies:
  if not plates.has(enemy.id): continue
  var plate: Dictionary = plates[enemy.id]
  var attacker: Node = arena.figures.get(arena.acting_id)
  plate.panel.visible = not (arena.input_locked and is_instance_valid(attacker) and attacker.member.side=="party" and attacker.current_action in ["attack","armour_break"])
  if arena.input_locked and enemy.art=="stoneback" and attacker==arena.figures[enemy.id] and attacker.current_action in ["stone_bash","stone_sweep"]: plate.panel.visible = false
  plate.hp.max_value = enemy.max_hp
  plate.hp.value = enemy.hp
  if fresh_battle: plate.hp.snap_to_value()
  plate.amount.text = "%d / %d" % [enemy.hp,enemy.max_hp]
  plate.intent.text = arena.model.intent(enemy)
  plate.affinity.text = arena.model.affinity_summary(enemy)
  if enemy.get("boss_state",{}).get("phase",1)==2: plate.affinity.text = "Enraged · "+plate.affinity.text
  plate.statuses.statuses = enemy.get("statuses",{})
  plate.statuses.queue_redraw()
  plate.panel.tooltip_text = arena.model.stats_summary(enemy)+"\n"+arena.model.affinity_summary(enemy)+"\n"+arena.model.status_summary(enemy)
  plate.panel.modulate.a = .42 if enemy.hp<=0 else 1.0
 bar_battle_token = arena.battle_token

func highlight_target(id: String) -> void:
 for target_id in plates:
  var selected: bool = target_id==id or (id==arena.ALL_ENEMIES and arena.model.unit(target_id).hp>0)
  plates[target_id].panel.add_theme_stylebox_override("panel",Journal.paper(selected))
  plates[target_id].frame.selected = selected
  plates[target_id].frame.queue_redraw()
 for target_id in cards:
  var choosing: bool = not arena.input_locked and arena.model.phase=="planning" and arena.current_hero==target_id
  cards[target_id].panel.add_theme_stylebox_override("panel",party_style(choosing,target_id==id))
  cards[target_id].frame.selected = choosing or target_id==id
  cards[target_id].frame.queue_redraw()

func focus_target(id: String) -> void:
 for control in buttons:
  if control.get_meta("target_id","")==id and not control.has_focus():
   control.grab_focus()
   return

func render() -> void:
 if options.visible: options.move_to_front()
 for child in menu_content.get_children():
  menu_content.remove_child(child)
  child.queue_free()
 buttons.clear()
 refresh_members()
 var model: RefCounted = arena.model
 var caption := ""
 var options: Array = []
 var detail := ""
 if arena.input_locked:
  var enemy_acting: bool = model.unit(arena.acting_id).get("side","")=="enemy"
  caption = "Enemy turn" if enemy_acting else "Party turn"
  detail = "Enemies act one by one." if enemy_acting else "Your confirmed action is performed immediately."
  for i in arena.battle_log.size(): label(menu_content,arena.battle_log[i],Vector2(36,76+i*37),478,15,MUTED)
 elif model.phase=="planning":
  var hero: Dictionary = model.unit(arena.current_hero)
  caption = hero.name+" · "+{"command":"Choose a command","magic":"Skills","items":"Items","target":"Choose a target"}.get(arena.menu_mode,"")
  if arena.menu_mode=="command":
   options = [["Attack",func(): arena.choose_action("attack"),true,"A sword strike against one enemy."],["Skills",func(): arena.open_menu("magic"),true,"Spells, weapon techniques and support skills."],["Items",func(): arena.open_menu("items"),true,"Use supplies from the shared bag."],["Defend",func(): arena.choose_action("defend"),true,Battle.ACTIONS.defend.description]]
   detail = "Act now. Enemies respond after every ally has acted."
  elif arena.menu_mode in ["magic","items"]:
   var actions: Array = hero.spells if arena.menu_mode=="magic" else ["potion","ether","revive"]
   for id in actions:
    var action: Dictionary = Battle.ACTIONS[id]
    var words: String = action.name+(" · All" if action.get("all",false) else "")+("  ·  %d MP" % action.cost if arena.menu_mode=="magic" else "  ×"+str(model.items[id]))
    var help_text: String = action.description
    options.append([words,arena.choose_action.bind(id),model.available(hero.id,id),help_text])
   options.append(["Back",func(): arena.back(),true,"Return to commands."])
   detail = "MP is spent when the skill takes effect." if arena.menu_mode=="magic" else "Supplies are shared by both heroes."
  else:
   var action: Dictionary = Battle.ACTIONS[arena.pending_action]
   caption = action.name+" · "+("Confirm targets" if action.get("all",false) else ("Choose an ally" if action.side=="party" else "Choose an enemy"))
   for target in arena.target_choices():
    var help_text: String = "Hit every standing enemy. Weaknesses apply individually." if target.id==arena.ALL_ENEMIES else model.target_hint(hero.id,arena.pending_action,target)
    var target_name: String = target.name
    if target.id!=arena.ALL_ENEMIES and action.side=="enemy":
     var multiplier: float = model.affinity(target,action.get("element","none"))
     if multiplier!=1: target_name+=" · Weak" if multiplier>1 else " · Resists"
    options.append([target_name,arena.pick_target.bind(target.id),true,help_text,target.id])
   options.append(["Back",func(): arena.back(),true,"Choose another command."])
   detail = "Select a name here or click the highlighted character."
 elif model.phase in ["victory","defeat"]:
  caption = "Victory" if model.phase=="victory" else "The party has fallen"
  options = [["Try again",func(): arena.reset_battle(model.encounter),true,"Restart with full HP, MP and supplies."],["Next encounter",func(): arena.reset_battle("captain" if model.encounter=="patrol" else "patrol"),true,"Try the other encounter."]]
  detail = "The trial is complete. Your journey remains untouched." if model.phase=="victory" else "Try Defend before Blackthorn's sweeping strike."
  if arena.journey_mode:
   options = [["Continue",arena.return_to_journey,true,"Return to the world. Resources and supplies carry over."]]
   detail = "Return to the world and collect your rewards." if model.phase=="victory" else "Return to a safe checkpoint and recover."
 else:
  caption = "The round unfolds"
  detail = "Allies act first, then enemies act one by one."
 var heading := label(menu_content,caption,Vector2(127,23),326,18 if caption.length()>28 else 21,INK,true)
 heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 var help := label(menu_content,detail,Vector2(130,222),350,13,MUTED)
 help.max_lines_visible = 1
 for i in options.size():
  var option: Array = options[i]
  var at := Vector2(26+(i%2)*251,75+(i/2)*59)
  var control := command_button(option[0],at,option[1])
  control.tooltip_text = option[3]
  control.disabled = not option[2]
  var target_id: String = option[4] if option.size()>4 else ""
  control.set_meta("target_id",target_id)
  control.mouse_entered.connect(show_help.bind(help,option[3],target_id,control))
  control.focus_entered.connect(show_help.bind(help,option[3],target_id,control))
  buttons.append(control)
 focus_first.call_deferred()

func show_help(help: Label, words: String, target_id: String, control: Button) -> void:
 help.text = words
 for choice in buttons:
  var cursor: CanvasItem = choice.get_meta("cursor")
  cursor.visible = choice==control and not choice.disabled
 if not control.disabled and not control.has_focus(): control.grab_focus()
 if arena.menu_mode=="target": arena.highlight_target(target_id)

func focus_first() -> void:
 if not is_inside_tree() or not is_visible_in_tree() or arena.entering: return
 if is_instance_valid(options) and options.visible: return
 for control in buttons:
  if is_instance_valid(control) and not control.disabled:
   control.grab_focus()
   return
