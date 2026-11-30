# 03. Quy tắc Chiến đấu, Sĩ khí & Trạng thái

[← Quay lại Mục lục GDD](00_index.md)

---

> **Trạng thái GDD v4.0:** Chuẩn hóa theo cấu trúc công thức tham chiếu *GC Rome* với **hằng số và bảng cân bằng riêng (`Fixture`)** theo `DEC-028` & `DEC-029`, kết hợp `SeededRng` tất định, bỏ bảng biết trước (`DEC-026`), `MoraleTable` 4 bậc, phản kích không giới hạn lần/vòng và `TrappedLevel 0..3`.

---

## 3.1. Chỉ số, Làm tròn Nguyên & `SeededRng`

### Làm tròn phần trăm nguyên (`pct_round`)
Dùng thống nhất cho các phép cộng phần trăm vào chỉ số nguyên (`HP`, `Defense`) để tránh trôi sai số dấu phẩy động đa nền tảng:

$$\operatorname{pct\_round}(\text{val}, \text{pct}) = \operatorname{int}\!\left(\frac{\text{val} \times \text{pct} + a}{100}\right), \quad a = \begin{cases} 50 & \text{nếu } \text{val}\times\text{pct} \ge 0 \\ -50 & \text{nếu } \text{val}\times\text{pct} < 0 \end{cases}$$

### `SeededRng` Tất định (Không có Đánh trượt Ngẫu nhiên)
* Hệ thống dùng **`combat_rng`** độc lập hoàn toàn với RNG của AI (`DEC-011`) và FX. Phiên trận lưu `rng_seed` và `rng_state` sau mỗi `BattleCommand` để **100% Deterministic Replay** trên Web & Android.
* **Không đánh trượt (`miss`):** Đòn đánh hợp lệ vào mục tiêu lộ sáng trong tầm luôn trúng; tính ngẫu nhiên chỉ nằm ở việc gieo lực công trong `[eff_min_atk, eff_max_atk]` và xét tỷ lệ Bạo kích (`Crit`).
* **Không biết trước (`DEC-026`):** `UnitInspector` chỉ hiển thị thông số thô của từng đạo quân (`cur_hp / total_max_hp`, `[eff_min_atk, eff_max_atk]`, `D`, cấp/EXP, sĩ khí); người chơi tự tính và chạm 1 lần vào địch để đánh ngay.

---

## 3.2. HP Tối đa, Rụng Cờ (`Stack Shrink`) & `StrengthTable`

### 1. HP Tối đa Phi tuyến theo Cờ (`single_max_hp`, `total_max_hp`)
Mỗi đạo quân thường xuất trận với biên chế **`num_stacks` $\in \{1, 2, 3\}$ cờ**; riêng đạo quân có **Tướng chỉ huy (`general_def != null`)** có thể dẫn tối đa **`5` cờ** (`GENERAL_MAX_STACKS = 5`). Tổng HP tăng theo quy luật **lợi suất giảm dần** (`STACK_HP_CUMULATIVE_PCT`: `100% → 180% → 250% → 310% → 360%`, mỗi cờ sau thêm `+100% / +80% / +70% / +60% / +50%`) để tránh 4–5 cờ trở thành bị thịt bất tử:

$$\text{hp}_0 = \operatorname{pct\_round}(\text{base\_hp}, \text{hp\_scale}) + \text{AddHP}(\text{branch}, \text{level}) + \text{tech\_hp}$$

$$\text{single\_max\_hp} = \text{hp}_0 + \operatorname{pct\_round}(\text{hp}_0, \text{general\_hp\_pct})$$

$$\text{total\_max\_hp} = \operatorname{pct\_round}\!\left(\text{single\_max\_hp}, \ \text{STACK\_HP\_CUMULATIVE\_PCT}[\text{num\_stacks}]\right)$$

### 2. Cơ chế Rụng Cờ Thu hẹp Trần HP (`Stack Shrink`)
Khi đơn vị nhận sát thương còn $\text{new\_hp} > 0$, chọn số cờ nhỏ nhất $\text{new\_stacks} \in [1, \text{old\_stacks}]$ thỏa $\text{new\_hp} \le \text{calc\_total\_max\_hp}(\text{single\_max\_hp}, \text{new\_stacks})$:

* Nếu $\text{new\_stacks} < \text{old\_stacks}$: cập nhật `num_stacks = new_stacks` và khóa trần **`total_max_hp = calc_total_max_hp(single_max_hp, new_stacks)`**.
* Cờ đã gãy làm hẹp trần hồi máu tự nhiên tại công trình; dùng lệnh `+1 ĐỘI` (`Replenish`) tại Thành/Trại để bổ sung từng cờ lên tới trần `max_stacks`.

### 3. Bảng Sức mạnh chuẩn hóa theo Cờ (`StrengthTable` `1..500%` — `Fixture`)
Tăng cờ làm **tăng HP theo đường cong giảm dần (`1.0× → 1.8× → 2.5× → 3.1× → 3.6×`)**, đồng thời chỉ **tăng vừa phải hệ số sát thương** (`eff_pct` chuẩn hóa dải HP của cờ trên cùng về `(num_stacks - 1)*100 + top_pct ∈ [1..500]`):

$$\text{eff\_pct} = \begin{cases} \text{num\_stacks} \times 100 & \text{nếu có } \texttt{ignore\_hp\_decay} \\ (\text{num\_stacks} - 1)\times 100 + \operatorname{clampi}\!\left(\operatorname{int}\!\left(\dfrac{(\text{cur\_hp} - \text{cap}_{\text{prev}}) \times 100}{\max(1, \text{cap}_{\text{curr}} - \text{cap}_{\text{prev}})}\right), 0, 100\right) & \text{ngược lại} \end{cases}$$

| Khoảng `eff_pct` (1 cờ) | `1..24` | `25..49` | `50..74` | `75..100` |
|---|---:|---:|---:|---:|
| **`strength_rate` (`%`)** | `65` | `78` | `90` | **`100`** |

| Khoảng `eff_pct` (2 cờ) | `101..124` | `125..149` | `150..174` | `175..200` |
|---|---:|---:|---:|---:|
| **`strength_rate` (`%`)** | `108` | `115` | `122` | **`130`** |

| Khoảng `eff_pct` (3 cờ) | `201..224` | `225..249` | `250..274` | `275..300` |
|---|---:|---:|---:|---:|
| **`strength_rate` (`%`)** | `136` | `142` | `148` | **`155`** |

| Khoảng `eff_pct` (4 cờ — Tướng) | `301..324` | `325..349` | `350..374` | `375..400` |
|---|---:|---:|---:|---:|
| **`strength_rate` (`%`)** | `160` | `165` | `170` | **`175`** |

| Khoảng `eff_pct` (5 cờ — Tướng) | `401..424` | `425..449` | `450..474` | `475..500` |
|---|---:|---:|---:|---:|
| **`strength_rate` (`%`)** | `180` | `184` | `188` | **`192`** |

---

## 3.3. Lực Công `[eff_min_atk, eff_max_atk]` & Giáp Hiệu dụng (`D`)

### 1. Biên độ Tấn công Hiệu dụng (`base_bound` $\in \{\text{min\_attack}, \text{max\_attack}\}$)
$$f = \frac{\text{strength\_rate} + \text{general\_strength\_bonus}}{100.0} \times \frac{\text{MoraleAttackRate}}{100.0} \times \left(1.0 + \frac{\text{aura\_atk\_pct}}{100.0}\right)$$

$$\text{atk\_mult} = \text{passive\_atk\_mult} \times \text{transport\_atk\_mult} \times m_{\text{command\_branch}} \times m_{\text{terrain\_atk}}$$

$$A_{\text{scaled}} = \operatorname{int}\!\left(f \times \text{atk\_mult} \times \text{base\_bound} + 0.5\right)$$

$$\text{eff\_bound} = A_{\text{scaled}} + \text{AddAttack}(\text{branch}, \text{level}) + \text{flat\_attack} + \text{tech\_attack} + \text{general\_unit\_attack}$$

* **`transport_atk_mult` & Hệ số Thủy–Bộ (`calc_situational_damage_mult`):**
  * **Thuyền thường (`is_embarked`):** công giảm còn **`0.50`** trên mọi ô nước, không kích hoạt `Flank`/`vs_city` kỹ năng; đánh thuyền thường **`×0.60`** tổng (`0.50×1.20`), đánh thuyền chiến **`×0.45`** (`0.50×0.90`); nhận **`×1.30`** sát thương từ bờ (`terrain_red = -30%`) và **`×1.35`** từ thuyền chiến (`NAVAL`).
  * **Thuyền chiến (`NAVAL`):** đánh quân trên bờ **`×0.85`** *(công trình vẫn dùng ma trận `130%`)*, đánh thuyền thường **`×1.35`** (`terrain_red = 0%`).
  * **Quân trên bờ:** cận chiến/xung kích (`attack_mode 1, 2`) đánh thuyền chiến còn **`×0.75`**, tầm xa/pháo/hỏa công giữ **`×1.00`**.
  * **Cung Nỏ (`ARCHERY`):** cự ly **`1` ô** nhân **`×1.10`** sát thương, cự ly **`2` ô** giữ **`×1.00`**.
* **`m_command_branch`:** Tra `CommandProfile` của tướng trên 5 nhánh (`S = 1.25`, `A = 1.15`, `B = 1.08`, `C = 1.00`, `D = 0.90`).
* **`m_terrain_atk`:** Bắt đầu ở `1.00`, cộng `+0.10` nếu đơn vị tầm xa đứng trên `HILLS`, trừ `-0.15` nếu Kỵ/Pháo đứng trên `SWAMP`, và cộng **`+0.15`** nếu ô đang đứng trùng `fond_terrain`.
* **`general_unit_attack`:** Lấy từ `GeneralDef.command_stat` (`0..30`).
* Khi va chạm thực tế, hệ thống gieo: **`atk_roll = combat_rng.randi_range(eff_min_atk, eff_max_atk)`**.

### 2. Phòng thủ Đơn vị (`D`)
$$D_0 = \text{base\_def} + \text{AddDefense}(\text{branch}, \text{level}) + \text{tech\_defense} + \text{general\_gear\_defense} + \text{flat\_defense}$$

$$\text{def\_pct\_bonus} = \text{morale\_def\_pct} + (15 \text{ nếu đứng trên } \texttt{fond\_terrain}) + 5 \times (\text{num\_stacks} - 1) + \text{passive\_def\_pct}$$

$$D = D_0 + \operatorname{pct\_round}(D_0, \text{def\_pct\_bonus})$$

---

## 3.4. Ma trận Khắc chế (`6 AttackMode × 5 DefenseMode`)

Giá trị `dmg_rate` (`35%` đến `150%`):

| `attack_mode` \ `defense_mode` | 1. Giáp vải (`LIGHT`) | 2. Giáp da (`MEDIUM`) | 3. Giáp sắt (`HEAVY`) | 4. Voi chiến (`BEAST`) | 5. Thành/Lũy (`FORT`) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **1. Đao thương cận chiến** | `105%` | **`120%`** | `100%` | `80%` | **`45%`** |
| **2. Xung kích Kỵ / Tượng** | **`135%`** | `110%` | `100%` | `90%` | `85%` |
| **3. Cung tên / Nỏ liên châu** | **`125%`** | `100%` | **`75%`** | `85%` | **`35%`** |
| **4. Thần cơ pháo / Súng lớn** | `80%` | `85%` | **`120%`** | **`110%`** | **`150%`** |
| **5. Chiến thuyền / Thủy công** | `110%` | `100%` | `90%` | **`120%`** | **`130%`** |
| **6. Hỏa tiễn / Hỏa hổ / Bè lửa** | **`125%`** | `115%` | `105%` | `100%` | **`125%`** |

---

## 3.5. Công thức Sát thương Quân, Đồn trú & Công trình

### 1. Đường cong Giáp Bão hòa (`f_D`) — Hằng số `Fixture` v4.0
$$D_e = \max\left(0.0, \ \text{ignore\_def\_mult} \times \text{def\_buff\_mult} \times D\right)$$

$$f_D = 1.0 - \frac{40.0 \times D_e}{60.0 \times D_e + 3600.0}$$

*(Tiệm cận giảm tối đa `66.67%` sát thương khi giáp rất lớn; tại `D_e = 12` cho `f_D = 0.8889`, tương thích mượt với ngưỡng `base_def` màn `10101`).*

### 2. Bạo kích (`Crit`) & Thừa số Chiến thuật (`tac_mult`)
* **Bạo kích (`crit_rate`):** Nếu bên công đang `CHAOS` thì `crit_rate = 0`. Ngược lại:
  $$\text{crit\_rate} = \operatorname{clampi}\!\big(\text{base\_crit} + \operatorname{int}(\text{general\_luck} \times 0.15) + \text{morale\_crit\_mod} + \text{crit\_rate\_bonus}, \ 0, \ 100\big)$$
  Mặc định `base_crit = 5` (`5%`). Nếu nổ Crit (`combat_rng.randi_range(1, 100) <= crit_rate`): `crit_mult = (150.0 + crit_dmg_bonus) * 0.01` và mục tiêu lập tức bị giáng **`-1 bậc` Sĩ khí** (trừ khi có `is_morale_locked`).
* **Thừa số chiến thuật (`tac_mult`):**
  $$\text{tac\_mult} = m_{\text{flank}} \times m_{\text{target\_chaos}} \times m_{\text{starvation}} \times m_{\text{deepen}} \times m_{\text{resist}}$$
  * `m_flank`: **`1.15`** ở đòn chủ động có đồng minh sống (không `CHAOS`) kề mục tiêu tại góc $120^\circ$ hoặc $180^\circ$ (đồng thời giáng `-1 bậc` Sĩ khí); **`1.00`** ở đòn phản kích.
  * `m_target_chaos`: **`1.20`** khi mục tiêu đang ở `CHAOS`, ngược lại `1.00`.
  * `m_starvation`: **`0.75`** khi `enable_economy == true` và `food < 0`, ngược lại `1.00`.
  * `m_deepen = 1.0 + max(0, damage_deepen + aura_deepen) / 100.0`; `m_resist = 1.0 - clampi(damage_resist + aura_resist, -50, 75) / 100.0`.

### 3. Sát thương vào Quân (`calc_damage_to_army`)
$$\text{env\_red} = \operatorname{clampi}\!\Big(\text{terrain\_red\_pct} + (\text{facility\_red\_pct nếu } \neg\text{is\_counter} \land \text{building\_hp} > 0) + \text{wonder\_red\_pct}, \ 0, \ 80\Big)$$

$$\text{core} = \text{crit\_mult} \times f_D \times \frac{\text{dmg\_rate}}{100.0} \times \text{tac\_mult} \times \text{atk\_dmg\_mult} \times \left(1.0 - \frac{\text{block\_pct}}{100.0}\right) \times \text{atk\_roll} + \text{flat\_damage} - \text{flat\_block}$$

$$\text{dmg} = \left(1.0 - \frac{\text{env\_red}}{100.0}\right) \times \text{core}$$

* **Nhánh Quân đồn trú trong Công trình** (khi ô mục tiêu có công trình quân sự `max_hp > 0` và `not is_counter`):
  * $\text{garrison\_shield\_base} = 55.0$ nếu $\text{building\_hp} > 0$, ngược lại $100.0$ (tường sập mất che chắn).
  * $\text{vs\_city\_army} = \text{unit\_vs\_city\_army} + (0 \text{ nếu đang trên thuyền vận tải, ngược lại } \text{skill\_vs\_city\_army})$.
  * $\text{dmg} \leftarrow \text{dmg} \times \text{city\_dmg\_mult} \times \dfrac{\text{garrison\_shield\_base} + \text{vs\_city\_army}}{100.0} + \text{flat\_city\_damage}$.
* **Chốt sát thương đòn chủ động:** $\text{FinalDamage} = \max(1, \operatorname{int}(\text{dmg} + 0.5))$.

### 4. Sát thương lên Công trình (`calc_damage_to_building`)
Chạy trong đòn chủ động khi ô mục tiêu có công trình quân sự còn `building_hp > 0` (kể cả khi ô đó có quân đồn trú hay đang trống quân):

$$f_{D,\text{build}} = 1.0 - \frac{40.0 \times D_{e,\text{build}}}{60.0 \times D_{e,\text{build}} + 3600.0}, \quad D_{e,\text{build}} = \max(0.0, \text{ignore\_def\_mult} \times \text{building\_def})$$

$$\text{garrison\_wall\_base} = \begin{cases} 75.0 & \text{nếu có quân đồn trú trên công trình} \\ 100.0 & \text{nếu công trình trống} \end{cases}$$

$$b_{\text{core}} = \text{crit\_mult} \times f_{D,\text{build}} \times \frac{\text{DamagePercent}[\text{atk\_mode}, \text{FORT}]}{100.0} \times \text{tac\_mult} \times \text{atk\_dmg\_mult} \times \text{atk\_roll} + \text{flat\_damage}$$

$$b_{\text{dmg}} = \left(1.0 - \frac{\text{wonder\_red\_pct}}{100.0}\right) \times b_{\text{core}} \times \text{city\_dmg\_mult} \times \frac{\text{garrison\_wall\_base} + \text{vs\_city\_wall}}{100.0} + \text{flat\_city\_damage}$$

$$\text{BuildingDamage} = \max(1, \operatorname{int}(b_{\text{dmg}} + 0.5))$$

---

## 3.6. Phản kích (`Retaliation` — Không giới hạn Lần/Vòng)

1. Đòn chủ động của bên công giải quyết trước (trừ HP quân, trừ `building_hp`, rụng cờ, giáng sĩ khí từ `Flank`/`Crit`). **Sau khi trừ HP và giáng sĩ khí** mới xét điều kiện phản kích.
2. **Điều kiện phản kích:** Khác với bản cũ, v4.0 **bỏ giới hạn 1 lần/vòng**. Bên thủ luôn đánh trả nếu thỏa mãn toàn bộ các điều kiện sau:
   * Bên thủ còn sống (`cur_hp > 0`) và `can_attack() == true` (không ở `CHAOS` kể cả khi vừa bị giáng xuống `CHAOS` ở đòn chính, `attack_disabled_turns == 0`).
   * `counter_percent > 0` (mặc định **`75`** — tức `75%` sát thương).
   * Bên công không mang đặc tính cấm phản kích (`no_retaliation == false`, và không phải đơn vị `ambush_forest` đánh từ ô `FOREST`).
   * Khoảng cách `hex_distance` nằm trong `[defender.min_range, defender.max_range]` (ví dụ Cung Nỏ `[1, 2]` phản kích được ở cả 1 và 2 ô, hưởng hệ số cự ly `110%` ở 1 ô và `100%` ở 2 ô).
3. Sát thương phản kích tính theo công thức `calc_damage_to_army` với `is_counter = true` và `atk_dmg_mult` tình huống (`calc_situational_damage_mult`, không Crit, không `Flank`, không giảm trừ đồn trú công trình), rồi nhân `counter_percent / 100.0` và chốt `max(1, int(dmg + 0.5))`.

---

## 3.7. Hệ thống Sĩ khí 4 Bậc (`MoraleTable`), Bao vây & 7 Trạng thái CC

### 1. Bảng Sĩ khí 4 Bậc (`MoraleTableDef` — `Fixture`)
Sàn sĩ khí hiệu dụng: $\text{eff\_morale} = \max(\text{unit\_morale}, \text{passive\_min\_morale}, \text{faction\_morale\_floor})$.

| Bậc (`MoraleLevel`) | Mã | `AttackRate` | `morale_def_pct` | `morale_crit_mod` | `mp_mod` | Tác động Hành vi |
|---|---:|---:|---:|---:|---:|---|
| **`HIGH`** (*Hưng Phấn*) | `3` | **`115%`** | **`+10%`** | **`+15%`** | `0` | Công thủ mạnh, phát `ZoC`. |
| **`NORMAL`** (*Ổn Định*) | `2` | **`100%`** | `0%` | `0%` | `0` | Trạng thái chuẩn đầu trận. |
| **`LOW`** (*Dao Động*) | `1` | **`85%`** | **`-10%`** | **`-5%`** | **`-1 MP`** | Giảm sức chiến đấu & cơ động. |
| **`CHAOS`** (*Hỗn Loạn*) | `0` | **`65%`** | **`-25%`** | **`-100%`** | Khóa (`0 MP`) | **Khóa toàn bộ** di chuyển, công, kỹ năng, phản kích; mất `ZoC`; nhận **`×1.20`** sát thương (`m_target_chaos`). |

### 2. Dịch chuyển Bậc (`±1 bậc`) & Hồi từ `CHAOS`
* **Tăng `+1 bậc` (trần `HIGH`):** Kết liễu hoàn toàn 1 đơn vị địch; hạ Tướng địch (tăng cho đồng minh trong bán kính `2 hex`); kỹ năng/mưu lược khích lệ; chiếm cứ điểm mục tiêu.
* **Giảm `-1 bậc` (miễn nếu `is_morale_locked`):** Bị `Flank`; trúng `Crit`; đồng minh sát cạnh tử trận (`NeighboringDeadMates` trong `1 hex`, miễn nếu đứng cạnh Tướng Cam/Đỏ còn sống); Tướng phe mình bị loại (`GeneralDefeatedShock` bán kính `2 hex`, Chủ soái `3 hex`); kết thúc lượt ở `TrappedLevel 1`; hoặc `Starvation` ở P3 (chặn sàn tại `LOW`).
* **Hồi phục `CHAOS`:** Khi dính `CHAOS`, gán `chaos_turns = max(chaos_turns, 1)`. Tại `FactionTurnEnd` giảm `chaos_turns -= 1`; nếu `chaos_turns == 0` và không ở `TrappedLevel 3`, đơn vị hồi về **`LOW`**.

### 3. Bao vây Đa cấp (`TrappedLevel 0..3`)
Bắt buộc có **`adjacent_enemies >= 2`** (địch sống, không `CHAOS`) mới xét bao vây:
* **`TrappedLevel 0` (*An toàn*):** `adjacent_enemies < 2` hoặc `blocked_dirs <= 1`.
* **`TrappedLevel 1` (*Khóa sườn*):** `adjacent_enemies >= 2` và `2–3` hướng bị chặn → cuối lượt phe đó giảm `-1 bậc` Sĩ khí.
* **`TrappedLevel 2` (*Hợp vây Pincer*):** Có `>= 2` địch kẹp đối xứng $180^\circ$, hoặc `>= 3` địch với `4–5` hướng bị chặn → gán ngay `CHAOS` (`chaos_turns = 1`).
* **`TrappedLevel 3` (*Tứ bề thọ địch*):** `>= 2` địch và kín `6/6` hướng bị chặn → giữ nguyên `CHAOS` cho đến khi đồng minh phá vây.

### 4. Bảy Thuộc tính Trạng thái & Khống chế (`snake_case`)
`chaos_turns: int`, `attack_disabled_turns: int`, `march_disabled_turns: int` (mắc bãi cọc `2` lượt), `skill_disabled_turns: int`, `is_taunting: bool`, `is_invisible: bool` (ẩn trong `FOREST`/`SWAMP` đến khi cách `1 hex` hoặc tấn công), `is_morale_locked: bool`.

---

## 3.8. Ví dụ Tính tay Đầy đủ (`Bộ Binh Trường Giáo` 3 Cờ)

**Đầu vào (`Fixture`):** `Bộ Binh Trường Giáo` (`40101`) biên chế **3 cờ** đầy máu (`base_hp = 160`, `single_max_hp = 160`, `total_max_hp = pct_round(160, 250) = 400`, `cur_hp = 400`, `min_attack = 30`, `max_attack = 40`, `base_def = 12`, `attack_mode = 1 Melee`), cấp 1, sĩ khí `NORMAL`, không tướng, đứng trên `PLAINS`.

1. **Tính lực công hiệu dụng (`[eff_min_atk, eff_max_atk]`):**
   * Đầy `3` cờ (`cur_hp = 400 = cap(3)`) $\Rightarrow$ `eff_pct = (3 - 1)*100 + 100 = 300%` $\Rightarrow$ tra `StrengthTable` được **`strength_rate = 155`**.
   * `f = (155 / 100.0) * (100 / 100.0) * 1.0 = 1.55`; `atk_mult = 1.0`.
   * `eff_min_atk = int(1.55 * 30 + 0.5) = 47`; `eff_max_atk = int(1.55 * 40 + 0.5) = 62`.
   * Giả sử `combat_rng` gieo trúng **`atk_roll = 55`**, không nổ Crit (`crit_mult = 1.0`), không Flank (`tac_mult = 1.0`).
2. **Tình huống A — Đánh Bộ binh Giáp da 3 cờ (`defense_mode = 2`, `base_def = 12`, `stack_def_pct = +10%`) trên `PLAINS`:**
   * `D = 12 + pct_round(12, 10) = 13`, `f_D = 1.0 - (40.0 * 13.0) / (60.0 * 13.0 + 3600.0) = 1.0 - 520 / 4380 = 0.881279`.
   * Tra ma trận `(Melee 1, MediumArmor 2)` được `dmg_rate = 120%` (`1.20`), `env_red = 0%`.
   * `dmg = 1.0 * 0.881279 * 1.20 * 1.0 * 55 = 58.164` $\Rightarrow$ **`FinalDamage = int(58.164 + 0.5) = 58`**.
3. **Tình huống B — Đánh cùng Bộ binh đó khi đang đồn trú trong `Camp` (`building_hp = 150 > 0`, `building_def = 12`, `facility_red_pct = 5%`):**
   * **Sát thương vào quân đồn trú:** `env_red = 5%` $\Rightarrow$ trước che chắn `0.95 * 58.164 = 55.256`. Qua lớp che chắn tường `garrison_shield_base = 55%` $\Rightarrow$ `55.256 * 0.55 = 30.391` $\Rightarrow$ **`FinalDamage = 30`**.
   * **Sát thương vào độ bền `Camp`:** `f_D,build = 0.888889`; tra `(Melee 1, FORT 5)` được `45%`; `garrison_wall_base = 75%` $\Rightarrow$ `b_dmg = 0.888889 * 0.45 * 55 * 0.75 \approx 16.50` (thực số `16.499999...`) $\Rightarrow$ **`BuildingDamage = int(b_dmg + 0.5) = 16`** (`Camp` còn `134 / 150 HP`).
