extends Control
## Shared parchment surround; map ink is clipped independently of its lettering.
const UI := preload("res://experiments/anime_hub_demo_v07/tools/rpg_ui.gd")
const PLAYER_ARROW := preload("res://experiments/anime_hub_demo_v07/assets/cartography_v02/player_arrow_round.tres")
const PAPER := preload("res://experiments/anime_hub_demo_v07/assets/cartography_v02/minimap_round_frame.png")
const WINDOW_MASK := preload("res://experiments/anime_hub_demo_v07/assets/cartography_v02/rounded_window.gdshader")
const INK := Color("3b503e")
const GOLD := Color("a1814b")
const VIEW := Rect2(18,54,208,130)
const WINDOW_RADIUS := 24.0
const CARD_RADIUS := 32.0
var title := "The Greenshire"
var caption := "Open atlas"
var ink: Node2D
var viewport: Control
var map_surface: SubViewport
var painting: TextureRect
var open_map: Callable
var paint_map: Callable

func _ready() -> void:
	size=Vector2(244,228)
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	tooltip_text="Open the atlas (M)"
	viewport=Control.new()
	viewport.position=VIEW.position
	viewport.size=VIEW.size
	viewport.clip_contents=true
	viewport.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(viewport)
	map_surface=SubViewport.new()
	map_surface.size=Vector2i(VIEW.size)*2
	map_surface.transparent_bg=true
	map_surface.disable_3d=true
	map_surface.gui_disable_input=true
	map_surface.world_2d=World2D.new()
	map_surface.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	map_surface.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	viewport.add_child(map_surface)
	ink=Node2D.new()
	ink.scale=Vector2.ONE*2
	map_surface.add_child(ink)
	painting=TextureRect.new()
	painting.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	painting.texture=map_surface.get_texture()
	painting.size=VIEW.size
	painting.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var mask := ShaderMaterial.new()
	mask.shader=WINDOW_MASK
	mask.set_shader_parameter("extent",VIEW.size)
	mask.set_shader_parameter("corner_radius",WINDOW_RADIUS)
	painting.material=mask
	viewport.add_child(painting)
	ink.draw.connect(func():
		if paint_map.is_valid(): paint_map.call(ink,Rect2(Vector2.ZERO,VIEW.size)))

static func card_contains(point: Vector2, dimensions: Vector2) -> bool:
	var q := (point-dimensions*.5).abs()-(dimensions*.5-Vector2.ONE*CARD_RADIUS)
	return Vector2(maxf(q.x,0),maxf(q.y,0)).length()+minf(maxf(q.x,q.y),0)<=CARD_RADIUS

func _has_point(point: Vector2) -> bool:
	return card_contains(point,size)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		if open_map.is_valid(): open_map.call()

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()
		ink.queue_redraw()

func _draw() -> void:
	draw_texture_rect(PAPER,Rect2(Vector2(1,3),size),false,Color(.09,.13,.08,.45))
	draw_texture_rect(PAPER,Rect2(Vector2.ZERO,size),false)
	var font := ThemeDB.fallback_font
	var heading := UI.heading_font()
	draw_string(font,Vector2(23,20),"TRAVELLER'S ATLAS",HORIZONTAL_ALIGNMENT_LEFT,170,9,Color("896b40"))
	var title_size := 17 if heading.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x<181 else 14
	draw_string(heading,Vector2(23,40),title,HORIZONTAL_ALIGNMENT_LEFT,182,title_size,INK)
	compass(self,Vector2(218,28))
	player_marker(self,Vector2(22,200),3.3,Vector2.UP)
	draw_string(font,Vector2(30,204),"You",HORIZONTAL_ALIGNMENT_LEFT,-1,10,INK)
	objective(self,Vector2(77,200),4)
	draw_string(font,Vector2(85,204),"Quest",HORIZONTAL_ALIGNMENT_LEFT,-1,10,INK)
	symbol(self,Vector2(140,200),"gate",4)
	draw_string(font,Vector2(148,204),"Passage",HORIZONTAL_ALIGNMENT_LEFT,-1,10,INK)
	draw_style_box(key_style(),Rect2(16,211,18,13))
	draw_string(font,Vector2(20,221),"M",HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("f8eac8"))
	draw_string(font,Vector2(41,221),caption,HORIZONTAL_ALIGNMENT_LEFT,185,10,INK)

static func key_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color=INK
	style.set_corner_radius_all(2)
	return style

static func compass(canvas: CanvasItem, at: Vector2) -> void:
	canvas.draw_circle(at,9,Color("f5e6c2"))
	canvas.draw_arc(at,9,0,TAU,24,GOLD,.8,true)
	canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-8),at+Vector2(3,4),at,at+Vector2(-3,4)]),INK)
	canvas.draw_line(at+Vector2(-6,0),at+Vector2(6,0),GOLD,.7,true)
	canvas.draw_string(ThemeDB.fallback_font,at+Vector2(-3,-11),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,8,INK)

static func player_marker(canvas: CanvasItem, at: Vector2, radius: float, heading: Vector2) -> void:
	var direction := heading.normalized() if heading.length_squared()>.01 else Vector2.UP
	var height := maxf(10,radius*3.3)
	var dimensions := Vector2(PLAYER_ARROW.get_width()*height/PLAYER_ARROW.get_height(),height)
	# Source painting points north; rotate its silhouette without a backing disk.
	canvas.draw_set_transform(at,direction.angle()+PI*.5)
	canvas.draw_texture_rect(PLAYER_ARROW,Rect2(-dimensions*.5,dimensions),false)
	canvas.draw_set_transform(Vector2.ZERO)

static func objective(canvas: CanvasItem, at: Vector2, radius := 6.0) -> void:
	canvas.draw_line(at+Vector2(0,radius),at+Vector2(0,radius+4),INK,1.2,true)
	canvas.draw_circle(at,radius+1.2,Color("fff3d1"),true,-1,true)
	canvas.draw_circle(at,radius,Color("ad7435"),true,-1,true)
	canvas.draw_circle(at,radius-1.2,Color("efc56d"),true,-1,true)
	canvas.draw_line(at-Vector2(0,radius*.5),at+Vector2(0,radius*.1),INK,1.3,true)
	canvas.draw_circle(at+Vector2(0,radius*.5),.8,INK,true,-1,true)

static func clamp_to_window(point: Vector2, rect: Rect2, padding: float) -> Vector2:
	var safe := rect.grow(-padding)
	var radius := maxf(0,WINDOW_RADIUS-padding)
	var core := safe.grow(-radius)
	var anchor := point.clamp(core.position,core.end)
	var delta := point-anchor
	return anchor+delta.normalized()*radius if delta.length()>radius else point

static func objective_in_view(canvas: CanvasItem, at: Vector2, rect: Rect2) -> void:
	var pin := clamp_to_window(at,rect,10)
	if not pin.is_equal_approx(at):
		var direction := (at-pin).normalized()
		canvas.draw_line(pin,pin+direction*8,INK,1.8,true)
		canvas.draw_line(pin+direction*8,pin+direction*4+direction.orthogonal()*3,INK,1.2,true)
		canvas.draw_line(pin+direction*8,pin+direction*4-direction.orthogonal()*3,INK,1.2,true)
	objective(canvas,pin)

static func symbol(canvas: CanvasItem, at: Vector2, kind: String, radius := 5.0) -> void:
	canvas.draw_circle(at,radius+2,Color("f4e6c3"),true,-1,true)
	var r := radius
	if kind=="tree":
		canvas.draw_line(at+Vector2(0,-r),at+Vector2(0,r),INK,1.4,true)
		canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-r),at+Vector2(r*.85,r*.5),at+Vector2(-r*.85,r*.5)]),Color("72825b"))
	elif kind=="gate" or kind=="ruin":
		canvas.draw_polyline(PackedVector2Array([at+Vector2(-r,r),at+Vector2(-r,-r*.6),at+Vector2(0,-r),at+Vector2(r,-r*.6),at+Vector2(r,r)]),INK,1.6,true)
		canvas.draw_line(at+Vector2(-r*.35,r),at+Vector2(-r*.35,0),INK,1.2,true)
		canvas.draw_line(at+Vector2(r*.35,r),at+Vector2(r*.35,0),INK,1.2,true)
	elif kind=="water":
		for y in [-2,2]: canvas.draw_polyline(PackedVector2Array([at+Vector2(-r,y),at+Vector2(-r*.3,y-1),at+Vector2(r*.3,y+1),at+Vector2(r,y)]),Color("568e90"),1.5,true)
	else:
		canvas.draw_rect(Rect2(at+Vector2(-r*.7,0),Vector2(r*1.4,r)),Color("b48a58"))
		canvas.draw_polyline(PackedVector2Array([at+Vector2(-r,-.5),at+Vector2(0,-r),at+Vector2(r,-.5)]),INK,1.5,true)
		canvas.draw_line(at+Vector2(0,r*.4),at+Vector2(0,r),INK,1.2,true)
