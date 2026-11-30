# 04. Binh chủng, Kinh nghiệm Đơn vị & Danh tướng

[← Quay lại Mục lục GDD](00_index.md)

---

## 4.1. Đơn vị Tác chiến (`TroopDef`) & Năm Nhánh Binh chủng

Mỗi đạo quân trên một ô Hex là một đơn vị tác chiến gộp cờ (`num_stacks` $\in \{1..3\}$ với quân thường; tối đa **`5` cờ** khi có **Tướng chỉ huy**). HP tăng phi tuyến theo cờ (`100% / 180% / 250% / 310% / 360%` của `single_max_hp`), rụng cờ thu hẹp `total_max_hp`, thưởng phòng thủ nhẹ (`+5%/cờ thêm`) và bảng `StrengthTable 1..500%` được đặc tả chi tiết tại [03_combat_rules.md](03_combat_rules.md).

### Chuẩn Schema `TroopDef` (v4.0)
* Thay cặp `damage_roll_min/max (80..100%)` cũ bằng cặp biên độ công thực tế **`min_attack`** và **`max_attack`** (hiển thị nguyên văn trên `UnitInspector`).
* Đặt mặc định tỷ lệ phản kích **`counter_percent = 75`**; bổ sung **`vs_city_army`**, **`vs_city_wall`** (phá công trình), và **`vision_range`** phục vụ Sương mù `FogDisk`.
* Giữ nguyên `base_hp`, `max_stack`, `base_def`, `critical_percent = 5`, `[min_range, max_range]`, `mobility`, `fond_terrain`, `ignore_zoc`, `ignore_coc`, `devoid_zoc`, `features` (`ambush_forest`, `anti_cavalry_brace`, `elephant`,...) và bộ chi phí P3 (`cost_coin`, `cost_food`, `meal_food`).

### Bảng Ánh xạ 5 Nhánh Chỉ huy (`CommandBranch`)

| Nhánh (`CommandBranch`) | `AttackMode` | `DefenseMode` | Tầm nhìn chuẩn (`vision_range`) | Lương (`MealRate`, P3) | Vai trò Chiến thuật |
|---|---|---|:---:|:---:|---|
| **`INFANTRY`** *(Bộ binh)* | `1` *(Đao thương)* | `1` *(Vải)*, `2` *(Da)*, `3` *(Sắt)* | `2` | **`10`** / cờ | Giữ tuyến, phát `ZoC`, chiếm cứ điểm `City/Fort/Camp`. |
| **`ARCHERY`** *(Cung / Nỏ)* | `3` *(Cung/Nỏ)*, `6` *(Hỏa tiễn)* | `1` *(Vải)*, `2` *(Da)* | `2` | **`12`** / cờ | Tầm `[1, 2]` (`110%` ở cự ly `1` ô, `100%` ở `2` ô), chế áp từ cao điểm `HILLS`. |
| **`CAVALRY`** *(Kỵ / Tượng)* | `2` *(Xung kích)* | Kỵ: `2` *(Da)*, `3` *(Sắt)*<br/>Tượng: `4` *(Voi)* | `3` | Kỵ **`20`** / Tượng **`30`** | Trinh sát mở sương mù, bọc sườn `Flank`, Tượng phá `ZoC` (`devoid_zoc`). |
| **`SIEGE`** *(Công thành)* | `4` *(Pháo)*, `6` *(Hỏa hổ)* | `2` *(Da)*, `5` *(Công sự)* | `2` | **`20`** / cờ | Phá tường thành (`150%` vào `FORT`), tầm xa bào `building_hp`. |
| **`NAVAL`** *(Thủy quân)* | `5` *(Thủy chiến)*, `6` *(Bè lửa)* | `2` *(Nhẹ)*, `3` *(Mông đồng)*, `5` *(Lâu thuyền)* | `3` | **`15`** / cờ | Thuyền chiến trung đại tầm `[1, 1]`, làm chủ sông biển, đánh chìm thuyền chở quân (`×1.35`) và khóa bến. |

---

## 4.2. Hệ thống Kinh nghiệm & 6 Cấp Đơn vị (`ArmyLevelTable`)

### 1. Tích lũy EXP trong trận
Sau mỗi pha giao tranh ở Pha 5 (`ImmediateResolutionAndVictoryCheck`), nếu đơn vị còn sống (`cur_hp > 0`):
* **Chủ động tấn công ô có quân địch** *(dù kèm công trình)*: **`+16 EXP`**.
* **Chủ động bắn/đánh công trình địch trống quân**: **`+10 EXP`**.
* **Phản kích đối phương mà còn sống**: **`+8 EXP`**.
* Tổng EXP cộng vào theo công thức: $\text{exp} \leftarrow \text{exp} + \operatorname{int}(\text{exp\_mult} \times \text{exp\_gain} + 0.5)$ (mặc định `exp_mult = 1.0`).

### 2. Đường cong 6 Cấp (`Level 1..6` — `Fixture`)
Khi `exp >= NeedExp[next_level]`, đơn vị lập tức thăng cấp (tối đa cấp `6`), tăng vĩnh viễn trong trận các chỉ số cho **mỗi cờ**:

| Cấp (`Level`) | `AddAttack` | `AddDefense` | `AddHP` *(mỗi cờ)* | `NeedExp` *(Bộ / Cung / Thủy)* | `NeedExp` *(Kỵ / Công thành)* |
|:---:|---:|---:|---:|---:|---:|
| **1** | `+0` | `+0` | `+0` | `0` | `0` |
| **2** | `+2` | `+1` | `+4` | `45` | `50` |
| **3** | `+4` | `+2` | `+8` | `100` | `110` |
| **4** | `+6` | `+3` | `+12` | `165` | `180` |
| **5** | `+8` | `+4` | `+16` | `240` | `260` |
| **6** | `+10` | `+5` | `+20` | `325` | `350` |

* **Quy tắc cộng HP khi lên cấp:** Tính lại `single_max_hp` và `total_max_hp` (phi tuyến theo số cờ hiện tại); phần chênh lệch `total_max_hp - old_total` được cộng đồng thời vào **`cur_hp`** của đơn vị.
* **Phạm vi vòng đời EXP:** Trong **Slice-01 (`10101`)** và các màn đầu, EXP/cấp chỉ tồn tại trong phạm vi một trận đấu. Cơ chế giữ lại **Quân đoàn Cựu binh (`Veteran Corps`)** mang EXP qua các màn chiến dịch sẽ mở ở giai đoạn **P3** ([07_economy_progression.md](07_economy_progression.md)).

---

## 4.3. Danh tướng, Hồ sơ Chỉ huy (`CommandProfile`) & Quy tắc Bổ nhiệm

### 1. Quy tắc gắn Tướng (Quân ta & Quân địch)
* Tối đa **1 Tướng / 1 đạo quân**, mỗi danh tướng chỉ xuất hiện 1 lần trên bản đồ. Phẩm chất tướng (`Lục → Lam → Tím → Cam → Đỏ`) áp dụng bình đẳng cho cả hai phe để biểu thị tầm vóc quân sự và độ hiếm, không mang tính phán xét đạo đức lịch sử.
* **Historical Scenario:** Khóa **`Preset Loadout` (`D-02`)** trong lần vượt ải chuẩn; sau khi thắng cho phép mở *Free Replay / What-If*. Ở P3+ (Conquest/Legion/Domination), người chơi tự do điều động tướng đã mở khóa tại Thành/Trại.
* **Sốc mất Tướng (`Decapitation Strike — D-15`):** Khi đạo quân mang Tướng bị loại (`cur_hp == 0`), `UniqueSkill` và `CommandAura` ngừng hiệu lực; đồng minh phe mất tướng trong bán kính **`2 hex`** (`3 hex` nếu là Chủ soái `is_commander_in_chief`) bị giảm **`-1 bậc` Sĩ khí**, ngược lại quân phe hạ gục trong **`2 hex`** được **`+1 bậc`** Sĩ khí.

### 2. Ba Lớp Đóng góp Sức mạnh của Tướng
1. **Chỉ số Chỉ huy & Khí vận (`GeneralDef`):**
   * `command_stat` (`0..30`): Cộng thẳng vào `general_unit_attack` của đạo quân (sau bước nhân `strength_rate` và `MoraleAttackRate`).
   * `luck` (`0..100`): Cộng `int(luck * 0.15)` (`0%..15%`) vào tỷ lệ Bạo kích `crit_rate`.
   * `general_hp_pct`, `general_strength_bonus`: Các thưởng phần trăm HP/sức đánh từ trang bị hoặc kỹ năng tướng ở P3+.
2. **Bậc Thông thạo 5 Nhánh (`CommandProfile` — đã bổ sung đủ `siege_mult`):**
   * `S` = **`1.25`** (`+25%`) | `A` = **`1.15`** (`+15%`) | `B` = **`1.08`** (`+8%`) | `C` = **`1.00`** *(mặc định)* | `D` = **`0.90`** (`-10%`).
   * `GeneralDef` lưu đủ 5 trường: `infantry_mult`, `archer_mult`, `cavalry_mult`, **`siege_mult`**, `naval_mult`.
3. **Hào quang Chỉ huy (`CommandAura` — Bán kính `1–2 hex`):**
   * Áp dụng lên bản thân và đồng minh trong `aura_radius_hex` (lấy giá trị cao nhất, không cộng dồn): Lam/Tím (`radius = 1`, `+5%` `damage_deepen` hoặc `resist`); Cam/Đỏ (`radius = 2`, `+8..10%`, kèm miễn giảm Sĩ khí `NeighboringDeadMates` trong `1 hex`).

### 3. Phân tách Kỹ năng Tướng (`CastSkill`), Mưu lược (`ApplyTactic`) & Trang bị
* **`Traits` / `Features`:** Đặc tính nội tại theo binh chủng/tướng (`ignore_zoc`, `devoid_zoc`, `ambush_forest`, `no_retaliation`...).
* **`CastSkill`:** Kỹ năng chủ động gắn với đạo quân có tướng, dùng `skill_cooldown` riêng theo lượt, là hành động chính của đơn vị đó và **không tốn `Mana` phe**.
* **`ApplyTactic`:** Mưu lược toàn phe (*Hịch Tướng Sĩ*...), tiêu tốn `Mana` (bật ở P3 hoặc khi màn có cấp `Mana`), không tốn hành động của từng đạo quân.
* **Trang bị (`Equipment`, P3+):** 5 ô bảo vật (Cận chiến, Tầm xa, Hộ giáp, Thú cưỡi, Binh thư) đúng niên đại văn hóa quân sự Việt Nam.
