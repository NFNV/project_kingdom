@tool
extends Node2D
## Editable ground polyline: repeats panels, shares one support at each join.
const Piece := preload("res://experiments/overworld_2d_v01/art/boundary_kit_v01/boundary_piece.gd")
@export var panel: Resource:
	set(value):
		panel=value
		refresh()
@export var support: Resource:
	set(value):
		support=value
		refresh()
@export var points := PackedVector2Array([Vector2.ZERO,Vector2(576,0)]):
	set(value):
		points=value
		refresh()
@export var panel_length := 192.0:
	set(value):
		panel_length=maxf(32,value)
		refresh()
var generated: Node2D

func _ready() -> void: refresh()
func refresh() -> void:
	if is_inside_tree(): rebuild.call_deferred()

func add_piece(data: Resource, start: Vector2, end: Vector2) -> void:
	var piece := Node2D.new()
	piece.set_script(Piece)
	piece.asset=data
	piece.position=start
	piece.end_point=end-start
	generated.add_child(piece)

func rebuild() -> void:
	if not is_inside_tree(): return
	if is_instance_valid(generated):
		remove_child(generated)
		generated.queue_free()
	generated=Node2D.new()
	generated.name="AssembledPieces"
	add_child(generated)
	if not panel or points.size()<2: return
	var contacts: Array[Vector2]=[]
	for i in points.size()-1:
		var a := points[i]
		var b := points[i+1]
		var count := maxi(1,ceili(a.distance_to(b)/panel_length))
		for j in count:
			var start := a.lerp(b,float(j)/count)
			add_piece(panel,start,a.lerp(b,float(j+1)/count))
			if not contacts.has(start): contacts.append(start)
	if not contacts.has(points[-1]): contacts.append(points[-1])
	if support:
		for contact in contacts:
			add_piece(support,contact-Vector2(support.nominal_span*.5,0),contact+Vector2(support.nominal_span*.5,0))
