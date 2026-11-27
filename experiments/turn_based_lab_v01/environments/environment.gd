@tool
extends Node2D
## A reusable battle composition made from the existing native-detail panels.
const ROOT := "res://experiments/anime_hub_demo_v07/assets/moonlight/"
const Detail := preload("res://experiments/anime_hub_demo_v07/assets/moonlight/forest_detail.gd")
const Fireflies := preload("res://experiments/anime_hub_demo_v07/assets/moonlight_guard/fireflies.gd")
const FIELD_SIZE := Vector2(1920,1080)
const IDS := ["forest","corridor","chapel"]
const JOURNEY_IDS := ["undercroft","briarwood","ivykeep"]
const JOURNEY_PROFILES := {
 "undercroft":{"name":"The Undercroft","title":"The Undercroft","plate":"undercroft.png","panels":"cistern_panels/","crop":Rect2(1850,580,1222,687.375),"actor":Color("e3e6f4"),"base":Color("252b39"),"shade":Color(.025,.025,.06,.06),"intro":"The old guard watches the cistern aisles."},
 "briarwood":{"name":"Briarwood Wilds","title":"Briarwood Wilds","plate":"forest_crossing.png","panels":"panels/","crop":Rect2(700,25,1660,933.75),"actor":Color.WHITE,"base":Color("263a2c"),"shade":Color(.03,.025,.01,.02),"intro":"Bandits block the forest path."},
 "ivykeep":{"name":"Ivykeep Ruins","title":"Ivykeep Ruins","plate":"res://experiments/overworld_2d_v01/art/boss/ivykeep_courtyard.png","panels":"","crop":Rect2(0,0,1672,941),"actor":Color.WHITE,"base":Color("364337"),"shade":Color(.025,.035,.025,.035),"intro":"Stoneback rises to defend the old seal."}
}
const SCENES := {
 "forest":"res://experiments/turn_based_lab_v01/environments/forest.tscn",
 "corridor":"res://experiments/turn_based_lab_v01/environments/corridor.tscn",
 "chapel":"res://experiments/turn_based_lab_v01/environments/chapel.tscn"
}
const PROFILES := {
 "forest":{"name":"Moonlight Forest","title":"Moonlight Forest","plate":"forest_crossing.png","panels":"panels/","crop":Rect2(700,25,1660,933.75),"actor":Color("d9ebe4"),"base":Color("172d2c"),"shade":Color(.015,.035,.04,.045),"intro":"The guard patrol waits beneath the moonlit canopy."},
 "corridor":{"name":"Castle Corridor","title":"The Lower Passages","plate":"castle_passage_v02.png","panels":"passage_panels_v02/","crop":Rect2(900,680,1780,1001.25),"actor":Color("ffe7d7"),"base":Color("272531"),"shade":Color(.035,.025,.04,.07),"intro":"The guard patrol blocks the lantern-lit passage."},
 "chapel":{"name":"Root Chapel","title":"The Root Chapel","plate":"chapel.png","panels":"chapel_panels/","crop":Rect2(0,0,3072,1728),"actor":Color.WHITE,"base":Color("1e302e"),"shade":Color(.035,.055,.065,.12),"intro":"The guard patrol watches the chapel doors."}
}
@export_enum("forest","corridor","chapel","undercroft","briarwood","ivykeep") var environment_id := "chapel":
 set(value):
  environment_id = value
  if is_inside_tree(): rebuild()
@export var crop_override := Rect2():
 set(value):
  crop_override = value
  if is_inside_tree(): rebuild()
var source: Node2D
var detail: Node2D
var clip: Control
var fireflies: Node2D
var journey_lighting := {}

func profile() -> Dictionary:
 return PROFILES[environment_id] if PROFILES.has(environment_id) else JOURNEY_PROFILES[environment_id]

func crop_rect() -> Rect2:
 return crop_override if crop_override.size.x>0 and crop_override.size.y>0 else profile().crop

func actor_tint() -> Color:
 return journey_lighting.get("actor",profile().actor)

func apply_journey_lighting(settings: Dictionary) -> void:
 journey_lighting = settings.duplicate()
 source.modulate = settings.get("scenery",Color.WHITE)
 if is_instance_valid(fireflies): fireflies.night_weight = settings.get("night",0.0)

func _ready() -> void:
 texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 rebuild()

func rebuild() -> void:
 for child in get_children():
  remove_child(child)
  child.queue_free()
 fireflies = null
 var data := profile()
 var crop := crop_rect()
 clip = Control.new()
 clip.name = "BattlefieldCrop"
 clip.size = FIELD_SIZE
 clip.clip_contents = true
 clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(clip)
 source = Node2D.new()
 source.name = "NativeScenery"
 source.z_index = 0
 source.scale = FIELD_SIZE/crop.size
 source.position = -crop.position*source.scale
 clip.add_child(source)
 var plate := Sprite2D.new()
 plate.name = "BasePainting"
 plate.texture = load(data.plate if data.plate.begins_with("res://") else ROOT+data.plate)
 plate.centered = false
 plate.scale = (Vector2(1672,941) if environment_id=="ivykeep" else Vector2(3072,1728))/plate.texture.get_size()
 source.add_child(plate)
 detail = null
 if not data.panels.is_empty():
  detail = Detail.new()
  detail.name = "NativeDetailPanels"
  detail.panel_root = ROOT+data.panels
  source.add_child(detail)
 var grade := ColorRect.new()
 grade.size = FIELD_SIZE
 grade.color = data.shade
 grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
 clip.add_child(grade)
 if environment_id in ["forest","briarwood","ivykeep"]:
  fireflies = Fireflies.new()
  fireflies.name = "ForestFireflies"
  fireflies.z_index = 2
  fireflies.amount = 36
  fireflies.area = Rect2(80,190,1760,600)
  fireflies.insect_size = Vector2(5,9)
  fireflies.night_weight = .8
  fireflies.ground_glow = .18
  clip.add_child(fireflies)
  fireflies.glow_batch.z_index = -1
 queue_redraw()

func source_point(at: Vector2) -> Vector2:
 return at/source.scale+crop_rect().position

func native_magnification() -> float:
 if not is_instance_valid(detail) or detail.get_child_count()==0: return INF
 var panel: Sprite2D = detail.get_child(0)
 var effective := panel.scale*source.scale*(4.0/3.0)
 return maxf(effective.x,effective.y)

func _draw() -> void:
 draw_rect(Rect2(Vector2.ZERO,Vector2(1920,1080)),profile().base)
