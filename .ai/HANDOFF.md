# HANDOFF — Đại Việt Chiến Kỳ
- **Status:** READY_FOR_CODEX_REVIEW
- **Branch:** `feature/p4-map-camera-units` (from `develop`, uncommitted for P4-T2 review)
- **Completed:** `P4-T2` — `faction_tint.gdshader`, `unit_view.tscn`/`unit_view.gd`, `BattleUnitLayer`, `BattleCameraController` `camera_locked`, `unit_view` tests.
- **Files:**
  - `assets_clean/shaders/faction_tint.gdshader`, `game/battle/battle_camera_controller.gd` (238L)
  - `game/battle/units/unit_view.tscn`, `game/battle/units/unit_view.gd` (229L), `game/battle/units/unit_layer.gd` (74L)
  - `tests/test_battle_camera.gd` (60L), `tests/test_unit_view.gd` (95L), `TASKS.md`
- **Verification:** `.\godot.cmd --headless --script res://tests/run_tests.gd` -> `57 passed, 0 failed, 18 suites` (exit `0`).
- **Next:** Commit & merge `feature/p4-map-camera-units` -> `develop`, then implement `P4-T3` (HUD, Theme, Modals, FX/Audio, `battle.tscn`, `main_menu.tscn`, E2E smoke).
