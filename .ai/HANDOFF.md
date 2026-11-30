# HANDOFF — Đại Việt Chiến Kỳ
- **Status:** READY_FOR_CODEX_REVIEW
- **Branch:** `feature/p4-session-fsm` (from `develop`, uncommitted for P4-T1 verification)
- **Completed:** `P4-T1` — `BattleSession` + `BattleInputRules` + 7-state `BattleInputFSM` (1-tap attack `DEC-026`, `InputMap`) + `fsm,session` tests.
- **Files:**
  - `game/battle/battle_session.gd` (296L), `game/battle/battle_input_rules.gd` (112L), `game/battle/battle_input_fsm.gd` (344L)
  - `tests/test_battle_session.gd` (102L), `tests/test_battle_input_fsm.gd` (151L), `TASKS.md`
- **Verification:** `.\godot.cmd --headless --script res://tests/run_tests.gd` -> `55 passed, 0 failed, 17 suites` (exit `0`).
- **Next:** Commit & merge `feature/p4-session-fsm` -> `develop`, then start `P4-T2` (Map `TileMapLayer`, Camera, `UnitView`).
