extends Node2D
## Presentation adapter for existing painted heroes and Moonlight Guard sprites.
const Motion := preload("res://experiments/anime_hub_demo_v07/tools/motion_sprite.gd")
const Combat := preload("res://experiments/anime_hub_demo_v07/tools/cat_combat.gd")
const EnemyArt := preload("res://experiments/anime_hub_demo_v07/assets/moonlight_guard/enemy_art.gd")
const DogArt := preload("res://experiments/anime_hub_demo_v07/tools/dog_art.gd")
const Look := preload("res://experiments/anime_hub_demo_v07/tools/hero_look.gd")
const Grounding := preload("res://experiments/turn_based_lab_v01/grounding.gd")
const Sword := preload("res://experiments/anime_hub_demo_v07/tools/cat_sword.gd")
var member: Dictionary
var body: Node2D
var motion: AnimatedSprite2D
var combat: Polygon2D
var blade: Node2D
var height := 200.0
var heading := Vector2(1,-1).normalized()
var home := Vector2.ZERO
var playback_speed := 1.0
var elapsed := 0.0
var action_time := 0.0
var action_duration := .60
var current_action := "idle"
var selected := false
var acting := false
var is_target := false
var reacting := 0.0
var ground_contacts: Array = []
var ground_center := Vector2.ZERO

func _ready() -> void:
 texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 body = Node2D.new()
 add_child(body)
 if member.side=="party":
  motion = Motion.new()
  body.add_child(motion)
  motion.configure("cat",height)
  var look := Look.DEFAULT.duplicate()
  look.species = member.art
  motion.set_appearance(look)
  motion.heading_angle = heading.angle()
  motion.tick(0,0,heading)
  combat = Combat.new()
  body.add_child(combat)
  combat.configure_reference(motion.metadata,height)
  combat.set_appearance(look)
  combat.hide()
  blade = Sword.new()
  blade.near_hand = false
  body.add_child(blade)
  blade.hide()
 else:
  var enemy := EnemyArt.new()
  enemy.archetype = member.art
  enemy.display_height = height
  enemy.facing = "se" if home.x<960 else "sw"
  body.add_child(enemy)
  body.set_meta("enemy_art",enemy)

static func portrait(species: String) -> Texture2D:
 var texture := AtlasTexture.new()
 if species=="dog":
  var entry := DogArt.cel("motion","se",0)
  var source: AtlasTexture = entry.texture
  texture.atlas = source.atlas
  texture.region = Rect2(source.region.position+Vector2(entry.head[0],entry.head[1]),Vector2(entry.head[2],entry.head[3]))
 else:
  var frames: SpriteFrames = load("res://experiments/anime_hub_demo_v07/assets/motion/cat_frames.tres")
  var source := frames.get_frame_texture("idle_s",0) as AtlasTexture
  texture.atlas = source.atlas
  texture.region = Rect2(source.region.position,Vector2(source.region.size.x,146))
 texture.filter_clip = true
 return texture

func begin(action: String) -> void:
 current_action = action
 action_time = 0
 acting = true
 if member.side=="enemy":
  var art: Node2D = body.get_meta("enemy_art")
  art.play_action("windup")

func rest() -> void:
 acting = false
 current_action = "idle"
 if member.side=="enemy": body.get_meta("enemy_art").play_action("idle")

func hurt() -> void:
 reacting = .4
 if member.side=="enemy": body.get_meta("enemy_art").play_action("hurt")

func _process(delta: float) -> void:
 delta*=playback_speed
 elapsed+=delta
 if acting: action_time+=delta
 reacting = maxf(0,reacting-delta)
 var fallen: bool = member.hp<=0
 position = home+heading*sin(minf(1.0,action_time/action_duration)*PI)*20 if acting else home
 if member.side=="enemy": body.get_meta("enemy_art").art.speed_scale = playback_speed
 body.modulate = Color("828a99") if fallen else (Color("ffc9ad") if reacting>0 else Color.WHITE)
 body.modulate.a = .22 if fallen else 1.0
 body.position.x = sin(reacting*75)*reacting*11 if reacting>0 else 0.0
 body.position.y = 0.0
 body.rotation = -.14 if fallen else 0.0
 if member.side=="party":
  var attacking := acting and current_action=="attack"
  motion.visible = not attacking
  combat.visible = attacking
  blade.visible = attacking and member.art=="dog"
  if attacking:
   combat.pose(heading,clampf(action_time/action_duration,0,1),false)
   if member.art=="dog":
    blade.position = combat.dog_grip
    blade.rotation = combat.dog_blade_angle
    blade.scale = Vector2.ONE*height/73.0*.82
  else: motion.tick(delta,0,heading)
 elif acting and action_time>.25:
  body.get_meta("enemy_art").play_action("strike" if current_action not in ["defend","charge"] else "idle")
 elif reacting<=0 and not acting:
  body.get_meta("enemy_art").play_action("idle")
 plant_feet()
 queue_redraw()

func pose_contacts() -> Array:
 if member.side=="party":
  if combat.visible:
   return Grounding.sprite_contacts(combat.dog_body,height,true) if member.art=="dog" else Grounding.combat_contacts(combat)
  return Grounding.sprite_contacts(motion,height,true)
 return Grounding.sprite_contacts(body.get_meta("enemy_art").art,height)

func plant_feet() -> void:
 var contacts := pose_contacts()
 if contacts.is_empty(): return
 var lowest := -INF
 body.position.y = 0
 for foot in contacts: lowest = maxf(lowest,(body.transform*foot.point).y)
 body.position.y = -lowest
 ground_contacts.clear()
 ground_center = Vector2.ZERO
 for foot in contacts:
  var point: Vector2 = body.transform*foot.point
  ground_contacts.append({"point":point,"width":foot.width})
  ground_center+=point
 ground_center/=ground_contacts.size()

func shadow(at: Vector2, radius: float, flatten: float, opacity: float) -> void:
 draw_set_transform(at,0,Vector2(1,flatten))
 # Concentric low-opacity ellipses give a soft edge without a new bitmap asset.
 for ring in 8:
  draw_circle(Vector2.ZERO,radius*(1.0-ring*.09),Color(.035,.045,.055,opacity),true,-1,true)
 draw_set_transform(Vector2.ZERO)

func _draw() -> void:
 var opacity := .45 if member.hp<=0 else 1.0
 shadow(ground_center+Vector2(0,1),height*.29,.27,.038*opacity)
 for foot in ground_contacts:
  shadow(foot.point+Vector2(0,.7),maxf(height*.045,foot.width*.58),.25,.105*opacity)
 if selected or is_target:
  draw_set_transform(ground_center,0,Vector2(1,.32))
  draw_arc(Vector2.ZERO,height*.38,0,TAU,64,Color("e7c984") if not is_target else Color("fff0b9"),4,true)
  draw_arc(Vector2.ZERO,height*.42,0,TAU,64,Color(.85,.73,.44,.32),1.5,true)
  draw_set_transform(Vector2.ZERO)
 if is_target:
  var y := -height-30+sin(elapsed*5)*4
  draw_colored_polygon(PackedVector2Array([Vector2(-10,y),Vector2(10,y),Vector2(0,y+13)]),Color("ffe5a2"))
 if member.defending and member.hp>0:
  draw_arc(Vector2(0,-height*.42),height*.38,-PI*.82,-PI*.18,30,Color(.65,.89,.86,.75),4,true)
