@tool
extends Resource
## One cached texture for both inventory and equipped views. Anchors are
## authored in original PNG pixels; cropping never changes registration.
@export var asset_id := ""
@export var display_name := ""
@export var family_id := ""
@export_enum("sword", "staff", "charm") var category := "sword"
@export var texture: Texture2D
@export var source_rect := Rect2i()
@export var mount_pixel := Vector2.ZERO
@export var axis_pixel := Vector2.ZERO
@export var display_length := 100.0
var cached_icon: AtlasTexture

func icon() -> Texture2D:
	if texture==null: return null
	if cached_icon==null or cached_icon.atlas!=texture or cached_icon.region!=Rect2(source_rect):
		cached_icon = AtlasTexture.new()
		cached_icon.atlas = texture
		cached_icon.region = Rect2(source_rect)
		cached_icon.filter_clip = true
	return cached_icon

func equipped_transform(length_override := 0.0) -> Transform2D:
	var axis := axis_pixel-mount_pixel
	if axis.length()<.001: return Transform2D.IDENTITY
	var length := length_override if length_override>0 else display_length
	var direction := PI/2 if category=="charm" else -PI/2
	var result := Transform2D(direction-axis.angle(),Vector2.ONE*length/axis.length(),0,Vector2.ZERO)
	result.origin = -result.basis_xform(mount_pixel-Vector2(source_rect.position))
	return result
