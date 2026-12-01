@tool
extends Marker2D

const Dressing := preload("res://experiments/overworld_2d_v01/region_dressing.gd")
const CONTACTS := "res://experiments/overworld_2d_v01/art/ground_contacts.json"
static var previews: Dictionary
static var contacts: Dictionary

@export_enum("palestone_cottage","ivy_cottage","balcony_cottage","bakery","grocer_shop","bookshop","country_hall","lamp","coastal_lantern","oak","willow","pine","coastal_pine","lakeside_alder","bush","rock","produce_stall","bakery_stall","bench","flowers","watermill","windmill","lighthouse","ruins","city_illustration","moonlight_entrance","mill_well","grain_cart","grain_sacks","firewood","vegetable_bed","wheat_patch","apple_tree","garden_fountain","silver_birch","copper_beech","rowan","fern_broad","fern_upright","fern_unfurling","bush_white_blossom","bush_blue_blossom","bush_rose_blossom","mushrooms_ochre","mushrooms_red","log_mossy","log_hollow","stump_old","stump_mossy","branch_pile","exposed_roots","reeds_tall","reeds_short","cattails","lily_pads_green","lily_pads_flower","shore_stones_small","shore_stones_layered","shore_stones_mossy","driftwood_branch","driftwood_root","bank_grass_soft","bank_grass_rush","wooden_footbridge","stepping_stones","barrel_closed","barrel_apples","crate_closed","crate_vegetables","basket_bread","basket_apples","sacks_flour","sacks_grain","handcart_empty","handcart_produce","washing_line_linen","washing_line_clothes","sign_bakery","sign_inn","firewood_stack","firewood_basket") var kind := "palestone_cottage":
	set(value):
		kind = value
		queue_redraw()
@export_range(.1,12,.05) var height := 4.5:
	set(value):
		height = value
		queue_redraw()
@export_range(0,8,.05) var radius := 1.8:
	set(value):
		radius = value
		queue_redraw()
## Optional rectangular ground footprint, full width and depth in map units.
## Zero retains the original circular collider. Offset uses (east, north).
@export var footprint := Vector2.ZERO:
	set(value):
		footprint = value
		queue_redraw()
@export var footprint_offset := Vector2.ZERO:
	set(value):
		footprint_offset = value
		queue_redraw()

func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	if not previews.has(kind):
		var nature: Resource = Dressing.asset_for(kind)
		var file: String = nature.texture.resource_path if nature else Dressing.CATALOG[kind]
		var texture: Texture2D = load(file)
		if contacts.is_empty():
			contacts = JSON.parse_string(FileAccess.get_file_as_string(CONTACTS)).assets
		var source := Rect2(nature.source_rect) if nature else Rect2(Dressing.ATLAS_REGIONS.get(kind,Rect2i(Vector2i.ZERO,Vector2i(texture.get_size()))))
		var foot: Vector2 = nature.contact_pixel if nature else source.position+source.size*Dressing.PROP_ANCHORS.get(kind,Vector2(.5,.95))
		if contacts.has(file):
			var data: Dictionary = contacts[file]
			var bounds: Array = data.solid_bounds
			source = Rect2(bounds[0],bounds[1],bounds[2]-bounds[0],bounds[3]-bounds[1])
			foot = Vector2(data.contact_pixel[0],data.contact_pixel[1])
		previews[kind] = [texture,source,foot]
	var art: Array = previews[kind]
	var source: Rect2 = art[1]
	var factor := height/source.size.y
	var foot: Vector2 = art[2]
	draw_texture_rect_region(art[0],Rect2((source.position-foot)*factor,source.size*factor),source)
	var shown_footprint := footprint
	var asset: Resource = Dressing.asset_for(kind)
	if shown_footprint==Vector2.ZERO and asset and asset.category=="village" and (kind.begins_with("washing_line") or kind.begins_with("handcart")):
		shown_footprint = asset.footprint*height/asset.map_height
	if shown_footprint!=Vector2.ZERO:
		var center := Vector2(footprint_offset.x,-footprint_offset.y)
		draw_rect(Rect2(center-shown_footprint*.5,shown_footprint),Color("f5cf88"),false,.15)
	elif radius>0:
		draw_arc(Vector2.ZERO,radius,0,TAU,24,Color("f5cf88"),.22,true)
