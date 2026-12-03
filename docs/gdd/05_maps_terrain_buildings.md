# 05. Bản đồ, Địa hình, Công trình & Sương mù Chiến tranh

[← Quay lại Mục lục GDD](00_index.md)

---

## 5.1. Hệ Tọa độ Lưới Hex (`Pointy-topped Axial` & `Offset odd-r`)

Logic mô phỏng tính toán trên hệ trục **Pointy-topped Axial `(q, r)`** (trục ẩn `s = -q - r`), trong khi dữ liệu bản đồ chữ nhật `width × height` và `TileMapLayer` trong Godot Editor dùng **Offset `odd-r` `(col, row)`**:

* **Khoảng cách Hex (`hex_distance`):**
  $$\text{hex\_distance}(A, B) = \frac{|q_1 - q_2| + |(q_1 + r_1) - (q_2 + r_2)| + |r_1 - r_2|}{2}$$
* **6 Hướng lân cận chuẩn (theo chiều kim đồng hồ):**
  $$\Delta \text{Axial} = \big[(+1, 0),\ (+1, -1),\ (0, -1),\ (-1, 0),\ (-1, +1),\ (0, +1)\big]$$
  *(Hai hướng đối diện $180^\circ$ là `d` và `(d + 3) % 6` — dùng xét hợp vây `TrappedLevel 2`).*
* **Chuyển đổi hai chiều `odd-r (col, row)` ↔ `Axial (q, r)`:**
  * `odd-r → Axial`: $q = \text{col} - \lfloor (\text{row} - (\text{row} \ \& \ 1)) / 2 \rfloor,\quad r = \text{row}$.
  * `Axial → odd-r`: $\text{col} = q + \lfloor (r - (r \ \& \ 1)) / 2 \rfloor,\quad \text{row} = r$.

---

## 5.2. Chín Loại Địa hình (`TerrainType`) & `fond_terrain`

Điểm di chuyển (`base_mp`, `current_mp`, `terrain_cost`) tính hoàn toàn bằng **số nguyên `int`**; đầu lượt mỗi đơn vị được tính `current_mp = MobilityCalc(unit)` (gồm `troop_def.mobility`, thưởng tướng/kỹ năng, trừ `1 MP` nếu `LOW`, `0 MP` nếu `CHAOS`).

### Phân tách 2 lớp Hiệu ứng Địa hình
1. **Hiệu ứng Nội tại Địa hình (mọi đơn vị):** Quy định `terrain_cost`, mức giảm sát thương môi trường `terrain_red_pct` khi phòng thủ (đưa vào `env_red`) và điều chỉnh công nội tại `m_terrain_atk` (`+0.10` cho tầm xa trên `HILLS`, `-0.15` cho Kỵ/Pháo trên `SWAMP`, `transport_atk_mult = 0.80` cho lục quân trên `DEEP_WATER`).
2. **Thưởng Địa hình Sở trường (`fond_terrain`):** Khi `unit.fond_terrain == terrain_type` hoặc `general.fond_terrain == terrain_type`: thưởng **`+15%` công** (cộng `+0.15` vào `m_terrain_atk`), **`+15%` thủ** (cộng `+15` vào `def_pct_bonus`), và giảm **`-1 MP`** chi phí di chuyển (sàn tối thiểu **`1 MP`**).
3. **Luật Vượt Sông 2 Lượt (`River Embarkation`):** Lục quân (`domain != NAVAL`) từ đất liền lội xuống ô sông (`SHALLOW_RIVER`) tiêu tốn tối thiểu `4 MP` (bộ/cung) hoặc `5 MP` (kỵ/tượng) và **dừng ngay tại ô sông ở lượt đó (`stop_here = true`, `remaining_mp = 0`)**, chuyển sang hình **thuyền vận tải thường (`is_embarked = true`)**; sang **lượt tiếp theo** mới đổ bộ lên bờ đối diện (phụ phí đổ bộ `+2 MP`, tự trả lại hình lục quân).

| Mã Enum | Loại Địa hình | MP Cơ bản (`int`)<br/>*(Bộ-Cung / Kỵ-Pháo / Thủy)* | Giảm Sát thương Thủ (`terrain_red_pct`) | Hiệu ứng Nội tại & Vai trò Chiến thuật |
|---|---|---:|---:|---|
| `0: PLAINS` | **Đồng bằng** | `2` / `2` / Cấm | `0%` | Mặt bằng chuẩn dàn trận & xung kích. |
| `1: FOREST` | **Rừng rậm / Tre nứa** | `3` / `4` / Cấm | **`20%`** | Che khuất `is_invisible`; tag `ambush_forest` đánh từ Rừng không bị phản kích. |
| `2: HILLS` | **Đồi núi / Cao điểm** | `4` / `5` / Cấm | **`15%`** | Tầm xa đứng trên đồi `+10%` công và **`+1 view_range`** nhìn sương mù. |
| `3: SWAMP` | **Đầm lầy / Bãi bùn** | `4` / `6` / `4` *(Nhẹ)* | `-10%` *(tăng ST nhận)* | Kỵ/Pháo bị `-15%` công; che khuất `is_invisible`. |
| `4: SHALLOW_RIVER` | **Sông cạn / Sông vượt** | `4` / `5` / `2–3` *(dừng xuống thuyền)* | `-10%` *(Lục)* / `-30%` *(nếu `is_embarked`)* / `0%` *(Thủy)* | Lục quân lội xuống dừng lượt hóa thuyền vận tải thường (`×0.50` công lên bờ). |
| `5: DEEP_WATER` | **Mặt nước sâu** | Cấm* / `3` *(đã lên thuyền)* / `2` | `0%` | Lục quân chỉ đi qua khi đã `is_embarked`. |
| `6: FORT` | **Thành trì / Công sự** | `2` / `3` / Cấm | **`25%`** | Phát vùng `CoC`; kết hợp tốt với công trình `City/Fort`. |
| `7: ROAD_PORT` | **Đường cái / Bến thuyền** | `1` / `1` / `2` *(Bến)* | `0%` | Hành quân nhanh `1 MP`; `Dock` hiển thị trên mặt sông sát mép bờ. |
| `8: STAKED_WATER` | **Bãi cọc ngầm lộ diện** | Cấm / Cấm / `4` *(Địch)* · `2` *(Ta)* | `-15%` | Kích hoạt bởi `MapPhase_TideFall`: tàu địch trên/bước vào cọc mất `35% max_hp` xuyên giáp và dính `march_disabled_turns = 2`. |
| `9: HIGH_MOUNTAIN` | **Núi cao / Vách đá hiểm trở** | Cấm / Cấm / Cấm | `0%` | Địa hình bất khả xâm phạm (`IMPASSABLE`), tạo đèo ải, hẻm núi và sườn chắn chiến thuật tự nhiên. |

---

## 5.3. Vùng Kiểm soát (`ZoC` / `CoC`) & Rút lui Đầu lượt

* **`ZoC` (Zone of Control):** Mọi đơn vị địch sống và `morale != CHAOS` phát `ZoC` ra 6 ô kề cạnh (bị vô hiệu hóa nếu kề đồng minh phe đi có `devoid_zoc == true`).
  * Bước vào ô `ZoC` địch (không có `ignore_zoc`): `step_cost = max(step_cost, remaining_mp)` (tính trên `remaining_mp` còn lại tại nút A*, dừng di chuyển ngay nhưng vẫn được Đánh/Dùng chiêu).
  * **Rút lui đầu lượt (`Start-in-ZoC Withdrawal`):** Đang đứng sẵn trong `ZoC` có thể rút ra ô liền kề **ngoài mọi `ZoC`** với chi phí bình thường; nếu trượt sang một ô `ZoC` khác của địch thì bị ghìm chân ngay (`step_cost = max(step_cost, remaining_mp)`).
* **`CoC` (Castle of Control):** Ô `FORT` / công trình `City/Fort` địch phát `CoC` ra 6 ô kề cạnh, nhân đôi chi phí bước đi (`step_cost * 2`, trừ khi có `ignore_coc`) và gây sát thương hỏa lực công sự cuối lượt khi còn độ bền hoặc quân đồn trú.

---

## 5.4. Hợp nhất Công trình (`FacilityDef` & `StageFacilityDef`)

Thay vì tách hai hệ thống song song, GDD v4.0 hợp nhất công trình chiến đấu và công trình kinh tế vào chung một schema **`FacilityDef`** / **`StageFacilityDef`**:

### 1. Nhóm Công trình Quân sự (`max_hp > 0` — Bật ở Slice-01 & mọi chế độ)

| Loại (`facility_type`) | `max_hp` | `defense` | `facility_red_pct` | `army_recovery` *(cuối lượt)* | `city_recovery` *(đầu lượt)* | `vision_range` | Miền chiếm giữ |
|---|---:|---:|---:|---:|---:|---:|---|
| **`Capital`** *(Kinh đô / Thành trì lớn 7 hex)* | `500` | `26` | `15%` | **`22%`** | `30` | `3` | Lục quân *(1 tâm + 6 ô ngoài liên kết; đánh 1 trong 7 ô đều trừ HP chung; chỉ chiếm ô tâm mới đổi chủ)* |
| **`City`** *(Thành trì)* | `300` | `22` | `10%` | **`18%`** | `25` | `3` | Lục quân |
| **`Fort`** *(Đồn / Pháo đài)* | `220` | `25` | `15%` | **`14%`** | `20` | `3` | Lục quân |
| **`Camp`** *(Doanh trại)* | `150` | `12` | `5%` | **`10%`** | `10` | `2` | Lục quân |
| **`Dock`** *(Thủy trại / Bến)* | `160` | `14` | `5%` | **`10%`** | `10` | `2` | Thủy quân / Lục quân |

*(Toàn bộ thông số trên là `Fixture` v4.0).*

### 2. Cơ chế Chiến đấu, Phá tường, Chiếm giữ & Hồi phục
* **Đồn trú & Bảo vệ:** Mỗi công trình chứa tối đa `1` đạo quân đồn trú cùng phe trên cùng ô Hex. Khi **`building_hp > 0`**, quân đồn trú chỉ nhận **`55% + vs_city_army`** sát thương sau khi qua giảm trừ `facility_red_pct` (chỉ áp dụng cho đòn chủ động, không áp dụng khi quân đồn trú đi đánh người khác rồi bị phản kích).
* **Phá hủy độ bền công trình (`building_hp`):** Đòn đánh vào ô công trình có `building_hp > 0` (kể cả khi trống quân) luôn gây `BuildingDamage` theo [03_combat_rules.md](03_combat_rules.md). Khi `building_hp == 0`, công trình rơi vào trạng thái **Hư hại / Sập tường**: mất che chắn `55%`, mất `facility_red_pct`, và tạm ngưng hồi máu `ArmyRecovery` cho đến khi đầu lượt phe chủ sở hữu hồi lại `building_hp > 0` qua `city_recovery`.
* **Quy tắc Chiếm công trình:** Chỉ cần tiêu diệt hoặc đẩy hết quân đồn trú rồi đưa một đơn vị hợp miền (hoặc bộ binh chiếm `Dock`) bước vào ô công trình trống là **công trình đổi chủ ngay lập tức** bất kể `building_hp` còn bao nhiêu.
* **Hồi phục Quân cuối lượt (`FactionTurnEnd`):** Đơn vị đứng trên công trình phe mình còn `building_hp > 0` (chỉ trong trường hợp `enable_economy == false` hoặc không bị `Starvation`) tự hồi:
  $$\text{gain} = \operatorname{int}\!\left(\frac{\text{total\_max\_hp} \times \text{army\_recovery}}{\text{num\_stacks} \times 100}\right), \quad \text{cur\_hp} = \min(\text{total\_max\_hp}, \text{cur\_hp} + \text{gain})$$
  *(Lưu ý: `total_max_hp` là trần hiện tại theo số cờ còn sống — cờ đã rụng không tự mọc lại từ hồi phục cuối lượt).*

### 3. Nhóm Công trình Dân sự (`max_hp = 0` — Phạm vi P3+)
`Farm`, `Market`, `Mine`, `Temple`, `Granary`, `Academy` có `max_hp = 0` (không có tường thành che chắn chiến đấu), chỉ tham gia thu hoạch `Coin/Food/Tech/Mana` và mở giới hạn công nghệ/bổ sung cờ ở P3 ([07_economy_progression.md](07_economy_progression.md)).

---

## 5.5. Sương mù Chiến tranh (`FogDisk`) & Bỏ Chặn Đường bắn (`LOS`)

### 1. Sương mù Đĩa Tầm nhìn (`FogDisk`)
* **Bật/tắt theo màn:** Điều khiển qua `StageDef.enable_fog: bool` (**bật `true` ở Slice-01 `10101`** để tôn vinh yếu tố mai phục sông Bạch Đằng).
* **Nguồn mở sáng:** Mọi đơn vị và công trình phe người chơi (và đồng minh) mở một đĩa tròn bán kính **`view_range`** (`collect_hex_disk`):
  * Bộ binh, Cung/Nỏ, Công thành: `view_range = 2`; Kỵ binh, Thủy quân: `view_range = 3`; đứng trên `HILLS` cộng **`+1`**; Công trình dùng `facility_def.vision_range` (`2..3`).
  * *(Mục `OPEN`)*: Hiện tại dùng đĩa tròn đơn thuần theo `view_range`, chưa tính địa hình cao/rừng cản tầm nhìn sương mù.
* **Ba trạng thái ô bản đồ (`FogState`):** `UNEXPLORED` *(Chưa từng thấy)*, `SHROUDED` *(Đã thấy địa hình & công trình tĩnh nhưng khuất địch hiện tại)*, `VISIBLE` *(Đang trong đĩa nhìn — thấy quân địch)*. Riêng đơn vị địch mang `is_invisible == true` đứng ở `FOREST`/`SWAMP` vẫn ẩn trong `VISIBLE` cho đến khi phe ta đứng sát **`hex_distance == 1`** hoặc đơn vị đó chủ động đánh.

### 2. Chạm Địch Ẩn Khi Di Chuyển (`Hidden Ambush Interception`)
Khi `enable_fog == true` và đơn vị thực hiện lệnh `March` theo tuyến A*, nếu trên đường đi có ô chứa **quân địch đang ẩn** (khuất sương mù hoặc `is_invisible`):
1. Đơn vị di chuyển bị chặn **dừng ngay tại ô liền trước** ô địch ẩn.
2. Đặt **`current_mp = 0`** (vẫn giữ quyền thực hiện hành động chính `Attack`/`CastSkill` nếu muốn).
3. Quân địch đó **lộ diện**, tính lại `FogDisk` xung quanh vị trí mới và **khóa quyền `1-Step Undo`** cho lệnh di chuyển đó. *(Ngược lại, đi do thám mở sương mù trống không làm lộ quân địch mới thì vẫn được hoàn tác thoải mái.)*

### 3. Bỏ Kiểm tra Chặn Đường Bắn Vật lý (`has_line_of_sight`)
Để tinh gọn luật tác chiến theo cấu trúc *GC Rome* và tránh khó hiểu khi đánh tầm xa/phản kích qua đồi rừng: **v4.0 loại bỏ kiểm tra núi/rừng chắn đường bắn**. Mọi đòn đánh tầm xa (`[min_range, max_range]`) và phản kích đều hợp lệ miễn là mục tiêu đang **lộ sáng (`VISIBLE` và không ẩn thân)** trên bản đồ.
