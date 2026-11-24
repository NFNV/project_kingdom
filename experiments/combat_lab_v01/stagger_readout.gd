extends RefCounted
## Ivory pressure track beneath health; brass marks an active stagger opening.
const IVORY := Color("f2ebd7")
const GOLD := Color("e4bd77")

static func fraction(value: float, maximum: float) -> float:
	return clampf(value/maxf(.001,maximum),0,1)

static func draw_on(canvas: CanvasItem, rect: Rect2, value: float, maximum: float, broken := false) -> void:
	canvas.draw_rect(Rect2(rect.position+Vector2(0,1),rect.size),Color(0,.025,.02,.6))
	canvas.draw_rect(rect,Color("8f8b70"))
	var inner := rect.grow(-.5)
	canvas.draw_rect(inner,Color("22382f"))
	var width := inner.size.x*fraction(value,maximum)
	if width>0:
		canvas.draw_rect(Rect2(inner.position,Vector2(width,inner.size.y)),GOLD if broken else IVORY)
