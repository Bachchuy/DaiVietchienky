class_name BattleCommand
extends RefCounted
## Base interface for deterministic battle commands supporting Replay and selective 1-Step Undo (GDD v4.0 §2.3 & §12.3).

var command_type: StringName = &"base"
var actor_faction_id: int = 1


func can_undo() -> bool:
	return false


func validate(_ctx: BattleContext) -> Dictionary:
	return {"ok": true, "reason": ""}


func execute(_ctx: BattleContext) -> Dictionary:
	return {"ok": true}


func undo(_ctx: BattleContext) -> Dictionary:
	return {"ok": false, "reason": "Command does not support undo"}


func to_dict() -> Dictionary:
	return {"type": str(command_type), "faction_id": actor_faction_id}
