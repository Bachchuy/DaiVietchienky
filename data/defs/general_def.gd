class_name GeneralDef
extends Resource
## Static commander/general definition with 5-branch CommandProfile (GDD v4.0 §4.3).

@export_group("Identity")
@export var general_id: int = 0
@export var code: StringName = &""
@export var display_name: String = ""
@export var faction_id: int = 1
@export_enum("green", "blue", "purple", "orange", "red") var rarity: String = "orange"
@export var is_commander_in_chief: bool = false
@export_enum("historical_claim", "abstraction", "fixture", "what_if") var modeling_type: String = "historical_claim"
@export var source_ref: String = ""

@export_group("Stats")
@export_range(0, 30) var command_stat: int = 0
@export_range(0, 100) var luck: int = 0
@export var general_hp_pct: int = 0
@export var general_strength_bonus: int = 0
@export var fond_terrain: int = -1

@export_group("Command Profile")
@export var infantry_mult: float = 1.0
@export var archer_mult: float = 1.0
@export var cavalry_mult: float = 1.0
@export var siege_mult: float = 1.0
@export var naval_mult: float = 1.0

@export_group("Aura & Skill")
@export_range(0, 3) var aura_radius_hex: int = 1
@export var aura_deepen_pct: int = 0
@export var aura_resist_pct: int = 0
@export var aura_prevents_ally_death_shock: bool = false
@export var unique_skill_id: StringName = &""
@export var unique_skill_name: String = ""
@export var skill_cooldown: int = 3

@export_group("Visual")
@export var portrait: Texture2D = null


func get_branch_mult(branch: int) -> float:
	match branch:
		TroopDef.CommandBranch.INFANTRY:
			return infantry_mult
		TroopDef.CommandBranch.ARCHERY:
			return archer_mult
		TroopDef.CommandBranch.CAVALRY:
			return cavalry_mult
		TroopDef.CommandBranch.SIEGE:
			return siege_mult
		TroopDef.CommandBranch.NAVAL:
			return naval_mult
		_:
			return 1.0
