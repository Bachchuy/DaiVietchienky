# HANDOFF — Đại Việt Chiến Kỳ
- **Status:** HANG_TUONG_MERGED / READY_FOR_NEXT_TASK
- **Branch:** `develop` (đã merge `--no-ff` `feature/p6-hang-tuong` tại `a494ae3`; nhánh feature giữ lại theo yêu cầu, đã push `origin`).
- **Completed (2026-12-10):**
  - Hàng tướng + 4 tướng mới (`1003` Trần Nhật Duật, `1004` Trần Khánh Dư, `9002` Thoát Hoan, `9003` Toa Đô) đã được người dùng duyệt `F5` và merge vào `develop`; kèm camera touch/pan & clamp LOD, `HexZocRules`, `TerrainCatalog`, `BattleCommandFactory`, stage data `10101–10104`.
  - Đồng bộ `STATE.md`, `TASKS.md` (P6-T1 ghi nhận phần đã xong + Chương 2/3 còn lại), `DECISIONS.md` (`DEC-033`/`DEC-034`), `ASSETS.md` (160/160 đường dẫn tồn tại thật; đã dọn 25 mục chết).
- **Verification:** Fast suite trên `develop` sau merge → **92 passed, 0 failed, 19 suites, 0 SCRIPT ERROR, 0 `ERROR:`**. 0 script `> 400` dòng (141 file / 24.3k dòng).
- **Next (ưu tiên):** `feature/p6-tran-1285` — Chương 2 Công thành & Kinh tế (`10201–10205`, luật rút lui `evacuate_units`). Song song: tách 7 file còn ≥ 388 dòng (`battle.gd`, `test_ai_decision_matrix.gd`, `tutorial_guide_panel.gd`, `battle_camera_controller.gd`, `build_seed_data_tres.gd`, `battle_input_fsm.gd`, `battle_map_view.gd`) và chốt xử lý nợ placeholder `DEC-034` (chặn chia sẻ repo/CI/export).
- **Chưa merge:** `codex/bach-dang-rebuild` (nhánh lạ, có worktree riêng) — cần người dùng xác nhận trước khi xoá/gộp.
