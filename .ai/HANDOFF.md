# HANDOFF — Đại Việt Chiến Kỳ
- **Status:** READY_FOR_CODEX_REVIEW
- **Branch:** `feature/p3-utility-ai` (merged `feature/p3-scenario-10101` `79fc66e` -> `develop`, uncommitted for P3-T2 review)
- **Completed:** `P3-T2` — Utility AI (`AIVisibleMapView`, `ScenarioDirector`, `AIUtilityScorer`, `AIFactionTurnPlanner`) + `ai,slice01` tests.
- **Files:**
  - `sim/ai/ai_visible_map_view.gd` (153L), `sim/ai/scenario_director.gd` (105L)
  - `sim/ai/ai_utility_scorer.gd` (333L), `sim/ai/ai_faction_turn_planner.gd` (129L)
  - `tests/test_ai_decision_matrix.gd` (151L), `tests/test_slice01_binh_le_nguyen_and_ai.gd` (57L), `TASKS.md`
- **Verification:** `.\godot.cmd --headless --script res://tests/run_tests.gd` -> `51 passed, 0 failed, 15 suites` (exit `0`).
- **Next:** Commit & merge `feature/p3-utility-ai` -> `develop`, then start `P3-REL` (`release/v0.1.0-sim-core` + `--stress`).
