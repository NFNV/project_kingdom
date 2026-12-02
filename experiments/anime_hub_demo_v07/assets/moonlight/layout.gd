@tool
extends Node2D
## Show the relevant painting while editing the room's placement markers.
const ROOT := "res://experiments/anime_hub_demo_v07/assets/moonlight/"
const BACKGROUNDS := {"moonlight_forest":"forest_crossing.png","moonlight_passage":"castle_passage_v02.png","moonlight_cistern":"undercroft.png","moonlight_chapel":"chapel.png"}
const DETAIL_PREVIEWS := {"DetailPreview":"moonlight_forest","PassageDetailPreview":"moonlight_passage","CisternDetailPreview":"moonlight_cistern","ChapelDetailPreview":"moonlight_chapel"}
const DRESSING := preload("res://experiments/anime_hub_demo_v07/tools/dungeon_dressing.gd")
@export_enum("moonlight_forest","moonlight_passage","moonlight_cistern","moonlight_chapel") var preview_zone := "moonlight_forest":
	set(value):
		preview_zone = value
		if is_inside_tree(): show_room()
		queue_redraw()

func _ready() -> void:
	if Engine.is_editor_hint():
		var detail := preload("res://experiments/anime_hub_demo_v07/assets/moonlight/forest_detail.gd").new()
		detail.name = "DetailPreview"
		add_child(detail)
		var passage := preload("res://experiments/anime_hub_demo_v07/assets/moonlight/forest_detail.gd").new()
		passage.name = "PassageDetailPreview"
		passage.panel_root = ROOT+"passage_panels_v02/"
		add_child(passage)
		var cistern := preload("res://experiments/anime_hub_demo_v07/assets/moonlight/forest_detail.gd").new()
		cistern.name = "CisternDetailPreview"
		cistern.panel_root = ROOT+"cistern_panels/"
		cistern.animate_water = true
		cistern.door_open = false
		add_child(cistern)
		var chapel := preload("res://experiments/anime_hub_demo_v07/assets/moonlight/forest_detail.gd").new()
		chapel.name = "ChapelDetailPreview"
		chapel.panel_root = ROOT+"chapel_panels/"
		add_child(chapel)
		add_adventure_previews()
		show_room()

func add_adventure_previews() -> void:
	var alcove := Sprite2D.new()
	alcove.texture = load(ROOT+"adventure_v01/archive_alcove.png")
	alcove.centered = false
	alcove.scale = Vector2.ONE*(500.0/alcove.texture.get_height())
	alcove.position = Vector2(1161,650)
	get_node("moonlight_passage").add_child(alcove)
	for zone in DRESSING.SCENES:
		var dressing: Node2D = load(DRESSING.ROOT+DRESSING.SCENES[zone]).instantiate()
		get_node(zone).add_child(dressing)

func show_room() -> void:
	for room in get_children():
		room.visible = room.name==preview_zone or DETAIL_PREVIEWS.get(String(room.name),"")==preview_zone

func _draw() -> void:
	if not Engine.is_editor_hint(): return
	var texture: Texture2D = load(ROOT+BACKGROUNDS[preview_zone])
	draw_texture_rect(texture,Rect2(0,0,3072,1728),false)
