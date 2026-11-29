# Handoff: Clean Slate Baseline — Gitflow 6 Pha, Godot 4.7 Native & GC Rome Placeholder Policy
- **Status:** `READY_FOR_COMMIT_AND_BRANCH_SETUP`
- **Task:** Documented Gitflow 6-phase rebuild plan (`DEC-030`) after clearing legacy code on `main`
- **Changed Files:**
  - `DECISIONS.md` (`DEC-030`), `AGENTS.md`, `TASKS.md` (`P0-T1..P6-T2`), `STATE.md`, `.ai/HANDOFF.md`
  - `docs/gdd/{00_index,10_art_style,11_audio_vfx,12_tech_architecture_data_save,13_asset_pipeline_ip,14_production_roadmap_risks}.md`
- **Tests Run:**
  - Verified 0 broken Markdown links, 0 forbidden Rome formula/code tokens in `docs/gdd/`, all GDD files <= 25 KB
- **Next Steps (Gitflow):**
  1. Review & commit current clean baseline on `main`, tag `v0.0.0-gdd-v4`.
  2. Create `develop` from `main`, then branch `feature/p0-bootstrap-tests` (`P0-T1`) and `feature/p0-rome-asset-converter` (`P0-T2`).
