# Project Guidelines: Đại Việt Chiến Kỳ (`VietNamHistoryStrategy`)

**Stack:** Godot 4.7 | Typed GDScript 2.0 | `gl_compatibility` | Web (HTML5/Wasm) + Android | 60 FPS | Gitflow (`main` / `develop` / `feature/*` / `release/*`)

## Bảng Định Tuyến Nhanh (0 Tool-Call)
| Miền | Thư mục / File chính | Spec Code GDD (`docs/gdd/...`) | `--suite=` |
|---|---|---|---|
| `data` | `data/defs/`, `data/stages/`, `data/registry.tres`, `sim/data/` | `12_tech_architecture_data_save.md`, `04_units_generals.md` | `data_resources` |
| `hex` | `sim/math/hex_math.gd`, `sim/map/battle_map_state.gd`, `hex_grid_navigator.gd` (`AStar2D`) | `05_maps_terrain_buildings.md` | `hex,map_state` |
| `combat` | `sim/combat/combat_resolver.gd`, `morale_engine.gd`, `seeded_rng.gd`, `battle_unit.gd` | `03_combat_rules.md`, `04_units_generals.md` | `combat,morale` |
| `loop` | `sim/loop/battle_game_controller.gd`, `battle_context.gd`, `sim/commands/` | `02_core_loop_modes.md`, `12_tech_architecture_data_save.md` | `commands,controller` |
| `ai` | `sim/ai/`, `ai_visible_map_view.gd`, `scenario_director.gd` | `06_ai.md` | `ai,slice01` |
| `scenario` | `sim/scenario/scenario_event_manager.gd`, `scenario_victory_evaluator.gd`, `data/stages/` | `08_scenarios_history_narrative.md` | `scenario,slice01` |
| `economy` | `sim/economy/battle_economy.gd`, `sim/commands/battle_economy_commands.gd` | `07_economy_progression.md` | `economy` |
| `fsm` | `game/battle/battle_session.gd`, `battle_input_fsm.gd`, `InputMap` | `09_ui_ux.md` | `fsm,session` |
| `hud` | `ui/common/` (`theme.tres`, `modal_frame.*`), `ui/battle_hud/` | `09_ui_ux.md` | `hud,smoke` |
| `map/fx` | `game/battle/map/` (`TileMapLayer`), `game/battle/units/` (`SpriteFrames`/`AnimationLibrary`), `default_bus_layout.tres` | `10_art_style.md`, `11_audio_vfx.md` | `camera,juice,map_view,unit_view` |
| `save/meta` | `sim/save/battle_save_manager.gd`, `scenes/main_menu.tscn`, `ui/campaign/` | `12_tech_architecture_data_save.md` | `save,tran_campaign` |
| `assets/export` | `assets_placeholder/gc_rome/` *(Dev P0–4)*, `assets_clean/daiviet/` *(P5+)*, `export_presets.cfg`, `ASSETS.md` | `13_asset_pipeline_ip.md` | `placeholder_assets,release_export` |

## Kiến Trúc & Cấm Cứng
1. **4 tầng (`≤ 400` dòng/script):** `Data (.tres)` → `Sim (RefCounted, không Node, SeededRng tách VFX)` → `BattleSession (Node giữ Sim, signal)` → `Presentation (.tscn)`. Phụ thuộc có kiểu qua `@export`; cấm `get_node("/root/...")`; Autoload chỉ dịch vụ toàn cục (không state trận); phân biệt hoa/thường `res://`.
2. **Godot 4.7 Native-First & Editor-First:**
   - Tận dụng triệt để công cụ gốc Godot 4.7: `TileMapLayer` + `TileSet` Custom Data Layers, `AStar2D` trong `sim/`, Custom `Resource` (`.tres` + `uid://`), `@tool` + `Marker2D` biên tập màn chơi 2D, `AtlasTexture` + `SpriteFrames`/`AnimationLibrary` `.tres`, `Control` Containers + `theme.tres` (`StyleBoxTexture` 9-slice), `InputMap` `Shortcut`, `default_bus_layout.tres` + `AudioStreamRandomizer` / `AudioStreamPolyphonic` / `AudioStreamInteractive`.
   - Cấm tự viết parser nhị phân `.bin`/`.xml` (`BileSprite`) hay vẽ tay `_draw()` cho lính/UI lúc runtime khi node/resource gốc của Godot hỗ trợ trực tiếp; JSON chỉ dùng cho `user://` save & replay.
   - Modal: `PanelContainer > MarginContainer > VBoxContainer`, nội dung dài trong `ScrollContainer`, nút chính ngoài vùng cuộn, hỗ trợ `Enter`/`Esc`, cấm size cứng kèm `clip_contents`, dùng GUI Godot (không tự hit-test `_input`).
3. **Cấm thiết kế, Asset & IP (`DEC-022`, `DEC-026`, `DEC-028`, `DEC-030`):**
   - **Asset Tạm GC Rome (Pha 0–4) & Cổng dừng Asset (Pha 5):** Giai đoạn dev được phép chuyển đổi offline asset GC Rome thành tài nguyên chuẩn Godot trong `res://assets_placeholder/gc_rome/` (nhãn `DEV_PLACEHOLDER` trong `ASSETS.md`). Khi sang Pha 5 (`feature/p5-art-mau-b`), **bắt buộc dừng hỏi người dùng** chọn phương án & công cụ trước khi tạo asset Đại Việt mới (`res://assets_clean/daiviet/` Mẫu B); Pha 6 bật `AssetIpAuditor --strict-release` chặn `100%` placeholder.
   - **Học kiến trúc & cấu trúc cơ chế ngoài (`DEC-028`):** Được học kiến trúc kỹ thuật và cấu trúc cơ chế / dạng công thức toán học với hằng số & bảng số liệu `Fixture` tự đặt riêng; **cấm** sao chép nguyên văn code/tên hàm nội bộ hoặc nạp thẳng file `.bin`/`.xml` thô từ APK thương mại vào runtime.
   - **Không biết trước sát thương:** Cấm `CombatPreviewBox` & `AimingTarget`; chỉ dùng `UnitInspector` thô + đánh ngay 1 chạm.
4. **Đọc Spec & Skill có chọn lọc (Chống đốt quota):**
   - Chỉ đọc đúng Spec Code GDD thuộc miền ở bảng trên; **bỏ qua hoàn toàn** `docs/archive/**`, `docs/gdd/appendices/`, `docs/gdd/00_index.md`, `01_overview_vision.md`, `14_production_roadmap_risks.md` *(trừ khi task yêu cầu trực tiếp)*, `docs/assets/ASSET_CATALOG.md`, và **cấm đọc/grep/auto-build** `docs/archive/TONG_HOP_KE_HOACH_THIET_KE_GDD_3_4.md` hay `docs/TONG_HOP_GDD_4_0.md`.
   - Skill Godot: tận dụng `GodotPrompter` + tra [templates.md](.agents/skills/project-architecture/references/templates.md) và [cutout-unit-rig](.agents/skills/cutout-unit-rig/SKILL.md) (ở Pha 5). Chỉ đọc nguồn asset `D:\code\great-conqueror-rome\rome_godot_game\assets\` khi chạy công cụ chuyển đổi offline ở `P0-T2`.
   - **Không mặc định chụp hay mở ảnh PNG** trừ khi người dùng yêu cầu rõ ràng.

## Quy Trình Thực Thi Gọn (Gitflow + `Scope Lock` + Thang Test 3 Bậc)
1. **Gitflow:** `main` chỉ nhận merge từ `release/*` (gắn tag mốc ổn định). Mọi task làm trên `feature/p<pha>-<slug>` tách từ `develop`, pass test xong mới merge về `develop`.
2. **Đọc tối thiểu (`≤ 3–5` file):** Nhảy thẳng vào thẻ `Đọc:` của task ở `TASKS.md` hoặc đúng hàng bảng định tuyến; đọc đúng hàm/đoạn dòng cần sửa.
3. **Khóa phạm vi (`Scope Lock`):** Tự làm thẳng trong `Sửa:` / miền được giao; **dừng hỏi** nếu buộc sửa ngoài Scope, đổi kiến trúc hoặc tạo asset Đại Việt mới (Pha 5).
4. **Thang kiểm thử 3 bậc (Nhanh `< 2s`, không viết test thừa):**
   - **Phạm vi viết test:** Tập trung vào luật `sim/` dễ sai ngầm + 1 smoke UI nhẹ (`assert_button_reachable()` + `push_click_control()`) cho màn/modal mới; không viết test cho nhãn chữ, màu sắc hay chỉnh số liệu `.tres` nhỏ (kiểm tra bằng `F5`).
   - **Tách test nặng khỏi fast suite mặc định:** Các bài test giải mã nhiều ảnh/audio (`placeholder_assets`, `release_export`) và `stress` là **opt-in** — chỉ chạy khi có sửa đổi về asset/export/release hoặc khi truyền rõ `--suite=<tên>` / `--assets` / `--stress`.
   - **Bậc 1 (Đang làm tính năng / Fix nhỏ):** Chỉ chạy đúng 1 lần `.\godot.cmd --headless --script res://tests/run_tests.gd -- --suite=<miền>` (không chạy lặp lại ngay sau đó bằng full suite).
   - **Bậc 2 (Chốt Task / Merge `feature/*`):** Chạy 1 lần fast suite `.\godot.cmd --headless --script res://tests/run_tests.gd` (chỉ gồm `sim/` + smoke UI nhẹ); thêm `--assets` nếu task sửa asset/converter.
   - **Bậc 3 (Chốt nhánh `release/*`):** Thêm `--assets --stress` + checklist `F5` (2–3 bước) cho người dùng tự kiểm tra.
   - **Godot 4.7 Windows import CLI:** Dùng `.\godot.cmd --headless --editor --quit` thay vì `--headless --import` (vốn hay lỗi exit `3221225477` lúc đóng tiến trình trên Windows).
   - **Chống treo `--headless --script`:** `.\godot.cmd` tự gắn `--quit-after 600` khi chạy `--headless --script` (không có `--editor`/`--quit`) để tránh treo `SceneTree` nếu script văng `SCRIPT ERROR` trước `quit()`. Khi chạy lệnh có điểm kết thúc, luôn đặt `NotificationTimeoutSeconds` và dùng `manage_task(Action="kill")` nếu tiến trình bị kẹt.
5. **Tối giản `.md`:** Fix nhỏ → **không sửa file `.md` nào**; xong 1 Task → chỉ tick `[x]` 1 dòng ở `TASKS.md` + cập nhật `.ai/HANDOFF.md` (`≤ 15` dòng, `READY_FOR_CODEX_REVIEW`); chỉ cập nhật `STATE.md`/`DECISIONS.md` khi chốt cả 1 Pha/`release/*` hoặc có quyết định thiết kế lớn.
