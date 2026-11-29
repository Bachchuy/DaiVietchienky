# 07. Kinh tế Chiến trường & Tiến trình Danh tướng (Phạm vi P3+)

[← Quay lại Mục lục GDD](00_index.md)

---

> [!IMPORTANT]
> **Phạm vi áp dụng:** Toàn bộ mô-đun Kinh tế Chiến trường (`enable_economy = true`) và Tiến trình Meta Ngoại trận thuộc phạm vi **P3 Alpha / P4+** (chế độ *Conquest*, *Legion* và đại chiến dịch lớn), **ẩn hoàn toàn trong Slice-01 Bạch Đằng 1288 (`enable_economy = false`)**.

---

## 7.1. Kinh tế Hậu cần Chiến trường (`BattleEconomy`)

Kinh tế đóng vai trò đòn bẩy hậu cần tác chiến trực tiếp trên bản đồ Hex: bảo vệ Nông điền – Bến thuyền và cắt đứt tuyến lương đối phương.

### 1. Bốn Nguồn lực Cấp Phe (`int`)
* **`coin` (*Tiền Đồng*):** Chiêu mộ đơn vị mới (`Recruit`), **Bổ sung cờ đã rụng (`Replenish`)**, gia cố công trình, mua lương khẩn cấp (`TradeCommand`). Thu từ Chợ (`Type 18`), Thành trì (`City`), Mỏ (`Type 31–32`).
* **`food` (*Lương Thảo*):** Duy trì quân đội đầu mỗi vòng (`TotalMealFood`). Thu từ Nông điền (`Type 33`), Thành trì, cướp bóc (`RobAreaIncome`).
* **`tech` (*Kỹ Nghệ*):** Nâng cấp công trình, gia cố công sự, nghiên cứu Khí giới Bậc 1–3 (`UnlockBattleTech`). Thu từ Mỏ và Thái Học (`Type 13`).
* **`mana` (*Khí Lực*):** Thi triển Mưu lược Quân sư toàn phe (`ApplyTactic` — không dùng cho `CastSkill` của Tướng). Thu từ Đền miếu (`Type 14`) và Thái Học.

### 2. Quân lương theo Số Cờ Còn Sống (`TotalMealFood`) & Nạn đói (`Starvation`)
* Tại Pha 1 `OnBeginRound` khi `enable_economy == true`, quân lương tiêu thụ tính theo **số cờ hiện còn sống (`num_stacks`)** của từng đạo quân (đồng bộ cơ chế Rụng cờ v4.0):
  $$\text{TotalMealFood} = \sum_{i=1}^{N} \text{MealRate}(\text{unit}_i) \times \text{num\_stacks}_i$$
  *(Bộ binh `10`, Cung/Nỏ `12`, Thủy quân `15`, Kỵ/Công thành `20`, Tượng binh `30` Food / cờ / lượt).*
* **Khi tồn kho `food < 0` (*Nạn đói*):**
  1. Giảm `-1 bậc` Sĩ khí toàn quân nhưng **chặn sàn ở `MoraleLevel.LOW`** (tuyệt đối không hạ xuống `CHAOS` để chống soft-lock).
  2. Giảm `25%` sát thương đầu ra (`m_starvation = 0.75`).
  3. Khóa hồi phục HP (`0 HP` từ mọi nguồn).

### 3. Bổ sung Quân (`Replenish`) & Các Lệnh Kinh tế
* **Lệnh Bổ sung cờ (`Replenish` — mới ở v4.0):** Khi một đạo quân bị rụng cờ (`num_stacks < original_max_stack`) đang đứng trên công trình quân sự phe mình (`City / Fort / Camp / Dock` còn `building_hp > 0`), người chơi có thể tiêu tốn `Coin + Food` (tỷ lệ theo giá chiêu mộ `1` cờ) để khôi phục **`+1` cờ** và cộng thêm `single_max_hp` vào cả `total_max_hp` lẫn `cur_hp`.
* **Công trình Dân sự (`max_hp = 0` trong `FacilityDef`):** Nông điền (`80/140/200 Food`), Chợ (`60/100/150 Coin`), Mỏ (`30 Coin, 25/50 Tech`), Thái Học (`40 Tech, 15 Mana`), Đền miếu (`25/40 Mana`), Kho lương (`giảm 50% cướp bóc M_granary = 0.50`).
* **Cướp lương (`RobAreaIncome`):** $\text{Loot}(R) = \text{round\_half\_up}(\text{Income}(R) \times \min(\text{turns\_unrobbed}, 3) \times \text{plunder\_rate} \times M_{\text{granary}})$, trong đó `plunder_rate` mặc định `0.80` (`1.00` cho Khinh kỵ / `raider`).
* **Giao thương (`TradeCommand`):** Mua lương tại Chợ không làm mất lượt đơn vị quân.

---

## 7.2. Quân đoàn Cựu binh (`Veteran Corps`) & Tiến trình Meta F2P (`D-07`)

### 1. Phạm vi EXP Đơn vị qua các giai đoạn
* Trong **Slice-01 (`10101`)**, EXP và cấp `1..6` chỉ tính cục bộ trong trận đấu đó.
* Từ mốc **P3 Alpha**, các đơn vị nòng cốt trong chiến dịch được lưu giữ EXP và cấp bậc sang màn kế tiếp dưới dạng **Quân đoàn Cựu binh (`Veteran Corps`)** (áp dụng `Level Cap` tại chế độ *Legion* để bảo toàn thử thách).

### 2. Chính sách F2P Thân thiện (`D-07` — LOCKED)
* Mọi danh tướng ở tất cả bậc phẩm (Lục, Lam, Tím, Cam, Đỏ) đều có thể sở hữu miễn phí qua **`Ngọc Bích` (`Jade`)**, **`Lệnh Chiêu Mộ` (`RecruitOrder`)** và **`Huân Chương Quân Công` (`Merit`)** từ vượt ải 3 sao, thành tựu, sự kiện và **Shop Quân Công** (kèm cơ chế Pity `50/80` và đổi trực tiếp `120` điểm tích lũy). Không khóa bất kỳ danh tướng dân tộc nào sau paywall tiền thật.
* *Historical Scenario* luôn khóa **`Preset Loadout` (`D-02`)** trong lần vượt ải chuẩn.

### 3. Bốn Trục Tiến trình Tướng & Duyên phận / Bảo vật
* **4 Trục Tướng:** Cấp độ (`1..50`, tăng nhẹ chỉ số nền), Quan tước (`Rank 1..30` dùng `Merit`, quyết định `command_stat 1..30`), Tước vị (`Title 1..6` dùng `GeneralShard`, mở ô kỹ năng/bảo vật), Khí vận (`luck 0..100`).
* **Duyên phận Lịch sử (`FetterSystem`):** Cộng hưởng khi các danh tướng gắn bó cùng ra trận (ví dụ: *Trần Triều Tam Kiệt*, *Vua Tôi Đồng Lòng*, *Hội Thề Lũng Nhai*, *Tây Sơn Tam Kiệt*, *Hào Khí Mê Linh*, *Kình Ngạc Bạch Đằng*, *Phục Ba Thiết Kỵ*).
* **5 Ô Bảo vật chuẩn niên đại Đại Việt (`EquipmentSystem`):** Vũ khí Cận chiến (*Thuận Thiên Kiếm*), Tầm xa (*Nỏ Liên Châu Kim Quy*), Hộ giáp (*Khôi Giáp Thiết Lĩnh*), Thú cưỡi (*Thớt Voi Chiến Tây Sơn*), Binh thư (*Binh Thư Yếu Lược*).
