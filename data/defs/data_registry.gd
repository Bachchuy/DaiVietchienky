class_name DataRegistry
extends Resource
## Read-only root catalog injected into Sim & BattleSession (res://data/registry.tres).

@export_group("Definitions")
@export var troops: Array[TroopDef] = []
@export var generals: Array[GeneralDef] = []
@export var facilities: Array[FacilityDef] = []
@export var tactics: Array[TacticDef] = []
@export var codex_entries: Array[CodexEntryDef] = []
@export var ai_archetypes: Array[AIArchetypeDef] = []
@export var stages: Array[StageDef] = []

@export_group("Balance Tables (v4.0)")
@export var strength_table: StrengthTableDef = null
@export var morale_table: MoraleTableDef = null
@export var unit_level_table: UnitLevelTableDef = null


func get_troop(troop_id: int) -> TroopDef:
	for item: TroopDef in troops:
		if item != null and item.troop_id == troop_id:
			return item
	return null


func get_general(general_id: int) -> GeneralDef:
	for item: GeneralDef in generals:
		if item != null and item.general_id == general_id:
			return item
	return null


func get_facility(facility_type: StringName) -> FacilityDef:
	for item: FacilityDef in facilities:
		if item != null and item.facility_type == facility_type:
			return item
	return null


func get_tactic(tactic_id: int) -> TacticDef:
	for item: TacticDef in tactics:
		if item != null and item.tactic_id == tactic_id:
			return item
	return null


func get_ai_archetype(archetype_id: StringName) -> AIArchetypeDef:
	for item: AIArchetypeDef in ai_archetypes:
		if item != null and item.archetype_id == archetype_id:
			return item
	return null


func get_stage(stage_id: int) -> StageDef:
	for item: StageDef in stages:
		if item != null and item.stage_id == stage_id:
			return item
	return null


func get_stages_by_campaign(target_campaign_id: StringName) -> Array[StageDef]:
	var matched: Array[StageDef] = []
	for item: StageDef in stages:
		if item != null and item.campaign_id == target_campaign_id:
			matched.append(item)
	matched.sort_custom(func(a: StageDef, b: StageDef) -> bool:
		if a.stage_order == b.stage_order:
			return a.stage_id < b.stage_id
		return a.stage_order < b.stage_order
	)
	return matched
