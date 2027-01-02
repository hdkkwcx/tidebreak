class_name CraneCab
extends Node3D
## The driver's seat of crane number 3.

var cranes: TarrowCranes
var crane: TarrowCranes.Crane


func is_near(_at: Vector3) -> bool:
	return false


func prompt() -> Array:
	return []


func use() -> void:
	pass
