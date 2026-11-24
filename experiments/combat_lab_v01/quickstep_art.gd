extends Node2D
## Whole painted figures, registered by boots and head size; no cutout rig.
const Look := preload("res://experiments/anime_hub_demo_v07/tools/hero_look.gd")
const Art := preload("res://experiments/anime_hub_demo_v07/tools/art_style.gd")
const SHEETS := {
	"cat_front":preload("res://experiments/combat_lab_v01/assets/quickstep/cat_front.png"),
	"cat_back":preload("res://experiments/combat_lab_v01/assets/quickstep/cat_back.png"),
	"dog_front":preload("res://experiments/combat_lab_v01/assets/quickstep/dog_front.png"),
	"dog_back":preload("res://experiments/combat_lab_v01/assets/quickstep/dog_back.png")}
const ENDS := [.045,.085,.16,.265,.35,.46]
static var registration: Dictionary = {}
static var frames: Dictionary = {}
var drawing: Sprite2D
var frame_index := 0
var sheet_key := ""
var appearance: Dictionary = {}
var ground_anchor := Vector2.ZERO

func _ready() -> void:
	if registration.is_empty():
		registration = JSON.parse_string(FileAccess.get_file_as_string("res://experiments/combat_lab_v01/assets/quickstep/registration.json"))
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	drawing = Sprite2D.new()
	drawing.centered = false
	add_child(drawing)
	hide()

static func travel(time: float) -> float:
	# A short impulse followed by a planted landing, rather than a rolling glide.
	return 132.0*smoothstep(.035,.30,time)

func present(look: Dictionary, height: float, view: String, time: float) -> void:
	var species: String = look.get("species","cat")
	sheet_key = species+("_back" if view in ["n","ne","nw"] else "_front")
	var data: Dictionary = registration.sheets[sheet_key]
	if not frames.has(sheet_key):
		var entries: Array[AtlasTexture] = []
		for pose in data.poses:
			var texture := AtlasTexture.new()
			texture.atlas = SHEETS[sheet_key]
			texture.region = Rect2(pose.region[0],pose.region[1],pose.region[2],pose.region[3])
			texture.filter_clip = true
			entries.append(texture)
		frames[sheet_key] = entries
	frame_index = 5
	for index in ENDS.size():
		if time<ENDS[index]:
			frame_index = index
			break
	var pose: Dictionary = data.poses[frame_index]
	# South/east/west share one painted view. Their differently shaped idle
	# silhouettes must not resize that same drawing; register it once to SE.
	var reference_view := view if view in ["n","ne","nw"] else "se"
	# The dog rear sheet is one three-quarter painting for N/NE/NW. Its fully
	# rear idle has wider ears; using that width enlarges the entire dodge.
	if species=="dog" and view in ["n","ne","nw"]: reference_view = "ne"
	var target_width: float = registration.idle_head_ratio[species][reference_view]*height
	drawing.texture = frames[sheet_key][frame_index]
	drawing.scale = Vector2.ONE*target_width/float(pose.head_width)
	drawing.flip_h = view in ["w","sw","nw"]
	ground_anchor = Vector2(pose.foot[0],pose.foot[1])
	drawing.offset = Vector2(ground_anchor.x-float(pose.region[2]) if drawing.flip_h else -ground_anchor.x,-ground_anchor.y)
	if appearance!=look:
		appearance = look.duplicate()
		drawing.material = Look.palette(look) if species=="cat" and Look.uses_palette(look) else Art.character_material()
	if species=="cat" and Look.uses_palette(look):
		var box: Array = pose.head_box
		Look.set_head_box(drawing.material,Rect2(pose.region[0]+box[0],pose.region[1]+box[1],box[2],box[3]),SHEETS[sheet_key].get_size())
		drawing.material.set_shader_parameter("eye_points",Look.eye_points("ne" if view in ["n","ne","nw"] else "se"))
	position = Vector2.ZERO
	rotation = 0
	show()
