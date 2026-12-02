@tool
extends Node2D
signal contact
signal finished
@export var asset: Resource:
	set(value):
		asset=value
		queue_redraw()
@export var autoplay := true
@export var auto_free := true
@export_enum("Asset default:0", "Once:1", "Loop:2") var loop_mode := 0
@export_range(0,4,.05) var playback_speed := 1.0
@export var paused := false
@export var extent_override := Vector2.ZERO
@export var anchor_offset := Vector2.ZERO
@export var tint := Color.WHITE
@export var follow_target: Node2D
@export_range(0,1,.01) var editor_progress := .35:
	set(value):
		editor_progress=value
		queue_redraw()
var elapsed := 0.0
var freeze_left := 0.0
var playing := false
var contact_sent := false

func looping() -> bool:
	return loop_mode==2 or (loop_mode==0 and asset!=null and asset.loop)

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not Engine.is_editor_hint() and autoplay: play()

func play() -> void:
	show()
	elapsed=0
	freeze_left=0
	contact_sent=false
	playing=true
	queue_redraw()

func stop() -> void:
	hide()
	playing=false
	elapsed=0
	freeze_left=0
	queue_redraw()

func hold(seconds: float) -> void: freeze_left=maxf(freeze_left,maxf(0,seconds))

func seek(seconds: float) -> void:
	if not asset or not is_finite(seconds): return
	var total: float=asset.lifetime()
	if total<=0: return
	show()
	elapsed=fposmod(maxf(0,seconds),total) if looping() else clampf(seconds,0,total)
	contact_sent=asset.contact_time()>=0 and elapsed>=asset.contact_time()
	queue_redraw()

func _process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	if is_instance_valid(follow_target): global_position=follow_target.global_position
	if not playing or paused or not asset: return
	var step := maxf(0,delta)*maxf(0,playback_speed)
	var frozen := minf(step,freeze_left)
	freeze_left-=frozen
	elapsed+=step-frozen
	var marker: float=asset.contact_time()
	if not contact_sent and marker>=0 and elapsed>=marker:
		contact_sent=true
		contact.emit()
	var total: float=asset.lifetime()
	if elapsed>=total and total>0:
		if looping():
			elapsed=fposmod(elapsed,total)
			contact_sent=marker>=0 and elapsed>=marker
		else:
			elapsed=total
			playing=false
			finished.emit()
			if auto_free: queue_free()
	queue_redraw()

func _draw() -> void:
	if not asset: return
	var time: float=asset.lifetime()*editor_progress if Engine.is_editor_hint() else elapsed
	draw_set_transform(anchor_offset)
	asset.draw(self,time,looping(),extent_override,tint)
