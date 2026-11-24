extends Control
const UI := preload("res://experiments/anime_hub_demo_v07/tools/rpg_ui.gd")
const Hearts := preload("res://experiments/anime_hub_demo_v07/tools/heart_meter.gd")
const SkillSlot := preload("res://experiments/combat_lab_v01/skill_slot.gd")
const SkillArt := preload("res://experiments/combat_lab_v01/skill_art.gd")
const StaggerReadout := preload("res://experiments/combat_lab_v01/stagger_readout.gd")
var lab: Node2D
var enemy_label: Label
var event_label: Label
var mode: Button
var pause_label: Label
var lock_label: Label
var defence_label: Label
var lesson: Label
var skill_slots: Dictionary = {}
var controls: Label
var comparison: Button
var feel_hint: Label
var subtitle: Label
var encounter_buttons: Array[Button] = []

func _ready() -> void:
	size = Vector2(1920,1080)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.panel(self,Vector2(32,28),Vector2(280,170),true)
	UI.text(self,"WANDERER",Vector2(54,40),230,12,Color("d2bb86"))
	defence_label = UI.text(self,"",Vector2(54,151),240,13,Color("d2bb86"))
	UI.panel(self,Vector2(650,28),Vector2(620,110),true)
	var title := UI.text(self,"Swordplay Study",Vector2(670,39),580,38,Color("f7e6c3"),true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle = UI.text(self,"",Vector2(680,91),560,14,Color("d2bb86"))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_label = UI.text(self,"",Vector2(650,153),620,16,Color("f2d6a2"))
	lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.panel(self,Vector2(1480,28),Vector2(408,144),true)
	enemy_label = UI.text(self,"",Vector2(1502,42),364,26,Color("f5dfb4"),true)
	var names := ["1   Swordsman","2   Shieldbearer","3   Spearman","4   Skirmish"]
	var roles := ["swordsman","shieldbearer","spearman","skirmish"]
	for i in 4:
		var button := UI.button(self,names[i],Vector2(1480+(i%2)*208,190+(i/2)*52),Vector2(200,43))
		encounter_buttons.append(button)
		var role: String = roles[i]
		button.pressed.connect(func(): lab.reset_encounter(role))
	mode = UI.button(self,"",Vector2(1480,300),Vector2(408,40))
	mode.pressed.connect(func(): lab.passive = not lab.passive)
	comparison = UI.button(self,"",Vector2(1480,354),Vector2(408,43))
	comparison.pressed.connect(func(): lab.toggle_feel.call_deferred())
	feel_hint = UI.text(self,"",Vector2(1490,410),388,16,Color("e5d9bc"))
	UI.panel(self,Vector2(32,226),Vector2(310,225),true)
	UI.text(self,"Read the duel",Vector2(50,239),272,25,Color("f6e6c0"),true)
	lesson = UI.text(self,"",Vector2(50,282),272,17,Color("d6d9c8"))
	UI.panel(self,Vector2(32,614),Vector2(310,340),true)
	UI.text(self,"SKILLS",Vector2(50,630),270,14,Color("d2bb86"))
	for i in SkillArt.SKILLS.size():
		var spec: Dictionary = SkillArt.SKILLS[i]
		var slot := SkillSlot.new()
		slot.setup(spec)
		slot.position = Vector2(48,666+i*92)
		add_child(slot)
		skill_slots[spec.id] = slot
		var skill_id: String = spec.id
		slot.pressed.connect(func(): lab.player.use_tool(skill_id))
	event_label = UI.text(self,"",Vector2(400,926),1120,24,Color.WHITE,true)
	event_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.panel(self,Vector2(125,984),Vector2(1670,75),true)
	controls = UI.text(self,"WASD move  ·  Tab lock  ·  E / wheel switch  ·  Space / click cut  ·  Hold Q / right click heavy\nF hold shield  ·  G parry  ·  V dodge  ·  Z dart  ·  X wind  ·  C throw  ·  T passive  ·  R reset  ·  Esc pause",Vector2(145,997),1630,17,Color("efdfb7"))
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_label = UI.text(self,"PAUSED\nEsc to continue",Vector2(660,460),600,40,Color("fff0c6"),true)
	pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for child in get_children():
		if child is Panel: child.z_index = -1
		if child is Button: child.focus_mode = Control.FOCUS_NONE

func focus_target() -> Node2D:
	if is_instance_valid(lab.player.locked_target): return lab.player.locked_target
	for target in lab.dogs:
		if target.active: return target
	return null

func _process(_delta: float) -> void:
	if not is_instance_valid(lab.player): return
	var player: Node2D = lab.player
	var target := focus_target()
	enemy_label.text = target.enemy_name+"  ·  Lv "+str(target.level) if is_instance_valid(target) else "Arena cleared"
	event_label.text = lab.status
	event_label.modulate = lab.status_ink
	mode.text = "T   Resume enemy attacks" if lab.passive else "T   Passive practice target"
	subtitle.text = "III   ·   "+("TUNED · PLANTED SWORDPLAY" if lab.tuned else "CURRENT · ORIGINAL MOVEMENT")
	comparison.text = "F2   Compare: "+("Tuned → Current" if lab.tuned else "Current → Tuned")
	feel_hint.text = ("Planted windup · short contact step\nStopped recovery · matched head size" if lab.tuned else "Original constant forward push\nOriginal pose timing and registration")+"\nSwitching restarts this encounter."
	pause_label.visible = lab.paused
	lock_label.text = "LOCKED  ·  "+target.enemy_name+"     E / wheel to switch" if is_instance_valid(player.locked_target) else "Tab / middle click to lock onto a target"
	defence_label.text = "EXHAUSTED  ·  extra damage" if player.exhausted else "G parry  ·  F hold shield"
	defence_label.modulate = Color("efae8a") if player.exhausted else Color.WHITE
	lesson.text = {"swordsman":"Two swings, then an opening.\nSidestep the committed strike.\nOne hit is often enough.\nLower guard to recover.","shieldbearer":"Bait the shield bash.\nStrike during its recovery.\nFlank or charge to break guard.\nG parry needs a short windup.","spearman":"Watch the narrow thrust lane.\nCircle as the attack commits.\nPunish the long recovery.\nWind can interrupt the thrust.","archer":"Watch the bolt's warning.\nUse cover or circle closer.\nG parry reflects the shot.\nWind can stop the windup.","skirmish":"Swordsman, shield, and archer.\nUse E to change targets.\nKeep room to dodge sideways.\nWind creates breathing space."}[lab.encounter]
	lesson.text += "\nWhite bar: stagger buildup.\nFull bar: punish the opening."
	var usable: bool = not player.busy() and player.swing<=0 and not player.charging and not player.guarding
	skill_slots.projectile.set_state(player.projectile_cooldown,-1,usable,lab.controller.using_pad)
	skill_slots.wind.set_state(player.wind_cooldown,-1,usable,lab.controller.using_pad)
	skill_slots.bomb.set_state(player.throw_cooldown,player.bombs,usable,lab.controller.using_pad)
	if lab.controller.using_pad:
		controls.text = "Left stick move  ·  Right stick aim / flick to switch target  ·  R3 lock  ·  R1 cut  ·  Hold R2 heavy\nL2 shield  ·  L1 parry  ·  Circle dodge  ·  Cross dart  ·  Square wind  ·  Triangle throw  ·  L3 reset  ·  Options pause"
		lock_label.text = "LOCKED  ·  "+target.enemy_name+"     Right stick to switch" if is_instance_valid(player.locked_target) else "R3 to lock onto a target"
		defence_label.text = "EXHAUSTED  ·  extra damage" if player.exhausted else "L1 parry  ·  L2 hold shield"
		pause_label.text = "PAUSED\nOptions to continue"
		mode.text = "Touchpad · "+("Resume attacks" if lab.passive else "Passive target")
		comparison.text = "Create   Compare: "+("Tuned → Current" if lab.tuned else "Current → Tuned")
		lesson.text = lesson.text.replace("Use E","Flick the right stick").replace("G parry","L1 parry")
		var names := ["↑   Swordsman","→   Shieldbearer","↓   Spearman","←   Skirmish"]
		for i in 4: encounter_buttons[i].text = names[i]
	else:
		controls.text = "WASD move  ·  Tab lock  ·  E / wheel switch  ·  Space / click cut  ·  Hold Q / right click heavy\nF hold shield  ·  G parry  ·  V dodge  ·  Z dart  ·  X wind  ·  C throw  ·  T passive  ·  R reset  ·  Esc pause"
		pause_label.text = "PAUSED\nEsc to continue"
		var names := ["1   Swordsman","2   Shieldbearer","3   Spearman","4   Skirmish"]
		for i in 4: encounter_buttons[i].text = names[i]
	queue_redraw()

func gauge(rect: Rect2, value: float, ink: Color) -> void:
	draw_rect(rect,Color("152d2b"))
	draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(value,0,1),rect.size.y)),ink)
	draw_rect(rect.grow(1),Color("bfa36b"),false,1)

func _draw() -> void:
	if not is_instance_valid(lab.player) or lab.dogs.is_empty(): return
	var player: Node2D = lab.player
	Hearts.draw_on(self,Vector2(53,66),player.health,player.maximum_health,42)
	gauge(Rect2(54,130,232,9),player.stamina/player.MAX_STAMINA,Color("e0a17c") if player.exhausted else Color("79c6b4"))
	var enemy := focus_target()
	if is_instance_valid(enemy):
		gauge(Rect2(1504,103,360,12),float(enemy.health)/enemy.maximum_health,Color("bf7770"))
		draw_string(ThemeDB.fallback_font,Vector2(1504,131),"STAGGERED" if enemy.poise_break_left>0 else "STAGGER",HORIZONTAL_ALIGNMENT_LEFT,-1,10,StaggerReadout.GOLD if enemy.poise_break_left>0 else StaggerReadout.IVORY)
		StaggerReadout.draw_on(self,Rect2(1504,137,360,5),enemy.poise_meter,enemy.poise_max,enemy.poise_break_left>0)
		if enemy.shielded:
			gauge(Rect2(1504,161,360,5),enemy.guard_meter/enemy.guard_max if enemy.guard_broken<=0 else 0,Color("dbb978"))
			draw_string(ThemeDB.fallback_font,Vector2(1504,156),"GUARD" if enemy.guard_broken<=0 else "GUARD BROKEN",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("edd8a6"))
	for i in 3:
		var center := Vector2(924+i*36,892)
		var active: bool = player.move!=null and player.move==player.MOVES[i] and player.swing>0
		var points := PackedVector2Array([center+Vector2(0,-8),center+Vector2(8,0),center+Vector2(0,8),center+Vector2(-8,0)])
		draw_colored_polygon(points,Color("f1d18b") if active else Color("36534d"))
		points.append(points[0])
		draw_polyline(points,Color("bca16e"),1.2,true)
