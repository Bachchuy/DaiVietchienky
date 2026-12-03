class_name StageFacilityDef
extends Resource
## Placed military or civilian facility instance on a StageDef map (GDD v4.0 §5.4).

@export var facility_instance_id: StringName = &""
@export var facility_type: StringName = &"Camp"
@export var display_name: String = ""
@export var owner_faction_id: int = 1
@export var hex_odd_r: Vector2i = Vector2i.ZERO
@export var initial_hp: int = -1
@export var is_objective: bool = false
@export var hex_footprint_radius: int = -1
