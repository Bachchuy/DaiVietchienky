# HANDOFF — Đại Việt Chiến Kỳ
- **Status:** READY_FOR_CODEX_REVIEW
- **Branch / Tag:** `develop` & `main` synced with `release/v0.1.0-sim-core`, tagged **`v0.1.0-sim-core`**
- **Completed:** `P3-REL` — Added `tests/test_stress_sim_core.gd` (88L), closed Phase 3 (`P3-T1`, `P3-T2`, `P3-REL`), updated `TASKS.md` & `STATE.md`.
- **Verification (`release/v0.1.0-sim-core`):**
  - `.\godot.cmd --headless --script res://tests/run_tests.gd -- --assets --stress` -> `60 passed, 0 failed, 17 suites` (exit `0`).
  - Covers 100 AI-vs-AI matches across 4 difficulties + 50-turn replay zero-drift parity.
- **Next:** Branch `feature/p4-session-fsm` from `develop` and implement **`P4-T1`** (`BattleSession` + `BattleInputFSM` 7 states, 1-tap attack `DEC-026`).
