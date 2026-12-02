extends Node2D
## Battle-only equipment adapter, using the original registered paws and artwork.
const Sword := preload("res://experiments/turn_based_lab_v01/painted_sword.gd")
const FamilyPiece := preload("res://experiments/anime_hub_demo_v07/assets/equipment_families_v01/equipment_piece.gd")
const GRIPS := "res://experiments/anime_hub_demo_v07/assets/motion/equipment_grips.json"
static var grips := {}
var figure: Node2D
var sword: Node2D
var paw: Node2D
var weapon_hand := Vector2.ZERO
var charm: Node2D
func _ready() -> void:
 if grips.is_empty(): grips = JSON.parse_string(FileAccess.get_file_as_string(GRIPS)).directions
 sword = Sword.new()
 add_child(sword)
 paw = Paw.new()
 add_child(paw)
 paw.hide()
 charm = FamilyPiece.new()
 add_child(charm)
func hand(slot: String) -> Vector2:
 var sprite: AnimatedSprite2D = figure.motion
 if sprite.is_dog(): return sprite.dog_anchor(slot)
 var texture: AtlasTexture = sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame)
 var data: Dictionary = grips[sprite.facing_direction][sprite.state][sprite.frame][slot]
 return sprite.transform*(Vector2(data.point[0],data.point[1])+texture.margin.position+sprite.offset)
func measured(slot: String) -> bool:
 var sprite: AnimatedSprite2D = figure.motion
 if sprite.is_dog():
  if slot=="shield": return sprite.facing_direction not in ["n","ne","nw","e","w"]
  return sprite.facing_direction not in ["n","ne","e"]
 return grips[sprite.facing_direction][sprite.state][sprite.frame][slot].measured
func sync() -> void:
 visible = figure.battle_ready and figure.member.hp>0
 if not visible: return
 var sprite: AnimatedSprite2D = figure.motion
 var facing: String = figure.combat.current_direction if figure.combat.visible else sprite.facing_direction
 var charm_id: String = figure.member.get("charm","")
 charm.asset = Sword.Art.Families.find(charm_id) if charm_id.begins_with("family_") else null
 charm.visible = charm.asset!=null and facing not in ["n","ne","nw"]
 charm.position = Vector2(0,-figure.height*.56)
 charm.length_override = figure.height*.10
 charm.z_index = 3
 if not sprite.visible:
  sword.hide()
  paw.hide()
  return
 weapon_hand = hand("weapon")
 var factor: float = figure.height/73.0*.82
 # Lift the tip away from the body and muzzle; the grip itself stays fixed.
 sword.equip(figure.member.get("weapon","travel_sword"))
 var tilt := .20 if sword.is_staff else .78
 sword.rotation = (tilt if weapon_hand.x>=0 else -tilt)+sin(figure.elapsed*1.6)*.018
 sword.scale = Vector2.ONE*factor
 sword.position = weapon_hand-Vector2(0,-2).rotated(sword.rotation)*factor
 sword.visible = sword.texture!=null
 var front: bool = facing not in ["n","nw"] if sprite.is_dog() else facing in ["e","se","s","ne"] and measured("weapon")
 sword.z_index = 1 if front else -1
 paw.visible = sword.visible and front and not sprite.is_dog() and measured("weapon")
 paw.motion = sprite
 paw.grip = weapon_hand
 paw.material = sprite.material
 paw.z_index = 2
 paw.queue_redraw()

class Paw extends Node2D:
 var motion: AnimatedSprite2D
 var grip := Vector2.ZERO
 func _draw() -> void:
  if not visible or not is_instance_valid(motion): return
  var texture: AtlasTexture = motion.sprite_frames.get_frame_texture(motion.animation,motion.frame)
  var point := motion.transform.affine_inverse()*grip-texture.margin.position-motion.offset
  var radius := Vector2(9,9)
  draw_set_transform_matrix(motion.transform)
  draw_texture_rect_region(texture.atlas,Rect2(point-radius+texture.margin.position+motion.offset,radius*2),Rect2(texture.region.position+point-radius,radius*2))
  draw_set_transform_matrix(Transform2D.IDENTITY)
