extends Control
const UI := preload("res://experiments/anime_hub_demo_v07/tools/rpg_ui.gd")
const Figure := preload("res://experiments/turn_based_lab_v01/figure.gd")
const Battle := preload("res://experiments/turn_based_lab_v01/battle.gd")
const CREAM := Color("f8e9c7")
const PALE := Color("c0d1c6")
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

# Lightweight brass detailing keeps the battle UI in the game's own palette.
class FrameLines extends Control:
 func _draw() -> void:
  var line := StyleBoxFlat.new()
  line.bg_color = Color.TRANSPARENT
  line.border_color = Color(.78,.66,.43,.27)
  line.set_border_width_all(1)
  line.set_corner_radius_all(6)
  draw_style_box(line,Rect2(Vector2(6,6),size-Vector2(12,12)))
  for corner in [Vector2(13,13),Vector2(size.x-13,13),Vector2(13,size.y-13),size-Vector2(13,13)]:
   draw_colored_polygon(PackedVector2Array([corner+Vector2(-3,0),corner+Vector2(0,-3),corner+Vector2(3,0),corner+Vector2(0,3)]),Color("b89a61"))

func party_style(choosing := false, targeted := false) -> StyleBoxFlat:
 var result := UI.style(true,choosing or targeted)
 result.bg_color = Color("263e34") if choosing else Color("1b3029")
 result.bg_color.a = .95 if choosing or targeted else .86
 result.border_color = Color("a7d6b9") if targeted else (Color("e0bf79") if choosing else Color("9c895f"))
 result.set_border_width_all(2 if choosing or targeted else 1)
 result.set_corner_radius_all(12)
 result.shadow_color = Color(0.01,.025,.02,.32)
 result.shadow_size = 8
 result.shadow_offset = Vector2(0,4)
 return result

func decorate(panel: Panel) -> void:
 var frame := FrameLines.new()
 frame.size = panel.size
 frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
 panel.add_child(frame)

func command_button(words: String, at: Vector2, callback: Callable) -> Button:
 var result := button(menu_content,words,at,Vector2(244,48),callback)
 result.alignment = HORIZONTAL_ALIGNMENT_LEFT
 result.add_theme_font_override("font",UI.heading_font())
 result.add_theme_font_size_override("font_size",18 if words.length()>22 else (20 if words.length()>16 else 24))
 result.add_theme_color_override("font_color",Color("f5e6c5"))
 result.add_theme_color_override("font_hover_color",Color("fff1cb"))
 result.add_theme_color_override("font_focus_color",Color("fff1cb"))
 result.add_theme_color_override("font_disabled_color",Color("849184"))
 for state in ["normal","hover","pressed","focus","disabled"]:
  var style := StyleBoxFlat.new()
  style.bg_color = Color(.57,.65,.45,.18) if state in ["focus","hover"] else Color(0,0,0,0)
  if state=="pressed": style.bg_color = Color(.65,.68,.42,.25)
  style.border_color = Color(.83,.73,.46,.45)
  style.border_width_bottom = 1 if state in ["focus","hover"] else 0
  style.set_corner_radius_all(5)
  style.content_margin_left = 40
  style.content_margin_right = 8
  result.add_theme_stylebox_override(state,style)
 var cursor := Polygon2D.new()
 cursor.position = Vector2(17,24)
 cursor.polygon = PackedVector2Array([Vector2(-6,-8),Vector2(8,0),Vector2(-6,8),Vector2(-2,0)])
 cursor.color = Color("e8c877")
 cursor.hide()
 result.add_child(cursor)
 result.set_meta("cursor",cursor)
 result.focus_exited.connect(func(): cursor.hide())
 return result

func label(parent: Node, words: String, at: Vector2, width: float, pixels := 20, ink := CREAM, serif := false) -> Label:
 return UI.text(parent,words,at,width,pixels,ink,serif)

func button(parent: Node, words: String, at: Vector2, dimensions: Vector2, callback: Callable) -> Button:
 var result := UI.button(parent,words,at,dimensions)
 result.focus_mode = Control.FOCUS_ALL
 result.add_theme_font_size_override("font_size",20)
 var focus := UI.style(true,true)
 focus.bg_color = Color("476457")
 result.add_theme_stylebox_override("focus",focus)
 result.pressed.connect(callback)
 return result

func bar(parent: Node, at: Vector2, width: float, ink: Color) -> ProgressBar:
 var result := ProgressBar.new()
 result.position = at
 result.size = Vector2(width,14)
 result.show_percentage = false
 result.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var back := StyleBoxFlat.new()
 back.bg_color = Color("10261e")
 back.border_color = Color("798061")
 back.set_border_width_all(1)
 back.set_corner_radius_all(7)
 var fill := back.duplicate()
 fill.bg_color = ink
 fill.border_color = Color(1,1,.85,.26)
 fill.border_width_top = 1
 fill.border_width_bottom = 0
 result.add_theme_stylebox_override("background",back)
 result.add_theme_stylebox_override("fill",fill)
 parent.add_child(result)
 return result

func _ready() -> void:
 size = Vector2(1920,1080)
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 UI.panel(self,Vector2(40,20),Vector2(1840,88),true)
 title = label(self,arena.environment.profile().title,Vector2(64,27),365,32,CREAM,true)
 label(self,"A turn-based arena",Vector2(66,68),450,15,PALE)
 round_label = label(self,"Round 1",Vector2(470,43),145,23,CREAM,true)
 environment_picker = OptionButton.new()
 environment_picker.position = Vector2(640,39)
 environment_picker.size = Vector2(315,48)
 for id in arena.Battlefield.IDS: environment_picker.add_item(arena.Battlefield.PROFILES[id].name)
 environment_picker.select(arena.Battlefield.IDS.find(arena.environment_id))
 environment_picker.add_theme_font_size_override("font_size",19)
 for state in ["normal","hover","pressed","focus"]: environment_picker.add_theme_stylebox_override(state,UI.style(true,state=="focus"))
 environment_picker.add_theme_color_override("font_color",CREAM)
 add_child(environment_picker)
 environment_picker.item_selected.connect(func(index): arena.set_environment(arena.Battlefield.IDS[index]))
 encounter_picker = OptionButton.new()
 encounter_picker.position = Vector2(1000,39)
 encounter_picker.size = Vector2(270,48)
 encounter_picker.add_item("Castle patrol")
 encounter_picker.add_item("Blackthorn Captain")
 encounter_picker.add_theme_font_size_override("font_size",19)
 for state in ["normal","hover","pressed","focus"]: encounter_picker.add_theme_stylebox_override(state,UI.style(true,state=="focus"))
 encounter_picker.add_theme_color_override("font_color",CREAM)
 add_child(encounter_picker)
 encounter_picker.item_selected.connect(func(index): arena.reset_battle("captain" if index==1 else "patrol"))
 speed_button = button(self,"Speed ×1",Vector2(1300,39),Vector2(160,48),func():
  arena.speed = 2.0 if arena.speed==1 else 1.0
  speed_button.text = "Speed ×"+str(int(arena.speed)))
 button(self,"New battle",Vector2(1490,39),Vector2(190,48),func(): arena.reset_battle(arena.model.encounter))
 sound_button = button(self,"Sound on",Vector2(1700,39),Vector2(155,48),func(): arena.set_sound(not arena.sound_enabled))
 var announcement := UI.panel(self,Vector2(510,128),Vector2(900,68),true)
 message = label(announcement,"",Vector2(24,14),852,24,CREAM,true)
 message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 menu = UI.panel(self,Vector2(40,832),Vector2(540,210),true)
 menu.add_theme_stylebox_override("panel",party_style())
 decorate(menu)
 menu_content = Control.new()
 menu_content.size = Vector2(540,210)
 menu_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
 menu.add_child(menu_content)
 label(self,"PARTY",Vector2(1496,633),360,13,Color("d9bf86"))
 for i in 2:
  var card := UI.panel(self,Vector2(1480,658+i*200),Vector2(400,184),true)
  card.add_theme_stylebox_override("panel",party_style())
  decorate(card)
  var frame := UI.panel(card,Vector2(15,15),Vector2(101,114),true)
  frame.add_theme_stylebox_override("panel",party_style())
  UI.image(frame,Figure.portrait("cat" if i==0 else "dog"),Vector2(3,3),Vector2(95,108))
  var name_text := label(card,"",Vector2(126,14),255,27,CREAM,true)
  label(card,"Lv 8",Vector2(36,133),80,16,Color("d6bf88"),true)
  label(card,"HP",Vector2(126,60),32,15,Color("bad79d"))
  label(card,"MP",Vector2(126,98),32,15,Color("abd6e3"))
  var hp := bar(card,Vector2(160,67),148,Color("9bc178"))
  var mp := bar(card,Vector2(160,105),148,Color("79b5ce"))
  var hp_words := label(card,"",Vector2(319,56),68,17)
  var mp_words := label(card,"",Vector2(319,94),68,17)
  var queued := label(card,"",Vector2(18,157),364,14,Color("dfc58c"))
  var id := "aster" if i==0 else "bramble"
  var target := Button.new()
  target.size = card.size
  target.focus_mode = Control.FOCUS_NONE
  target.hide()
  for state in ["normal","hover","pressed"]: target.add_theme_stylebox_override(state,StyleBoxEmpty.new())
  target.pressed.connect(arena.pick_target.bind(id))
  target.mouse_entered.connect(arena.highlight_target.bind(id))
  card.add_child(target)
  cards[id] = {"panel":card,"name":name_text,"hp":hp,"mp":mp,"hp_words":hp_words,"mp_words":mp_words,"queued":queued,"target_button":target}
 label(self,"Arrows / D-pad: choose     Enter / Cross: confirm     Esc / Circle: back     R: new battle",Vector2(46,1053),1800,15,Color("d7d8c5"))

func clear_plates() -> void:
 for entry in plates.values():
  entry.panel.get_parent().remove_child(entry.panel)
  entry.panel.queue_free()
 plates.clear()

func make_plates() -> void:
 clear_plates()
 for enemy in arena.model.enemies:
  var point: Vector2 = arena.figures[enemy.id].home
  var plate := UI.panel(self,point+Vector2(-143,15),Vector2(286,84),true)
  var name_text := label(plate,enemy.name,Vector2(8,5),270,19,CREAM,true)
  name_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  var hp := bar(plate,Vector2(25,36),168,Color("bd7870"))
  hp.size.y = 7
  var amount := label(plate,"",Vector2(201,27),80,15,PALE)
  var intent_text := label(plate,"",Vector2(7,53),272,15,Color("ddc38e"))
  intent_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  plates[enemy.id] = {"panel":plate,"hp":hp,"amount":amount,"intent":intent_text}

func refresh_members() -> void:
 round_label.text = "Round "+str(arena.model.round_number)
 for hero in arena.model.party:
  var card: Dictionary = cards[hero.id]
  card.name.text = hero.name
  card.hp.max_value = hero.max_hp
  card.hp.value = hero.hp
  card.mp.max_value = hero.max_mp
  card.mp.value = hero.mp
  card.hp_words.text = "%d / %d" % [hero.hp,hero.max_hp]
  card.mp_words.text = "%d / %d" % [hero.mp,hero.max_mp]
  var selected: bool = not arena.input_locked and arena.model.phase=="planning" and arena.current_hero==hero.id
  card.panel.add_theme_stylebox_override("panel",party_style(selected))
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
  plate.hp.max_value = enemy.max_hp
  plate.hp.value = enemy.hp
  plate.amount.text = "%d / %d" % [enemy.hp,enemy.max_hp]
  plate.intent.text = arena.model.intent(enemy)
  plate.panel.modulate.a = .42 if enemy.hp<=0 else 1.0

func highlight_target(id: String) -> void:
 for target_id in plates:
  var selected: bool = target_id==id or (id==arena.ALL_ENEMIES and arena.model.unit(target_id).hp>0)
  plates[target_id].panel.add_theme_stylebox_override("panel",UI.style(true,selected))
 for target_id in cards:
  var choosing: bool = not arena.input_locked and arena.model.phase=="planning" and arena.current_hero==target_id
  cards[target_id].panel.add_theme_stylebox_override("panel",party_style(choosing,target_id==id))

func focus_target(id: String) -> void:
 for control in buttons:
  if control.get_meta("target_id","")==id and not control.has_focus():
   control.grab_focus()
   return

func render() -> void:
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
  for i in arena.battle_log.size(): label(menu_content,arena.battle_log[i],Vector2(24,53+i*39),492,16,PALE)
 elif model.phase=="planning":
  var hero: Dictionary = model.unit(arena.current_hero)
  caption = hero.name+" · "+{"command":"Choose a command","magic":"Magic","items":"Items","target":"Choose a target"}.get(arena.menu_mode,"")
  if arena.menu_mode=="command":
   options = [["Attack",func(): arena.choose_action("attack"),true,"A sword strike against one enemy."],["Magic",func(): arena.open_menu("magic"),true,"Spend MP on a spell."],["Items",func(): arena.open_menu("items"),true,"Use supplies from the shared bag."],["Defend",func(): arena.choose_action("defend"),true,Battle.ACTIONS.defend.description]]
   detail = "Act now. Enemies respond after every ally has acted."
  elif arena.menu_mode in ["magic","items"]:
   var actions: Array = hero.spells if arena.menu_mode=="magic" else ["potion","ether","revive"]
   for id in actions:
    var action: Dictionary = Battle.ACTIONS[id]
    var words: String = action.name+(" · All" if action.get("all",false) else "")+("  ·  %d MP" % action.cost if arena.menu_mode=="magic" else "  ×"+str(model.items[id]))
    options.append([words,arena.choose_action.bind(id),model.available(hero.id,id),action.description])
   options.append(["Back",func(): arena.back(),true,"Return to commands."])
   detail = "MP is spent when the spell is cast." if arena.menu_mode=="magic" else "Supplies are shared by both heroes."
  else:
   var action: Dictionary = Battle.ACTIONS[arena.pending_action]
   caption = action.name+" · "+("Confirm targets" if action.get("all",false) else ("Choose an ally" if action.side=="party" else "Choose an enemy"))
   for target in arena.target_choices():
    var help_text: String = "Hit every standing enemy. Confirm to cast now." if target.id==arena.ALL_ENEMIES else "%s · HP %d / %d · MP %d / %d" % [target.name,target.hp,target.max_hp,target.mp,target.max_mp]
    options.append([target.name,arena.pick_target.bind(target.id),true,help_text,target.id])
   options.append(["Back",func(): arena.back(),true,"Choose another command."])
   detail = "Select a name here or click the highlighted character."
 elif model.phase in ["victory","defeat"]:
  caption = "Victory" if model.phase=="victory" else "The party has fallen"
  options = [["Try again",func(): arena.reset_battle(model.encounter),true,"Restart with full HP, MP and supplies."],["Next encounter",func(): arena.reset_battle("captain" if model.encounter=="patrol" else "patrol"),true,"Try the other encounter."]]
  detail = "The trial is complete. Your journey remains untouched." if model.phase=="victory" else "Try Defend before Blackthorn's sweeping strike."
 else:
  caption = "The round unfolds"
  detail = "Allies act first, then enemies act one by one."
 label(menu_content,caption,Vector2(27,12),486,22,CREAM,true)
 var divider := ColorRect.new()
 divider.position = Vector2(26,47)
 divider.size = Vector2(488,1)
 divider.color = Color(.75,.65,.42,.35)
 divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
 menu_content.add_child(divider)
 var help := label(menu_content,detail,Vector2(24,176),492,14,PALE)
 for i in options.size():
  var option: Array = options[i]
  var at := Vector2(22+(i%2)*251,56+(i/2)*56)
  var control := command_button(option[0],at,option[1])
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
  var cursor: Polygon2D = choice.get_meta("cursor")
  cursor.visible = choice==control and not choice.disabled
 if not control.disabled and not control.has_focus(): control.grab_focus()
 if arena.menu_mode=="target": arena.highlight_target(target_id)

func focus_first() -> void:
 for control in buttons:
  if is_instance_valid(control) and not control.disabled:
   control.grab_focus()
   return
