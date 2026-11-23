extends Resource
## A move's rules and presentation share one timing resource.
@export var title := "Cut"
@export var duration := .48
@export var contact := .17
@export var contact_end := .25
@export var chain_after := .35
@export var dodge_after := .28
@export var stamina_cost := 8.0
@export var damage := 2
@export var guard_damage := 18.0
@export var poise_damage := 14.0
@export var reach := 112.0
@export var cosine := .25
@export var advance := 125.0
@export var step_distance := 22.0
@export_enum("cut","backhand","overhead","thrust") var art := "cut"
@export var ink := Color("c7eee0")
@export var next_combo := 1
