extends Node2D
## Matches the satchel drawing to measured animated paws and a neck attachment.
const Catalog := preload("res://experiments/anime_hub_demo_v07/assets/equipment_families_v01/equipment_catalog.gd")
const Piece := preload("res://experiments/anime_hub_demo_v07/assets/equipment_families_v01/equipment_piece.gd")
const GRIPS := "res://experiments/anime_hub_demo_v07/assets/motion/equipment_grips.json"
static var grips := {}
var motion: AnimatedSprite2D
var state: Node
var weapon_id := ""
var charm_id := ""
var draw_weapon := true
var height := 200.0
var weapon: Node2D
var charm: Node2D
var paw: Node2D

func _ready() -> void:
	if grips.is_empty(): grips=JSON.parse_string(FileAccess.get_file_as_string(GRIPS)).directions
	weapon=Piece.new()
	add_child(weapon)
	charm=Piece.new()
	add_child(charm)
	paw=Paw.new()
	add_child(paw)

func hand() -> Vector2:
	if motion.is_dog(): return motion.dog_anchor("weapon")
	var frame: AtlasTexture=motion.sprite_frames.get_frame_texture(motion.animation,motion.frame)
	var source: Dictionary=grips[motion.facing_direction][motion.state][motion.frame].weapon
	return motion.transform*(Vector2(source.point[0],source.point[1])+frame.margin.position+motion.offset)

func _process(_delta: float) -> void: sync()

func sync() -> void:
	if not is_instance_valid(motion) or not is_instance_valid(weapon): return
	height=motion.display_height
	if is_instance_valid(state):
		weapon_id=state.equipped_id("weapon")
		charm_id=state.equipped_id("charm")
	weapon.asset=Catalog.find(weapon_id) if weapon_id.begins_with("family_") else null
	charm.asset=Catalog.find(charm_id) if charm_id.begins_with("family_") else null
	var front: bool=motion.facing_direction not in ["n","ne","nw"]
	weapon.visible=draw_weapon and weapon.asset!=null and motion.visible
	charm.visible=charm.asset!=null and front and motion.visible
	weapon.position=hand()
	var staff: bool=weapon.asset!=null and weapon.asset.category=="staff"
	weapon.length_override=height*(.52 if staff else .45)
	weapon.rotation=(.20 if staff else .80)*(1 if weapon.position.x>=motion.position.x else -1)
	weapon.z_index=1 if front else -1
	charm.position=motion.position+Vector2(0,-height*.56)
	charm.length_override=height*.10
	paw.visible=weapon.visible and front and not motion.is_dog()
	paw.motion=motion
	paw.grip=weapon.position
	paw.material=motion.material
	paw.z_index=2
	paw.queue_redraw()

class Paw extends Node2D:
	var motion: AnimatedSprite2D
	var grip := Vector2.ZERO
	func _draw() -> void:
		if not visible or not is_instance_valid(motion): return
		var image: AtlasTexture=motion.sprite_frames.get_frame_texture(motion.animation,motion.frame)
		var point: Vector2=motion.transform.affine_inverse()*grip-image.margin.position-motion.offset
		var radius := Vector2(9,9)
		draw_set_transform_matrix(motion.transform)
		draw_texture_rect_region(image.atlas,Rect2(point-radius+image.margin.position+motion.offset,radius*2),Rect2(image.region.position+point-radius,radius*2))
		draw_set_transform_matrix(Transform2D.IDENTITY)
