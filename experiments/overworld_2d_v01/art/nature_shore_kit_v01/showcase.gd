extends Node2D
const Prop := preload("res://experiments/overworld_2d_v01/art/nature_shore_kit_v01/nature_prop.gd")
const Catalog := preload("res://experiments/overworld_2d_v01/art/nature_shore_kit_v01/nature_catalog.gd")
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
		var fit := minf(151.0,215.0*asset.source_rect.size.y/asset.source_rect.size.x)
		prop.display_height = fit
		var centre := Vector2(150+(i%7)*270,225+floori(i/7.0)*229)
		var size: Vector2 = Vector2(asset.source_rect.size)*fit/asset.source_rect.size.y
		prop.position = centre+(asset.anchor_uv()-Vector2(.5,.5))*size
		add_child(prop)
	queue_redraw()

func fit_window() -> void:
	var window := get_viewport_rect().size
	var fit := minf(window.x/1920.0,window.y/1080.0)
	scale = Vector2.ONE*fit
	position = (window-Vector2(1920,1080)*fit)*.5

func _draw() -> void:
	draw_rect(Rect2(0,0,1920,1080),Color("e9dfc4"))
	var font := ThemeDB.fallback_font
	draw_string(font,Vector2(28,48),"Forest floor & water shores",HORIZONTAL_ALIGNMENT_LEFT,-1,30,Color("314d38"))
	draw_string(font,Vector2(30,80),"28 painted pieces for Project Kingdom",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("6e6a50"))
	for i in entries.size():
		var corner := Vector2(22+(i%7)*270,118+floori(i/7.0)*229)
		draw_style_box(cell_style(),Rect2(corner,Vector2(258,216)))
		draw_string(font,corner+Vector2(10,202),entries[i].display_name,HORIZONTAL_ALIGNMENT_CENTER,238,17,Color("364b37"))

func cell_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("a6b18a")
	style.border_color = Color("b4a57e")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	return style

