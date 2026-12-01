extends SceneTree
## Headless read-only reproduction script for 3 core sim bugs found during audit.

const OUT_PATH := "res://docs/audit/evidence/12_sim_repro.txt"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var lines: Array[String] = ["=== SIM BUG REPRODUCTION REPORT ==="]
	var reg: Resource = ResourceLoader.load("res://data/registry.tres")
	var stage: Resource = reg.call("get_stage", 10101)
	var CtrlScript: Script = ResourceLoader.load("res://sim/loop/battle_game_controller.gd") as Script
	var HexMathScript: Script = ResourceLoader.load("res://sim/math/hex_math.gd") as Script
	var NavScript: Script = ResourceLoader.load("res://sim/map/hex_grid_navigator.gd") as Script
	var CombatScript: Script = ResourceLoader.load("res://sim/combat/combat_resolver.gd") as Script
	var MapScript: Script = ResourceLoader.load("res://sim/map/battle_map_state.gd") as Script
	var CmdsScript: Script = ResourceLoader.load("res://sim/commands/battle_commands.gd") as Script
	var EvScript: Script = ResourceLoader.load("res://data/defs/scenario_event_def.gd") as Script

	# (a) Ally stacking when ambushed while marching through ally
	var ctrl_a: Variant = CtrlScript.new()
	ctrl_a.call("start_battle", stage, reg, 1258)
	var ctx_a: Variant = ctrl_a.get("ctx")
	var map_a: Variant = ctx_a.get("map_state")
	var u101: Variant = ctx_a.call("get_unit", 101)
	var u102: Variant = ctx_a.call("get_unit", 102)
	var e201: Variant = ctx_a.call("get_unit", 201)
	var h0: Vector2i = HexMathScript.call("odd_r_to_axial", Vector2i(2, 7))
	var h1: Vector2i = HexMathScript.call("odd_r_to_axial", Vector2i(3, 7))
	var h2: Vector2i = HexMathScript.call("odd_r_to_axial", Vector2i(4, 7))
	map_a.call("set_terrain", h0, 0)
	map_a.call("set_terrain", h1, 0)
	map_a.call("set_terrain", h2, 1)
	u101.set("hex", h0)
	u102.set("hex", h1)
	e201.set("hex", h2)
	ctx_a.call("sync_unit_presence", u101)
	ctx_a.call("sync_unit_presence", u102)
	ctx_a.call("sync_unit_presence", e201)
	var pres_e: Variant = map_a.call("get_unit_at", h2)
	if pres_e != null:
		pres_e.set("is_invisible", true)
		var empty_arr: Array[int] = []
		pres_e.set("revealed_for_factions", empty_arr)
	for u: Variant in ctx_a.call("get_faction_units", 1, true):
		if u != u101 and u != u102:
			u.set("hex", HexMathScript.call("odd_r_to_axial", Vector2i(0, 11)))
			ctx_a.call("sync_unit_presence", u)
	map_a.call("recompute_fog", 1)
	var empty_allies: Array[int] = []
	var is_vis_before: bool = map_a.call("is_unit_visible_to", pres_e, 1, empty_allies)
	var nav: Variant = NavScript.new()
	nav.call("sync_graph", map_a)
	var path: Array[Vector2i] = [h0, h1, h2]
	var pres_u101: Variant = map_a.call("get_unit_at", h0)
	var res_march: Dictionary = nav.call("resolve_march_path", map_a, pres_u101, path, 6, empty_allies, empty_allies)
	var final_hex: Vector2i = res_march.get("final_hex", Vector2i(-999, -999))
	var ambushed: bool = bool(res_march.get("ambushed", false))
	lines.append("[REPRO-A] ambushed=%s is_vis_before=%s h1=%s u102_hex=%s final_hex=%s stacked_on_ally=%s" % [
		str(ambushed), str(is_vis_before), str(h1), str(u102.get("hex")), str(final_hex), str(ambushed and final_hex == h1)
	])

	var MarchCls: Variant = CmdsScript.get("MarchCommand")
	var march_cmd: Variant = MarchCls.new(1, 101, h2)
	var exec_res: Dictionary = ctrl_a.call("submit_command", march_cmd)
	var occ_h1: Variant = map_a.call("get_unit_at", h1)
	lines.append("[REPRO-A2] submit_ok=%s u101_hex=%s u102_hex=%s same_hex=%s map_unit_at_h1_id=%s" % [
		str(exec_res.get("ok", false)),
		str(u101.get("hex")),
		str(u102.get("hex")),
		str(u101.get("hex") == u102.get("hex")),
		str(occ_h1.get("unit_id") if occ_h1 != null else "null")
	])

	# (b) Terrain negative reduction clamped to 0 in CombatResolver.calc_damage_to_army
	var red_plains: int = MapScript.call("get_terrain_reduction_pct", 0) # PLAINS = 0
	var red_swamp: int = MapScript.call("get_terrain_reduction_pct", 3) # SWAMP = 3
	var red_shallow: int = MapScript.call("get_terrain_reduction_pct", 4) # SHALLOW_RIVER = 4
	var red_staked: int = MapScript.call("get_terrain_reduction_pct", 8) # STAKED_WATER = 8
	var base_params: Dictionary = {
		"eff_def": 10.0,
		"dmg_rate": 100,
		"atk_roll": 100.0,
		"is_counter": false,
		"is_crit": false,
		"terrain_red_pct": red_plains,
	}
	var dmg_plains: int = CombatScript.call("calc_damage_to_army", base_params)
	var p_swamp: Dictionary = base_params.duplicate()
	p_swamp["terrain_red_pct"] = red_swamp
	var dmg_swamp: int = CombatScript.call("calc_damage_to_army", p_swamp)
	var p_shallow: Dictionary = base_params.duplicate()
	p_shallow["terrain_red_pct"] = red_shallow
	var dmg_shallow: int = CombatScript.call("calc_damage_to_army", p_shallow)
	var p_staked: Dictionary = base_params.duplicate()
	p_staked["terrain_red_pct"] = red_staked
	var dmg_staked: int = CombatScript.call("calc_damage_to_army", p_staked)
	lines.append("[REPRO-B] red_plains=%d red_swamp=%d red_shallow=%d red_staked=%d | dmg_plains=%d dmg_swamp=%d dmg_shallow=%d dmg_staked=%d | all_equal=%s" % [
		red_plains, red_swamp, red_shallow, red_staked,
		dmg_plains, dmg_swamp, dmg_shallow, dmg_staked,
		str(dmg_plains == dmg_swamp and dmg_swamp == dmg_shallow and dmg_shallow == dmg_staked)
	])

	# (c) TurnStart SpawnReinforcements current_mp == 0
	var stage_c: Resource = stage.duplicate()
	var ev: Variant = EvScript.new()
	ev.set("event_id", &"audit_repro_turnstart_spawn")
	ev.set("trigger_round", 2)
	ev.set("trigger_phase", &"TurnStart")
	ev.set("once", true)
	var actions_arr: Array[Dictionary] = [{"type": "SpawnReinforcements", "faction": 1, "troop_id": 40101, "hex": Vector2i(2, 8), "policy": "find_nearest_free_hex"}]
	ev.set("actions", actions_arr)
	var evs: Array = stage_c.get("scripted_events").duplicate()
	evs.append(ev)
	stage_c.set("scripted_events", evs)
	var ctrl_c: Variant = CtrlScript.new()
	ctrl_c.call("start_battle", stage_c, reg, 1258)
	var before_ids: Array[int] = []
	for u: Variant in ctrl_c.get("ctx").call("get_faction_units", 1, true):
		before_ids.append(int(u.get("unit_id")))
	var EndTurnCls: Variant = CmdsScript.get("EndTurnCommand")
	ctrl_c.call("submit_command", EndTurnCls.new(1))
	ctrl_c.call("submit_command", EndTurnCls.new(2))
	var spawned_u: Variant = null
	for u: Variant in ctrl_c.get("ctx").call("get_faction_units", 1, true):
		if not before_ids.has(int(u.get("unit_id"))):
			spawned_u = u
			break
	if spawned_u != null:
		lines.append("[REPRO-C] spawned_id=%d round=%d active_fid=%d current_mp=%d has_moved=%s has_acted=%s" % [
			int(spawned_u.get("unit_id")),
			int(ctrl_c.get("ctx").get("current_round")),
			int(ctrl_c.get("ctx").call("get_active_faction_id")),
			int(spawned_u.get("current_mp")),
			str(spawned_u.get("has_moved")),
			str(spawned_u.get("has_acted"))
		])
	else:
		lines.append("[REPRO-C] NOT_SPAWNED")

	var abs_out: String = ProjectSettings.globalize_path(OUT_PATH)
	var fa: FileAccess = FileAccess.open(abs_out, FileAccess.WRITE)
	fa.store_string("\n".join(lines) + "\n")
	fa.close()
	for l: String in lines:
		print(l)
	quit(0)
