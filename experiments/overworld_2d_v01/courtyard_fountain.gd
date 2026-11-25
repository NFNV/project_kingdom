extends RefCounted
## Water motion registered to the existing fountain cutout's source pixels.
const CROP := Vector2(242,62)
const SIZE := Vector2(1051,886)
const STREAMS := [
	[Vector2(642,278),Vector2(618,305),Vector2(608,430),Vector2(598,546)],
	[Vector2(903,278),Vector2(927,310),Vector2(937,440),Vector2(941,549)],
	[Vector2(695,353),Vector2(693,378),Vector2(694,413),Vector2(695,438)],
	[Vector2(850,354),Vector2(849,378),Vector2(850,411),Vector2(850,437)]
]
static func draw(canvas: CanvasItem, art: Transform2D, dimensions: Vector2, foot: Vector2, time: float, tint: Color, opacity: float) -> void:
	var ratio := dimensions/SIZE
	var water := Color(.88,.98,1.0,.65)*tint
	water.a = opacity*.65
	canvas.draw_set_transform_matrix(art)
	for index in STREAMS.size():
		var jet: Array = STREAMS[index]
		for streak in 6:
			var t := fposmod(time*.8+streak/6.0+index*.17,1.0)
			var points := PackedVector2Array()
			for step in 5:
				var along := minf(1.0,t+step*.014)
				var p: Vector2 = jet[0].bezier_interpolate(jet[1],jet[2],jet[3],along)
				points.append((p-CROP)*ratio-foot)
			if t<.96: canvas.draw_polyline(points,water,2.0*ratio.x,true)
		for ring in 2:
			var t := fposmod(time*.65+ring*.5+index*.2,1.0)
			var at: Vector2 = (jet[3]-CROP)*ratio-foot
			var ripple := PackedVector2Array()
			for i in 25:
				var angle := i*TAU/24.0
				ripple.append(at+Vector2(cos(angle),sin(angle)*.3)*(8+26*t)*ratio)
			var color := water
			color.a *= (1.0-t)*.65
			canvas.draw_polyline(ripple,color,1.6*ratio.x,true)
	canvas.draw_set_transform(Vector2.ZERO)
