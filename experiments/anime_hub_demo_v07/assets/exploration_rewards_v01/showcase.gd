extends Node2D
const ROOT := "res://experiments/anime_hub_demo_v07/assets/exploration_rewards_v01/"
const Catalog := preload(ROOT+"reward_catalog.gd")
const Prop := preload(ROOT+"reward_prop.gd")
const EXAMPLES := ["herb_moonleaf","ore_iron","loot_leather","relic_moon","switch_rest","container_locked"]
var entries: Array[Resource]=[]
var examples: Array[Node2D]=[]
var initial: Array[Dictionary]=[]
var player: CharacterBody2D
var message := "Try gathering, activating the lever, or unlocking the coffer."

func _ready() -> void:
	get_window().size=Vector2i(1280,720)
	get_window().content_scale_size=Vector2i(2560,1440)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	entries=Catalog.all()
	for i in EXAMPLES.size():
		var node := Node2D.new()
		node.set_script(Prop)
		node.asset=Catalog.find(EXAMPLES[i])
		node.position=Vector2(215+i*425,1280)
		node.width_override=[115,145,100,96,116,145][i]
		node.locked=i==5
		$Examples.add_child(node)
		examples.append(node)
		initial.append(node.snapshot_state())
	player=CharacterBody2D.new()
	player.position=Vector2(215,1360)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius=8
	shape.shape=circle
	player.add_child(shape)
	$Examples.add_child(player)
	if "--capture" in OS.get_cmdline_user_args(): capture.call_deferred()

func nearest() -> int:
	var best := -1
	var distance := 145.0
	for i in examples.size():
		var d: float=player.position.distance_to(examples[i].position)
		if d<distance:
			distance=d
			best=i
	return best

func use_example(index: int) -> void:
	if index<0:
		message="Move closer to a prop, or click it."
		return
	var result: String=examples[index].interact()
	message=examples[index].asset.display_name+" · "+{"locked":"Locked — press U nearby to unlock.","opened":"Opened once; the empty painting remains.","collected":"Collected once; the ground is clear.","activated":"Lever activated.","deactivated":"Lever reset.","spent":"Already collected or opened."}.get(result,result)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var at := get_local_mouse_position()
		if at.y>1010 and at.y<1370:
			var index := clampi(floori(at.x/425),0,5)
			player.position=examples[index].position+Vector2(0,80)
			use_example(index)
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode==KEY_E: use_example(nearest())
	elif event.keycode==KEY_U:
		var index := nearest()
		if index>=0 and examples[index].unlock(): message="Unlocked. Interact again to open."
		else: message="There is no locked prop within reach."
	elif event.keycode==KEY_R:
		for i in examples.size(): examples[i].restore_state(initial[i])
		message="Preview reset."
	queue_redraw()

func _physics_process(_delta: float) -> void:
	if not player: return
	var direction := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	player.velocity=direction.normalized()*350
	player.move_and_slide()
	player.position=player.position.clamp(Vector2(40,1060),Vector2(2520,1380))
	queue_redraw()

func status(node: Node2D) -> String:
	if node.claimed: return "Collected"
	if node.opened: return "Opened / empty"
	if node.locked: return "Locked"
	if node.activated: return "Active"
	return "Ready"

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink := Color("e6ddc6")
	draw_rect(Rect2(0,0,2560,1440),Color("293932"))
	draw_string(font,Vector2(40,52),"Exploration rewards",HORIZONTAL_ALIGNMENT_LEFT,-1,35,ink)
	draw_string(font,Vector2(42,87),"12 painted pieces · herbs, ore, loot, relics, switches and locked containers",HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("c0c4af"))
	for i in entries.size():
		var data: Resource=entries[i]
		var card := Rect2(32+(i%4)*632,110+floori(i/4.0)*265,608,248)
		draw_rect(card,Color("4a5547"))
		var source: Vector2=Vector2(data.source_rect.size)
		var fit := minf(550/source.x,193/source.y)
		var size := source*fit
		draw_texture_rect_region(data.texture,Rect2(card.position+Vector2(304-size.x*.5,8+(193-size.y)*.5),size),Rect2(data.source_rect))
		draw_string(font,card.position+Vector2(8,231),data.display_name,HORIZONTAL_ALIGNMENT_CENTER,592,22,ink)
	draw_string(font,Vector2(40,960),"Interaction playground",HORIZONTAL_ALIGNMENT_LEFT,-1,28,ink)
	draw_string(font,Vector2(40,998),message,HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("d9c796"))
	var names := ["Herbs","Ore","Loot","Relics","Switch","Locked container"]
	for i in 6:
		var panel := Rect2(24+i*425,1020,404,368)
		draw_rect(panel,Color("61705a") if i<2 else Color("535e54"))
		draw_string(font,panel.position+Vector2(8,33),names[i],HORIZONTAL_ALIGNMENT_CENTER,388,23,ink)
		if examples.size()==6:
			draw_string(font,Vector2(panel.position.x+8,1337),status(examples[i]),HORIZONTAL_ALIGNMENT_CENTER,388,22,Color("f1ddb0"))
	if player:
		draw_circle(player.position,11,Color("303d30"))
		draw_circle(player.position-Vector2(0,2),8,Color("f0cc7e"))
	draw_string(font,Vector2(40,1423),"Click a prop, or WASD + E to interact   ·   U: unlock nearby   ·   R: reset preview",HORIZONTAL_ALIGNMENT_LEFT,-1,22,ink)

func capture() -> void:
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/kingdom_rewards_ready.png")
	for i in 4: examples[i].interact()
	examples[4].interact()
	examples[5].unlock()
	examples[5].interact()
	message="Collected resources, activated lever, unlocked and opened coffer."
	queue_redraw()
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/kingdom_rewards_used.png")
	get_tree().quit()
