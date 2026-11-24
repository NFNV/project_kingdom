extends Node2D
## Reusable presentation only: its caller supplies a clock and direction.
## Every sheet is a 2 x 2 grid; cells can be rectangular (the dart is wide).
const SHEETS := {
	"dart":preload("res://experiments/combat_lab_v01/assets/spells/moon_dart_sheet.png"),
	"wind":preload("res://experiments/combat_lab_v01/assets/spells/wind_burst_sheet.png"),
	"blast":preload("res://experiments/combat_lab_v01/assets/spells/moonfire_sheet.png")
}
static var cached_frames: Dictionary = {}
var kind := "dart"
var drawing: Sprite2D
var frame_index := 0
var elapsed := 0.0
var cell_size := Vector2.ZERO

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sheet: Texture2D = SHEETS[kind]
	cell_size = sheet.get_size()/2.0
	if not cached_frames.has(kind):
		var frames: Array[AtlasTexture] = []
		for index in 4:
			var texture := AtlasTexture.new()
			texture.atlas = sheet
			texture.region = Rect2(Vector2(index%2,index/2)*cell_size,cell_size)
			texture.filter_clip = true
			frames.append(texture)
		cached_frames[kind] = frames
	drawing = Sprite2D.new()
	drawing.centered = false
	add_child(drawing)
	present(0,Vector2.RIGHT)

func present(time: float, heading: Vector2) -> void:
	if not is_instance_valid(drawing): return
	elapsed = maxf(0,time)
	frame_index = int(elapsed*14)%4 if kind=="dart" else mini(3,int(elapsed/.5*4))
	drawing.texture = cached_frames[kind][frame_index]
	modulate = Color.WHITE
	if kind=="dart":
		rotation = atan2(heading.y*.65,heading.x)
		position = Vector2(0,-32)
		drawing.scale = Vector2.ONE*94.0/cell_size.x
		drawing.offset = Vector2(-cell_size.x*.85,-cell_size.y*.5)
	elif kind=="wind":
		var travel := 22.0+70.0*smoothstep(0,.35,elapsed)
		var origin := Vector2(heading.x,heading.y*.65)*travel+Vector2(0,-24)
		transform = Transform2D(Vector2(heading.x,heading.y*.65),Vector2(-heading.y,heading.x*.65),origin)
		drawing.scale = Vector2.ONE*300.0/cell_size.x
		drawing.offset = -cell_size*.5
		modulate.a = 1.0-smoothstep(.28,.50,elapsed)
	else:
		position = Vector2(0,-8)
		drawing.scale = Vector2.ONE*300.0/cell_size.x
		drawing.offset = Vector2(-cell_size.x*.5,-cell_size.y*.67)
		modulate.a = 1.0-smoothstep(.28,.50,elapsed)
