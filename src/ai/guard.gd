class_name Guard
extends Constable
## A hired guard. Fights like an armed constable, but answers to nobody and ignores the heat level.


func _ready() -> void:
	var own := Heat.new()
	own.level = 3
	add_child(own)
	own.last_seen = suspect.global_position
	heat = own
	super()
	remove_from_group("police")
	add_to_group("guards")
	health.maximum = 75.0
	health.current = 75.0
