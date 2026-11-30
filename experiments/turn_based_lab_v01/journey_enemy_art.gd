extends Node2D
## Adapter for the existing Briarwood bandit drawings and Stoneback atlas.
const BanditArt := preload("res://experiments/anime_hub_demo_v07/tools/bandit_sprite.gd")
const Stoneback := preload("res://experiments/overworld_2d_v01/stoneback.gd")
var archetype := "raider"
var display_height := 185.0
var facing := "se"
var art: AnimatedSprite2D
var walk_clock := 0.0
var playback_speed := 1.0
func _ready() -> void:
 if archetype!="stoneback":
  art = BanditArt.new()
  add_child(art)
  art.configure(archetype,display_height)
 else:
  art = AnimatedSprite2D.new()
  art.centered = false
  art.sprite_frames = SpriteFrames.new()
  var atlas: Texture2D = load(Stoneback.ATLAS)
  for action in ["idle","walk","windup","strike","recover","hurt","bash"]:
   var index: int = {"windup":1,"bash":1,"strike":2,"recover":3,"hurt":3}.get(action,0)
   var frame := AtlasTexture.new()
   frame.atlas = atlas
   frame.region = Stoneback.REGIONS[index]
   art.sprite_frames.add_animation(action)
   art.sprite_frames.add_frame(action,frame)
  art.scale = Vector2.ONE*display_height/535.0
  add_child(art)
 play_action("idle")
func play_action(action: String) -> void:
 if not is_instance_valid(art): return
 if archetype=="stoneback":
  var index: int = {"windup":1,"bash":1,"strike":2,"recover":3,"hurt":3}.get(action,0)
  art.offset = -Stoneback.FEET[index]
  art.play(action)
 else:
  walk_clock = walk_clock+get_process_delta_time()*playback_speed if action=="walk" else 0.0
  var walking: int = [1,2,3,2][int(walk_clock*10)%4]
  art.set_pose(action,facing,{"walk":walking,"windup":4,"strike":5,"recover":6,"hurt":7}.get(action,0))
func bandit_contacts() -> Array:
 var lowest := -INF
 for point in art.body.polygon:
  if absf(point.x)<display_height*.28: lowest = maxf(lowest,point.y)
 return [{"point":Vector2(0,lowest if is_finite(lowest) else 0),"width":display_height*.20}]
