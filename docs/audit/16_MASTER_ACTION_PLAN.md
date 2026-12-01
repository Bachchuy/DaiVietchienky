# 16 — KẾ HOẠCH HÀNH ĐỘNG TỔNG THỂ (MASTER ACTION PLAN)

---

## P0 — Critical Blockers (Xử lý khẩn cấp trước mọi phát triển tiếp theo)

| Task ID | Hạng mục | Findings liên quan | Phạm vi | Dependencies | Rủi ro | Bằng chứng & Tiêu chí nghiệm thu |
|---|---|---|---|---|---|---|
| **P0-01** | **Khóa rủi ro IP Repo & Cô lập `assets_placeholder`** | `SEC-01` | GitHub remote settings, `.gitignore`, `assets_placeholder/`, `LICENSE` | Quyết định chủ dự án | Mất đồng bộ máy dev khác nếu xóa khỏi Git đột ngột trước khi có bộ thay thế | Đặt repo GitHub sang Private (nếu đang Public); gỡ `assets_placeholder/gc_rome/` khỏi Git tracking (hoặc đẩy nhanh hoàn thành P2-01 thay sạch 100%) → `git ls-files assets_placeholder` = `0` trước khi public. |
| **P0-02** | **Dựng `AssetIpAuditor` & Khóa `export_presets.cfg`** | `AST-01`, `AST-02`, `AST-03` | `tools/`, `tests/test_release_export.gd`, `export_presets.cfg`, `ASSETS.md` | Không | Chặn nhầm file đang dùng nếu không quét đủ path động | `exclude_filter` chặn `tools/*,assets_clean/gpt_bach_dang/source_ai/*,assets_clean/hexcrown/*`; `AssetIpAuditor` chạy `EXIT=0` ở chế độ `dev` và chặn `100%` placeholder ở `--strict-release`; đồng bộ `ASSETS.md`. |
| **P0-03** | **Vá 2 lỗi `sim/` đã tái hiện (`clampi` địa hình & `TurnStart` MP)** | `GPL-01`, `GPL-02` | `sim/combat/combat_resolver.gd:186`, `sim/scenario/scenario_event_manager.gd:236-240`, `tests/` | Không | Thay đổi nhẹ cân bằng sát thương đầm lầy/sông cạn ở `10101` | `SWAMP`/`SHALLOW_RIVER`/`STAKED_WATER` tăng đúng `+10%`/`+15%` sát thương nhận; quân `SpawnReinforcements` ở `TurnStart`/`AfterAction` có `current_mp > 0`; bổ sung unit test pass `100%`. |
| **P0-04** | **Vá vòng đời `UnitView` chết & Khóa input Modal** | `ARC-02`, `ARC-03`, `UIX-03` | `game/battle/battle_fx_bridge.gd`, `unit_layer.gd`, `unit_view.gd`, `battle.gd`, `battle_input_fsm.gd`, `battle_camera_controller.gd`, `campaign_screen.gd` | Không | Cần đảm bảo `queue_free()` sau anim chết không làm treo tween/replay | Đòn kết liễu phát đúng `&"die"` + `die_fade` và floating damage đúng hex; modal mở khóa hoàn toàn phím tắt `Space`/`WASD`; click banner ở `CampaignScreen` hoạt động với 3 tham số. |

---

## P1 — Architecture & Gameplay Stabilization (Khôi phục nền tảng sạch trước Pha 5)

| Task ID | Hạng mục | Findings liên quan | Phạm vi | Dependencies | Rủi ro | Bằng chứng & Tiêu chí nghiệm thu |
|---|---|---|---|---|---|---|
| **P1-01** | **Chuẩn hóa `data/registry.tres` về `ExtResource` & dọn `build_seed_data_tres.gd`** | `ARC-01`, `AST-04` | `data/registry.tres`, `data/defs/**`, `data/stages/**`, `tools/build_seed_data_tres.gd` | Không | Mất dữ liệu nếu diff `registry.tres` vs file lẻ không kỹ | `registry.tres` dùng `100%` `ExtResource`; bảo toàn đúng bộ cân bằng `v0.2.0-slice01` (`StrengthTable` 1..500%, `10101`); sửa 1 trường trên `.tres` lẻ có hiệu lực ngay. |
| **P1-02** | **Tách ranh giới `Sim`–`Presentation` & hoàn thiện Save Schema** | `ARC-04`, `ARC-05`, `ARC-06`, `ARC-07` | `sim/economy/battle_economy.gd`, `battle_input_rules.gd`, `sim/save/battle_save_manager.gd`, `battle_session.gd`, `main_menu.gd` | `P1-01` | Gãy import path trong UI nếu không map đủ icon phân khu | `sim/` không còn chuỗi `"res://assets_placeholder/"`; logic tầm đi/đánh dùng 1 nguồn chung ở `sim/`; `BattleSaveManager` lưu đủ `tech_*/flat_*/passive_*`, `revealed_for_factions` và nối `player_profile`; `stage.ai_difficulty` & `stage.year` nối vào runtime. |
| **P1-03** | **Vá rò rỉ Fog, Pathfinding, AI & Scenario Evaluator** | `GPL-03`, `GPL-04`, `GPL-05`, `GPL-06`, `GPL-08` | `sim/ai/ai_utility_scorer.gd`, `ai_visible_map_view.gd`, `ai_faction_turn_planner.gd`, `sim/map/hex_grid_navigator.gd`, `sim/loop/battle_game_controller.gd`, `scenario_victory_evaluator.gd`, `hex_geometry_builder.gd`, `battle_map_view.gd` | `P0-03` | Thay đổi hành vi AI trên `10101` cần test cân bằng lại | `_estimate_exchange` dùng `dest_hex` & `CombatResolver.can_retaliate`; `is_in_enemy_coc` & `AIVisibleMapView` không lộ thông tin ngoài Fog; `find_strategic_path` không đi qua `DEEP_WATER`; `AfterAction` khóa Undo; `build_territory_borders` vẽ đủ 6 hướng; sông vector hiển thị trên trận. |
| **P1-04** | **Thêm Touch Pan/Pinch Mobile & Minh bạch Luật chơi UI** | `UIX-01`, `UIX-02`, `UIX-04`, `GDS-01` | `battle_camera_controller.gd`, `battle.gd`, `ui/battle_hud/*`, `ui/campaign/*` | `P0-04` | Tăng clutter nếu nhồi bảng vào màn hình chính | Có `InputEventScreenTouch`/`ScreenDrag` + chuột phải hủy chọn; `ResultModal` dịch tiếng Việt (`general_defeated` → văn bản chuẩn) + nút `VỀ CHIẾN DỊCH`; `UnitInspector` có `ScrollContainer`, tên phe thật, địa hình/`%`, sĩ khí `%`, trạng thái `is_embarked`; có `CombatLog` gọn; sửa `RecruitModal` auto-select & `PauseModal` save toast; chốt phạm vi kinh tế cho Slice `10101`. |
| **P1-05** | **Đồng bộ Tài liệu, Git Hygiene & Bộ Test Suite** | `DOC-01`, `TST-01`, `ARC-08` | `README.md`, `STATE.md`, `AGENTS.md`, `docs/gdd/00,01,14`, `tests/*` | `P0-02`..`P1-04` | Chiếm thời gian chạy test nếu không tối ưu fast suite | `README`/`STATE`/`GDD`/`AGENTS` khớp 100% thực tế; mọi `--suite=` trong `AGENTS.md` trả `EXIT=0`; fast suite chạy gọn `< 5s`; tách các file >350 dòng (`battle_map_state`, `unit_view`, `battle_map_view`, `recruit_modal`) dưới trần; dọn 12 nhánh cũ. |

---

## P2 — Production Quality (Pha 5: Mỹ thuật Đại Việt, Hiệu năng & Nền tảng)

| Task ID | Hạng mục | Findings liên quan | Phạm vi | Dependencies | Rủi ro | Bằng chứng & Tiêu chí nghiệm thu |
|---|---|---|---|---|---|---|
| **P2-01** | **Cổng Pha 5: Chốt Master Style & Pipeline Sản xuất Mẫu B** | `ART-01`, `AST-04`, `SEC-02` | `docs/art/`, `tools/`, `assets_clean/daiviet/`, `data/defs/` | `P0-01`, `P1-01`, Phê duyệt chủ dự án | Lệch phong cách nếu tạo nhiều asset khi chưa chốt master | Chốt 1 bộ style duy nhất; xây CLI pipeline manifest → tight atlas (mipmaps + padding) → `.tres` → `ASSETS.md`; thay 100% sprite, chân dung, công trình, UI, âm thanh màn `10101`; dọn `assets_clean/hexcrown/` & `source_ai/`. |
| **P2-02** | **Hoàn thiện Kỹ năng Tướng, Animation & Âm thanh theo Binh chủng** | `GPL-07`, `UIX-05`, `ARC-07` | `sim/commands/battle_commands.gd`, `battle_input_fsm.gd`, `unit_view.gd`, `unit_common_anims.tres`, `battle_audio_manager.gd` | `P2-01` | Sai lệch cân bằng khi tướng có skill riêng | 3 tướng màn `10101` có kỹ năng riêng biệt; `_execute_march` giữ `POST_MOVE_ACTION` nếu còn skill; bật lại `acted_dim`; sửa lật lunge theo `flip_h`; sửa `z_index` `UnitView` & ẩn `WorldHud` khi zoom chiến lược; BGM nén `.ogg` `< 2 MB` (`loop=true`). |
| **P2-03** | **Tối ưu Texture Memory, Shader FBM, AI & Kiểm thử thực địa Web/Android** | `PRF-01`, `PRF-02`, `ART-02`, `AST-05` | `map_ground_painter.gd`, `map_fog_painter.gd`, `map_edge_clouds.gd`, `water_flow.gdshader`, `hex_grid_navigator.gd`, `ai_faction_turn_planner.gd`, `export_presets.cfg` | `P2-01`, cài `ANDROID_HOME` + keystore | Shader bake thay đổi nhẹ thẩm mỹ mặt đất | Texture Memory giảm từ `350.49 MB` xuống `< 120 MB` trên desktop; AI `fast_ai` `< 50 ms` (hoặc chia frame); `water_flow` dùng world UV; `FogPainter`/`EdgeClouds` có early-out `discard`; đo đạt `>= 60 FPS` trên bản export WebGL2 & Android thật. |

---

## P3 — Long-Term Improvements (Sau khi Vertical Slice `10101` nghiệm thu)

| Task ID | Hạng mục | Findings liên quan | Phạm vi | Dependencies | Rủi ro | Bằng chứng & Tiêu chí nghiệm thu |
|---|---|---|---|---|---|---|
| **P3-01** | **Mở rộng Bạch Đằng 1288 (Thủy triều & Bãi cọc) & Chương I–III** | `GDS-01` | `data/stages/`, `sim/scenario/`, `game/battle/map/` | Nghiệm thu 100% Vertical Slice (`P2`) | Phình scope nếu làm quá sớm | Màn Bạch Đằng vận hành cơ chế thủy triều đổi địa hình theo vòng và `STAKED_WATER` chuẩn; mở khóa tiến độ sao chiến dịch qua `player_profile`. |
| **P3-02** | **Làm sạch Định danh Clean-Room & Mở rộng `Codex`/`Tactic`/`Tech`** | `SEC-02`, `GDS-01` | `data/defs/`, `sim/`, `ui/` | `P3-01` | Refactor lớn tên trường `.tres` cần migration script | Chuẩn hóa tên trường `fond_terrain`/`devoid_zoc`/`meal_food`/`StrengthTableDef`; kích hoạt `Sử sách` & `TacticDef` nếu giữ trong thiết kế chính thức. |
