extends Node2D
const Catalog := preload("res://experiments/anime_hub_demo_v07/assets/equipment_families_v01/equipment_catalog.gd")
const Piece := preload("res://experiments/anime_hub_demo_v07/assets/equipment_families_v01/equipment_piece.gd")
const Motion := preload("res://experiments/anime_hub_demo_v07/tools/motion_sprite.gd")
const Look := preload("res://experiments/anime_hub_demo_v07/tools/hero_look.gd")
const Paw := preload("res://experiments/turn_based_lab_v01/battle_equipment.gd").Paw
const FAMILY_NAMES := ["Greenwood","Hearthsteel","Moonroot","Tideglass"]
const FAMILY_NOTES := ["Oak · brass · moss leather","Steel · copper · oxblood","Ivory roots · silver · moonstone","Driftwood · bronze · sea glass"]
const INK := Color("392e22")
var entries: Array[Resource]=[]
var selected := 0
var previews: Array[Node2D]=[]
var paused := false
var time := 0.0

func _ready() -> void:
 get_window().size=Vector2i(1440,810)
 get_window().content_scale_size=Vector2i(1920,1080)
 get_window().title="Project Kingdom — Painted equipment families"
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 entries=Catalog.all()
 for i in 2:
  var actor := PreviewActor.new()
  actor.species="cat" if i==0 else "dog"
  actor.position=Vector2(1430+i*285,800)
  add_child(actor)
  previews.append(actor)
 select_item(0)
 if "--capture" in OS.get_cmdline_user_args(): capture.call_deferred()

func card(index: int) -> Rect2:
 return Rect2(28+(index/3)*300,165+(index%3)*266,282,248)

func select_item(index: int) -> void:
 selected=posmod(index,entries.size())
 var item: Resource=entries[selected]
 var category: String=item.category
 for i in previews.size():
  var chosen: String=category if category!="charm" else ("sword" if i==0 else "staff")
  previews[i].weapon.asset=Catalog.find("family_"+item.family_id+"_"+chosen)
  previews[i].weapon.length_override=126 if chosen=="sword" else 144
  previews[i].charm.asset=Catalog.find("family_"+item.family_id+"_charm")
  previews[i].charm.length_override=30
 queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  for i in entries.size():
   if card(i).has_point(get_local_mouse_position()): select_item(i)
 if event is InputEventKey and event.pressed and not event.echo:
  if event.keycode==KEY_RIGHT: select_item(selected+3)
  elif event.keycode==KEY_LEFT: select_item(selected-3)
  elif event.keycode==KEY_DOWN: select_item(selected+1)
  elif event.keycode==KEY_UP: select_item(selected-1)
  elif event.keycode==KEY_SPACE: paused=not paused

func _process(delta: float) -> void:
 if paused: return
 time+=delta
 for actor in previews: actor.animate(delta,time)

func label(at: Vector2, text: String, size: int, color := INK) -> void:
 draw_string(ThemeDB.fallback_font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _draw() -> void:
 draw_rect(Rect2(0,0,1920,1080),Color("243d35"))
 label(Vector2(32,55),"Equipment families",38,Color("f1dfb5"))
 label(Vector2(32,89),"12 original paintings · matching inventory and equipped drawings",21,Color("c5ccb3"))
 for family in 4:
  label(Vector2(40+family*300,133),FAMILY_NAMES[family],25,Color("f1dfb5"))
 for i in entries.size():
  var data: Resource=entries[i]
  var rect := card(i)
  draw_style_box(panel(i==selected),rect)
  var tex: Texture2D=data.icon()
  var fit := minf(230.0/tex.get_width(),165.0/tex.get_height())
  var size := tex.get_size()*fit
  draw_texture_rect(tex,Rect2(rect.position+Vector2((rect.size.x-size.x)*.5,18),size),false)
  label(rect.position+Vector2(16,216),data.display_name,20)
  if i==selected: label(rect.position+Vector2(252,216),"◆",16,Color("74613d"))
 draw_style_box(panel(false),Rect2(1240,112,650,916))
 var data: Resource=entries[selected] if not entries.is_empty() else null
 if data==null: return
 label(Vector2(1270,155),FAMILY_NAMES[selected/3]+" · equipped preview",25)
 label(Vector2(1270,187),FAMILY_NOTES[selected/3],19,Color("78684f"))
 label(Vector2(1270,228),"Same source artwork. Registered paw and neck mounts.",18)
 var icon: Texture2D=data.icon()
 var fit := minf(210.0/icon.get_width(),180.0/icon.get_height())
 var size := icon.get_size()*fit
 draw_texture_rect(icon,Rect2(Vector2(1550,355)-size*.5,size),false)
 label(Vector2(1455,480),data.display_name,21)
 for i in 2:
  foot_shadow(Vector2(1430+i*285,804),Vector2(78,17),Color("988b6c",.25))
  label(Vector2(1365+i*285,865),"Aster" if i==0 else "Bramble",23)
 label(Vector2(1270,935),"Click a card or use arrow keys to compare.",20)
 label(Vector2(1270,970),"Space pauses the idle preview.",19,Color("78684f"))
 label(Vector2(32,1048),"Art preview only · this scene does not alter your journey",19,Color("c5ccb3"))

func foot_shadow(center: Vector2, extent: Vector2, color: Color) -> void:
 draw_set_transform(center,0,extent)
 draw_circle(Vector2.ZERO,1,color,true,-1,true)
 draw_set_transform(Vector2.ZERO)

func panel(active: bool) -> StyleBoxFlat:
 var style := StyleBoxFlat.new()
 style.bg_color=Color("f0dfbb") if not active else Color("fff0cd")
 style.border_color=Color("bc9b58") if not active else Color("edc778")
 style.set_border_width_all(3 if not active else 5)
 style.set_corner_radius_all(15)
 return style

func capture() -> void:
 for i in 4:
  select_item(i*3)
  for frame in 12: await get_tree().process_frame
  queue_redraw()
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png("/tmp/kingdom_equipment_"+Catalog.FAMILIES[i]+".png")
 select_item(7)
 for frame in 12: await get_tree().process_frame
 queue_redraw()
 await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_png("/tmp/kingdom_equipment_staff.png")
 get_tree().quit()

class PreviewActor extends Node2D:
 var species := "cat"
 var sprite: AnimatedSprite2D
 var weapon: Node2D
 var charm: Node2D
 var paw: Node2D
 var grips: Dictionary
 func _ready() -> void:
  sprite=Motion.new()
  add_child(sprite)
  sprite.configure("cat",280)
  var look: Dictionary=Look.DEFAULT.duplicate()
  look.species=species
  sprite.set_appearance(look)
  sprite.heading_angle=PI/2
  sprite.tick(0,0,Vector2.DOWN)
  grips=JSON.parse_string(FileAccess.get_file_as_string("res://experiments/anime_hub_demo_v07/assets/motion/equipment_grips.json")).directions
  weapon=Piece.new()
  add_child(weapon)
  charm=Piece.new()
  add_child(charm)
  paw=Paw.new()
  add_child(paw)
 func hand() -> Vector2:
  if sprite.is_dog(): return sprite.dog_anchor("weapon")
  var frame: AtlasTexture=sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame)
  var at: Dictionary=grips[sprite.facing_direction][sprite.state][sprite.frame].weapon
  return sprite.transform*(Vector2(at.point[0],at.point[1])+frame.margin.position+sprite.offset)
 func animate(delta: float, clock: float) -> void:
  sprite.tick(delta,0,Vector2.DOWN)
  weapon.position=hand()
  var side := 1.0 if weapon.position.x>=0 else -1.0
  var is_staff: bool=weapon.asset!=null and weapon.asset.category=="staff"
  weapon.rotation=side*(.20 if is_staff else .8)+sin(clock*1.6)*.018
  charm.position=Vector2(0,-157+sin(clock*1.6)*.5)
  paw.motion=sprite
  paw.grip=hand()
  paw.material=sprite.material
  paw.visible=not sprite.is_dog()
  paw.queue_redraw()
