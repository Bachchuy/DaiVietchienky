class_name UnitLevelTableDef
extends Resource
## 6-level unit progression curve per CommandBranch (GDD v4.0 §4.2).

@export var steps: Array[UnitLevelStepDef] = []


func get_step(level: int) -> UnitLevelStepDef:
	var clamped: int = clampi(level, 1, 6)
	for step: UnitLevelStepDef in steps:
		if step != null and step.level == clamped:
			return step
	return null


func get_need_exp(level: int, branch: int) -> int:
	var step: UnitLevelStepDef = get_step(level)
	if step == null:
		return 0
	var is_heavy: bool = (
		branch == TroopDef.CommandBranch.CAVALRY
		or branch == TroopDef.CommandBranch.SIEGE
	)
	return step.need_exp_heavy if is_heavy else step.need_exp_standard
