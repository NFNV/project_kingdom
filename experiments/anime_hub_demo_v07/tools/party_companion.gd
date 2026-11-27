extends CharacterBody2D
## A non-blocking party actor. The party coordinator owns its route and spacing.
const Motion := preload("res://experiments/anime_hub_demo_v07/tools/motion_sprite.gd")
const HEIGHT := 108.0*.675
var member: Dictionary
var hub: Node2D
var sprite: AnimatedSprite2D
var facing := Vector2.DOWN
var progress := 0.0
var blocked := 0.0
var repath_left := 0.0
var route := PackedVector2Array()
func _ready() -> void:
 name = "Party_"+member.id
 collision_layer = 0
 collision_mask = 1
 var shape := CollisionShape2D.new()
 var circle := CircleShape2D.new()
 circle.radius = 11
 shape.shape = circle
 add_child(shape)
 sprite = Motion.new()
 add_child(sprite)
 sprite.configure("cat",HEIGHT)
 sprite.set_appearance(member.appearance)
 sprite.heading_angle = facing.angle()
 sprite.tick(0,0,facing)
 physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
func move_towards(at: Vector2, speed: float, delta: float) -> Vector2:
 var before := position
 var offset := (at-position)*Vector2(1,1/.65)
 var step := offset.limit_length(speed*delta)*Vector2(1,.65)
 if hub.is_walkable(position+step,11):
  velocity = step/maxf(delta,.00001)
  move_and_slide()
 else: velocity = Vector2.ZERO
 return position-before
func animate(delta: float, moved: Vector2) -> void:
 var ground := moved*Vector2(1,1/.65)
 if ground.length()>.01: facing = ground.normalized()
 sprite.tick(delta,ground.length(),facing,ground.length()/maxf(delta,.00001)>265)
 sprite.modulate = hub.actor_tint
 queue_redraw()
func _draw() -> void:
 draw_set_transform(Vector2(0,2),0,Vector2(1,.36))
 draw_circle(Vector2.ZERO,15,Color(.07,.11,.09,.19),true,-1,true)
