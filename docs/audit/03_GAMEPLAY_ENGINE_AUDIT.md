# 03 — KIỂM TOÁN CORE GAMEPLAY ENGINE (GAMEPLAY ENGINE AUDIT)

---

## 1. Hex Grid & Coordinate Systems

- **Hình học & Tọa độ (`sim/math/hex_math.gd`):** Dùng chuẩn **Pointy-top** (`odd_r`, hàng lẻ dịch phải `+0.5`), chuyển đổi chính xác `odd_r <-> axial <-> cube`, khoảng cách `hex_distance`, `hex_disk`, `hex_ring`, `axial_to_pixel`, `pixel_to_axial` (cả tọa độ âm — pass `test_hex_math.gd`).
- **Trùng lặp bảng kề & lỗi ranh giới:**
  - Bảng lân cận `odd_r` bị nhân bản tại 3 nơi (`hex_math.gd:8-25`, `hex_geometry_builder.gd:5-18`, `map_terrain_composer.gd:6-7,72-80`) với thứ tự quay ngược nhau (CW vs CCW), hiện chưa sai toán học nhưng tăng rủi ro lệch khi sửa.
  - **`GPL-04` (Medium, Confirmed):** `HexGeometryBuilder.build_territory_borders()` (`game/battle/map/hex_geometry_builder.gd:182-195`) bỏ qua ô `reg <= 1` nhưng lại chỉ duyệt `for d in range(3)` (3 hướng E, SE, SW), khiến viền lãnh thổ bị **mất toàn bộ cạnh Tây, Tây-Bắc, Đông-Bắc** khi giáp biển/ngoại bang (`reg <= 1`) hoặc mép trên/trái. Đồng thời `BattleMapView.bind_battle_map()` (`battle_map_view.gd:257,272`) trích `crop_rivers` nhưng lại truyền `[]` vào `_rebuild_vectors([], false, 1.35)` nên sông vector từ `vietnam_master_map.res` không hiển thị trên bản đồ trận.

---

## 2. Movement & Pathfinding (`HexGridNavigator` & `BattleMapState`)

- **Luật chạy tốt:** `ZoC` khóa bước kỵ/bộ binh (cho phép thoát khi đứng sẵn trong ZoC ở đầu bước đi), `devoid_zoc` của Tượng binh giải phóng ZoC cho đồng minh, `CoC` nhân đôi chi phí di chuyển, vượt sông 2 lượt (dừng ở bờ khi xuống nước, `+2` MP khi lên bờ), chặn phục kích địch ẩn trong sương mù và khóa `1-Step Undo`.
- **Các lỗi và bất cập đã phát hiện:**
  - **`GPL-05` (Medium, Likely — code trace):**
    1. `is_in_enemy_coc()` (`sim/map/hex_grid_navigator.gd:77-97`) không kiểm tra `map.is_unit_visible_to(...)`, nên quân địch ẩn thân trên ô `FORT` hoặc thành trì vẫn kích hoạt `CoC ×2` và **làm lộ vị trí** qua vùng highlight di chuyển.
    2. `find_strategic_path()` (`hex_grid_navigator.gd:349-351`) viết `if hex == unit.hex or (hex == goal_hex and (not blocked or map.get_unit_at(goal_hex) != null)): blocked = false` — cho phép quân bộ đi thẳng vào ô `DEEP_WATER` hoặc `HIGH_MOUNTAIN` bất khả xâm phạm nếu `goal_hex` đang có đơn vị đứng.
    3. Tham số `friendly_stakes_factions` không được truyền từ bất kỳ caller gameplay/UI/AI nào (`battle_commands.gd:38,59-60`, `battle_input_rules.gd:51`, `ai_visible_map_view.gd:110`), khiến thuyền đồng minh đi qua `STAKED_WATER` của chính mình vẫn bị tính `4 MP` thay vì `2 MP`.
    4. `MarchCommand.validate()` (`battle_commands.gd:34`) không kiểm tra `u.has_moved`.
  - **`GPL-08` (Low, Confirmed / Guarded — xem [12_sim_repro.txt](evidence/12_sim_repro.txt)):** `resolve_march_path()` (`hex_grid_navigator.gd:279-287`) trả về `prev_hex` khi gặp phục kích mà không kiểm tra `prev_hex` có đồng minh đứng hay không. Kiểm chứng thực tế (`[REPRO-A]`) cho thấy hiện tại **không xảy ra lỗi chồng quân** vì `BattleMapState.is_unit_visible_to` (`battle_map_state.gd:358`) luôn soi lộ mọi kẻ địch ở khoảng cách `<= 1` với đồng minh (`is_vis_before = true`, `ambushed = false`). Dù vậy vẫn nên bổ sung guard lùi về ô trống phòng trường hợp luật tầm nhìn thay đổi.
  - **`ARC-08` / Hiệu năng pathfinding:** `HexGridNavigator` giữ `AStar2D` nhưng `compute_reachable_hexes` chỉ mượn danh sách kề của `AStar2D` rồi chạy Dijkstra với hàng đợi mảng tìm min tuyến tính O(V²), và mỗi `MarchCommand` gọi lại `compute_reachable_hexes` tới `3` lần (`validate` ×2 + `find_tactical_path`).

---

## 3. Combat System, Morale & RNG

- **Điểm đạt chuẩn:** Ma trận khắc chế 6×5, giáp bão hòa `calc_armor_factor`, non-linear stack HP (`5` ngưỡng cờ `StrengthTable` 1–500%), phản kích vô hạn lần/vòng (tỷ lệ `75%`, chặn bởi `CHAOS` và `ambush_forest`), `Flank 120°/180°`, `TrappedLevel 0..3`, `Decapitation Shock` và `SeededRng` determinism.
- **Lỗi nghiêm trọng đã tái hiện:**
  - **`GPL-01` (High, Confirmed — xem `[REPRO-B]` tại [12_sim_repro.txt](evidence/12_sim_repro.txt)):** Trong `CombatResolver.calc_damage_to_army()` (`sim/combat/combat_resolver.gd:186`), dòng:
    ```gdscript
    var env_red: int = clampi(int(params.get("terrain_red_pct", 0)) + fac_red + int(params.get("wonder_red_pct", 0)), 0, 80)
    ```
    đã ép cận dưới bằng `0`, triệt tiêu hoàn toàn các hình phạt tăng sát thương nhận của `SWAMP` (`-10%`), `SHALLOW_RIVER` (`-10%`) và `STAKED_WATER` (`-15%`) khai báo ở `BattleMapState` (`battle_map_state.gd:9-12,161-162`). Kết quả chạy thử thực tế với cùng input (`eff_def=10, atk_roll=100`): sát thương trên `PLAINS` (`90`), `SWAMP` (`90`), `SHALLOW_RIVER` (`90`) và `STAKED_WATER` (`90`) **bằng nhau tuyệt đối**.
  - **Đồng bộ FX kết liễu (`ARC-02`):** Đã ghi nhận ở Chương 02 — sát thương và chết trong `sim/` xử lý đúng, nhưng `BattleFxBridge` xóa `UnitView` trước khi chạy animation/VFX.

---

## 4. Turn System, Commands & Scenario Loop

- **Chu kỳ 7 pha & End Turn:** Vận hành chặt chẽ qua `BattleGameController`, 100 trận AI-vs-AI trong stress test đều kết thúc hợp lệ không deadlock (`02_test_assets_stress.log`).
- **Các lỗi phát hiện:**
  - **`GPL-02` (High, Confirmed — xem `[REPRO-C]` tại [12_sim_repro.txt](evidence/12_sim_repro.txt)):** `ScenarioEventManager._exec_spawn_reinforcements()` (`scenario_event_manager.gd:236-240`) gọi `BattleUnit.setup(...)` mà không khởi tạo `current_mp` (mặc định `0`). Vì `_begin_faction_turn()` cấp MP cho quân hiện hữu ở `battle_game_controller.gd:33` **trước** khi chạy `_run_scenario_phase(&"TurnStart")` ở dòng `53`, mọi quân tiếp viện xuất hiện ở pha `TurnStart` hoặc `AfterAction` đều bị `current_mp == 0` (đã tái hiện ở Round 2 `TurnStart`: `spawned_id=209, current_mp=0`).
  - **`GPL-06` (Medium, Likely — code trace):**
    1. `_run_scenario_phase(&"AfterAction")` (`battle_game_controller.gd:94`) chạy sau khi đã lưu `_last_march_cmd` (`87-88`), nên nếu bước đi kích hoạt sự kiện kịch bản `once = true`, người chơi vẫn có thể `Undo` quay về ô cũ trong khi hiệu ứng sự kiện không thể đảo ngược.
    2. `ScenarioVictoryEvaluator` (`scenario_victory_evaluator.gd:63-85`) so sánh tồn kho sống với `initial_enemy_unit_count` / `initial_player_total_hp` lúc đầu trận mà không cộng quân tăng viện/tuyển thêm — làm sai tỷ lệ `% kill` và `% mất HP` tính sao khi có chiêu mộ hoặc tiếp viện (như Lê Phụ Trần ở Vòng 4). Đồng thời `_end_round()` tăng `current_round` vượt `max_rounds` (`11/10`) trước khi đánh giá hết giờ.
  - **`GPL-07` (Medium, Confirmed):** `CastSkillCommand` (`battle_commands.gd:222-267`) là stub đồng nhất (mọi tướng bỏ qua `target_hex` và `unique_skill_id`, chỉ `+1` sĩ khí trong bán kính aura); đồng thời `_execute_march` (`battle_input_fsm.gd:312`) tự động gọi `WaitCommand` nếu `post_attacks.is_empty()` mà không kiểm tra `compute_skill_target_hexes()`, khiến tướng di chuyển xong bị khóa luôn nút `MƯU LƯỢC`.

---

## 5. AI System (`AIFactionTurnPlanner`, `AIUtilityScorer`, `AIVisibleMapView`)

- **Kiến trúc tốt:** `AIVisibleMapView` lọc unit địch theo `FogState` và `is_unit_visible_to` (tránh map-hack đối với vị trí quân).
- **Vấn đề thực tế:**
  - **`GPL-03` (High, Likely — code trace):** `AIUtilityScorer._estimate_exchange()` (`sim/ai/ai_utility_scorer.gd:283-333`) truyền `attacker` với **`attacker.hex` cũ** (chưa di chuyển) vào `calc_effective_attack_range` ở dòng `291` khi đánh giá `move_attack`, khiến AI đánh giá sai lực công khi bước lên Đồi (`+10%`), Đầm lầy (`-15%`), `fond_terrain` (`+15%`) hoặc lội sông (`is_embarked` ×0.50). Hàm này cũng bỏ qua `calc_situational_damage_mult`, `Flank`, `vs_city_army` và `ambush_forest`.
  - **`GPL-05` (phần AI):** `AIVisibleMapView.build()` (`ai_visible_map_view.gd:25,59-60`) nạp toàn bộ danh sách công trình không lọc Fog, làm lộ `owner_faction_id` và `has_active_wall()` của thành trì nằm ngoài tầm nhìn.
  - **`GPL-06` (phần AI):** Khi `MarchCommand` trong kế hoạch `move_attack` bị chặn giữa chừng (`final_hex != dest_hex`), `ai_faction_turn_planner.gd:83` xóa `_pending_commands` mà không xếp lại unit vào đầu `_ready_unit_ids` để đánh giá đánh tại chỗ.
  - **Quan sát thực tế trên màn `10101` (`11_perf_capture.json`):** Khi người chơi không phản công (chỉ `End Turn`), AI Mông Cổ chủ động vượt sông, đánh bại chủ tướng phe ta ở Round 6 (`general_defeated`). Tuy nhiên lượt AI đồng bộ tốn `90–276 ms` CPU (`fast_ai = true`) ngay trên map nhỏ `16×12` (`PRF-02`).

---

## 6. Bảng phân loại các hệ thống bổ sung (Phase 2.6)

| # | Hệ thống | Phân loại | Bằng chứng (`file:dòng`) | Mô tả chính xác mức độ hoàn thiện |
|---|---|---|---|---|
| 1 | **Economy** | **PARTIAL** | `sim/economy/battle_economy.gd:1-339`, `sim/economy/battle_economy_commands.gd:77-167`, `ui/battle_hud/city_construction_view.gd` | Chạy đầy đủ cho phe người chơi: `Coin/Food/Tech`, `meal_food` upkeep, `Starvation`, nâng cấp Thành Lv1–4, 5 Phân khu × 2 công trình phụ tác động lên thu nhập và combat. **Thiếu:** AI không dùng kinh tế; `Mana` không có lệnh tiêu; chưa có `TradeCommand`/`RobAreaIncome`. |
| 2 | **Recruitment** | **PARTIAL** | `sim/economy/battle_economy.gd:263-339`, `battle_economy_commands.gd:6-75`, `ui/battle_hud/recruit_modal.gd` | Người chơi tuyển lính bộ/thủy và bù `+1 ĐỘI` (`ReplenishCommand`) hoạt động đầy đủ qua `RecruitModal` / `CommandDock`. **Thiếu:** AI không tuyển/bù quân; không gán được tướng lúc tuyển (`general = null`). |
| 3 | **Generals** | **PARTIAL** | `data/defs/general_def.gd:1-55`, `data/registry.tres:241-376`, `sim/combat/battle_unit.gd`, `morale_engine.gd:110-174` | Tướng trong trận hoạt động đầy đủ (`command_stat`, `luck`, `general_hp_pct`, `CommandProfile`, aura, `Decapitation Shock`, 5 cờ, pin chân dung). **Thiếu:** Tiến trình meta ngoài trận (Level 1–50, Rank, Title, Trang bị, Duyên phận). |
| 4 | **Skills** | **PROTOTYPE** | `sim/commands/battle_commands.gd:222-267`, `data/defs/tactic_def.gd`, `game/battle/battle_input_fsm.gd:183-199` | `CastSkillCommand` đã nối UI/FSM/AI nhưng toàn bộ tướng dùng chung 1 stub `+1` sĩ khí (`target_hex` và `unique_skill_id` bị bỏ qua). `TacticDef` (`ApplyTactic` tiêu `Mana`) chưa có command/UI. |
| 5 | **Technology** | **NOT_IMPLEMENTED** | `sim/combat/battle_unit.gd:23-25`, `sim/economy/battle_economy.gd:17,30` | Chỉ mới có tiền tệ `tech` để xây phân khu và 3 biến stub `tech_hp/tech_attack/tech_defense = 0` trên `BattleUnit`. Chưa có cây công nghệ hay `UnlockBattleTech`. |
| 6 | **Diplomacy** | **NOT_IMPLEMENTED** | `sim/loop/battle_context.gd:79,184-189` | Chỉ có mảng rỗng `allies` hỗ trợ kiểm tra đồng minh trong `MapState`; không có dữ liệu, cơ chế hay UI ngoại giao. |
| 7 | **Campaign** | **PROTOTYPE** | `ui/campaign/campaign_screen.gd`, `stage_briefing_screen.gd`, `autoload/scene_router.gd` | Có luồng màn hình Chiến dịch → Briefing → Trận đánh, nhưng mới có duy nhất 1 màn `10101`, các chương/màn khác khóa cứng, chưa lưu tiến độ sao và nút `banner_clicked` lỗi chữ ký (`UIX-03`). |
| 8 | **Conquest** | **DOCUMENTED_ONLY** | `docs/gdd/02_core_loop_modes.md`, `07_economy_progression.md` | Chỉ tồn tại trong tài liệu GDD, không có code/scene/data. |
| 9 | **Scenario** | **IMPLEMENTED** | `sim/scenario/scenario_event_manager.gd:1-300`, `scenario_victory_evaluator.gd:1-147`, `data/stages/10101_binh_le_nguyen/stage_10101.tres` | Đầy đủ điều kiện `AND/OR`, 5 action (`CameraFocus`, `PlayDialogue`, `AlterTerrain`, `ApplyAreaEffect`, `SpawnReinforcements`), thắng/thua/3 sao, lưu `triggered_event_ids`. *(Còn lỗi `GPL-02`, `GPL-06`.)* |
| 10 | **Fog of War** | **IMPLEMENTED** | `sim/map/battle_map_state.gd:289-400`, `hex_grid_navigator.gd`, `ai_visible_map_view.gd` | 3 trạng thái `FogDisk`, đồi `+1` tầm nhìn, ẩn thân rừng/đầm, phục kích khi hành quân, lưu/nạp Fog. *(Còn lỗi rò rỉ CoC & công trình `GPL-05`.)* |
| 11 | **Save/Load** | **PARTIAL** | `sim/save/battle_save_manager.gd:1-286`, `game/battle/battle_session.gd:76-102`, `scenes/main_menu.gd:45-49` | Lưu/tải giữa trận (`battle_session.json` + `.bak` dual-backup) hoạt động ổn định và khớp fingerprint. **Thiếu:** `player_profile` chưa nối runtime, bỏ sót field `tech_*/flat_*/passive_*` và `_last_march_cmd` (`ARC-06`). |
