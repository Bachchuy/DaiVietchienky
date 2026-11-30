class_name TroopDef
extends Resource
## Static troop archetype definition (GDD v4.0 §4.1 & §12.2).

enum Domain { LAND = 0, NAVAL = 1, AMPHIBIOUS = 2 }
enum CommandBranch { INFANTRY = 0, ARCHERY = 1, CAVALRY = 2, SIEGE = 3, NAVAL = 4 }
enum AttackMode {
	MELEE = 1,
	CAVALRY_CHARGE = 2,
	ARCHERY = 3,
	SIEGE_ARTILLERY = 4,
	NAVAL_COMBAT = 5,
	FIRE_ATTACK = 6,
}
enum DefenseMode { LIGHT = 1, MEDIUM = 2, HEAVY = 3, BEAST = 4, FORT = 5 }

@export_group("Identity")
@export var troop_id: int = 0
@export var code: StringName = &""
@export var display_name: String = ""
@export var domain: Domain = Domain.LAND
@export var command_branch: CommandBranch = CommandBranch.INFANTRY
@export var attack_mode: AttackMode = AttackMode.MELEE
@export var defense_mode: DefenseMode = DefenseMode.MEDIUM

@export_group("Combat Stats")
@export var base_hp: int = 100
@export var max_stack: int = 3
@export var min_attack: int = 20
@export var max_attack: int = 30
@export var base_def: int = 10
@export var counter_percent: int = 75
@export var critical_percent: int = 5
@export var vs_city_army: int = 0
@export var vs_city_wall: int = 0

@export_group("Mobility & Vision")
@export var mobility: int = 6
@export var min_range: int = 1
@export var max_range: int = 1
@export var vision_range: int = 2
@export var fond_terrain: int = -1

@export_group("Traits")
@export var ignore_zoc: bool = false
@export var ignore_coc: bool = false
@export var devoid_zoc: bool = false
@export var features: PackedStringArray = PackedStringArray()

@export_group("Economy")
@export var cost_coin: int = 0
@export var cost_food: int = 0
@export var meal_food: int = 10

@export_group("Visual & Audio")
@export var sprite_frames: SpriteFrames = null
@export var attack_sound: AudioStream = null
@export var move_sound: AudioStream = null


func has_feature(feature_name: String) -> bool:
	return features.has(feature_name)
