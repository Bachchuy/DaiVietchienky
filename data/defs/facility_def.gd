class_name FacilityDef
extends Resource
## Unified military & civilian facility definition (GDD v4.0 §5.4).

@export_group("Identity")
@export var facility_type: StringName = &""
@export var display_name: String = ""
@export var is_military: bool = false
@export var capturable_by_land: bool = true
@export var capturable_by_naval: bool = false

@export_group("Military & Defense")
@export var max_hp: int = 0
@export var defense: int = 0
@export var facility_red_pct: int = 0
@export var army_recovery: int = 0
@export var city_recovery: int = 0
@export var vision_range: int = 2

@export_group("Economy")
@export var coin_income: int = 0
@export var food_income: int = 0
@export var tech_income: int = 0
@export var mana_income: int = 0
@export var build_cost_coin: int = 0

@export_group("Visual")
@export var hex_footprint_radius: int = 0
@export var icon_texture: Texture2D = null
