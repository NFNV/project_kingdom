extends Node2D
const ROOT := "res://experiments/anime_hub_demo_v07/assets/dungeon_dressing_v01/"
const Catalog := preload(ROOT+"dungeon_catalog.gd")
const Prop := preload(ROOT+"dungeon_prop.gd")
var entries: Array[Resource]=[]
var doors: Array[Node2D]=[]
var player: CharacterBody2D

func prop(id: String, at: Vector2, height: float) -> Node2D:
	var node := Node2D.new()
	node.set_script(Prop)
	node.asset=Catalog.find(id)
	node.position=at
	node.height_override=height
	$Examples.add_child(node)
	return node

func _ready() -> void:
	get_window().size=Vector2i(1280,720)
	get_window().content_scale_size=Vector2i(2560,1440)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	entries=Catalog.all()
	prop("column_intact",Vector2(140,1300),215)
	prop("arch_round",Vector2(390,1300),240)
	doors.append(prop("door_oak",Vector2(390,1300),169))
	prop("column_broken",Vector2(670,1300),113)
	prop("rubble_small",Vector2(235,1335),60)
	prop("banner_castle",Vector2(720,1180),148)
	prop("tomb_sarcophagus",Vector2(1040,1300),130)
	prop("tomb_slab",Vector2(1320,1330),80)
	prop("column_broken",Vector2(1510,1270),135)
	prop("rubble_large",Vector2(1480,1345),70)
	prop("candles_cluster",Vector2(1190,1275),70)
	prop("banner_tattered",Vector2(1280,1180),150)
	prop("arch_rooted",Vector2(2000,1300),240)
	doors.append(prop("door_iron",Vector2(2000,1300),168))
	prop("roots_wall",Vector2(2330,1285),230)
	prop("roots_floor",Vector2(2190,1340),60)
	prop("candle_stand",Vector2(1810,1310),130)
	prop("candles_cluster",Vector2(2140,1305),60)
	player=CharacterBody2D.new()
	player.name="PlayerMarker"
	player.position=Vector2(390,1370)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius=8
	shape.shape=circle
	player.add_child(shape)
	$Examples.add_child(player)
	for node in $Examples.get_children():
		if node!=player: node.occlusion_target=player
	if "--capture" in OS.get_cmdline_user_args(): capture.call_deferred()

func _physics_process(_delta: float) -> void:
	if not player: return
	var direction := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	player.velocity=direction.normalized()*280
	player.move_and_slide()
	player.position=player.position.clamp(Vector2(52,1050),Vector2(2500,1395))
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_SPACE:
		for door in doors: door.door_open=not door.door_open
		queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink := Color("dcd7c5")
	draw_rect(Rect2(0,0,2560,1440),Color("242d3a"))
	draw_string(font,Vector2(38,50),"Dungeon dressing",HORIZONTAL_ALIGNMENT_LEFT,-1,34,ink)
	draw_string(font,Vector2(40,84),"16 painted pieces for Lower Passages, Undercroft and Root Chapel",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color("b7baaf"))
	for i in entries.size():
		var data: Resource=entries[i]
		var card := Rect2(32+(i%4)*632,106+floori(i/4.0)*205,608,190)
		draw_rect(card,Color("414953"))
		var source: Vector2=Vector2(data.source_rect.size)
		var fit := minf(555/source.x,142/source.y)
		var size := source*fit
		draw_texture_rect_region(data.texture,Rect2(card.position+Vector2(304-size.x*.5,6+(142-size.y)*.5),size),Rect2(data.source_rect))
		draw_string(font,card.position+Vector2(8,176),data.display_name,HORIZONTAL_ALIGNMENT_CENTER,592,21,ink)
	draw_string(font,Vector2(40,966),"Assembly playground",HORIZONTAL_ALIGNMENT_LEFT,-1,28,ink)
	var themes := [["Lower Passages",Color("4a505a")],["Undercroft",Color("4c4b54")],["Root Chapel",Color("424f49")]]
	for i in themes.size():
		var panel := Rect2(32+i*840,985,816,416)
		draw_rect(panel,themes[i][1])
		for x in range(int(panel.position.x),int(panel.end.x),68): draw_line(Vector2(x,1100),Vector2(x,1400),Color(0,0,0,.07),1)
		for y in range(1100,1400,52): draw_line(Vector2(panel.position.x,y),Vector2(panel.end.x,y),Color(0,0,0,.07),1)
		draw_string(font,panel.position+Vector2(16,32),themes[i][0],HORIZONTAL_ALIGNMENT_LEFT,-1,24,ink)
	if player:
		draw_circle(player.position,10,Color("30332e"))
		draw_circle(player.position-Vector2(0,2),7,Color("eecb7d"))
	draw_string(font,Vector2(40,1430),"WASD: move gold marker   Space: open / close doors   |   Arch centers and floor roots are passable",HORIZONTAL_ALIGNMENT_LEFT,-1,21,ink)

func capture() -> void:
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/kingdom_dungeon_dressing_closed.png")
	for door in doors: door.door_open=true
	queue_redraw()
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/kingdom_dungeon_dressing_open.png")
	get_tree().quit()
