extends RefCounted
## Live-battle adapter for the reusable painted catalogue. Rules own impact time.
const Catalog := preload("res://experiments/turn_based_lab_v01/assets/combat_effects_kit_v01/effect_catalog.gd")
const ALIASES := {
	"blast":"moonfire", "wind":"wind_burst", "dart":"moon_dart",
	"heal":"mend", "revive":"mend", "guard":"ward", "charge":"rally",
	"dart_hit":"impact_spark", "stone_sweep":"slash", "stone_guard":"granite_guard",
	"stone_dust":"stone_hit"
}
const EXTENTS := {
	"revive":Vector2(360,440), "charge":Vector2(260,330),
	"dart_hit":Vector2(190,160), "stone_sweep":Vector2(760,300),
	"stone_dust":Vector2(280,140)
}

static func asset_for(kind: String) -> Resource:
	return Catalog.find(ALIASES.get(kind,kind))

static func prepare() -> void:
	Catalog.all()

static func draw(canvas: CanvasItem, kind: String, elapsed: float, duration: float, mode: String, center: Vector2, size_factor: float, destination: Vector2) -> void:
	var asset := asset_for(kind)
	if asset==null: return
	var total: float = asset.lifetime()
	var extent: Vector2 = EXTENTS.get(kind,asset.extent)*size_factor
	var age := elapsed
	var tint := Color.WHITE
	var rotation := 0.0
	var t := clampf(elapsed/maxf(.001,duration),0,1)
	if mode=="gather":
		# Preview the opening painted cels while the actor winds up. This clock
		# cannot spend MP or resolve damage, even if a visual loops or freezes.
		age = lerpf(.04,total*.43,t)
		extent*=.30 if kind=="stone_quake" else .52
		tint.a = smoothstep(0,.2,t)*.85
	elif mode=="travel":
		center = destination*t
		age = lerpf(.06,total*.72,t)
		if asset.asset_id=="moonfire":
			center.y-=sin(t*PI)*75
			extent = Vector2(100,100)*size_factor
		else:
			rotation = destination.angle()
			extent = Vector2(160,95)*size_factor if asset.asset_id=="moon_dart" else extent*.6
	elif kind in ["stone_quake","stone_sweep"]:
		extent*=lerpf(.88,1.12,clampf(elapsed/total,0,1))
	if kind=="revive": tint = Color(1,.92,.69,tint.a)
	elif kind=="stone_dust": tint.a*=.58
	canvas.draw_set_transform(center,rotation)
	asset.draw(canvas,age,false,extent,tint)
	canvas.draw_set_transform(Vector2.ZERO)
