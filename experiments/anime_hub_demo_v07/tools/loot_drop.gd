extends Node2D
## Painted loot pouch; the existing pending-loot record owns collection.
const Catalog := preload("res://experiments/anime_hub_demo_v07/assets/exploration_rewards_v01/reward_catalog.gd")
var hub: Node2D
var age := 0.0

func _process(delta: float) -> void:
	if hub.paused:
		return
	age += delta
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(0,2),0,Vector2(1,.45))
	draw_circle(Vector2.ZERO,11,Color(.08,.12,.08,.28))
	draw_arc(Vector2.ZERO,13+sin(age*2),0,TAU,28,Color(.96,.82,.42,.65),1.5,true)
	draw_set_transform(Vector2.ZERO)
	var asset: Resource=Catalog.find("loot_leather")
	var factor: float=23.0/asset.reference_width
	var offset: Vector2=(Vector2(asset.source_rect.position)-asset.contact_pixel)*factor
	draw_texture_rect_region(asset.texture,Rect2(offset,Vector2(asset.source_rect.size)*factor),Rect2(asset.source_rect))
