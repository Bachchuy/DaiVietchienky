# Danh Sách Nhiệm Vụ Theo Gitflow 6 Pha (`TASKS.md`)

> [!NOTE] **Trạng thái Tái thiết (`DEC-030`):** Mã nguồn thử nghiệm v3.5 cũ trên `main` đã được xóa sạch để xây dựng lại từ đầu theo **GDD v4.0** (`docs/gdd/14_production_roadmap_risks.md`), chuẩn **Godot 4.7 Native-First** (`.agents/skills/project-architecture/SKILL.md`), dùng tạm asset GC Rome chuyển đổi sang `.tres` (`res://assets_placeholder/gc_rome/` ở Pha 0–4) và phát triển qua **Gitflow 6 Pha**.
> **Quy tắc:** Mỗi task làm trên nhánh `feature/p<pha>-<slug>` tách từ `develop`; chạy test 3 bậc (`--suite=` $\to$ `run_tests.gd` $\to$ `--stress` + `F5` trên `release/*`); xong 1 task chỉ tick `[x]` và cập nhật `.ai/HANDOFF.md` (`<= 15` dòng); chỉ cập nhật `STATE.md` khi chốt Pha/`release/*`.

---

## PHA 0 — Khởi tạo Baseline, Hạ tầng Kiểm thử & Chuyển đổi Asset Tạm GC Rome (`v0.0.0`)

- [x] **P0-T1 (`feature/p0-bootstrap-tests`):** Khởi tạo cấu trúc 4 tầng (`autoload/`, `data/`, `sim/`, `game/`, `ui/`, `tests/`), cấu hình `InputMap` (`cancel`, `end_turn`, `undo`, `camera_*`, `fast_ai`) & `default_bus_layout.tres` (4 bus + `AudioEffectHardLimiter`) trong `project.godot`, xây dựng `GdTestCase` (`assert_button_reachable`, `push_click_control`) và `tests/run_tests.gd` (`--suite`, `--stress`).
  - `Nhánh:` `feature/p0-bootstrap-tests` (tách từ `develop` sau khi commit baseline `v0.0.0-gdd-v4` trên `main`)
  - `Đọc:` `docs/gdd/12_tech_architecture_data_save.md`, `project.godot`, `.agents/skills/project-architecture/references/templates.md`
  - `Sửa:` `project.godot`, `default_bus_layout.tres`, `tests/gd_test_case.gd`, `tests/run_tests.gd`, các thư mục rỗng 4 tầng
  - `Godot Native:` `InputMap` actions, `AudioBusLayout` + `AudioEffectHardLimiter`, `Viewport.push_input()` trong `GdTestCase`
  - `Test:` `.\godot.cmd --headless --script res://tests/run_tests.gd` *(0 failed)*

- [x] **P0-T2 (`feature/p0-rome-asset-converter`):** Viết công cụ chuyển đổi offline `tools/import_rome_placeholders.py` (+ helper `@tool` nếu cần) chuyển đổi địa hình, công trình, hoạt ảnh đơn vị (`standby/move/attack/hurt/die` từ BILE thành sprite sheet + `AtlasTexture` + `SpriteFrames`/`AnimationLibrary` `.tres`), khung UI 9-slice, icon kỹ năng/trạng thái, chân dung mẫu và âm thanh từ `D:\code\great-conqueror-rome\rome_godot_game\assets\` sang **tài nguyên chuẩn Godot** trong `res://assets_placeholder/gc_rome/`, ghi sổ `ASSETS.md` (`DEV_PLACEHOLDER`) và viết `tests/test_placeholder_assets.gd`. *(Cấm đưa parser `.bin`/`.xml` vào runtime game).*
  - `Nhánh:` `feature/p0-rome-asset-converter`
  - `Đọc:` `docs/gdd/13_asset_pipeline_ip.md`, `D:\code\great-conqueror-rome\docs\07_assets_inventory.md`, `ASSETS.md`
  - `Sửa:` `tools/import_rome_placeholders.py`, `assets_placeholder/gc_rome/**`, `ASSETS.md`, `tests/test_placeholder_assets.gd`
  - `Godot Native:` `AtlasTexture`, `SpriteFrames`, `AnimationLibrary`, `StyleBoxTexture` (`.tres` chuẩn Godot Editor)
  - `Test:` `--suite=placeholder_assets` $\to$ fast suite

---

## PHA 1 — Tầng Dữ liệu `.tres` & Không gian Hex / Sương mù

- [x] **P1-T1 (`feature/p1-data-defs`):** Định nghĩa toàn bộ Custom `Resource` (`.tres` có `@export_group`) chuẩn GDD v4.0: `TroopDef` (`min_attack/max_attack`, `counter_percent = 75`, `vs_city_*`, `vision_range`), `GeneralDef` (đủ 5 nhánh gồm `siege_mult`), `FacilityDef` & `StageFacilityDef` hợp nhất (`City/Fort/Camp/Dock` có `max_hp`), `StageDef` (`campaign_id`, `campaign_name`, `stage_order`, `theater`, `enable_fog`), `TacticDef`, `CodexEntryDef`, 4 bảng mới (`StrengthTableDef`, `MoraleTableDef`, `UnitLevelTableDef`, `AIArchetypeDef`), `DataRegistry` (`res://data/registry.tres`), cùng bộ `.tres` mồi cho màn lục chiến `10101` Bình Lệ Nguyên 1258 (gắn visual/audio tạm từ `res://assets_placeholder/gc_rome/`).
  - `Nhánh:` `feature/p1-data-defs`
  - `Đọc:` `docs/gdd/12_tech_architecture_data_save.md`, `docs/gdd/04_units_generals.md`, `.agents/skills/project-architecture/references/templates.md`
  - `Sửa:` `data/defs/*.gd`, `data/defs/**/*.tres`, `data/stages/10101_binh_le_nguyen/stage_10101.tres`, `data/registry.tres`, `tests/test_data_resources.gd`
  - `Godot Native:` Custom `Resource`, `@export_group`, `@export_enum`, `uid://`
  - `Test:` `--suite=data_resources` $\to$ fast suite

- [x] **P1-T2 (`feature/p1-hex-map-fog`):** Xây dựng `HexMath` (`Pointy-topped odd-r <-> Axial`), `BattleMapState` (9 địa hình, công trình có `building_hp`, `FogDisk` 3 cấp `UNEXPLORED/SHROUDED/VISIBLE`), và `HexGridNavigator` tận dụng `AStar2D` gốc Godot kết hợp luật `ZoC`/`CoC`, `Start-in-ZoC Withdrawal`, `ignore_zoc`/`devoid_zoc`, **bỏ kiểm tra chắn LOS vật lý**, và chặn địch ẩn khi `March`.
  - `Nhánh:` `feature/p1-hex-map-fog`
  - `Đọc:` `docs/gdd/05_maps_terrain_buildings.md`
  - `Sửa:` `sim/math/hex_math.gd`, `sim/map/battle_map_state.gd`, `sim/map/hex_grid_navigator.gd`, `tests/test_hex_math.gd`, `tests/test_hex_navigator.gd`, `tests/test_battle_map_state.gd`
  - `Godot Native:` `AStar2D` (`RefCounted` C++ của Godot), `Vector2i` Axial/Odd-r
  - `Test:` `--suite=hex,map_state` $\to$ fast suite

---

## PHA 2 — Lõi Chiến đấu, Sĩ khí, EXP & Vòng lặp 7 Pha (`Sim Core`)

- [x] **P2-T1 (`feature/p2-combat-morale-exp`):** Xây dựng `SeededRng` (`RandomNumberGenerator` lưu `seed/state`), `UnitCombatState` (`MoraleTable` 4 bậc, `effective_morale` floor, `TrappedLevel 0..3`, 7 cờ CC), `BattleUnit` (`Stack Shrink` thu hẹp `total_max_hp`, EXP `+16/+10/+8` & 6 cấp `ArmyLevelTable`), và `CombatResolver` (`pct_round`, `StrengthTable 1..300%`, `[eff_min, eff_max]`, giáp bão hòa, ma trận 6×5, `Flank`, `Crit`, `CHAOS ×1.20`, đồn trú `55%`, `BuildingDamage`, phản kích không giới hạn lần/vòng `75%`).
  - `Nhánh:` `feature/p2-combat-morale-exp`
  - `Đọc:` `docs/gdd/03_combat_rules.md`, `docs/gdd/04_units_generals.md`
  - `Sửa:` `sim/combat/seeded_rng.gd`, `sim/combat/unit_combat_state.gd`, `sim/combat/battle_unit.gd`, `sim/combat/combat_resolver.gd`, `sim/combat/morale_engine.gd`, `tests/test_combat_resolver.gd`, `tests/test_morale_engine.gd`
  - `Godot Native:` `RandomNumberGenerator` (`seed`/`state`), Typed GDScript `RefCounted`
  - `Test:` `--suite=combat,morale` $\to$ fast suite

- [x] **P2-T2 (`feature/p2-turn-loop-commands-save`):** Xây dựng `BattleContext`, `BattleGameController` (vòng lặp 7 pha gồm `MobilityCalc`, `CityRecovery`, `ArmyRecovery`, chiếm công trình trống tức thì), `BattleCommand` (`MarchCommand` Undo 5 điều kiện gồm khóa khi chạm địch ẩn, `Attack`, `CastSkill`, `Wait`, `EndTurn`), và `BattleSaveManager` (JSON 2 tầng tại `user://saves/` lưu `rng_seed/state`, `num_stacks`, `exp/level`, `building_hp`, `fog_explored`, `Dual-Backup .bak`).
  - `Nhánh:` `feature/p2-turn-loop-commands-save`
  - `Đọc:` `docs/gdd/02_core_loop_modes.md`, `docs/gdd/12_tech_architecture_data_save.md`
  - `Sửa:` `sim/loop/battle_context.gd`, `sim/loop/battle_game_controller.gd`, `sim/commands/*.gd`, `sim/save/battle_save_manager.gd`, `tests/test_battle_commands_and_replay.gd`, `tests/test_battle_game_controller.gd`, `tests/test_save_load.gd`
  - `Godot Native:` `FileAccess`, `DirAccess`, `JSON`, `ConfigFile`
  - `Test:` `--suite=commands,controller,save` $\to$ fast suite

---

## PHA 3 — Kịch bản Lục chiến `10101`, Utility AI & Đóng gói `release/v0.1.0-sim-core`

- [x] **P3-T1 (`feature/p3-scenario-10101`):** Xây dựng `ScenarioEventManager` (`AND/OR`, `triggered_event_ids`, `AlterTerrain`, `ApplyAreaEffect`, `SpawnReinforcements` BFS), `ScenarioVictoryEvaluator` (2 nhánh thắng, 4 nguyên nhân thua, 3 sao), và hoàn thiện dữ liệu `stage_10101.tres` Bình Lệ Nguyên (`campaign_id: tran_1258`, `theater: land`, `enable_fog = true`, Đồn Bình Lệ `Fort`, Trại Bạch Hạc `Camp`, `evt_10101_forest_ambush` đầu Vòng 4).
  - `Nhánh:` `feature/p3-scenario-10101`
  - `Đọc:` `docs/gdd/08_scenarios_history_narrative.md`
  - `Sửa:` `sim/scenario/scenario_event_manager.gd`, `sim/scenario/scenario_victory_evaluator.gd`, `data/stages/10101_binh_le_nguyen/stage_10101.tres`, `tests/test_scenario_events_and_victory.gd`
  - `Godot Native:` Sub-Resource `ScenarioEventDef` / `VictoryConditionDef`
  - `Test:` `--suite=scenario,slice01` $\to$ fast suite

- [x] **P3-T2 (`feature/p3-utility-ai`):** Xây dựng `AIVisibleMapView` (Zero Map-Hack tuân thủ `FogDisk` & bãi cọc/phục kích chưa lộ), `Generators` + `5 Evaluators` + `AIArchetypeDef` + quán tính `_last_unit_behavior`, nhiễu cộng tính RNG riêng, và hàng đợi hành động theo phe (`0.22s` / `0.12s` / `fast_ai`).
  - `Nhánh:` `feature/p3-utility-ai`
  - `Đọc:` `docs/gdd/06_ai.md`
  - `Sửa:` `sim/ai/*.gd`, `tests/test_ai_decision_matrix.gd`, `tests/test_slice01_binh_le_nguyen_and_ai.gd`
  - `Godot Native:` `RandomNumberGenerator` tách biệt khỏi Combat RNG
  - `Test:` `--suite=ai,slice01` $\to$ fast suite

- [x] **P3-REL (`release/v0.1.0-sim-core`):** Tạo nhánh `release/v0.1.0-sim-core` từ `develop`, chạy `.\godot.cmd --headless --script res://tests/run_tests.gd -- --stress` (100 trận AI-vs-AI + Replay 50 lượt khớp 100% không drift), merge vào `main` + `develop` và gắn tag **`v0.1.0-sim-core`**.
  - `Test:` `.\godot.cmd --headless --script res://tests/run_tests.gd -- --stress`

---

## PHA 4 — Phiên trận, Sa bàn `TileMapLayer`, `UnitView`, HUD Godot-Native & `release/v0.2.0-slice01`

- [x] **P4-T1 (`feature/p4-session-fsm`):** Dựng `BattleSession` (Node giữ `Sim`, phát Typed Signals, điều phối hàng đợi AI) và `BattleInputFSM` (7 trạng thái khép kín, đánh ngay 1 chạm `DEC-026`, bỏ `AimingTarget`, nối `InputMap`).
  - `Nhánh:` `feature/p4-session-fsm`
  - `Đọc:` `docs/gdd/09_ui_ux.md`, `docs/gdd/12_tech_architecture_data_save.md`
  - `Sửa:` `game/battle/battle_session.gd`, `game/battle/battle_input_fsm.gd`, `game/battle/battle_input_rules.gd`, `tests/test_battle_session.gd`, `tests/test_battle_input_fsm.gd`
  - `Godot Native:` Typed `signal`, `@export`, `InputEvent` + `InputMap`
  - `Test:` `--suite=fsm,session` $\to$ fast suite

- [x] **P4-T2 (`feature/p4-map-camera-units`):** Dựng `TileSet` Hexagon (`odd-r` Pointy-Topped) gắn **Custom Data Layers** từ `assets_placeholder/gc_rome/`, dựng `battle_map.tscn` & `stage_10101_map.tscn` (`TileMapLayer` + `@tool` đồng bộ 2 chiều `Marker2D`, lớp Công trình 2 trạng thái nguyên/vỡ, `FogOfWarLayer` 3 cấp, vùng đi xanh/đánh đỏ), `BattleCameraController` (`StrategicZoom < 0.65`, `Trauma^2`), và `unit_view.tscn` (`AnimatedSprite2D`/`AnimationPlayer` `.tres` + `FactionTint.gdshader` + thanh HP theo cờ/cấp + badge Sĩ khí/CC).
  - `Nhánh:` `feature/p4-map-camera-units`
  - `Đọc:` `docs/gdd/09_ui_ux.md`, `docs/gdd/10_art_style.md`
  - `Sửa:` `game/battle/map/*`, `game/battle/units/*`, `game/battle/battle_camera_controller.gd`, `data/stages/10101_binh_le_nguyen/stage_10101_map.tscn`, `tests/test_battle_camera.gd`, `tests/test_battle_map_view.gd`, `tests/test_unit_view.gd`
  - `Godot Native:` `TileMapLayer`, `TileSet` Custom Data Layers, `@tool`, `Marker2D`, `Camera2D`, `AnimatedSprite2D`, `ShaderMaterial`
  - `Test:` `--suite=camera,map_view,unit_view` $\to$ fast suite

- [x] **P4-T3 (`feature/p4-hud-fx-menu`):** Dựng `ui/common/theme.tres` (`StyleBoxTexture` 9-slice) & `modal_frame.tscn`, `top_bar.tscn`, `unit_inspector.tscn`, `command_dock.tscn`, màn Chiến dịch & Tóm tắt trận (`ui/campaign/*`), lõi kinh tế & xây thành 5 phân khu (`BattleEconomy`, `CityConstructionView`, `RecruitModal`, `+1 ĐỘI`), `CombatJuiceHelper` + hiệu ứng phản kích `"-X Phản"`, `BattleAudioManager`, `battle.tscn`, `scenes/main_menu.tscn`, cân bằng thủy chiến / vượt sông 2 lượt / HP phi tuyến 1–5 cờ, đồng bộ GDD và tinh gọn bộ test còn 13 suite lõi (`test_battle_smoke_e2e.gd`, `test_economy.gd`).
  - `Nhánh:` `feature/p4-hud-fx-menu`
  - `Đọc:` `docs/gdd/09_ui_ux.md`, `docs/gdd/11_audio_vfx.md`
  - `Sửa:` `autoload/*`, `ui/**`, `sim/economy/*`, `game/battle/**`, `scenes/main_menu.*`, `docs/gdd/*`, `tests/*`
  - `Godot Native:` `Theme` (`StyleBoxTexture`), `Control` Containers, `Shortcut`, `Tween`, `CPUParticles2D`, `AudioStreamPolyphonic`/`AudioStreamRandomizer`/`AudioStreamInteractive`
  - `Test:` `.\godot.cmd --headless --script res://tests/run_tests.gd` *(46 passed, 0 failed, 13 suites)*

- [x] **P4-REL (`release/v0.2.0-slice01`):** Đóng băng Vertical Slice `10101` (`16×12` sông Cà Lồ + phục binh Vòng 4 Lê Phụ Trần), chạy `--assets --stress` (`55 passed, 0 failed, 15 suites`), chốt `DEC-032`, merge `main` + `develop`, gắn tag **`v0.2.0-slice01`**.
  - `Test:` `.\godot.cmd --headless --script res://tests/run_tests.gd -- --assets --stress` *(55 passed, 0 failed, 15 suites)*

---

## PHA 5 — Thay Thế Mỹ Thuật Đại Việt Mẫu B (🛑 `DEC-022`) & Hoàn Thiện Kinh Tế P3

- [ ] **P5-T1 (`feature/p5-art-mau-b` — 🛑 CỔNG DỪNG HỎI NGƯỜI DÙNG):** *(Đã xong phần UI Kit Đại Việt Mẫu B, Design System `theme.tres`, font OFL, atlas 36 icon, tranh nền Main Menu & làm mới toàn bộ `ui/` + `scenes/` trên `feature/p5-ui-overhaul-health`)*. Phần còn lại: dựng Cutout Rig (`cutout-unit-rig`), Texture Atlas, Chiến thuyền, Bãi cọc, Công trình (`City/Fort/Camp/Dock`) & Địa hình Đại Việt trong `res://assets_clean/daiviet/`, cập nhật đường dẫn `.tres` thay dần `res://assets_placeholder/gc_rome/`.
  - `Nhánh:` `feature/p5-art-mau-b`
  - `Đọc:` `docs/gdd/10_art_style.md`, `docs/gdd/13_asset_pipeline_ip.md`, `.agents/skills/cutout-unit-rig/SKILL.md`
  - `Sửa:` `assets_clean/daiviet/**`, `game/battle/units/*`, `data/defs/**/*.tres`, `ASSETS.md`
  - `Godot Native:` Cutout `Node2D` bone hierarchy + `AnimationPlayer` + Texture Atlas
  - `Test:` `.\godot.cmd --headless --script res://tests/run_tests.gd -- --assets` + kiểm tra `F5`

- [x] **P5-T2 (`feature/p5-economy-p3`):** Hoàn thiện phần kinh tế & chiến thuật mở rộng P3 còn lại *(lõi `BattleEconomy`, `Coin/Food/Tech/Mana`, `MealFood`, `Starvation`, `Recruit`, `Replenish +1 ĐỘI` và Xây dựng Thành 5 phân khu đã xong sớm ở P4)*: bổ sung `RobAreaIncome`, `TradeCommand`, `ApplyTactic` (`Mana` toàn phe), `UnlockBattleTech`, nâng cấp công trình & hệ thống **Quân đoàn Cựu binh (`Veteran Corps`)**.
  - `Nhánh:` `feature/p5-economy-p3`
  - `Đọc:` `docs/gdd/07_economy_progression.md`
  - `Sửa:` `sim/economy/battle_economy.gd`, `sim/economy/battle_economy_commands.gd`, `ui/battle_hud/*`, `tests/test_economy.gd`
  - `Test:` `--suite=economy` $\to$ fast suite

---

## PHA 6 — Chiến Dịch Thời Trần 3 Chương (`tran_1258/1285/1288`) & Xuất Bản Sạch Bản Quyền (`v1.0.0-mvp`)

- [ ] **P6-T1 (`feature/p6-tran-campaign`) — ĐANG LÀM DỞ (đồng bộ 2026-12-10):** Biên tập các trận đánh ngắn theo 3 Chương kiểu EasyTech bằng `TileMapLayer` + `StageDef`, dựng `CampaignMenu` phân Chương, Tutorial ngữ cảnh & `Codex`.
  - `Đã xong:` **Chương 0 Tutorial** (`90101` Cơ bản, `90102` Chiến thuật, `90103` Kinh tế & Sương mù) với `test_tutorial.gd`; **Chương 1 `tran_1258`** (`10101` Bình Lệ Nguyên, `10102` Phù Lỗ, `10103` Đông Bộ Đầu, `10104` Quy Hóa) + `Codex` UI, đã merge vào `develop` (`71f6c3d`, nhánh `feature/p6-tran-campaign`); **Triều Đình / Danh Tướng / Hàng tướng** đã merge vào `develop` (`a494ae3`, nhánh `feature/p6-hang-tuong`) sau khi người dùng duyệt `F5` ngày 2026-12-10.
  - `Đã xong thêm (cùng nhánh hàng tướng):` 4 `GeneralDef` mới (`1003` Trần Nhật Duật, `1004` Trần Khánh Dư, `9002` Thoát Hoan, `9003` Toa Đô), `CapturedGenerals` + chiêu hàng giá +1 bậc, camera touch/pan & clamp LOD, `HexZocRules`, tách `TerrainCatalog`/`BattleCommandFactory` khỏi file sát trần 400 dòng.
  - `Còn lại:` Chương 2 Công thành & Kinh tế (`10201–10205`, nhánh planned `feature/p6-tran-1285`) và Chương 3 Thủy chiến – Thủy triều (`10301` Khả Ly, `10302` Vân Đồn, `10303` Đại Chiến Bạch Đằng 1288, `10304` Truy kích Nội Bàng).
  - `Nhánh:` `feature/p6-tran-campaign` (đã merge), `feature/p6-hang-tuong` (đã merge)
  - `Đọc:` `docs/gdd/08_scenarios_history_narrative.md`, `data/stages/10101_binh_le_nguyen/`
  - `Sửa:` `data/stages/**`, `data/registry.tres`, `ui/campaign/*`, `tests/test_tran_campaign.gd`
  - `Test:` `--suite=tran_campaign,economy,scenario` $\to$ fast suite *(sau merge: `92/92 passed, 19 suites`)*

- [ ] **P6-T2 (`feature/p6-ip-audit-export`):** Xóa bỏ hoàn toàn `res://assets_placeholder/gc_rome/`, chạy `AssetIpAuditor --strict-release` (`0%` placeholder/asset thương mại), tối ưu `export_presets.cfg` cho Web (HTML5/Wasm) & Android **60 FPS**.
  - **[B6 đang chặn](docs/audits/architecture-review/VERIFICATION_PLAN.md#b6) · DEC-034 còn mở.** Registry luật đã tách khỏi gói local. Cần đủ tài nguyên thay thế được duyệt, kiểm lại 5 bảng dev và mọi phụ thuộc, loại cả tài nguyên thử nghiệm ngoài `assets_placeholder/` rồi xác minh trên gói Web và Android khi được phép build. Giữ nguyên gói dev trong đợt audit.
  - `Nhánh:` `feature/p6-ip-audit-export`
  - `Đọc:` `docs/gdd/13_asset_pipeline_ip.md`, `export_presets.cfg`, `ASSETS.md`
  - `Sửa khi mở P6-T2:` xử lý `assets_placeholder/gc_rome/` sau khi có bộ thay thế, `tools/asset_ip_auditor.gd`, `export_presets.cfg`, `tests/test_release_export.gd`
  - `Test:` `--suite=release_export,tran_campaign` $\to$ fast suite

- [ ] **P6-REL (`release/v1.0.0-mvp`):** Release QA toàn bộ Chiến dịch Thời Trần 3 Chương (`tran_1258`, `tran_1285`, `tran_1288`), `.\godot.cmd --headless --script res://tests/run_tests.gd -- --stress`, kiểm tra `F5` từ `main_menu.tscn`, merge vào `main` + `develop`, gắn tag **`v1.0.0-mvp`**.
