# 02. Vòng lặp Chính, Cấu trúc Lượt & Các Chế độ Chơi

[← Quay lại Mục lục GDD](00_index.md)

---

## 2.1. Vòng lặp Chính (Core Loop)

1. **Chọn chế độ và màn chơi:** Lựa chọn Scenario, Conquest, Legion hoặc Domination.
2. **Chuẩn bị trước trận (Briefing & Deployment):** Đọc mục tiêu nhiệm vụ, địa hình, điều kiện 3 sao; bố trí đội hình và gắn tối đa **1 Tướng chỉ huy / đạo quân** trong giới hạn ô tướng (`max_general_seats`) của kịch bản.
3. **Quan sát và ra lệnh theo lượt:** Đọc bản đồ (cùng vùng sáng Sương mù `FogDisk`), kiểm tra `ZoC`/`CoC`, HP công trình và thông số đạo quân trên `UnitInspector` để tự cân nhắc trước khi chạm 1 lần ra đòn trực tiếp.
4. **Theo dõi phản ứng chiến trường:** Quan sát đòn phản kích, rụng cờ (`Stack Shrink`), biến động 4 bậc Sĩ khí, EXP lên cấp, sự kiện kịch bản (`MapPhase` thủy triều, phục binh) và hàng đợi hành động theo nhịp của AI.
5. **Tổng kết và tiến trình:** Nhận kết quả Thắng/Thua, đối chiếu `CombatLog`, nhận thưởng tiến trình và mở khóa màn tiếp theo.

---

## 2.2. Battle Loop (Vòng lặp Chiến trường 7 Pha)

Vòng lặp trận đánh vận hành trên **Godot 4.7 (Typed GDScript 2.0)** theo chu trình **OnBeginRound → Faction Turn Loop (Player → Ally → Enemy → Neutral) → OnEndRound** (`turn_order` theo cấu hình `StageDef`, lưu vết Replay tại [12_tech_architecture_data_save.md](12_tech_architecture_data_save.md)).

| Pha | Tên Pha Kỹ thuật | Xử lý Hệ thống & Điều người chơi nhận biết |
|---|---|---|
| **1. Khởi tạo Vòng** | `OnBeginRound` | Nếu màn chơi bật kinh tế (`enable_economy == true`, phạm vi P3+), thu hoạch tài nguyên từ công trình, khấu trừ `MealFood` theo số cờ hiện còn và xét `Starvation` (`-25%` sát thương, hạ tối đa xuống `LOW`, khóa hồi HP). Thực thi `ScenarioEvents` đầu vòng và chuyển pha bản đồ `MapPhase` (ví dụ: đầu Vòng 4 thủy triều rút lộ bãi cọc). |
| **2. Khởi tạo Lượt Phe** | `FactionTurnStart` | • Tính điểm di chuyển đầu lượt cho từng quân của phe qua `MobilityCalc(unit)` (gồm `base_mp`, cộng/trừ tướng & kỹ năng, trừ `1 MP` nếu Sĩ khí `LOW`, bằng `0` nếu `CHAOS`).<br/>• Đặt lại `has_acted = false`, `has_used_undo = false`, giảm `-1` `skill_cooldown`. *(Không còn đặt lại cờ giới hạn phản kích — mọi đòn đủ điều kiện đều phản kích được).*<br/>• Hồi độ bền công trình phe đó nếu `city_recovery > 0`: `building_hp = min(max_building_hp, building_hp + city_recovery)`.<br/>• Tính lại sương mù `FogDisk` cho phe người chơi / đồng minh. |
| **3. Quan sát & Cân nhắc** | `ObservationAndDecision` | Người chơi xem thông số thô trên `UnitInspector` (`[eff_min_atk, eff_max_atk]`, `D`, Cấp/EXP, Sĩ khí, HP công trình, `view_range`), sương mù và đường đi A* kèm cảnh báo `ZoC`/`CoC` để tự ước lượng thế đánh (bỏ bảng tính sẵn `CombatPreview`). Với phe máy, AI tạo hàng đợi hành động theo `AIArchetypeDef`. |
| **4. Thực thi Mệnh lệnh** | `CommandExecution` | Đóng gói và thực thi `BattleCommand`: Di chuyển (`March`), Tấn công quân/công trình (`Attack`), Kỹ năng Tướng (`CastSkill`), Mưu lược toàn phe (`ApplyTactic`), và các lệnh thành (`UpgradeCity`, `BuildDistrict`, `BuildSubBuilding`, `Recruit`, `Replenish`).<br/>• **Do thám & Chặn địch ẩn khi di chuyển:** Khai phá sương mù trống không gặp địch mới vẫn được `1-Step Undo` bình thường; nếu làm **lộ quân địch mới (`revealed_new_enemy`)** hoặc trên đường `March` chạm ô địch ẩn, đơn vị dừng ngay ở ô liền trước, đặt `current_mp = 0`, lộ diện quân địch, cập nhật `FogDisk` và **khóa `Undo`**. |
| **5. Giải quyết Tức thì & Xét Thắng/Thua** | `ImmediateResolutionAndVictoryCheck` | Giải quyết hậu quả ngay sau mỗi lệnh:<br/>• Tính sát thương quân & công trình, xét rụng cờ (`Stack Shrink`), giải quyết đòn phản kích không giới hạn lượt.<br/>• Cộng EXP cho bên còn sống (`+16` đánh quân / `+10` đánh công trình trống / `+8` phản kích) và kiểm tra lên cấp (`ArmyLevelTable`, cộng thêm HP vào cả `total_max_hp` và `cur_hp`).<br/>• Kích hoạt `NeighboringDeadMates`, giáng Sĩ khí (`Flank`/`Crit`), xét `TrappedLevel 2/3` gây `CHAOS` tức thì, xét chiếm công trình khi bước vào ô trống.<br/>• Chạy `ScenarioEvents` giữa lượt, cập nhật `FogDisk`, **kiểm tra Thắng/Thua tức thì** và ghi Auto-Save Checkpoint. |
| **6. Kết thúc Lượt Phe** | `FactionTurnEnd` | Khi gửi `EndTurn`:<br/>• **Hồi phục tại công trình:** Quân phe đó còn sống đứng trên công trình cùng phe còn `building_hp > 0` được hồi máu theo `army_recovery` (không vượt quá `total_max_hp` hiện tại theo số cờ còn sống).<br/>• Xét `TrappedLevel 1` (`-1 bậc` Sĩ khí), giảm `-1` bộ đếm `chaos_turns`, `attack_disabled_turns`, `march_disabled_turns`, `skill_disabled_turns`. Khi `chaos_turns == 0` và không bị vây kín `TrappedLevel 3`, đơn vị tự hồi `CHAOS → LOW`. Chuyển sang phe kế tiếp. |
| **7. Kết thúc Vòng** | `OnEndRound` | Sau khi mọi phe trong `turn_order` hoàn tất lượt: tăng `current_round += 1` và kiểm tra giới hạn `max_rounds` (xét thắng trụ vững hoặc thua quá lượt). |

---

## 2.3. Nguyên tắc Hành động, Phân quyền Kỹ năng & Hoàn tác

* **Ngân sách hành động mỗi lượt:** Một đạo quân không ở trạng thái `MoraleLevel.CHAOS` có thể di chuyển trong phạm vi `current_mp` (nếu `march_disabled_turns == 0`) rồi thực hiện tối đa **1 hành động chính** (`Attack` hoặc `CastSkill`). Sau hành động chính, đơn vị kết thúc lượt tại chỗ (không cho phép `move – attack – move`). Nếu bước vào công trình địch không có quân đồn trú, đơn vị chiếm công trình ngay khi kết thúc di chuyển.
* **Phân tách `CastSkill` và `ApplyTactic`:**
  * **Kỹ năng Tướng (`CastSkill`):** Gắn với đạo quân có Tướng chỉ huy, dùng hồi chiêu riêng (`skill_cooldown`) và điều kiện nội tại — **không tốn `Mana` phe**.
  * **Mưu lược Quân sư (`ApplyTactic`):** Mệnh lệnh cấp toàn phe, tiêu tốn bể **`Mana`** chung và **không làm mất lượt** của từng đạo quân.
* **Quy tắc Hoàn tác 1 bước (`1-Step Undo`):** Trong lượt của mình (`has_used_undo == false`), người chơi được hoàn tác lệnh `March` cuối cùng về ô xuất phát khi lệnh di chuyển đó **chưa làm lộ quân địch mới (`revealed_new_enemy == false`)** *(đi do thám mở sương mù trống không thấy địch vẫn hoàn tác thoải mái)*, chưa chạm địch ẩn/vào `ZoC`, chưa chiếm công trình và đơn vị chưa thực hiện `Attack` hoặc `CastSkill`.
* **Command Pattern & Deterministic Replay:** Mọi `BattleCommand` cùng `rng_seed` và `rng_state` của `SeededRng` được ghi tuần tự vào file lưu để đảm bảo Replay chính xác 100% trên Web và Android.

---

## 2.4. Bốn Chế độ Chơi (Game Modes)

Cả 4 chế độ (100% Single-player) dùng chung hệ lưới Hex, 9 loại địa hình, bảng khắc chế 6×5, công thức sát thương, `MoraleTable` 4 bậc, EXP trong trận và công trình:

1. **Scenario — Chiến dịch & Trận Kịch bản:** Biên tập chặt chẽ theo lịch sử (briefing, sự kiện `MapPhase`, mục tiêu 1–3 sao). **Historical Scenario** khóa `Preset Loadout` tướng (`D-02`).
   * **Quy mô sa bàn phóng đại (`Tactical Zoom-in Map`):** Nhỏ/Mở màn `12×10` – `14×12` hex (`8–12` vòng, như **Slice-01 `10101`**); Tiêu chuẩn `16×14` – `18×16` hex (`12–16` vòng); Đại chiến dịch `24×20` – `34×28` hex (`18–25` vòng). Mỗi màn neo vào `anchor_hex` trên bản đồ toàn quốc nhưng sa bàn chiến thuật được phóng đại riêng theo tỷ lệ trận đánh.
   * **Kết quả & Chẩn đoán thất bại:** `Battle Result` hiển thị sao đạt/trượt, `CombatLog` và nguyên nhân trực tiếp (mất `SignalDock`, chủ tướng sụp `CHAOS`, quá `max_rounds`).
2. **Conquest — Chinh phạt toàn cục *(Phạm vi P3 Alpha)*:** Chọn thế lực trên bản đồ **trục dọc Bắc – Nam** (`120×240 hex` chuẩn hoặc `180×360` / `240×480`), bật đầy đủ `enable_economy = true`, ngoại giao và chiêu mộ/bổ sung cờ.
3. **Legion — Thử thách tác chiến *(Phạm vi P3 Alpha)*:** Bài toán chiến thuật ràng buộc (hộ tống, phá kho, tử thủ) áp dụng **Giới hạn Cấp Trần (`Level / Stat Cap`)** chống cày cấp đè màn.
4. **Domination — Tổng hành dinh *(Phạm vi P3 Alpha)*:** Quản lý ngoại trận (bồi dưỡng Danh tướng 4 trục, Bảo vật, Duyên phận lịch sử F2P thân thiện).
