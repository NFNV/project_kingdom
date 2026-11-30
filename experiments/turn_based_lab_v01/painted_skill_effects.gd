extends RefCounted
## Painted cels only; callers retain damage, timing, pause and feedback ownership.
const ROOT := "res://experiments/turn_based_lab_v01/assets/skill_effects_v01/"
const ASSETS := {
 "heal":"mend", "revive":"mend", "mana":"mana", "rally":"rally",
 "armour_break":"armour_break", "guard":"ward", "charge":"rally",
 "slash":"slash", "dart_hit":"slash", "stone_sweep":"slash",
 "stone_quake":"stone_quake", "stone_guard":"granite_guard",
 "stone_hit":"stone_hit", "stone_dust":"stone_hit"
}
const EXTENTS := {
 "heal":Vector2(280,340), "revive":Vector2(360,440), "mana":Vector2(260,340),
 "rally":Vector2(300,350), "armour_break":Vector2(290,290), "guard":Vector2(290,330),
 "charge":Vector2(260,330), "slash":Vector2(270,210), "dart_hit":Vector2(190,160),
 "stone_sweep":Vector2(760,300), "stone_quake":Vector2(1400,900),
 "stone_guard":Vector2(370,430), "stone_hit":Vector2(230,210), "stone_dust":Vector2(280,140)
}
static var textures := {}

static func prepare() -> void:
 for kind in ASSETS: texture(kind)

static func texture(kind: String) -> Texture2D:
 var id: String = ASSETS[kind]
 if not textures.has(id): textures[id] = load(ROOT+id+"_sheet.png")
 return textures[id]

static func draw(canvas: CanvasItem, kind: String, elapsed: float, duration: float, mode: String, center: Vector2, size_factor: float) -> void:
 var sheet := texture(kind)
 if sheet==null: return
 var time := clampf(elapsed/(duration if mode=="gather" else minf(duration,.65)),0,1)
 var extent: Vector2 = EXTENTS[kind]*size_factor
 var frame_clock := minf(3.999,time*4)
 var alpha := 1.0-smoothstep(.72,1,time)
 if mode=="gather":
  frame_clock = time*1.45
  extent*=.30 if kind=="stone_quake" else .58
  alpha = smoothstep(0,.22,time)*.85
 elif kind in ["heal","revive","mana","rally"]:
  center.y-=smoothstep(0,1,time)*20
 elif kind in ["stone_quake","stone_sweep"]:
  extent*=lerpf(.88,1.12,time)
 var tint := Color.WHITE
 if kind=="revive": tint = Color(1,.92,.69)
 elif kind=="dart_hit": tint = Color(.68,.88,1)
 elif kind=="stone_dust": alpha*=.58
 var index := mini(3,int(frame_clock))
 var blend := smoothstep(.62,1,fposmod(frame_clock,1)) if index<3 else 0.0
 cel(canvas,sheet,index,Rect2(center-extent*.5,extent),Color(tint,alpha*(1-blend)))
 if blend>0: cel(canvas,sheet,index+1,Rect2(center-extent*.5,extent),Color(tint,alpha*blend))

static func cel(canvas: CanvasItem, sheet: Texture2D, index: int, rect: Rect2, tint: Color) -> void:
 var cell := sheet.get_size()/2.0
 var region := Rect2(Vector2(index%2,index/2)*cell,cell)
 canvas.draw_texture_rect_region(sheet,rect,region,tint,false,true)
