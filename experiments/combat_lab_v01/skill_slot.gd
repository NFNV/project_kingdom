extends Button
## Reusable painted skill button. Gameplay ownership stays with its caller.
const UI := preload("res://experiments/anime_hub_demo_v07/tools/rpg_ui.gd")
var painting: TextureRect
var binding: Label
var detail: Label
var keyboard := ""
var gamepad := ""
var description := ""
var tint := Color.WHITE
var cooldown_duration := 1.0
var cooldown_left := 0.0

func setup(spec: Dictionary) -> void:
	size = Vector2(278,88)
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	keyboard = spec.key
	gamepad = spec.pad
	description = spec.description
	tint = spec.ink
	cooldown_duration = spec.cooldown
	tooltip_text = spec.title+"\n"+description
	for state in ["normal","hover","pressed","disabled"]:
		var box := UI.style(true,state=="hover")
		box.bg_color = Color("38594d") if state=="hover" else Color("203a33")
		if state=="pressed": box.bg_color = Color("476e59")
		if state=="disabled": box.bg_color = Color("263c35")
		add_theme_stylebox_override(state,box)
	painting = UI.image(self,spec.texture,Vector2(3,3),Vector2(82,82))
	painting.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	UI.text(self,spec.title,Vector2(96,8),174,20,Color("f5e3ba"),true)
	binding = UI.text(self,"",Vector2(97,39),172,15,tint)
	detail = UI.text(self,"",Vector2(97,62),172,13,Color("c8ccba"))

func set_state(cooldown: float, quantity: int, usable: bool, using_pad: bool) -> void:
	cooldown_left = maxf(0,cooldown)
	disabled = not usable or cooldown_left>0 or quantity==0
	var key := gamepad if using_pad else keyboard
	var status := "Ready" if usable else "Recovering"
	if cooldown_left>0: status = "%.1fs" % cooldown_left
	if quantity==0: status = "Empty"
	binding.text = key+"  ·  "+status
	detail.text = str(quantity)+" throws remaining" if quantity>=0 else description
	painting.self_modulate = Color("9aaea4") if disabled else Color.WHITE
	binding.modulate = Color("c2c8b6") if disabled else Color.WHITE
	queue_redraw()

func _draw() -> void:
	if cooldown_left<=0: return
	var progress := 1.0-clampf(cooldown_left/cooldown_duration,0,1)
	draw_arc(Vector2(44,44),39,0,TAU,48,Color("122c26"),3,true)
	if progress>.001:
		draw_arc(Vector2(44,44),39,-PI/2,-PI/2+TAU*progress,48,tint,2,true)
