class_name BattleCommandFactory
extends RefCounted
## Deserialization factory extracted from BattleCommands: rebuilds typed commands from replay/save dictionaries.

static func from_dict(d: Dictionary) -> BattleCommand:
	var t: String = str(d.get("type", ""))
	var fid: int = int(d.get("faction_id", 1))
	match t:
		"march":
			var dest_arr: Array = d.get("dest", [0, 0]) as Array
			return BattleCommands.MarchCommand.new(fid, int(d.get("unit_id", 0)), Vector2i(int(dest_arr[0]), int(dest_arr[1])))
		"attack":
			var tgt_arr: Array = d.get("target", [0, 0]) as Array
			var opts: Dictionary = d.get("options", {}) as Dictionary
			return BattleCommands.AttackCommand.new(fid, int(d.get("unit_id", 0)), Vector2i(int(tgt_arr[0]), int(tgt_arr[1])), opts)
		"cast_skill":
			var st_arr: Array = d.get("target", [0, 0]) as Array
			return BattleCommands.CastSkillCommand.new(fid, int(d.get("unit_id", 0)), Vector2i(int(st_arr[0]), int(st_arr[1])))
		"wait":
			return BattleCommands.WaitCommand.new(fid, int(d.get("unit_id", 0)), bool(d.get("auto", false)))
		"end_turn":
			return BattleCommands.EndTurnCommand.new(fid)
		"recruit":
			var hx_arr: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.RecruitCommand.new(fid, Vector2i(int(hx_arr[0]), int(hx_arr[1])), int(d.get("troop_id", 0)), int(d.get("num_stacks", 1)))
		"replenish":
			return BattleEconomyCommands.ReplenishCommand.new(fid, int(d.get("unit_id", 0)))
		"upgrade_city":
			var ucx: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.UpgradeCityCommand.new(fid, Vector2i(int(ucx[0]), int(ucx[1])))
		"build_district":
			var bdx: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.BuildDistrictCommand.new(fid, Vector2i(int(bdx[0]), int(bdx[1])), int(d.get("district", 0)))
		"build_sub":
			var bsx: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.BuildSubBuildingCommand.new(fid, Vector2i(int(bsx[0]), int(bsx[1])), int(d.get("district", 0)), int(d.get("sub", 0)))
		"rob_area_income":
			var rbx: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.RobAreaIncomeCommand.new(fid, int(d.get("unit_id", 0)), Vector2i(int(rbx[0]), int(rbx[1])))
		"trade":
			var trx: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.TradeCommand.new(fid, Vector2i(int(trx[0]), int(trx[1])), StringName(str(d.get("mode", "buy_food"))), int(d.get("batches", 1)))
		"apply_tactic":
			var atx: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.ApplyTacticCommand.new(fid, int(d.get("tactic_id", 0)), Vector2i(int(atx[0]), int(atx[1])))
		"unlock_tech":
			return BattleEconomyCommands.UnlockBattleTechCommand.new(fid, StringName(str(d.get("track", ""))))
		"repair_facility":
			var rfx: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.RepairFacilityCommand.new(fid, Vector2i(int(rfx[0]), int(rfx[1])))
		_:
			return null

