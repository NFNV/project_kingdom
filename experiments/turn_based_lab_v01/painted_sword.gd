extends Node2D
## The inventory texture, registered at the centre of its painted leather grip.
## Canonical grip (0,-2) and tip (0,-42) preserve all existing paw attachments.
const Art := preload("res://experiments/anime_hub_demo_v07/tools/equipment_art.gd")
const REGISTRATION := {
 "travel_sword": {"grip":Vector2(960,285),"tip":Vector2(90,1156)},
 "tempered_sword": {"grip":Vector2(1000,265),"tip":Vector2(100,1190)}
}
var weapon_id := ""
var texture: Texture2D
var artwork_transform := Transform2D.IDENTITY
var is_staff := false

func equip(id: String) -> void:
 if weapon_id==id: return
 weapon_id = id
 is_staff = false
 var family: Resource = Art.Families.find(id) if id.begins_with("family_") else null
 if family!=null and family.category in ["sword","staff"]:
  is_staff = family.category=="staff"
  texture = Art.icon(id)
  artwork_transform = family.equipped_transform(50 if is_staff else 40)
  artwork_transform.origin+=Vector2(0,-2)
  queue_redraw()
  return
 texture = Art.icon(id) if REGISTRATION.has(id) else null
 if texture!=null:
  var registration: Dictionary = REGISTRATION[id]
  var source_scale := texture.get_size()/1254.0
  var grip: Vector2 = registration.grip*source_scale
  var tip: Vector2 = registration.tip*source_scale
  var axis := tip-grip
  artwork_transform = Transform2D(-PI/2-axis.angle(),Vector2.ONE*40/axis.length(),0,Vector2.ZERO)
  artwork_transform.origin = Vector2(0,-2)-artwork_transform.basis_xform(grip)
 queue_redraw()

func _draw() -> void:
 if texture==null: return
 draw_set_transform_matrix(artwork_transform)
 draw_texture(texture,Vector2.ZERO)
 draw_set_transform_matrix(Transform2D.IDENTITY)
