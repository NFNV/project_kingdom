extends Control
## A presentation-only encounter reveal. It never owns turns, resources or rewards.
signal finished
const Figure := preload("res://experiments/turn_based_lab_v01/figure.gd")
const Paint := preload("res://experiments/turn_based_lab_v01/hud_theme.gd")
const UI := preload("res://experiments/anime_hub_demo_v07/tools/rpg_ui.gd")
const SIZE := Vector2(1920,1080)
const DURATION := 2.45
const EXIT_TIME := .44
const SKIP_AFTER := .45
const GOLD := Color("d5b273")
const CREAM := Color("f8e8bd")
# The drawings have different head/body proportions. These are portrait framing
# choices only; the battle figures and their gameplay scale remain untouched.
const PORTRAIT_HEIGHT := {"cat":560,"dog":620,"ashen_vanguard":620,"briar_spearman":650,"gloam_arbalist":650,"blackthorn_captain":1000,"raider":620,"mauler":620,"stoneback":900}
var party: Array = []
var enemies: Array = []
var location := ""
var scenery: Texture2D
var elapsed := 0.0
var completed := false
var enemy_band: Control
var party_band: Control
var emblem: Control
var title: Label
var hint: Label
var portraits: Array[Node2D] = []
var side_labels: Array[Label] = []

func _ready() -> void:
 size = SIZE
 mouse_filter = Control.MOUSE_FILTER_STOP
 texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 enemy_band = make_band(enemies,true,Vector2(0,80))
 party_band = make_band(party,false,Vector2(0,630))
 emblem = Control.new()
 emblem.position = Vector2(960,540)
 emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(emblem)
 var seal := Seal.new()
 seal.position = Vector2(-126,-80)
 seal.size = Vector2(252,160)
 emblem.add_child(seal)
 var words := text(emblem,"VS",Vector2(-120,-77),Vector2(240,144),104,CREAM)
 words.add_theme_constant_override("outline_size",5)
 words.add_theme_color_override("font_outline_color",Color("172d26"))
 title = text(self,location.to_upper(),Vector2(430,23),Vector2(1060,39),24,GOLD)
 hint = text(self,"Enter / Cross / Click  ·  Continue",Vector2(510,1032),Vector2(900,32),17,CREAM)
 side_labels.assign([text(self,"ENEMIES",Vector2(45,27),Vector2(270,34),19,GOLD),text(self,"YOUR PARTY",Vector2(45,1029),Vector2(270,34),19,GOLD)])
 for label in side_labels: label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
 render_time()

func make_band(members: Array, hostile: bool, at: Vector2) -> Control:
 var band := Control.new()
 band.position = at
 band.size = Vector2(1920,370)
 band.clip_contents = true
 band.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(band)
 var backing := ColorRect.new()
 backing.size = band.size
 backing.color = Color("332f2a") if hostile else Color("203e34")
 backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
 band.add_child(backing)
 if scenery!=null:
  var painting := TextureRect.new()
  painting.texture = scenery
  painting.size = band.size
  painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  painting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
  painting.modulate = Color(.40,.31,.25,.65) if hostile else Color(.24,.40,.32,.65)
  painting.mouse_filter = Control.MOUSE_FILTER_IGNORE
  band.add_child(painting)
 var count := members.size()
 var slot := minf(600,1680.0/maxi(1,count))
 var start := (1920-slot*count)*.5
 for index in count:
  var member: Dictionary = members[index]
  var portrait_clip := Control.new()
  portrait_clip.position = Vector2(start+index*slot,0)
  portrait_clip.size = Vector2(slot,370)
  portrait_clip.clip_contents = true
  portrait_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
  band.add_child(portrait_clip)
  var art := Node2D.new()
  var height: float = PORTRAIT_HEIGHT.get(member.art,700)
  art.position = Vector2(slot*.5,height+22)
  portrait_clip.add_child(art)
  var figure := Figure.new()
  figure.member = member.duplicate(true)
  # An injured ally is introduced as a person, not a fainted combat silhouette.
  figure.member.hp = figure.member.max_hp
  figure.height = height
  figure.battle_ready = false
  figure.heading = Vector2(.3,1).normalized() if index<count*.5 else Vector2(-.3,1).normalized()
  art.add_child(figure)
  portraits.append(art)
  var gradient := Gradient.new()
  gradient.set_color(0,Color(0,0,0,0))
  gradient.set_color(1,Color(.035,.065,.045,.82))
  gradient.add_point(.76,Color(0,0,0,0))
  var fade := GradientTexture2D.new()
  fade.gradient = gradient
  fade.fill_from = Vector2(.5,0)
  fade.fill_to = Vector2(.5,1)
  var shade := TextureRect.new()
  shade.texture = fade
  shade.size = portrait_clip.size
  shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
  portrait_clip.add_child(shade)
  var nameplate := Panel.new()
  nameplate.position = Vector2(34,310)
  nameplate.size = Vector2(slot-68,48)
  nameplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
  nameplate.add_theme_stylebox_override("panel",Paint.paper())
  portrait_clip.add_child(nameplate)
  Paint.decorate(nameplate,false,"banner")
  text(nameplate,member.name,Vector2(24,5),Vector2(slot-116,37),24 if member.name.length()<25 else 20,Paint.INK)
 var trim := Trim.new()
 trim.size = band.size
 trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
 band.add_child(trim)
 return band

func text(parent: Node, words: String, at: Vector2, dimensions: Vector2, points: int, ink: Color) -> Label:
 var label := Label.new()
 label.text = words
 label.position = at
 label.size = dimensions
 label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 label.add_theme_font_override("font",UI.heading_font())
 label.add_theme_font_size_override("font_size",points)
 label.add_theme_color_override("font_color",ink)
 parent.add_child(label)
 return label

func _process(delta: float) -> void:
 if completed: return
 elapsed = minf(DURATION,elapsed+delta)
 render_time()
 if elapsed>=DURATION:
  completed = true
  set_process(false)
  finished.emit()

func render_time() -> void:
 var arrive := 1.0-pow(1.0-clampf(elapsed/.42,0,1),3)
 var depart := smoothstep(DURATION-EXIT_TIME,DURATION,elapsed)
 enemy_band.position = Vector2((1-arrive)*1920,80-depart*550)
 party_band.position = Vector2(-(1-arrive)*1920,630+depart*550)
 var reveal := smoothstep(.18,.58,elapsed)
 emblem.scale = Vector2.ONE*lerpf(1.28,1.0,reveal)
 emblem.modulate.a = reveal*(1-depart)
 title.modulate.a = arrive*(1-depart)
 for label in side_labels: label.modulate.a = arrive*(1-depart)
 hint.modulate.a = smoothstep(.58,.82,elapsed)*(1-depart)*.7
 for art in portraits:
  art.scale = Vector2.ONE*lerpf(1.0,1.035,clampf(elapsed/DURATION,0,1))
 queue_redraw()

func _draw() -> void:
 var depart := smoothstep(DURATION-EXIT_TIME,DURATION,elapsed)
 draw_rect(Rect2(Vector2.ZERO,SIZE),Color(.035,.07,.055,1-depart))
 # A little painted grain ties the dark interstitial to the illustrated HUD.
 var texture := Paint.texture("button_selected")
 draw_texture_rect(texture,Rect2(0,450,1920,180),false,Color(.6,.7,.5,.36*(1-depart)))
 var opacity := smoothstep(.2,.55,elapsed)*(1-depart)
 for side in [-1,1]:
  var points := PackedVector2Array()
  for x in range(150,780,14):
   points.append(Vector2(960+side*x,540+sin(x*.026)*1.2))
  draw_polyline(points,Color(GOLD,.65*opacity),2,true)
  var center := Vector2(960+side*154,540)
  draw_colored_polygon(PackedVector2Array([center+Vector2(-7,0),center+Vector2(0,-6),center+Vector2(7,0),center+Vector2(0,6)]),Color(GOLD,opacity))

func _input(event: InputEvent) -> void:
 if completed: return
 var confirming: bool = event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")
 if event is InputEventMouseButton: confirming = event.button_index==MOUSE_BUTTON_LEFT and event.pressed
 if event is InputEventKey and event.echo: confirming = false
 if confirming and elapsed>=SKIP_AFTER: elapsed = maxf(elapsed,DURATION-EXIT_TIME+.16)
 # In particular, a skip press must never also select Attack behind the reveal.
 get_viewport().set_input_as_handled()

class Trim extends Control:
 func _draw() -> void:
  for y in [3.0,size.y-4]:
   var points := PackedVector2Array()
   for x in range(0,int(size.x)+12,12): points.append(Vector2(x,y+sin(x*.08)*.8))
   draw_polyline(points,Color("c4a06c"),3,true)
   draw_line(Vector2(0,y+(5 if y<10 else -5)),Vector2(size.x,y+(5 if y<10 else -5)),Color("86704a"),1,true)

class Seal extends Control:
 func _draw() -> void:
  var border := PackedVector2Array([Vector2(126,2),Vector2(248,80),Vector2(126,158),Vector2(4,80),Vector2(126,2)])
  draw_colored_polygon(border,Color("1a3429"))
  draw_polyline(border,Color("c5a164"),3,true)
  draw_polyline(PackedVector2Array([Vector2(126,12),Vector2(231,80),Vector2(126,148),Vector2(21,80),Vector2(126,12)]),Color("705d38"),1.5,true)
