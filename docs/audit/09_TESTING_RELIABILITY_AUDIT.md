# 09 — KIỂM TOÁN KIỂM THỬ & ĐỘ TIN CẬY (TESTING & RELIABILITY AUDIT)

Bằng chứng thực nghiệm: [01_test_fast.log](evidence/01_test_fast.log), [02_test_assets_stress.log](evidence/02_test_assets_stress.log), [03_suite_alias_check.log](evidence/03_suite_alias_check.log), [04_resource_scan.txt](evidence/04_resource_scan.txt), [12_sim_repro.txt](evidence/12_sim_repro.txt).

---

## 1. Kiểm kê & Kết quả chạy thực tế

| Hạng mục kiểm thử | Lệnh chạy thực tế | Kết quả | Thời gian | Ghi chú |
|---|---|---|---|---|
| **Godot Resource & UID Scan** | `audit_resource_scan.gd` | `293/293` load OK (`0` err, `0` uid warn) | ~5s | Xác nhận toàn bộ `.gd/.tscn/.tres/.gdshader` nạp sạch. |
| **Fast Suite (`run_tests.gd`)** | `.\godot.cmd --headless --script res://tests/run_tests.gd` | **46/46 PASS** (`13 suites`) | **16.09s** (baseline) / **22.45s** (chính thức) | `AGENTS.md` đặt chuẩn `< 2s` nhưng thực tế chậm hơn 8–11×. |
| **Full Assets + Stress Suite** | `.\godot.cmd --headless --script res://tests/run_tests.gd -- --assets --stress` | **55/55 PASS** (`15 suites`) | **373.6s (~6.2 phút)** | Pass đúng như `STATE.md`, nhưng thời gian quá lâu do 100 trận AI đồng bộ. |
| **Suite Aliases (`AGENTS.md`)** | Chạy lần lượt 23 tên trong bảng `--suite=` | **13 EXIT=0 / 10 EXIT=1** | — | `10` suite trả `FAIL: No matching test files found`: `slice01, fsm, session, hud, camera, juice, map_view, unit_view, tran_campaign, release_export`. |
| **Runtime Windowed Flow + AI** | `audit_capture.gd` (không headless, isolated `user://`) | Khởi động → MainMenu → Campaign → Briefing → Battle `10101` → Select/Move → Inspector → Facility → Round 6 (`is_battle_over=true`) | ~15s | Xác nhận chơi được nhiều lượt liên tiếp tới điều kiện thua `general_defeated`. |
| **Sim Bug Repro** | `audit_repro_sim.gd` | Tái hiện **2/3** bug High (`GPL-01`, `GPL-02`); **bác bỏ** mức High của ally-stacking (`GPL-08`) | ~2s | Chứng minh giá trị của kiểm chứng thực nghiệm thay vì suy đoán. |
| **Web / Android Export Test** | — | **NOT ATTEMPTED / BLOCKED** | — | Không chạy export để giữ nguyên tắc READ-ONLY & thiếu `ANDROID_HOME`/keystore. |

---

## 2. Đánh giá chất lượng bộ test hiện tại (`15` file `test_*.gd`)

### 2.1. Các bài test giá trị cao (Behavioral & Edge-Case thật)
- `test_hex_math.gd`, `test_hex_navigator.gd`: Kiểm tra rất tốt tọa độ âm, `Start-in-ZoC Withdrawal`, `ignore_zoc`, `devoid_zoc`, `CoC`, đi vòng núi cao, chặn phục kích địch ẩn + khóa Undo.
- `test_combat_resolver.gd`, `test_morale_engine.gd`: Đối chiếu công thức tay (GDD §3.8), rụng cờ, phản kích vô hạn lần/vòng, `ambush_forest`, `CHAOS`, `Flank 120°/180°`, `TrappedLevel 0..3`, `Decapitation Shock`.
- `test_battle_commands_and_replay.gd`, `test_battle_game_controller.gd`, `test_scenario_events_and_victory.gd`: Kiểm tra chuẩn 5 điều kiện khóa Undo, determinism replay khớp fingerprint, vòng 7 pha, sự kiện Round 4 + chống kích hoạt lặp sau save.
- `test_save_load.gd`: Kiểm tra tốt round-trip JSON, tiếp tục rút `combat_rng` và khôi phục `.bak` khi file hỏng.
- `test_battle_smoke_e2e.gd`: Smoke UI tương tác chuột thực (`push_click_control`, `assert_button_reachable`) qua các màn chính (dù đoạn đầu có dời tay `e202.hex` để ép giao tranh nhanh).

### 2.2. Test mang tính khẳng định implementation / Dễ vỡ / Che khuất khoảng trống
- `test_data_resources.gd`: Nhiều assertion kiểm đếm số lượng/giá trị cứng (`troops.size() == 12`, `base_hp == 160`) — dễ vỡ khi thêm nội dung mà không kiểm tra invariant nghiệp vụ tổng quát.
- `test_ai_decision_matrix.gd:148-150`: Test `test_ai_ambush_interception_stops_move_attack` tự nhồi lệnh vào `_pending_commands` thay vì để `AIUtilityScorer` tự lập kế hoạch `move_attack`.
- `test_stress_sim_core.gd`: Dùng `_strip_arng` bỏ qua `ai_rng` khi so fingerprint replay (chỉ kiểm tra replay lệnh trực tiếp, chưa kiểm tra determinism của bản thân AI planner).
- **Hiệu ứng "55/55 xanh nhưng vẫn lọt lỗi nghiêm trọng" (`TST-01`):**
  1. `10/23` suite thuộc `game/` và `ui/` (`fsm`, `session`, `hud`, `camera`, `juice`, `map_view`, `unit_view`, `tran_campaign`, `release_export`, `slice01`) không tồn tại sau đợt xóa 9 file test ở `P4-T3`.
  2. Không có test nào bao phủ các điểm lỗi đã xác nhận:
     - `CombatResolver` với `terrain_red_pct < 0` (`SWAMP`, `SHALLOW_RIVER`, `STAKED_WATER` → lọt `GPL-01`).
     - `SpawnReinforcements` ở pha `TurnStart` / `AfterAction` có `current_mp > 0` (→ lọt `GPL-02`).
     - `BattleFxBridge` + `UnitLayer` khi đánh chết mục tiêu hoặc chết do phản kích (→ lọt `ARC-02`).
     - `BattleInputFSM` & `BattleCameraController` khi modal đang mở (→ lọt `ARC-03`).
     - `CampaignScreen` click vào `MapBannerLayer` (→ lọt `UIX-03`).
     - `HexGeometryBuilder.build_territory_borders()` & `BattleMapView` vẽ sông vector (→ lọt `GPL-04`).
     - `BattleSaveManager` round-trip khi đơn vị có `tech_*`/`flat_*`/`passive_*` và `revealed_for_factions` (→ lọt `ARC-06`).
     - `AIUtilityScorer` tính sát thương khi `move_attack` sang ô địa hình khác và rò rỉ Fog công trình/CoC (→ lọt `GPL-03`, `GPL-05`).
     - `AssetIpAuditor` / kiểm tra phân biệt hoa thường `res://` / `export_presets.cfg` (→ lọt `AST-01`, `AST-02`).

---

## 3. Ma trận Test đề xuất bổ sung

| Ưu tiên | Tên Suite / Test Case đề xuất | Phạm vi bao phủ |
|---|---|---|
| **P0** | `test_release_export.gd` (`AssetIpAuditor`) | Quét hoa/thường `res://`, đồng bộ `ASSETS.md`, chặn `tools/*` & `source_ai/*` trong `export_presets.cfg`, chế độ `--strict-release` chặn `assets_placeholder/` & `hexcrown/`. |
| **P0** | `test_combat_resolver` + `test_scenario_events` mở rộng | `terrain_red_pct < 0` (`SWAMP/SHALLOW_RIVER/STAKED_WATER` tăng sát thương nhận); `SpawnReinforcements` ở `TurnStart`/`AfterAction` có `current_mp > 0`; `AfterAction` event khóa Undo. |
| **P1** | `test_battle_ui_and_fx.gd` (`--suite=fsm,hud,unit_view`) | Chết do đánh/phản kích phát đúng anim `&"die"` + không văng null; modal mở chặn phím `Space`/`WASD`; `CampaignScreen` nhận đủ 3 arg từ `banner_clicked`; `RecruitModal` chọn đúng lính đồn trú ngay lần mở đầu; `ResultModal` không hiện key thô. |
| **P1** | `test_hex_geometry_and_ai_fog.gd` | `build_territory_borders` đủ 6 cạnh giáp `region_id <= 1`; `is_in_enemy_coc` & `AIVisibleMapView` không lộ địch/công trình ngoài Fog; `AIUtilityScorer` dùng `dest_hex` cho `move_attack`. |
| **P2** | `test_save_load` mở rộng | Bảo toàn `tech_*`, `flat_*`, `passive_*`, `revealed_for_factions` qua Save/Load. |
