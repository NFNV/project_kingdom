extends Node2D
const Catalog := preload("res://experiments/overworld_2d_v01/art/village_life_kit_v01/village_catalog.gd")
const Prop := preload("res://experiments/overworld_2d_v01/art/nature_shore_kit_v01/nature_prop.gd")
var entries: Array[Resource] = []

func _ready() -> void:
	get_viewport().size_changed.connect(fit_window)
	fit_window()
	entries = Catalog.all()
	for i in entries.size():
		var asset: Resource = entries[i]
		var prop := Node2D.new()
		prop.set_script(Prop)
		prop.asset = asset
		var height := minf(156.0,410.0*asset.source_rect.size.y/asset.source_rect.size.x)
		prop.display_height = height
		var size: Vector2 = Vector2(asset.source_rect.size)*height/asset.source_rect.size.y
		prop.position = Vector2(250+(i%4)*475,210+floori(i/4.0)*235)+(asset.anchor_uv()-Vector2(.5,.5))*size
		add_child(prop)
	queue_redraw()

func fit_window() -> void:
	var area := get_viewport_rect().size
	var fit := minf(area.x/1920.0,area.y/1080.0)
	scale = Vector2.ONE*fit
	position = (area-Vector2(1920,1080)*fit)*.5

func _draw() -> void:
	draw_rect(Rect2(0,0,1920,1080),Color("e9dfc4"))
	var font := ThemeDB.fallback_font
	draw_string(font,Vector2(24,45),"Village life",HORIZONTAL_ALIGNMENT_LEFT,-1,32,Color("314d38"))
	draw_string(font,Vector2(26,76),"16 reusable painted pieces for Project Kingdom",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("6e6a50"))
	for i in entries.size():
		var origin := Vector2(22+(i%4)*475,106+floori(i/4.0)*235)
		draw_rect(Rect2(origin,Vector2(455,221)),Color("d8ccab"))
		draw_string(font,origin+Vector2(8,209),entries[i].display_name,HORIZONTAL_ALIGNMENT_CENTER,439,19,Color("364b37"))
