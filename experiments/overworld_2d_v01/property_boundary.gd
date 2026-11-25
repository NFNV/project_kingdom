@tool
extends Line2D
## Ground-aligned property boundary. Leave an actual gap in the points for a gate.
@export_enum("Timber:0","Limestone:1") var style := 0
@export_range(.3,2.0,.05) var height := .95
