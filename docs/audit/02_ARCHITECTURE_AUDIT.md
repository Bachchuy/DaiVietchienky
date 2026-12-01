# 02 — KIỂM TOÁN KIẾN TRÚC GODOT (ARCHITECTURE AUDIT)

---

## 1. Kiến trúc Module & Phân tầng (Module Architecture)

Dự án đặt mục tiêu kiến trúc 4 tầng một chiều: **`Data (.tres)` → `Sim (RefCounted)` → `BattleSession (Node)` → `Presentation (.tscn / UI)`**. Kiểm toán từng tầng cho thấy lõi `sim/` giữ kỷ luật tốt, nhưng ranh giới giữa `Data`, `BattleSession` và `Presentation` xuất hiện nhiều vết nứt.

### 1.1. Những điểm kiến trúc đang làm tốt (Cần bảo toàn)
- **Tầng `sim/` thuần `RefCounted` (`21/21` script):** Không có bất kỳ tham chiếu nào tới `Node`, `Control`, `Node2D`, `SceneTree`, `game/`, `ui/`, `autoload/` hay `.tscn`. Toàn bộ chiến đấu, tìm đường, kinh tế, kịch bản, AI và lưu/nạp chạy được 100% ở headless mode.
- **Tách RNG & Deterministic Replay:** `BattleContext` (`sim/loop/battle_context.gd:9-10`) tách `combat_rng` và `ai_rng` khỏi `_fx_rng` ở tầng Presentation (`game/battle/effects/combat_juice_helper.gd:22`), kèm `compute_state_fingerprint()` và `BattleGameController.replay_from_history()`.
- **Command Pattern nhất quán từ UI & AI:** Toàn bộ thao tác thay đổi state từ `CommandDock`, `RecruitModal`, `CityConstructionView`, `BattleScreen` và `AIFactionTurnPlanner` đều đi qua `BattleSession.submit_command()`. Không tìm thấy UI nào tự sửa HP hay vị trí quân trực tiếp.
- **Per-instance ShaderMaterial:** `UnitView._ensure_unique_shader_material()` (`game/battle/units/unit_view.gd:160-162`) gọi `.duplicate()` đúng cách để màu phe không rò rỉ giữa các `UnitView`.

### 1.2. Các vi phạm & điểm yếu kiến trúc phát hiện

| ID | Mức độ | Tin cậy | Tóm tắt & Bằng chứng |
|---|---|---|---|
| **`ARC-01`** | **High** | Confirmed | **Dual Source of Truth trong `data/registry.tres`:** Thay vì dùng `ExtResource` trỏ tới `data/defs/troops/*.tres`, `generals/*.tres`, `stages/10101_binh_le_nguyen/stage_10101.tres`, file `data/registry.tres:63-1605` nhúng toàn bộ dữ liệu thành `[sub_resource]` nội tuyến. Designer sửa `stage_10101.tres` trong Inspector sẽ **không có tác dụng** khi chạy game (vốn nạp `registry.tres`), phá vỡ nguyên tắc Editor-First (`DEC-023`). |
| **`ARC-02`** | **High** | Confirmed | **Đứt gãy vòng đời `UnitView` khi kết liễu (`BattleFxBridge` vs `UnitLayer`):** `BattleFxBridge._on_command_executed` (`game/battle/battle_fx_bridge.gd:102-104`) gọi `unit_layer.sync_all_units()` **trước** `_handle_attack_fx(res)`. `UnitLayer` (`unit_layer.gd:36-42`) `queue_free()` ngay mọi `UnitView` chết. Hậu quả: `_handle_attack_fx` gặp `def_uv == null`, bỏ qua `hurt`/hit-flash/hit-stop, rơi vị trí floating damage về `atk_uv.position` (hoặc `(0,0)`), và không bao giờ phát anim chết. Cộng thêm `unit_view.gd:337` kiểm tra `&"death"` trong khi `SpriteFrames` định nghĩa `&"die"` (`infantry_spearman_frames.tres:222`). |
| **`ARC-03`** | **High** | Confirmed | **Thiếu khóa Input tập trung khi mở Modal:** `BattleScreen._unhandled_input` (`battle.gd:132-138`) chặn click trái khi modal/inspector/recruit mở, nhưng `BattleInputFSM._unhandled_input` (`battle_input_fsm.gd:55-84`) và `BattleCameraController._unhandled_input/_process` (`battle_camera_controller.gd:138-196`) không bị khóa — bấm `Space` vẫn kết thúc lượt ngầm sau lưng modal, `WASD`/wheel vẫn di chuyển camera, và `modal_cancel_requested` (`battle_input_fsm.gd:180`) không có listener. |
| **`ARC-04`** | **Medium** | Confirmed | **`sim/` hardcode đường dẫn tài nguyên Presentation:** `sim/economy/battle_economy.gd:15-72` chứa 15 đường dẫn `"res://assets_placeholder/gc_rome/facilities/*.tres"` ngay trong `const DISTRICTS`, buộc tầng `sim/` phụ thuộc trực tiếp vào thư mục asset tạm. |
| **`ARC-05`** | **Medium** | Confirmed | **Logic luật chiến thuật đặt sai tầng & phân tán:** `BattleInputRules` (`game/battle/battle_input_rules.gd:1-112`) giữ logic tính tầm đi/đánh/tầm nhìn ở tầng `game/` và được `ui/battle_hud/command_dock.gd:105` gọi trực tiếp, trùng lặp một phần với `AIVisibleMapView` (`sim/ai/`) và `BattleCommands` (`sim/commands/`). |
| **`ARC-06`** | **Medium** | Confirmed | **Save Schema & Profile thiếu đồng bộ:** `BattleSaveManager` (`sim/save/battle_save_manager.gd:122-135,244-266`) bỏ sót các field buff/tech runtime của `BattleUnit` (`max_stacks`, `exp_mult`, `tech_*`, `general_gear_defense`, `flat_*`, `passive_*`) và `revealed_for_factions` của `MapUnitPresence`. `save_player_profile`/`load_player_profile` chưa nối vào runtime; `scenes/main_menu.gd:48` hardcode đường dẫn `"user://saves/battle_session.json"`. |
| **`ARC-07`** | **Medium** | Confirmed | **Tham số Data/Stage bị bỏ rơi khi nối sang Session/FX:** `BattleSession.start_battle_with_stage` (`battle_session.gd:56-73`) không đọc `stage.ai_difficulty`; `BattleFxBridge` không truyền `stage.year` sang `CombatJuiceHelper`/`BattleAudioManager` (nên era-gating `>= 1400` luôn dùng mặc định `1258`) và hardcode `&"attack_sword"` / `&"march_infantry"` (`battle_fx_bridge.gd:91,184`) bỏ qua `TroopDef.attack_sound`/`move_sound`; `stage_10101_map.tscn` là scene rỗng 5 dòng không được dùng. |
| **`ARC-08`** | **Medium** | Confirmed | **FSM có 3 state đồng bộ dư thừa & áp lực trần 400 dòng:** `BattleInputFSM` khai báo `MOVING`, `ATTACKING`, `EXECUTE_SKILL` (`battle_input_fsm.gd:5-13,304-347`) nhưng reset ngay trong cùng frame khi lệnh thực thi đồng bộ (trái với tween chạy bất đồng bộ trên `UnitView`); `BattleScreen._wire_signals` (`battle.gd:56-129`) dùng ~15 lambda ẩn danh; nhiều nơi fail im lặng không `push_warning`; 5 file đã đạt `378–400` dòng (`battle_map_state.gd` = `400`, `unit_view.gd` = `399`, `battle_map_view.gd` = `390`, `build_seed_data_tres.gd` = `385`, `recruit_modal.gd` = `378`). |

---

## 2. Đánh giá đặc thù Godot 4.7

- **Scene Tree & Autoload:** Chỉ có 2 Autoload gọn nhẹ (`SceneRouter`, `AudioService`), không lạm dụng singleton lưu state trận. Chuyển scene qua `SceneRouter._change_scene()` dùng `change_scene_to_file()`.
- **Biên dịch script & Autoload (quan sát thực tế khi kiểm toán):** Bất kỳ script headless/tool nào (`SceneTree`) gõ kiểu tĩnh tới class có dùng `SceneRouter` hoặc `AudioService` (ví dụ `StageBriefingScreen`, `BattleScreen`) ở top-level sẽ lỗi biên dịch `"Identifier not found: SceneRouter/AudioService"` nếu chạy qua `--script` trước khi autoloads kịp nạp (`tests/run_tests.gd` né được nhờ `load(path)` deferred bên trong `_run_all()`).
- **`_process()` không cần thiết cho game turn-based:** `CampaignScreen._process()` tính lại pin mỗi frame dù camera đứng yên (`campaign_screen.gd:65-67`), `MapBannerLayer._process()` poll `get_canvas_transform()` mỗi frame (`map_banner_layer.gd:162-170`), và mọi `UnitView._process()` (`unit_view.gd:57-63`) poll `get_camera_2d()` + xoay vòng mỗi frame thay vì gắn signal camera/zoom.
- **Editor vs Runtime (`@tool`):** Mặc dù `AGENTS.md` và `TASKS.md` định hướng `@tool` + `TileMapLayer` editor-first cho map, thực tế `stage_10101_map.tscn` chỉ là file rỗng 5 dòng và toàn bộ map được dựng runtime bằng code (`MapGroundPainter`, `MapPropLayer`, `MapVectorLayers`, `MapFogPainter`). Không có `@tool` script đang hoạt động trong `game/`.
- **UID & Resource References:** Quét toàn bộ `293` file `.gd/.tscn/.tres/.gdshader` cho kết quả `load_errors = 0`, `ext_errors = 0`, `uid_warnings = 0` ([04_resource_scan.txt](evidence/04_resource_scan.txt)).

---

## 3. Mức độ tách biệt Simulation – Presentation

Trả lời trực tiếp 5 câu hỏi xác minh của Phase 1.3:

| Câu hỏi xác minh | Kết quả | Bằng chứng |
|---|---|---|
| Có thể chạy combat simulation mà không cần UI? | **CÓ** | `CombatResolver`, `MoraleEngine`, `BattleUnit` kế thừa `RefCounted`; `test_combat_resolver.gd` & `12_sim_repro.txt` chạy trực tiếp không cần `SceneTree` UI. |
| Có thể chạy AI simulation bằng headless mode? | **CÓ** | `AIFactionTurnPlanner.run_full_faction_turn(ctrl)` chạy 100 trận headless trong `test_stress_sim_core.gd`. |
| Có thể kiểm thử movement, turn system và economy độc lập? | **CÓ** | `test_hex_navigator.gd`, `test_battle_game_controller.gd`, `test_economy.gd` đều khởi tạo thuần `sim/` không UI. |
| Animation có trực tiếp quyết định kết quả gameplay? | **KHÔNG** | Lệnh gameplay thực thi đồng bộ trong `sim/` trước khi `BattleFxBridge` kích hoạt tween/particles; tuy nhiên vì FSM không khóa theo tween nên người chơi có thể bấm chồng lệnh khi tween chưa xong (`ARC-08`), và `BattleFxBridge` xóa mất `UnitView` trước khi chạy anim chết (`ARC-02`). |
| UI có tự ý thay đổi trạng thái game bỏ qua gameplay rules? | **KHÔNG** | Mọi nút HUD/Modal đều phát signal sang `BattleInputFSM` hoặc `BattleScreen` để gọi `BattleSession.submit_command()` (duy nhất `sim/economy/battle_economy.gd` còn chứa path ảnh presentation `ARC-04`, nhưng không theo chiều ngược lại). |
