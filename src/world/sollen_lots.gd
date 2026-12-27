class_name SollenLots
extends LotPlan
## Ground taken on Sollen. No street of houses here: only the paving.


func build() -> void:
	for area in SollenMap.PAVED:
		_reserve(SollenMap.at(area.get_center()), Vector2.RIGHT, area.size * 0.5 + Vector2.ONE * 3.0)
	_map = null
