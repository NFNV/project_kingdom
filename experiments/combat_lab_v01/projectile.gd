extends Node2D
## Swept contact prevents fast darts crossing a fighter between physics frames.
var lab: Node2D
var source: Node2D
var heading := Vector2.RIGHT
var facing: Vector2:
	get: return heading
var hostile := false
var travelled := 0.0
var contacts := 0
var elapsed := 0.0
var visual: Node2D
const SpellVFX := preload("res://experiments/combat_lab_v01/spell_vfx.gd")
const SPEED := 380.0
const REACH := 600.0

func _ready() -> void:
	if hostile: return
	visual = SpellVFX.new()
	visual.kind = "dart"
	add_child(visual)
	visual.present(0,heading)

func _physics_process(delta: float) -> void:
	if lab.transitioning:
		queue_free()
		return
	if lab.paused or lab.hit_stop>0: return
	if not is_instance_valid(source) or not source.active or not lab.player.active:
		queue_free()
		return
	elapsed += delta
	if is_instance_valid(visual): visual.present(elapsed,heading)
	var step := minf(SPEED*delta,REACH-travelled)
	var next := position+Vector2(heading.x,heading.y*.65)*step
	var ray := PhysicsRayQueryParameters2D.create(get_parent().to_global(position),get_parent().to_global(next),1)
	var wall := get_world_2d().direct_space_state.intersect_ray(ray)
	if not wall.is_empty(): next = get_parent().to_local(wall.position)
	var segment := Vector2(next.x-position.x,(next.y-position.y)/.65)
	var hit: Node2D
	var first := INF
	var targets: Array = [lab.player] if hostile else lab.dogs
	for target in targets:
		if not target.active: continue
		var relative := Vector2(target.position.x-position.x,(target.position.y-position.y)/.65)
		var closest := Geometry2D.get_closest_point_to_segment(relative,Vector2.ZERO,segment)
		if relative.distance_to(closest)<=18 and closest.length()<first and lab.clear_line(position,target.position):
			first = closest.length()
			hit = target
	if is_instance_valid(hit):
		contacts += 1
		if hostile:
			var before: int = hit.parries
			hit.receive_hit(heading,1,100,self)
			if hit.parries>before: lab.spawn_projectile(hit,hit.position,-heading,false)
		else: lab.tool_hit(self,hit,"projectile")
		queue_free()
	position = next
	travelled += step
	if travelled>=REACH or not wall.is_empty(): queue_free()
	queue_redraw()

func _draw() -> void:
	if not hostile: return
	draw_set_transform(Vector2(0,-32),atan2(heading.y*.65,heading.x))
	var ink := Color("e5b79b") if hostile else Color("b7f5dc")
	draw_line(Vector2(-25,0),Vector2(2,0),Color(ink,.28),8,true)
	draw_line(Vector2(-19,0),Vector2(4,0),ink,3,true)
	draw_colored_polygon(PackedVector2Array([Vector2(11,0),Vector2(0,-4),Vector2(-5,0),Vector2(0,4)]),Color("fff0ca"))
