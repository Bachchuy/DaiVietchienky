class_name StrengthTableDef
extends Resource
## Lookup table mapping eff_pct (1..500%) to combat strength_rate (GDD v4.0 §3.2).

@export var bands: Array[StrengthBandDef] = []


func lookup_rate(eff_pct: int) -> int:
	var clamped: int = clampi(eff_pct, 1, 500)
	for band: StrengthBandDef in bands:
		if band != null and clamped >= band.min_pct and clamped <= band.max_pct:
			return band.strength_rate
	return 100
