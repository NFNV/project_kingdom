extends Node2D
const ROOT := "res://experiments/turn_based_lab_v01/assets/combat_effects_kit_v01/"
const Catalog := preload(ROOT+"effect_catalog.gd")
const Player := preload(ROOT+"effect_player.gd")
const EnemyArt := preload("res://experiments/anime_hub_demo_v07/assets/moonlight_guard/enemy_art.gd")
var entries: Array[Resource]=[]
var effects: Array[Node2D]=[]
var targets: Array[Node2D]=[]
var clock := .18
var speed := 1.0
var paused := false
var selected := 3
var catalogue_pose := false

func _ready() -> void:
	get_window().size=Vector2i(1280,720)
	get_window().content_scale_size=Vector2i(2560,1440)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	entries=Catalog.all()
	for i in 2:
		var target := EnemyArt.new()
		target.archetype="ashen_vanguard" if i==0 else "blackthorn_captain"
		target.facing="sw"
		target.display_height=190 if i==0 else 275
		target.position=Vector2(1510+i*660,1370)
		add_child(target)
		targets.append(target)
	choose(selected)
	if "--capture" in OS.get_cmdline_user_args(): capture.call_deferred()

func choose(index: int) -> void:
	selected=index
	for effect in effects:
		remove_child(effect)
		effect.queue_free()
	effects.clear()
	var data: Resource=entries[index]
	for i in 2:
		var effect := Node2D.new()
		effect.set_script(Player)
		effect.asset=data
		effect.auto_free=false
		effect.loop_mode=2
		effect.playback_speed=speed
		effect.paused=paused
		effect.follow_target=targets[i]
		var fit: float=minf(340/data.extent.x,240/data.extent.y)
		if data.category=="status": fit=.5
		effect.extent_override=data.extent*fit*(1.4 if i==1 else 1.0)
		effect.anchor_offset=Vector2(0,-targets[i].display_height-30 if data.category=="status" else -targets[i].display_height*.52)
		add_child(effect)
		effect.seek(.18)
		effects.append(effect)
	queue_redraw()

func _process(delta: float) -> void:
	if not paused: clock+=delta*speed
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var at := get_local_mouse_position()-Vector2(32,106)
		if at.x>=0 and at.y>=0 and at.y<868:
			var column := floori(at.x/504)
			var row := floori(at.y/217)
			if column<5 and row<4: choose(row*5+column)
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode==KEY_SPACE:
		paused=not paused
		for effect in effects: effect.paused=paused
	elif event.keycode in [KEY_1,KEY_2,KEY_3]:
		speed={KEY_1:.5,KEY_2:1.0,KEY_3:2.0}[event.keycode]
		for effect in effects: effect.playback_speed=speed
	elif event.keycode==KEY_R:
		clock=0
		for effect in effects: effect.play()
	elif event.keycode==KEY_H:
		for effect in effects: effect.hold(.2)
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink := Color("e9dfc5")
	draw_rect(Rect2(0,0,2560,1440),Color("26323e"))
	draw_string(font,Vector2(38,48),"Painted combat effects",HORIZONTAL_ALIGNMENT_LEFT,-1,34,ink)
	draw_string(font,Vector2(40,82),"20 reusable animations · 8 new sheets + 12 existing paintings · shared clocks and target anchors",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color("b8c0bc"))
	for i in entries.size():
		var data: Resource=entries[i]
		var origin := Vector2(32+(i%5)*504,106+floori(i/5.0)*217)
		draw_rect(Rect2(origin,Vector2(480,202)),Color("44515b"))
		if i==selected: draw_rect(Rect2(origin,Vector2(480,202)),Color("d5b875"),false,3)
		var fit: float=minf(430/data.extent.x,146/data.extent.y)
		draw_set_transform(origin+Vector2(240,85))
		var time: float=data.frame_durations[0]+data.frame_durations[1]*.35 if catalogue_pose else clock+i*.039
		data.draw(self,time,true,data.extent*fit)
		draw_set_transform(Vector2.ZERO)
		draw_string(font,origin+Vector2(8,185),data.display_name,HORIZONTAL_ALIGNMENT_CENTER,464,20,ink)
	draw_rect(Rect2(32,1000,2496,398),Color("3a484f"))
	draw_string(font,Vector2(54,1042),"Target preview",HORIZONTAL_ALIGNMENT_LEFT,-1,27,ink)
	if not entries.is_empty():
		draw_string(font,Vector2(54,1090),entries[selected].display_name,HORIZONTAL_ALIGNMENT_LEFT,-1,29,Color("ead094"))
	draw_string(font,Vector2(54,1130),str(speed)+"x   "+("Paused" if paused else "Playing"),HORIZONTAL_ALIGNMENT_LEFT,-1,23,ink)
	draw_string(font,Vector2(54,1180),"Click an effect above to compare normal and boss scale.",HORIZONTAL_ALIGNMENT_LEFT,-1,21,ink)
	draw_string(font,Vector2(54,1220),"Status symbols loop above the target's head.",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color("bdc5bf"))
	for i in 2:
		draw_set_transform(Vector2(1510+i*660,1370),0,Vector2(1,.25))
		draw_circle(Vector2.ZERO,60 if i==0 else 90,Color(0,0,0,.18))
		draw_set_transform(Vector2.ZERO)
		draw_string(font,Vector2(1310+i*660,1030),"Normal target" if i==0 else "Larger target",HORIZONTAL_ALIGNMENT_CENTER,400,21,ink)
	draw_string(font,Vector2(40,1430),"Click: select   Space: pause   1 / 2 / 3: 0.5x / 1x / 2x   H: impact hold   R: replay",HORIZONTAL_ALIGNMENT_LEFT,-1,21,ink)

func capture() -> void:
	catalogue_pose=true
	paused=true
	clock=.18
	for effect in effects:
		effect.paused=true
		effect.seek(.18)
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/kingdom_combat_effects_preview.png")
	choose(Catalog.IDS.find("poison_status"))
	for effect in effects: effect.seek(.2)
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/kingdom_combat_status_preview.png")
	get_tree().quit()
