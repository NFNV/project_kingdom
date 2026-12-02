extends Control

const Painted := preload("res://experiments/anime_hub_demo_v07/tools/painted_cartography.gd")
const Atlas := preload("res://experiments/anime_hub_demo_v07/tools/mini_atlas.gd")
const UI := preload("res://experiments/anime_hub_demo_v07/tools/rpg_ui.gd")
const PAPER := preload("res://experiments/anime_hub_demo_v07/assets/field_ui/atlas_paper.png")
const INK := Color("294538")
const SHEET := Rect2(330,121,1260,838)

var atlas: Control
var hub: Node2D
var detailed := false
var font := ThemeDB.fallback_font
var serif := UI.heading_font()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if detailed:
		size = Vector2(1920,1080)
		var close := UI.button(self,"Close map   ·   M / Esc",Vector2(1261,867),Vector2(248,42))
		close.pressed.connect(func(): hub.toggle_map())
	else:
		size = Vector2(244,228)
		atlas=Atlas.new()
		atlas.title=hub.zone_title()
		atlas.caption="Open area map"
		atlas.open_map=func(): hub.toggle_map()
		atlas.paint_map=func(canvas: CanvasItem, rect: Rect2): draw_area(rect,canvas)
		add_child(atlas)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = "Open area map (M)"

func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO,size).has_point(point) if detailed else Atlas.card_contains(point,size)

func _gui_input(event: InputEvent) -> void:
	if not detailed and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		hub.toggle_map()

func _process(_delta: float) -> void:
	if visible:
		if is_instance_valid(atlas): atlas.title=hub.zone_title()
		queue_redraw()

static func draw_paper(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(Rect2(rect.position+Vector2(0,5),rect.size),Color(.05,.07,.05,.35))
	canvas.draw_texture_rect(PAPER,rect,false)

static func draw_position(canvas: CanvasItem, at: Vector2, radius: float) -> void:
	Atlas.player_marker(canvas,at,radius,Vector2.UP)

static func draw_quest_pin(canvas: CanvasItem, at: Vector2, radius: float) -> void:
	Atlas.objective(canvas,at,radius)

func _draw() -> void:
	if not is_instance_valid(hub.player):
		return
	if detailed:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.035,.07,.06,.87))
		draw_paper(self,SHEET)
		draw_string(font,Vector2(406,193),"FIELD ATLAS",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("846036"))
		draw_string(serif,Vector2(406,239),hub.zone_title(),HORIZONTAL_ALIGNMENT_LEFT,1020,42,INK)
		draw_string(font,Vector2(406,271),"You are here",HORIZONTAL_ALIGNMENT_LEFT,-1,19,INK)
		draw_position(self,Vector2(390,264),7)
		draw_string(font,Vector2(1250,316),"PASSAGES",HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)
		var y := 356.0
		var index := 1
		for exit in hub.exits.values():
			draw_string(font,Vector2(1250,y),"%d   %s" % [index,exit.get("sign",exit.label)],HORIZONTAL_ALIGNMENT_LEFT,290,19,INK)
			y += 38
			index += 1
		if not hub.lighthouse_quest_target().is_empty():
			draw_quest_pin(self,Vector2(1260,y+19),9)
			draw_string(font,Vector2(1277,y+25),"Tracked objective",HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)
		draw_line(Vector2(1223,298),Vector2(1223,764),Color("b99c63"),1,true)
		draw_area(Rect2(412,296,773,514))
func draw_area(rect: Rect2, canvas: CanvasItem=null) -> void:
	if canvas==null: canvas=self
	if not is_instance_valid(hub.player): return
	var projection := Painted.draw_area(canvas,hub.zone,rect,not detailed)
	if hub.zone=="wilds":
		for i in hub.Map.Wilds.CAMPS.size():
			var cleared := true
			for member in 3:
				cleared = cleared and hub.forest_defeated.has("wild_dog_%d_%d" % [i,member])
			var at: Vector2=projection*hub.Map.Wilds.CAMPS[i]
			canvas.draw_arc(at,6 if detailed else 2.5,0,TAU,16,Color("68835a") if cleared else Color("b77252"),1.2,true)
	if detailed and hub.zone in hub.Moonlight.ZONES:
		for id in hub.interactables:
			if id.begins_with("explore:") or id.begins_with("loot:"): continue
			var marker: Vector2=projection*hub.interactables[id].at
			canvas.draw_string(font,marker+Vector2(7,-7),hub.interactables[id].name.split(" · ")[0],HORIZONTAL_ALIGNMENT_LEFT,190,13,INK)
	var index := 1
	for exit in hub.exits.values():
		var at: Vector2=projection*exit.at
		if detailed:
			canvas.draw_circle(at,11,INK,true,-1,true)
			canvas.draw_string(font,at+Vector2(-9,5),str(index),HORIZONTAL_ALIGNMENT_CENTER,18,14,Color("fff4d7"))
		else: Atlas.symbol(canvas,at,"gate",3.5)
		index+=1
	var quest: Dictionary=hub.lighthouse_quest_target()
	if hub.zone in hub.Moonlight.ZONES and hub.state.tracked_quest==hub.GameState.MoonQuest.ID:
		quest=hub.moonlight_area.quest_target()
	if not quest.is_empty():
		var pin_size := 9.0 if detailed else 5.0
		draw_quest_pin(canvas,projection*quest.at+Vector2.UP*(pin_size+3),pin_size)
	Atlas.player_marker(canvas,projection*hub.player.position,14 if detailed else 8,Vector2(hub.player.facing.x,hub.player.facing.y*hub.player.GROUND_Y))
