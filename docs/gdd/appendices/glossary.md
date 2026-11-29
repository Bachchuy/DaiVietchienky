# Phụ lục A. Quy ước Đọc & Bảng Giải nghĩa Thuật ngữ (`Glossary`)

[← Quay lại Mục lục GDD](../00_index.md)

---

## 1. Quy ước Đọc (Normative Keywords)

* **MUST:** Yêu cầu thiết kế hoặc kỹ thuật bắt buộc tuân thủ 100% trong phạm vi đã khóa (`LOCKED`).
* **SHOULD:** Định hướng chuẩn khuyến nghị mạnh; chỉ chỉnh khi có dữ liệu playtest hoặc quyết định thiết kế được duyệt.
* **MAY:** Tính năng hoặc biến thể tùy chọn theo màn chơi hoặc chế độ.
* **OPEN:** Hạng mục chưa khóa cứng, có phương án mặc định và hạn chốt tại [14_production_roadmap_risks.md](../14_production_roadmap_risks.md).
* **Fixture:** Bộ số liệu cân bằng mồi hoặc kịch bản thử nghiệm; tuyệt đối không coi là thông số cuối hoặc sự thật lịch sử đã duyệt.
* **Toàn vẹn sử liệu:** Mọi tuyên bố lịch sử chính thức phải đính kèm `sourceRef` (trỏ tới [sources.md](sources.md)), `Evidence grade` (`A–D`) và tách riêng `modeling_type` (`historical_claim / abstraction / fixture / what_if`).

---

## 2. Thuật ngữ Cốt lõi & Chuyên sâu (Hợp nhất v4.0)

| Thuật ngữ | Định nghĩa chuẩn trong GDD v4.0 & Liên kết Đặc tả |
|---|---|
| **`AIArchetypeDef`** | Tài nguyên `.tres` quy định hệ số tính cách AI theo 5 trục (`aggression`, `capture`, `march`, `caution`, `protect_leader`), kết hợp quán tính `_last_unit_behavior` ([06_ai.md](../06_ai.md)). |
| **`ArmyLevelTable`** | Đường cong thăng cấp đơn vị trong trận (Cấp `1..6`) theo EXP tích lũy (`+16` đánh quân, `+10` đánh công trình trống, `+8` phản kích), cộng `AddAttack/AddDefense/AddHP` mỗi cờ ([04_units_generals.md](../04_units_generals.md)). |
| **`CHAOS`** | Bậc thấp nhất của 4 bậc Enum Sĩ khí (`HIGH / NORMAL / LOW / CHAOS`): khóa di chuyển, tấn công, kỹ năng, phản kích; mất `ZoC`; nhận `×1.20` sát thương và giảm `25%` Giáp; tự hồi về `LOW` khi hết `chaos_turns` trừ khi bị vây `TrappedLevel 3` ([03_combat_rules.md](../03_combat_rules.md)). |
| **`CoC` (`Castle of Control`)** | Vùng khống chế công sự quanh `FORT` / `City` địch (6 ô kề), nhân đôi chi phí MP tiếp cận (`step_cost * 2`, trừ khi có `ignore_coc`) ([05_maps_terrain_buildings.md](../05_maps_terrain_buildings.md)). |
| **`CommandAura` & `CommandProfile`** | Hào quang chỉ huy (`1–2 hex`) và bảng thông thạo 5 nhánh binh chủng (`INFANTRY, ARCHERY, CAVALRY, SIEGE, NAVAL` bậc `S=1.25 .. D=0.90`) của tướng ([04_units_generals.md](../04_units_generals.md)). |
| **`DevoidZoc` / `IgnoreZoc`** | `DevoidZoc`: xóa `ZoC` của kẻ địch kề cạnh (`<= 1 hex`). `IgnoreZoc`: bỏ qua dừng bước `ZoC` địch ([05_maps_terrain_buildings.md](../05_maps_terrain_buildings.md)). |
| **`Dossier` & `Evidence grade`** | Hồ sơ tư liệu sử học chuẩn của từng màn chơi gắn `sourceRef`, cấp độ chứng cứ `A/B/C/D` và `modeling_type` ([08_scenarios_history_narrative.md](../08_scenarios_history_narrative.md)). |
| **`FacilityDef` (Công trình v4.0)** | Schema thống nhất cho công trình quân sự (`City, Fort, Camp, Dock` có `max_hp > 0`, che chắn `55%` cho đồn trú và hồi máu cuối lượt `ArmyRecovery`) và công trình dân sự P3 (`max_hp = 0`) ([05_maps_terrain_buildings.md](../05_maps_terrain_buildings.md)). |
| **`Flank` (Bọc sườn)** | Đòn chủ động có ít nhất 1 đồng minh sống (không `CHAOS`) kề mục tiêu tại góc $120^\circ$ hoặc $180^\circ$: cộng `×1.15` sát thương và giáng `-1 bậc` Sĩ khí ([03_combat_rules.md](../03_combat_rules.md)). |
| **`FogDisk` & Chặn Địch Ẩn** | Đĩa tầm nhìn bán kính `view_range` mở Sương mù 3 trạng thái (`UNEXPLORED / SHROUDED / VISIBLE`); đi đụng địch ẩn trên đường dừng ngay ô liền trước (`current_mp = 0`), lộ địch và khóa `Undo` ([05_maps_terrain_buildings.md](../05_maps_terrain_buildings.md)). |
| **`FondTerrain`** | Địa hình sở trường của binh chủng/tướng: `+15%` công, `+15%` thủ và `-1 MP` di chuyển (sàn `1 MP`) ([05_maps_terrain_buildings.md](../05_maps_terrain_buildings.md)). |
| **`Hex Axial (q, r)` & `odd-r`** | Hệ trục tính toán chiến thuật `Pointy-topped Axial` chuyển đổi hai chiều với lưới `TileMapLayer` `odd-r` ([05_maps_terrain_buildings.md](../05_maps_terrain_buildings.md)). |
| **`MapPhase` & `StakedWater`** | Sự kiện chuyển pha bản đồ theo kịch bản; tiêu biểu là `MapPhase_TideFall` đầu Vòng 4 Slice-01 `10101` làm lộ bãi cọc (`-35% MaxHP`, `MarchDisabled` 2 lượt, `CHAOS` 1 lượt) ([08_scenarios_history_narrative.md](../08_scenarios_history_narrative.md)). |
| **`MealFood`, `Replenish`, `Starvation`** | (P3+) Lương tiêu thụ theo `num_stacks` còn sống; lệnh bổ sung cờ đã rụng tại công trình; nạn đói khi `food < 0` (`-25%` công, khóa hồi HP, chặn sàn `LOW`) ([07_economy_progression.md](../07_economy_progression.md)). |
| **`MoraleTable`** | Bảng hệ số 4 bậc Sĩ khí (`AttackRate`, `morale_def_pct`, `morale_crit_mod`, `mp_mod`) ([03_combat_rules.md](../03_combat_rules.md)). |
| **`pct_round` & `SeededRng`** | Hàm làm tròn phần trăm nguyên xác định và bộ sinh số ngẫu nhiên gắn `rng_seed/rng_state` cho 100% Deterministic Replay, gieo `[eff_min_atk, eff_max_atk]` + `Crit` không đánh trượt ([03_combat_rules.md](../03_combat_rules.md)). |
| **`Preset Loadout`** | Khóa hồ sơ tướng và biên chế chuẩn trong lần vượt ải Historical Scenario (`D-02`) ([02_core_loop_modes.md](../02_core_loop_modes.md)). |
| **`Retaliation` (Phản kích)** | Đòn đánh trả (`75%` sát thương, không Crit/Flank) diễn ra mỗi khi bên thủ còn sống, trong `[min_range, max_range]`, `can_attack() == true` và không bị `no_retaliation` — **không giới hạn 1 lần/vòng** ([03_combat_rules.md](../03_combat_rules.md)). |
| **`SignalDock`** | Cứ điểm Bến Hiệu Lệnh tại `(2, 8)` (cùng Trại Vạn Kiếp) trong Slice-01 `10101` ([08_scenarios_history_narrative.md](../08_scenarios_history_narrative.md)). |
| **`Stack Shrink` & `StrengthTable`** | Rụng cờ khi HP tụt qua ngưỡng cờ làm thu hẹp trần `total_max_hp`; tra 1 bảng `StrengthTable` duy nhất theo `eff_pct = cur_hp * 100 / single_max_hp` (`1..300%`) ([03_combat_rules.md](../03_combat_rules.md)). |
| **`StrategicZoom`** | Cơ chế thu nhỏ `zoom < 0.65` ẩn `UnitModelLayer` để bật `StrategicTokenLayer`, giảm > 80% Draw Calls giữ 60 FPS ([09_ui_ux.md](../09_ui_ux.md)). |
| **`TrappedLevel 0..3`** | Mức độ bao vây hình học (`>= 2` địch kề cạnh): `1` khóa sườn (`-1` Sĩ khí cuối lượt), `2` kẹp $180^\circ$ (`CHAOS`), `3` kín 6 hướng ([03_combat_rules.md](../03_combat_rules.md)). |
| **`UnitInspector`** | Bảng hiển thị thông số thô của 1 đạo quân (`cur_hp/total_max_hp`, `[min, max]`, Giáp `D`, Cấp/EXP, Sĩ khí, HP công trình); tuyệt đối không dự báo sát thương ([09_ui_ux.md](../09_ui_ux.md)). |
| **`ZoC` (`Zone of Control`)** | Vùng kiểm soát 6 ô kề của đơn vị sống không `CHAOS`, buộc quân địch bước vào dừng di chuyển (`remaining_mp = 0`) ([05_maps_terrain_buildings.md](../05_maps_terrain_buildings.md)). |
