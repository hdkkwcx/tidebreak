class_name SollenLots
extends LotPlan
## Ground taken on Sollen. No street of houses here: only the paving and the sites.


func build() -> void:
	for area in SollenMap.PAVED:
		_reserve(SollenMap.at(area.get_center()), Vector2.RIGHT, area.size * 0.5 + Vector2.ONE * 3.0)
	SollenSites.reserve(_map as SollenMap, self)
	_map = null
