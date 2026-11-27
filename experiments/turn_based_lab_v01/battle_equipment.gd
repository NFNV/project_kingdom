extends Node2D
## Battle-only equipment adapter, using the original registered paws and artwork.
const Sword := preload("res://experiments/anime_hub_demo_v07/tools/cat_sword.gd")
const GRIPS := "res://experiments/anime_hub_demo_v07/assets/motion/equipment_grips.json"
static var grips := {}
var figure: Node2D
var sword: Node2D
var shield: Sprite2D
var paw: Node2D
var weapon_hand := Vector2.ZERO
var shield_hand := Vector2.ZERO
var shield_anchor := Vector2.ZERO
var shield_grip := Vector2.ZERO
var shield_view := ""
func _ready() -> void:
 if grips.is_empty(): grips = JSON.parse_string(FileAccess.get_file_as_string(GRIPS)).directions
 sword = Sword.new()
 sword.near_hand = false
 add_child(sword)
 shield = Sprite2D.new()
 shield.centered = false
 add_child(shield)
 paw = Paw.new()
 add_child(paw)
 paw.hide()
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
 visible = figure.battle_ready and figure.motion.visible and figure.member.hp>0
 if not visible: return
 var sprite: AnimatedSprite2D = figure.motion
 var facing: String = sprite.facing_direction
 weapon_hand = hand("weapon")
 shield_hand = hand("shield")
 var factor: float = figure.height/73.0*.82
 # Lift the tip away from the body and muzzle; the grip itself stays fixed.
 sword.rotation = (.78 if weapon_hand.x>=0 else -.78)+sin(figure.elapsed*1.6)*.018
 sword.scale = Vector2.ONE*factor
 sword.position = weapon_hand-Vector2(0,-2).rotated(sword.rotation)*factor
 sword.visible = figure.member.get("weapon","travel_sword")!=""
 var front: bool = facing not in ["n","nw"] if sprite.is_dog() else facing in ["e","se","s","ne"] and measured("weapon")
 sword.z_index = 1 if front else -1
 var id: String = figure.member.get("shield","trail_shield")
 shield.visible = id!=""
 if shield.visible:
  var view := id+("_back" if facing in ["n","ne","nw"] else "")
  if view!=shield_view:
   shield.texture = load("res://experiments/anime_hub_demo_v07/assets/items/"+view+".svg")
   shield_view = view
  var height: float = figure.height*.31
  var quarter: bool = facing in ["ne","nw","se","sw"]
  var rear_quarter: bool = facing in ["ne","nw"]
  var width := .24 if facing in ["e","w"] else (.48 if quarter else .72)
  var side := -1.0 if facing in ["ne","e","se"] else 1.0
  shield_anchor = shield_hand
  if sprite.is_dog() and rear_quarter:
   # These cels hide the offhand. Its catalog point lies under the backpack,
   # so use the arm silhouette and keep the shield behind the visible body.
   shield_anchor.x = side*figure.height*.23
   shield_anchor.y-=figure.height*.025
  shield.flip_h = facing in ["nw","w","sw"]
  var back: bool = facing in ["n","ne","nw"]
  shield_grip = Vector2(103,127) if back else Vector2(128,128)
  if shield.flip_h: shield_grip.x = 256-shield_grip.x
  shield.offset = -shield_grip
  shield.scale = Vector2(width,1)*height/256.0
  shield.position = shield_anchor
  shield.rotation = -side*(.16 if quarter else .06)+sin(figure.elapsed*1.6+.6)*.018
  shield.skew = side*.12 if quarter else 0.0
  shield.z_index = -1 if facing in ["n","ne"] or not measured("shield") else 1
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
