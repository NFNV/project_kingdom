extends Node2D
const ROOT := "res://experiments/overworld_2d_v01/art/boundary_kit_v01/"
const Catalog := preload(ROOT+"boundary_catalog.gd")
const Piece := preload(ROOT+"boundary_piece.gd")
const Run := preload(ROOT+"boundary_run.gd")
var entries: Array[Resource]=[]
var gate: Node2D
var walker: CharacterBody2D

func piece(id: String, at: Vector2, span: float) -> Node2D:
	var node := Node2D.new()
	node.set_script(Piece)
	node.asset=Catalog.find(id)
	node.position=at
	node.end_point=Vector2(span,0)
	add_child(node)
	return node

func run_line(id: String, post: String, at: Vector2, points: PackedVector2Array) -> void:
	var node := Node2D.new()
	node.set_script(Run)
	node.panel=Catalog.find(id)
	node.support=Catalog.find(post) if post!="" else null
	node.points=points
	node.position=at
	add_child(node)

func _ready() -> void:
	get_window().size=Vector2i(1920,1080)
	get_window().content_scale_size=Vector2i(1920,1080)
	entries=Catalog.all()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	run_line("timber_panel","timber_post",Vector2(72,890),PackedVector2Array([Vector2.ZERO,Vector2(160,0)]))
	gate=piece("timber_gate_closed",Vector2(232,890),160)
	run_line("timber_panel","timber_post",Vector2(392,890),PackedVector2Array([Vector2.ZERO,Vector2(160,0)]))
	# Post at each side of the gate is supplied by the neighboring run.
	run_line("hedge_panel","",Vector2(680,890),PackedVector2Array([Vector2.ZERO,Vector2(150,-18)]))
	piece("hedge_gap",Vector2(830,872),180)
	piece("hedge_end",Vector2(1010,872),75)
	run_line("stone_panel","stone_pillar",Vector2(1270,890),PackedVector2Array([Vector2.ZERO,Vector2(170,0)]))
	piece("stone_broken",Vector2(1440,890),180)
	piece("stone_end",Vector2(1620,890),80)
	walker=CharacterBody2D.new()
	walker.position=Vector2(310,980)
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius=8
	collision.shape=circle
	walker.add_child(collision)
	add_child(walker)
	if "--capture" in OS.get_cmdline_user_args(): capture.call_deferred()

func _physics_process(_delta: float) -> void:
	if not walker: return
	var direction := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	walker.velocity=direction.normalized()*220
	walker.move_and_slide()
	walker.position=walker.position.clamp(Vector2(30,748),Vector2(1890,1030))
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE,KEY_G]:
		gate.gate_open=not gate.gate_open
		queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink := Color("354c3b")
	draw_rect(Rect2(0,0,1920,1080),Color("e9dfc4"))
	draw_string(font,Vector2(40,53),"Modular boundaries",HORIZONTAL_ALIGNMENT_LEFT,-1,35,ink)
	draw_string(font,Vector2(42,88),"12 painted pieces  /  shared supports  /  working gate and collision gaps",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color("706b53"))
	for i in entries.size():
		var data: Resource=entries[i]
		var card := Rect2(32+(i%4)*472,112+floori(i/4.0)*187,452,174)
		draw_rect(card,Color("d9ccab"))
		var source: Vector2=Vector2(data.source_rect.size)
		var fit := minf(404/source.x,125/source.y)
		var size := source*fit
		draw_texture_rect_region(data.texture,Rect2(card.position+Vector2(226-size.x*.5,7+(125-size.y)*.5),size),Rect2(data.source_rect))
		draw_string(font,card.position+Vector2(8,159),data.display_name,HORIZONTAL_ALIGNMENT_CENTER,436,20,ink)
	draw_rect(Rect2(32,724,1856,311),Color("809663"))
	draw_string(font,Vector2(50,713),"Assembly playground",HORIZONTAL_ALIGNMENT_LEFT,-1,25,ink)
	for item in [["Timber + gate",72],["Hedge + break",680],["Stone + ruin",1270]]:
		draw_string(font,Vector2(item[1],765),item[0],HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color("f4efd7"))
	if walker:
		draw_circle(walker.position,11,Color("4e5034"))
		draw_circle(walker.position-Vector2(0,2),8,Color("f2d17d"))
	draw_string(font,Vector2(45,1063),"WASD: move the gold marker   Space / G: "+("close" if gate and gate.gate_open else "open")+" the gate   |   Broken centers are passable",HORIZONTAL_ALIGNMENT_LEFT,-1,21,ink)

func capture() -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/kingdom_boundaries_closed.png")
	gate.gate_open=true
	queue_redraw()
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/kingdom_boundaries_open.png")
	get_tree().quit()
