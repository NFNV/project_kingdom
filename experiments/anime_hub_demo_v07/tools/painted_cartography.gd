extends RefCounted
## Painted geography is static; navigation markers retain live world coordinates.
const ROOT := "res://experiments/anime_hub_demo_v07/assets/cartography_v02/"
static var pages: Dictionary={}
static var sheets: Dictionary={}
static var regions: Dictionary={}

static func catalogue() -> Dictionary:
	if pages.is_empty():
		pages=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"pages.json"))
	return pages

static func sheet(id: String) -> Texture2D:
	if not sheets.has(id): sheets[id]=load(ROOT+id)
	return sheets[id]

static func page(zone: String) -> Dictionary:
	if regions.has(zone): return regions[zone]
	var data: Dictionary=catalogue().get(zone,{})
	if data.is_empty(): return {}
	var texture: Texture2D=sheet(data.sheet)
	var grid: Array=data.cell
	var dimensions := texture.get_size()/Vector2(grid[2],grid[3])
	var art := AtlasTexture.new()
	art.atlas=texture
	art.region=Rect2(Vector2(grid[0],grid[1])*dimensions,dimensions)
	art.filter_clip=true
	var b: Array=data.bounds
	regions[zone]={"texture":art,"bounds":Rect2(b[0],b[1],b[2],b[3])}
	return regions[zone]

static func draw_area(canvas: CanvasItem, zone: String, rect: Rect2, fill_window := false) -> Transform2D:
	var data := page(zone)
	if data.is_empty(): return Transform2D.IDENTITY
	var bounds: Rect2=data.bounds
	var scale := rect.size/bounds.size if fill_window else Vector2.ONE*minf(rect.size.x/bounds.size.x,rect.size.y/bounds.size.y)
	var origin := rect.get_center()-bounds.get_center()*scale
	canvas.draw_texture_rect(data.texture,Rect2(origin+bounds.position*scale,bounds.size*scale),false)
	return Transform2D(0,scale,0,origin)
