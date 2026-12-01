extends Node2D
## Fit the broader painted attack bodies to the walking character's build.
## The head stays at its registered size. A short neck band joins it to the
## fitted torso, limbs and boots without cutting or replacing the paintings.
const DogArt := preload("res://experiments/anime_hub_demo_v07/tools/dog_art.gd")
const Grounding := preload("res://experiments/turn_based_lab_v01/grounding.gd")
const BODY_FIT := {"se":[.93,.96,.88],"ne":[.85,.84,.85]}
const ROWS := 32
static var meshes := {}
var art: Polygon2D
var entry := {}
var mirror := false
var fit := 1.0
var factor := 1.0
var key := ""

func _ready() -> void:
	art = Polygon2D.new()
	add_child(art)

static func fitted(point: Vector2, source: Dictionary, amount: float) -> Vector2:
	var neck: float = source.head[1]+source.head[3]
	# Preserve the complete face and ears; ease into the smaller body below them.
	var blend := smoothstep(neck,neck+36,point.y)
	var pivot := Vector2(source.anchor[0],neck)
	return pivot+(point-pivot)*lerpf(1,amount,blend)

func point(source_point: Vector2) -> Vector2:
	var local := fitted(source_point,entry,fit)-fitted(DogArt.vector(entry.anchor),entry,fit)
	if mirror: local.x = -local.x
	return local

func sync(sprite: Sprite2D, direction: String, index: int, profile := false) -> void:
	entry = DogArt.cel("combat",direction,index)
	mirror = sprite.flip_h
	factor = sprite.scale.x
	fit = BODY_FIT["ne" if direction in ["ne","nw"] else "se"][index]
	# A sideways walking silhouette is slimmer than the diagonal attack art.
	# Account for that view change as well as the original pose's heavier build.
	if profile: fit*=.94
	scale = sprite.scale
	art.material = sprite.material
	# Keep the original Sprite2D as source registration, never as a second body.
	sprite.self_modulate.a = 0
	var next := direction+"/"+str(index)+"/"+str(profile)
	if next==key: return
	key = next
	if not meshes.has(key):
		var vertices := PackedVector2Array()
		var uv := PackedVector2Array()
		var faces: Array[PackedInt32Array] = []
		for row in ROWS+1:
			for column in 2:
				var source := Vector2(entry.region[2]*column,float(entry.region[3])*row/ROWS)
				vertices.append(point(source))
				uv.append(source+Vector2(entry.region[0],entry.region[1]))
		for row in ROWS:
			var at := row*2
			faces.append(PackedInt32Array([at,at+1,at+2]))
			faces.append(PackedInt32Array([at+1,at+3,at+2]))
		meshes[key] = {"vertices":vertices,"uv":uv,"faces":faces}
	var data: Dictionary = meshes[key]
	art.texture = (entry.texture as AtlasTexture).atlas
	art.polygon = data.vertices
	art.uv = data.uv
	art.polygons = data.faces

func contacts(height: float) -> Array:
	if entry.is_empty(): return []
	var atlas: AtlasTexture = entry.texture
	var result: Array = []
	for foot in Grounding.soles(atlas.atlas,atlas.region,DogArt.vector(entry.anchor),height/factor,true):
		result.append({"point":transform*point(foot.point),"width":foot.width*factor*fit})
	return result
