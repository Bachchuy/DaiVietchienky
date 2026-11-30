class_name MoraleTableDef
extends Resource
## 4-tier morale lookup table (GDD v4.0 §3.7).

@export var levels: Array[MoraleLevelDef] = []


func get_level(level_code: int) -> MoraleLevelDef:
	var clamped: int = clampi(level_code, 0, 3)
	for entry: MoraleLevelDef in levels:
		if entry != null and entry.level_code == clamped:
			return entry
	return null
