@tool
extends Resource
## Shared atlas and presentation clock. No damage or status rules live here.
@export var asset_id := ""
@export var display_name := ""
@export_enum("slash", "impact", "elemental", "healing", "buff", "status") var category := "impact"
@export var texture: Texture2D
@export var grid := Vector2i(2,2)
@export var frame_durations := PackedFloat32Array([.09,.12,.13,.16])
@export var extent := Vector2(280,280)
@export var pivot := Vector2(.5,.5)
@export var motion := Vector2.ZERO
@export var loop := false
@export var contact_frame := 1
@export var fade_in := .04
@export var fade_out := .12
@export var crossfade := .035

func lifetime() -> float:
	var value := 0.0
	for span in frame_durations: value+=span
	return value

func contact_time() -> float:
	if contact_frame<0 or contact_frame>=frame_durations.size(): return -1
	var value := 0.0
	for i in contact_frame: value+=frame_durations[i]
	return value

func frame_rect(index: int) -> Rect2:
	var cell: Vector2=texture.get_size()/Vector2(grid)
	return Rect2(Vector2(index%grid.x,index/grid.x)*cell,cell)

func sample(seconds: float, wrapping := false) -> Dictionary:
	var total := lifetime()
	if total<=0 or frame_durations.is_empty(): return {}
	var age := fposmod(maxf(0,seconds),total) if wrapping else clampf(seconds,0,total)
	var remaining := minf(age,total-.000001)
	for index in frame_durations.size():
		var span: float=frame_durations[index]
		if remaining<span or index==frame_durations.size()-1:
			var next: int=(index+1)%frame_durations.size() if wrapping else mini(index+1,frame_durations.size()-1)
			var blend := smoothstep(maxf(0,span-crossfade),span,remaining) if crossfade>0 and next!=index else 0.0
			var alpha := 1.0
			if not wrapping:
				if fade_in>0: alpha*=smoothstep(0,fade_in,age)
				if fade_out>0: alpha*=1-smoothstep(maxf(0,total-fade_out),total,age)
				if age>=total: alpha=0
			return {"frame":index,"next":next,"blend":blend,"alpha":alpha,"progress":age/total}
		remaining-=span
	return {}

func draw(canvas: CanvasItem, seconds: float, wrapping := false, size_override := Vector2.ZERO, ink := Color.WHITE) -> void:
	if not texture: return
	var state := sample(seconds,wrapping)
	if state.is_empty(): return
	var size: Vector2=extent if size_override==Vector2.ZERO else size_override
	var drift: Vector2=motion*float(state.progress)*(size.y/extent.y)
	var rect := Rect2(-pivot*size+drift,size)
	canvas.draw_texture_rect_region(texture,rect,frame_rect(state.frame),Color(ink,float(state.alpha)*(1-float(state.blend))*ink.a),false,true)
	if state.blend>0:
		canvas.draw_texture_rect_region(texture,rect,frame_rect(state.next),Color(ink,float(state.alpha)*float(state.blend)*ink.a),false,true)
