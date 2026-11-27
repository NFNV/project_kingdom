extends RefCounted
## Original painted glyphs composed at runtime: every amount stays dynamic.
const ROOT := "res://experiments/turn_based_lab_v01/assets/numbers/"
static var glyphs := {}
static var source: Texture2D

static func prepare() -> void:
 if not glyphs.is_empty(): return
 var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"regions.json"))
 var image := Image.load_from_file(ProjectSettings.globalize_path(ROOT+catalog.asset))
 image.generate_mipmaps()
 source = ImageTexture.create_from_image(image)
 for style in catalog.glyphs:
  glyphs[style] = {}
  for character in catalog.glyphs[style]:
   var region: Array = catalog.glyphs[style][character]
   var texture := AtlasTexture.new()
   texture.atlas = source
   texture.region = Rect2(region[0],region[1],region[2],region[3])
   texture.filter_clip = true
   glyphs[style][character] = texture

static func layout(value: String, style: String, cap_height := 46.0) -> Array:
 prepare()
 var result: Array = []
 var pen := 0.0
 for character in value:
  if not glyphs[style].has(character): continue
  var texture: Texture2D = glyphs[style][character]
  var height := cap_height*(.68 if character=="+" else (.17 if character in ["−","-"] else 1.0))
  var size := texture.get_size()*height/texture.get_height()
  result.append({"texture":texture,"character":character,"rect":Rect2(Vector2(pen,-(cap_height+height)*.5),size)})
  pen+=size.x+2.0
 var width := maxf(0,pen-2)
 for glyph in result: glyph.rect.position.x-=width*.5
 return result

static func draw(canvas: CanvasItem, value: String, style: String, center: Vector2, elapsed: float, alpha: float) -> void:
 var numeric := value.get_slice(" ",0).replace("-","−")
 var pieces := layout(numeric,style)
 for i in pieces.size():
  var glyph: Dictionary = pieces[i]
  var age := maxf(0,elapsed-i*.018)
  var pop := lerpf(.72,1.12,smoothstep(0,.075,age))-smoothstep(.075,.19,age)*.12
  var rect: Rect2 = glyph.rect
  rect = Rect2(center+rect.get_center()-rect.size*pop*.5,rect.size*pop)
  canvas.draw_texture_rect(glyph.texture,rect,false,Color(1,1,1,alpha))
 if value.ends_with(" MP"):
  var edge: float = pieces[-1].rect.end.x if not pieces.is_empty() else 0.0
  canvas.draw_string_outline(ThemeDB.fallback_font,center+Vector2(edge+7,-9),"MP",HORIZONTAL_ALIGNMENT_LEFT,-1,18,4,Color("243624",alpha))
  canvas.draw_string(ThemeDB.fallback_font,center+Vector2(edge+7,-9),"MP",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("d5edbd",alpha))
