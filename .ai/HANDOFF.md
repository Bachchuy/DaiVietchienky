# HANDOFF — Đại Việt Chiến Kỳ
- **Status:** READY_FOR_USER_F5
- **Branch:** `feature/p6-hang-tuong` (đã push `origin`; `develop` đã push đồng bộ; 21 nhánh local đã merge đã xoá, giữ `codex/bach-dang-rebuild` chưa merge). Chưa merge Hàng tướng vào `develop` — chờ người dùng `F5`.
- **Completed (2026-12-10, rà soát + dọn dự án):**
  - Commit working tree cũ `e0b94fc` (camera/navigator/UI/stage data) + push `develop` & `feature/p6-hang-tuong`.
  - Đồng bộ `STATE.md`/`TASKS.md`: Chương 0 Tutorial + Chương 1 `tran_1258` đã xong và merge `develop` (`71f6c3d`); `P6-T1` còn Chương 2/3. Thêm `DEC-033` (Tutorial + Triều Đình/Hàng tướng), `DEC-034` (nợ placeholder local-only OPEN).
  - `ASSETS.md`: xoá mục `data/battles/*.json` chết; ghi rõ placeholder local-only + shader `faction_tint` trùng lặp bản GPL ở `hexcrown/`. Rà soát lần 2: dọn nốt **25 mục trỏ file không tồn tại** (defs v3.5 đã hợp nhất, troop 40105/40106, tướng 1005–1007, codex/stage layout cũ `10101_bach_dang`…), thay bằng 8 dòng stage hiện hành (Chương 1 + Tutorial), sửa số liệu `DataRegistry` (11 tướng/11 công trình/7 màn/4 AI archetype) và ghi chú kế hoạch Chương 2/3; 160/160 đường dẫn trong bảng giờ tồn tại thật.
  - Tách file sát trần 400: `UnitInspectorPanel` 386→286 (`TerrainCatalog`), `HexGridNavigator` 387→355 (`HexZocRules`), `BattleCommands` 389→344 (`BattleCommandFactory`); kèm `.uid` mới. API cũ giữ nguyên qua wrapper.
- **Verification:** `.\godot.cmd --headless --script res://tests/run_tests.gd` → **92/92 passed, 19 suites, 0 SCRIPT ERROR**. Còn 7 file ≥388 dòng cần tách có kế hoạch riêng (`battle.gd`, `test_ai_decision_matrix.gd`, `tutorial_guide_panel.gd`, `battle_camera_controller.gd`, `build_seed_data_tres.gd`, `battle_input_fsm.gd`, `battle_map_view.gd`).
- **Next:** Người dùng `F5` kiểm tra Hàng tướng + camera → duyệt merge vào `develop` → Gói C (`feature/p6-tran-1285` — Chương 2). Song song cần chốt xử lý nợ placeholder (`DEC-034`) trước khi chia sẻ repo/CI/export.
