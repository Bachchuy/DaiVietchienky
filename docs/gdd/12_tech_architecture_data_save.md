# 12. Kiến trúc Kỹ thuật 4 Tầng, Dữ liệu `.tres` & Hệ thống Save/Load

[← Quay lại Mục lục GDD](00_index.md)

---

## 12.1. Kiến trúc 4 Tầng Editor-First (`<= 400 dòng/script`)

Toàn bộ mã nguồn chạy trên **Godot 4.7 (`gl_compatibility`, Thuần Typed GDScript 2.0)** theo kiến trúc **"Lõi thuần + Vỏ dựng trong Editor"** (`DEC-023`, `DEC-024`):

```mermaid
graph TD
    T1["TẦNG 1: DỮ LIỆU TĨNH EDITOR-FIRST (res://data/)\nCustom Resources (.tres) + @tool Map Scene (stage_10101_map.tscn)"]
    -->|"DataRegistry (.tres) — read-only"| T2["TẦNG 2: LÕI MÔ PHỎNG (res://sim/)\nRefCounted thuần, độc lập SceneTree\nCombatResolver, MoraleEngine, HexGridNavigator, BattleEconomy, AI"]
    T2 <--> T3["TẦNG 3: PHIÊN TRẬN (BattleSession Node)\nGiữ BattleGameController, nhận submit(Command), phát Typed Signals"]
    T3 -->|"Typed Signals"| T4["TẦNG 4: TRÌNH DIỄN & UI (.tscn)\nbattle.tscn, battle_map.tscn (TileMapLayer), unit_view.tscn, ui/battle_hud/*.tscn + theme.tres"]
    T3 <-->|"Auto-Save Đầu/Cuối Lượt & Pause"| SAV["BattleSaveManager (JSON Runtime tại user://saves/)"]
```

### Quy tắc Kiến trúc Bắt buộc & Godot 4.7 Native-First (`DEC-030`)
1. **Trần `<= 400 dòng/script`:** Cấm siêu file điều phối; tách rõ theo tính năng.
2. **Tận dụng sâu Godot 4.7 Native:**
   * Tầng `Sim`: dùng **`AStar2D`** (lớp C++ `RefCounted` có sẵn của Godot) làm lõi tìm đường cho `HexGridNavigator`, kết hợp **`RandomNumberGenerator`** (`seed`/`state`) cho `SeededRng`.
   * Tầng `Data` & `Map`: dùng Custom `Resource` (`.tres` có `uid://`, `@export_group`), `TileMapLayer` + `TileSet` Hexagon gắn **Custom Data Layers** (`terrain_id`, `move_cost_land`, `move_cost_naval`, `terrain_red_pct`), và `@tool` + `Marker2D` cho biên tập màn chơi 2D.
   * Tầng `Presentation` & `Audio`: `unit_view.tscn` dùng `AtlasTexture` + `SpriteFrames`/`AnimationLibrary` `.tres` (cấm parser `.bin`/`.xml` runtime); UI dùng `Control` Containers + `theme.tres` (`StyleBoxTexture` 9-slice) + `InputMap` `Shortcut`; âm thanh dùng `default_bus_layout.tres` + **`AudioStreamRandomizer`**, **`AudioStreamPolyphonic`**, **`AudioStreamInteractive`**.
3. **Định dạng `.tres` vs `.json`:** Toàn bộ dữ liệu thiết kế tĩnh nằm ở `res://data/defs/*.tres` và `res://data/stages/<id>_<slug>/` (chỉnh trực tiếp trong Godot Inspector / View 2D qua `@tool`). **`.json` chỉ dùng duy nhất cho Save/Load và Replay tại `user://saves/`** (`res://` chỉ đọc khi xuất Web/Android).
4. **Phụ thuộc có kiểu & Autoload sạch:** Truyền phụ thuộc qua `@export var session: BattleSession`; **cấm `get_node("/root/...")`**; `res://autoload/` chỉ chứa dịch vụ toàn cục (`Settings`, `SaveService`, `AudioService`, `SceneRouter`), không giữ state trận đấu.
5. **Chữ thường `snake_case` 100%** cho mọi tên file/thư mục mới để tương thích Web/Android phân biệt hoa-thường.

---

## 12.2. Schema Dữ liệu Tĩnh (Custom `Resource` `.tres` — Cập nhật v4.0)

Dữ liệu luật và nội dung màn chơi được gom vào **`res://data/registry.tres` (`DataRegistry`)** để Sim đọc. Có thể truyền registry thử trong RAM. Những liên kết trình diễn đã chuyển sang hồ sơ riêng chỉ được tra ở phía hiển thị.

### 1. `TroopDef` (`res://data/defs/troops/*.tres`)
* Giữ nguyên `troop_id`, `code`, `display_name`, `domain`, `command_branch`, `attack_mode`, `defense_mode`, `base_hp`, `max_stack`, `base_def`, `mobility`, `min_range`, `max_range`, `critical_percent = 5`, `fond_terrain`, `ignore_zoc`, `ignore_coc`, `devoid_zoc`, `features`, `cost_coin`, `cost_food`, `meal_food`.
* **Thí điểm B1** · `troop_id = 40101` chọn [UnitVisualProfile](../../game/visuals/units/unit_visuals.tres) tại tầng trình diễn. `unit_id` vẫn chỉ cá thể trong trận. Không tuần tự hóa path, texture hay profile vào save. Với 40101, ba trường `sprite_frames`, `attack_sound`, `move_sound` trên TroopDef để trống. Từ B2, cả 12 loại quân dùng hồ sơ trình diễn, ba trường này để trống. Sim không gọi UnitVisuals.
* **Thay đổi v4.0:**
  * Dùng cặp **`min_attack: int`** và **`max_attack: int`** (bỏ `damage_roll_min`, `damage_roll_max`).
  * Mặc định **`counter_percent: int = 75`**.
  * Bổ sung **`vs_city_army: int = 0`**, **`vs_city_wall: int = 0`**, **`vision_range: int = 2`** (`3` cho Kỵ/Thủy).

### 2. `GeneralDef` (`res://data/defs/generals/*.tres`)
* Giữ `general_id`, `code`, `display_name`, `faction_id`, `is_commander_in_chief`, `command_stat (0..30)`, `luck (0..100)`, `CommandAura`, `UniqueSkill`, `modeling_type`, `source_ref`.
* **Thay đổi v4.0:** `CommandProfile` bổ sung đủ **`siege_mult: float = 1.0`** bên cạnh `infantry_mult`, `archer_mult`, `cavalry_mult`, `naval_mult` (`S=1.25`, `A=1.15`, `B=1.08`, `C=1.00`, `D=0.90`).

### 3. `FacilityDef` & `StageFacilityDef` (Hợp nhất Công trình Quân sự & Dân sự)
* Mở rộng `FacilityDef` hiện có bằng nhóm thông số chiến đấu:
  * **`max_hp: int = 0`** (`> 0` cho `City/Fort/Camp/Dock`; `= 0` cho `Farm/Market/Mine/Temple/Granary/Academy`).
  * **`defense: int = 0`**, **`facility_red_pct: int = 0`**, **`army_recovery: int = 0`**, **`city_recovery: int = 0`**, **`vision_range: int = 2`**.
* `StageFacilityDef` bổ sung `initial_hp` (mặc định bằng `max_hp`) và `capture_point` nếu cần.

### 4. `StageDef` (`res://data/stages/<id>_<slug>/stage_<id>.tres`)
* Giữ `stage_id`, `map_scene` (`stage_<id>_map.tscn`), `map_width/height`, `max_rounds`, `enable_economy`, `factions`, `placements`, `facilities`, `areas`, `victory/defeat/star_conditions`, `scripted_events`, `dialogues`.
* **Thay đổi v4.0:** Bổ sung **`enable_fog: bool = false`** (`true` ở `10101`), và gán **`ai_archetype_id: StringName`** cho từng phe AI trong `StageFactionDef`.

### 5. Bốn Bảng Dữ liệu Mới v4.0 trong `DataRegistry`
* **`StrengthTableDef` (`strength_table.tres`):** Mảng các ngưỡng `{min_pct, max_pct, strength_rate}` cho miền `1..300%` (`55..220%`).
* **`MoraleTableDef` (`morale_table.tres`):** Cấu hình 4 bậc `HIGH/NORMAL/LOW/CHAOS` (`attack_rate`, `morale_def_pct`, `morale_crit_mod`, `mp_mod`).
* **`UnitLevelTableDef` (`unit_level_table.tres`):** Đường cong 6 cấp theo nhóm `CommandBranch` (`level 1..6`, `need_exp`, `add_attack`, `add_defense`, `add_hp`).
* **`AIArchetypeDef` (`res://data/defs/ai_archetypes/*.tres`):** Trọng số 5 trục (`aggression_mult`, `capture_mult`, `march_mult`, `caution_mult`, `protect_leader_mult`).

---

## 12.3. Command Pattern, Undo & Hệ thống Lưu trữ 2 Tầng (`user://saves/`)

### 1. Command Pattern & `MarchCommand` Undo
* Các lệnh `AttackCommand`, `CastSkillCommand`, `ApplyTacticCommand`, `WaitCommand`, `ReplenishCommand`, `EndTurnCommand` **không thể hoàn tác (`can_undo() == false`)**.
* Chỉ duy nhất **`MarchCommand`** hỗ trợ `can_undo()` / `undo()` khi thỏa 5 điều kiện (`!has_acted`, `!has_used_undo_this_turn`, `revealed_fog_cells.is_empty()` và **không chạm địch ẩn**, `!entered_enemy_zoc`, `!triggered_cell_event`).

### 2. Hai Tầng Lưu Trữ JSON Runtime (`BattleSaveManager`)
1. **Hồ sơ Người chơi (`user://saves/player_profile.json` & `.bak`):** Lưu màn đã qua, số sao, danh tướng/bảo vật (P3+), cài đặt trợ năng. Ghi đè qua **Dual-Backup** (sao lưu `.bak` trước khi ghi mới, tự khôi phục nếu file chính hỏng).
2. **Phiên Trận Đang Chơi (`user://saves/battle_session.json`):** Tuần tự hóa đầy đủ để Resume khớp 100%:
   * `version`, `stage_id`, `current_round`, `current_faction_id`.
   * `rng_seed`, `rng_state` (lưu dạng chuỗi để không mất độ chính xác `uint64` trong JSON) & `ai_rng_state`.
   * `triggered_event_ids: Array[String]` (chống chạy lặp sự kiện `once: true`).
   * `hex_cell_states` (bảo toàn ô `StakedWater`), **`fog_visible` & `fog_explored` của từng phe**.
   * **`facility_states`** *(v4.0)*: `facility_instance_id`, `owner_faction_id`, `building_hp`.
   * **`unit_states`** *(cập nhật v4.0)*: tọa độ `(q, r)`, `cur_hp`, **`num_stacks`**, **`total_max_hp`**, **`exp`**, **`level`**, `morale`, `current_mp`, `has_acted`, `has_used_undo_this_turn`, `last_ai_behavior`, các bộ đếm CC (`chaos_turns`, `march_disabled_turns`, `attack_disabled_turns`, `skill_disabled_turns`). *(Đã bỏ `has_retaliated_this_round`)*.

> [!IMPORTANT] **Tối ưu Web IndexedDB:** Chỉ gọi `BattleSaveManager.save_battle_session()` tại ranh giới `FactionTurnStart` / `FactionTurnEnd` hoặc khi bấm `Pause / Thoát` — tuyệt đối không ghi file sau từng bước đi lẻ.

---

## 12.4. Chuẩn Kiểm thử 3 Bậc (Headless Sim + UI Reachability + F5)

1. **Bậc 1 (Sửa cục bộ):** `.\godot.cmd --headless --script res://tests/run_tests.gd -- --suite=<miền>` (`hex, combat, morale, map_state, commands, controller, ai, scenario, economy, fsm, hud, smoke, camera, juice, release_export, tran_campaign`).
2. **Bậc 2 (Chốt Task):** Chạy toàn bộ fast suite `.\godot.cmd --headless --script res://tests/run_tests.gd`; UI bắt buộc qua `assert_button_reachable()` và `push_click_control()` qua `Viewport.push_input()`.
3. **Bậc 3 (Chốt Cổng / Sửa lớn `sim/`):** Chạy thêm `--stress` (100 trận AI-vs-AI & Replay đối chiếu) kèm checklist `F5` kiểm tra View 2D/Inspector trong Godot Editor.

### Chân dung từ B3

Portraits tra ảnh theo general_id hoặc entry_id trong [bảng trình diễn](../../game/visuals/portraits.tres). Trường portrait cũ trên Def để trống. Thiếu ảnh trả null, registry và ID gameplay giữ nguyên.

### Công trình và chiến thuật từ B4

`facility_type` và `tactic_id` là khóa của hai bảng riêng trong [ContentIcons](../../game/visuals/content_icons.tres). [BattleAudioManager](../../game/battle/effects/battle_audio_manager.gd) tra âm chiến thuật theo `tactic_id`. Thiếu biểu tượng, tấm atlas hoặc âm thì phép tra trả `null`. Registry nạp độc lập với các tệp này. Hình trên bản đồ vẫn theo loại và phe, nút HUD và âm khi dùng kỹ năng giữ cách chọn cũ.

42 Def đã chuyển không còn liên kết bắt buộc tới media. Các trường cũ vẫn khai báo để tương thích với công cụ tạo dữ liệu, giá trị để trống. Không chạy lại seed builder cũ vì nó sẽ ghi lại các liên kết. Không đưa tài nguyên trình diễn vào Sim hay save.
