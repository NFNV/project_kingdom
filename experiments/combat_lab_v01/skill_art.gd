extends RefCounted
## Text-free transparent paintings can also be reused outside this HUD.
const SKILLS := [
	{"id":"projectile","title":"Moon Dart","key":"Z","pad":"Cross",
		"texture":preload("res://experiments/combat_lab_v01/assets/skills/moon_dart.png"),
		"ink":Color("badff1"),"cooldown":2.5,"description":"Ranged pressure"},
	{"id":"wind","title":"Wind Burst","key":"X","pad":"Square",
		"texture":preload("res://experiments/combat_lab_v01/assets/skills/wind_burst.png"),
		"ink":Color("b6dfbe"),"cooldown":6.0,"description":"Interrupt and push"},
	{"id":"bomb","title":"Moonfire","key":"C","pad":"Triangle",
		"texture":preload("res://experiments/combat_lab_v01/assets/skills/moonfire.png"),
		"ink":Color("efbe78"),"cooldown":.8,"description":"Guard-breaking blast"}
]
