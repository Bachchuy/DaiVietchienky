class_name BattleUnitLayer
extends Node2D
## Manages UnitView pool on UnitModelLayer (z=36), syncing positions, FogDisk visibility, and StrategicZoom.

const UNIT_VIEW_SCENE_PATH := "res://game/battle/units/unit_view.tscn"

@export var visuals: UnitVisuals = UnitVisuals.defaults()

var _unit_views: Dictionary = {}
var _is_strategic_zoom: bool = false
var _packed_unit_scene: PackedScene = null


func _ready() -> void:
	z_index = 36
	y_sort_enabled = true


func sync_all_units(ctx: BattleContext, map_view: BattleMapView, player_faction_id: int = 1) -> void:
	if ctx == null or map_view == null:
		return
	var allies: Array[int] = ctx.get_allied_factions(player_faction_id)
	var active_fid: int = ctx.get_active_faction_id()
	var battle_live: bool = not ctx.is_battle_over
	var active_ids: Dictionary = {}

	for u: BattleUnit in ctx.get_all_units():
		if u == null or not u.is_alive():
			continue
		active_ids[u.unit_id] = true
		var uv: UnitView = _get_or_create_view(u.unit_id)
		var world_pos: Vector2 = Vector2.INF if uv.is_moving() else map_view.axial_to_pixel(u.hex)
		var is_player_turn_unit: bool = battle_live and active_fid == player_faction_id and u.faction_id == player_faction_id
		uv.sync_from_unit(u, player_faction_id, world_pos, is_player_turn_unit)
		uv.set_strategic_mode(_is_strategic_zoom)
		var p: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(u.unit_id)
		uv.visible = ctx.map_state.is_unit_visible_to(p, player_faction_id, allies)

	for uid_var: Variant in _unit_views.keys():
		var uid: int = int(uid_var)
		if not active_ids.has(uid):
			var dead_view: UnitView = _unit_views[uid] as UnitView
			if is_instance_valid(dead_view):
				dead_view.queue_free()
			_unit_views.erase(uid)


func set_strategic_zoom(enabled: bool) -> void:
	_is_strategic_zoom = enabled
	for uv_var: Variant in _unit_views.values():
		var uv: UnitView = uv_var as UnitView
		if is_instance_valid(uv):
			uv.set_strategic_mode(enabled)


func animate_unit_march(unit_id: int, axial_path: Array[Vector2i], map_view: BattleMapView, step_duration: float = 0.16) -> float:
	if map_view == null:
		return 0.0
	var uv: UnitView = get_unit_view(unit_id)
	if uv == null:
		return 0.0
	var world_pts: Array[Vector2] = []
	for ax: Vector2i in axial_path:
		world_pts.append(map_view.axial_to_pixel(ax))
	return uv.move_along_world_path(world_pts, step_duration)


func get_unit_view(unit_id: int) -> UnitView:
	return _unit_views.get(unit_id, null) as UnitView


func detach_dying_view(unit_id: int) -> UnitView:
	var uv: UnitView = _unit_views.get(unit_id, null) as UnitView
	if uv != null:
		_unit_views.erase(unit_id)
	return uv if is_instance_valid(uv) else null


func stop_all_move_tweens(ctx: BattleContext, map_view: BattleMapView) -> void:
	for uv_var: Variant in _unit_views.values():
		var uv: UnitView = uv_var as UnitView
		if is_instance_valid(uv) and uv.is_moving():
			var u: BattleUnit = ctx.get_unit(uv.bound_unit_id) if ctx != null else null
			var snap_pt: Vector2 = map_view.axial_to_pixel(u.hex) if (u != null and map_view != null) else Vector2.INF
			uv.stop_move_tween(snap_pt)


func get_visible_unit_count() -> int:
	var count: int = 0
	for uv_var: Variant in _unit_views.values():
		var uv: UnitView = uv_var as UnitView
		if is_instance_valid(uv) and uv.visible:
			count += 1
	return count


func _get_or_create_view(unit_id: int) -> UnitView:
	if _unit_views.has(unit_id):
		var existing: UnitView = _unit_views[unit_id] as UnitView
		if is_instance_valid(existing):
			return existing
	if _packed_unit_scene == null:
		_packed_unit_scene = ResourceLoader.load(UNIT_VIEW_SCENE_PATH) as PackedScene
	var uv: UnitView = _packed_unit_scene.instantiate() as UnitView
	uv.visuals = visuals
	add_child(uv)
	_unit_views[unit_id] = uv
	return uv
