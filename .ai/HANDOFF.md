# HANDOFF — Đại Việt Chiến Kỳ
- **Status:** READY_FOR_CODEX_REVIEW
- **Branch:** `feature/p4-hud-fx-menu` (from `develop`, uncommitted for P4-T3 + F5 playtest verification)
- **Completed:** `P4-T3` — Autoloads (`AudioService`, `SceneRouter`), `theme.tres` 9-slice, `ModalFrame`, Battle HUD (`TopBar`, `UnitInspector`, `CommandDock`, `BattleModals`), `CombatJuiceHelper`, `BattleAudioManager`, `BattleFxBridge`, `battle.tscn`, `main_menu.tscn`.
- **Verification:** `.\godot.cmd --headless --script res://tests/run_tests.gd` -> `63 passed, 0 failed, 21 suites` (0 errors, 0 leaks).
- **Next:** User runs `F5` playtest (`main_menu.tscn` -> `battle.tscn`), then commit/merge `feature/p4-hud-fx-menu` -> `develop` and execute **`P4-REL`** (`release/v0.2.0-slice01`).
