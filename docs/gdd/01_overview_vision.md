# 01. Tổng quan, Tầm nhìn & Trải nghiệm Mục tiêu

[← Quay lại Mục lục GDD](00_index.md)

---

## 1.1. Tóm tắt Sản phẩm & Logline

**Đại Việt Chiến Kỳ** (*Dai Viet Chronicles*) là trò chơi chiến thuật quân sự theo lượt trên lưới lục giác (*Turn-Based Hex Wargame*, Single-player), đưa người chơi vào vai người chỉ huy trong các trận đánh và chiến dịch tiêu biểu xuyên suốt lịch sử Việt Nam **từ thời dựng nước & Bắc thuộc đến thế kỷ XVIII (Triều Tây Sơn)**. Người chơi đọc địa hình sông ngòi rừng núi, tính toán nhịp thủy triều, phá thế công trình phòng ngự, thiết lập trận địa bao vây bọc sườn, quản trị 4 bậc sĩ khí và vận dụng năng lực danh tướng để xoay chuyển cục diện chiến trường.

> **Logline:** Chỉ huy các đạo quân qua hàng nghìn năm lịch sử Việt Nam — từ buổi đầu dựng nước, kháng chiến chống Bắc thuộc đến kỷ nguyên Đại Việt và hào khí Tây Sơn — làm chủ địa hình, thủy triều và thời cơ để biến mọi quyết định chiến thuật thành chiến thắng có thể giải thích.

| Thuộc tính | Định hướng chuẩn v4.0 |
|---|---|
| **Thể loại** | Turn-Based Military Strategy / Historical Hex Wargame (Single-player) |
| **Công nghệ & Nền tảng** | **Godot 4.7**, thuần **GDScript 2.0** (`<= 400 dòng/script`), Renderer **`gl_compatibility`**, mục tiêu **60 FPS** trên **Web (HTML5/Wasm) + Android** (phát triển & kiểm thử trên **Windows Desktop**) |
| **Không gian trận đánh** | Lưới Hex cạnh nhọn (`Pointy-topped odd-r / Axial`), đơn vị gộp cờ (`TroopStack` 1x–3x, rụng cờ theo HP), sương mù `FogDisk` theo từng màn, công trình có HP che chắn đồn trú, **`UnitInspector`** hiện thông số thô & **đánh ngay 1 chạm** với **`SeededRng`** (không đánh trượt ngẫu nhiên, 100% Deterministic Replay) |
| **Vertical Slice (Mốc P2 / `M1`)** | **Slice-01: Bình Lệ Nguyên 1258 (`stage_id: 10101`)** — bản đồ `16 × 12` hex (sông Cà Lồ, lũy Bình Lệ), bật sương mù `enable_fog = true` và công trình (Lũy Bình Lệ, Trại Mông Cổ), sự kiện phục binh Lê Phụ Trần đầu Vòng 4; chuẩn hóa theo `DEC-031` (Land-First, Bạch Đằng 1288 chuyển sang `10303` Chương 3); gắn nhãn `fixture / gameplay abstraction` |
| **Phạm vi Release MVP (Mốc P5)** | **Gói Chiến dịch Thời Trần** (6–8 màn lịch sử `10101..10106`, 10–12 binh chủng, 8–10 danh tướng, Tutorial theo tình huống & Codex lịch sử) phát hành trên Web + Android + Windows Desktop |
| **Phạm vi lịch sử dài hạn** | Cuốn chiếu theo từng *Era Pack*: Văn Lang – Âu Lạc, Hai Bà Trưng, Bà Triệu, Lý Bí, Ngô Quyền qua Đinh – Tiền Lê – Lý – Trần – Hồ – Lê Sơ đến thế kỷ XVIII (Tây Sơn) |
| **Thương mại hóa (`D-07`)** | Không Gacha ở Slice-01/MVP; giai đoạn P4+ áp dụng **F2P thân thiện** (tích lũy Ngọc Bích & Lệnh Chiêu Mộ miễn phí sở hữu được mọi phẩm tướng kể cả bậc Đỏ; Historical Scenario khóa `Preset Loadout`) |

---

## 1.2. Phạm vi Lịch sử & Tách bạch Kịch bản

Mỗi *Era Pack* phải xây dựng bộ hồ sơ `Dossier` độc lập xác định rõ niên đại, thế lực, danh xưng đương thời, biên chế binh chủng, địa mạo và các điểm còn tranh luận sử học (chi tiết tại [08_scenarios_history_narrative.md](08_scenarios_history_narrative.md)). Ba trận thủy chiến trên sông **Bạch Đằng (938, 981, 1288)** bắt buộc tách biệt thành kịch bản và hồ sơ nguồn độc lập, không dùng chung bản đồ hay biên chế chỉ vì trùng địa danh.

---

## 1.3. Tầm nhìn & Phân vai Benchmark

Mục tiêu là kết hợp độ gọn nhẹ, nhịp phản hồi đầm tay và hệ cơ chế chiến trường chặt chẽ của dòng wargame Á Đông trên Web/Android (60 FPS) với tính kỷ luật không gian và hậu cần của wargame PC phương Tây. Dự án tham khảo có chọn lọc **8 tựa game benchmark** (bảng đối chiếu chi tiết xem [appendices/benchmark.md](appendices/benchmark.md)):

| Benchmark | Bài học cốt lõi áp dụng vào Đại Việt Chiến Kỳ v4.0 |
|---|---|
| **Great Conqueror: Rome** *(tham chiếu cấu trúc cơ chế `DEC-028`)* | Học **cấu trúc cơ chế**: biên độ tấn công `[min, max]`, đường cong giáp bão hòa, rụng cờ & `StrengthTable` theo `%HP/1 cờ`, `MoraleTable` 4 bậc, phản kích mỗi đòn khi đủ điều kiện, công trình có HP che chắn đồn trú & hồi máu, EXP/cấp đơn vị, sương mù `FogDisk` và `AIArchetype` + hàng đợi theo nhịp; toàn bộ **hằng số và dữ liệu tự đặt riêng (`Fixture`)**. |
| **Great Conqueror 2: Shogun** `[S1]` | Tổ chức chương hồi chiến dịch, thế lực, gộp cờ `TroopStack` và kiến trúc 15 lớp bản đồ 2D. |
| **European War 7: Medieval** `[S11]` | Bản sắc chiến tranh trung đại, kỹ năng chủ động của danh tướng, duyên phận lịch sử (`Fetters`); loại bỏ paywall khóa danh tướng (`D-07`). |
| **European War 6: 1914** `[S9]` | Mạch nhiệm vụ theo giai đoạn, thử thách 3 sao và hệ công trình tác chiến trên bản đồ trận đánh. |
| **Panzer Corps 2** `[S3]` | Hình học Hex, phân vai khắc chế, vùng kiểm soát (`ZoC`) và bảo toàn lực lượng cho tiêu chí 3 sao. |
| **Unity of Command II** `[S4]` | Trinh sát, sương mù chiến tranh và tuyến tiếp tế trực quan bằng mắt thường. |
| **Hearts of Iron IV** `[S5]` | Tư duy cắt tuyến lương thảo (trận Vân Đồn, kế *Vườn không nhà trống* ở `P3+`). |
| **World Conqueror 4** `[S2]` | 4 chế độ chơi bổ trợ dùng chung một bộ luật chiến trường cốt lõi. |

---

## 1.4. Năm Trụ cột Thiết kế (Design Pillars)

1. **Lịch sử có căn cứ:** Phân biệt minh bạch giữa dữ kiện lịch sử (`historical claim`), trừu tượng hóa lối chơi (`gameplay abstraction`) và giả định (`What-if`); mọi tuyên bố sử học có `sourceRef` và `Evidence grade`.
2. **Dễ đọc, khó làm chủ:** Mọi nước đi có nhân quả rõ ràng. `UnitInspector` hiển thị đầy đủ thông số thô (HP, `[min_attack, max_attack]`, Giáp, Cấp/EXP, Sĩ khí, HP công trình, Địa hình) để người chơi tự tính; khi chạm 1 lần vào mục tiêu trong tầm Đỏ, trận đánh diễn ra ngay bằng `SeededRng` (không đánh trượt ngẫu nhiên, bỏ hộp biết trước `CombatPreview`).
3. **Bản sắc quân sự Việt Nam:** Thủy triều rút lộ bãi cọc ngầm (`StakedWater`), sương mù sông nước rừng rậm che phục binh, voi chiến, hỏa thuyền và kế cắt lương (`Starvation` ở `P3`).
4. **Quyết định có đánh đổi:** Điểm di chuyển `MP`, 1 hành động chính/lượt, rụng cờ làm giảm sức đánh và hẹp trần hồi máu, phản kích nhiều lần nếu đứng lỗi vị trí, và áp lực số lượt (`<= 8` lượt cho 2 Sao) buộc cân nhắc công/thủ liên tục.
5. **Mở rộng bền vững đa nền tảng:** Custom `Resource` (`.tres`) + `TileMapLayer` (`.tscn`) + GDScript 2.0 `gl_compatibility`, giữ ổn định **60 FPS** trên Web & Android.

---

## 1.5. Chân dung Người chơi, Hành trình Cảm xúc & Nhịp độ

| Nhóm người chơi | Nhu cầu cốt lõi | Đáp ứng thiết kế v4.0 |
|---|---|---|
| **Chiến thuật phổ thông (Web & Mobile)** | Vào trận nhanh, thao tác tối đa `<= 2 chạm` mỗi lệnh, phiên chơi 10–30 phút. | 60 FPS trên Web/Android; Briefing gọn; chạm 1 lần để đánh ngay; mục tiêu & sương mù dễ đọc. |
| **Yêu lịch sử Việt Nam** | Chỉ huy danh tướng qua các trận sử thực với nguồn trích dẫn minh bạch. | Codex phân cấp `Evidence grade`, tách bạch Bạch Đằng 938/981/1288. |
| **Đam mê Wargame theo lượt** | Chiều sâu vị trí, tương khắc binh chủng, quản lý rụng cờ, bao vây & công thành. | Lưới Hex chuẩn, `ZoC`/`CoC`, `Flank`, `TrappedLevel 0..3`, công trình có độ bền tường & sương mù trinh sát. |

### Hành trình trải nghiệm mẫu trong Slice-01 (`10101` — Bạch Đằng 1288)
* **Trước trận:** Người chơi đọc Briefing, quan sát vùng sông sáng quanh `SignalDock (2, 8)`, Trại Vạn Kiếp và Bến thuyền phe ta trong sương mù chiến tranh; xem thông số `UnitInspector` để phân vai kìm chân – nhử địch – bọc hậu.
* **Trong trận:** Các đội tuần thám và kỵ/thủy binh tầm nhìn rộng mở sương mù dẫn hạm đội Đại Nguyên vào luồng cọc ngầm. Khi va chạm, đơn vị tích EXP lên cấp tăng công/thủ/HP, đồng thời phải giữ quân không bị rụng cờ sớm. Đầu **Vòng 4**, sự kiện `MapPhase_TideFall` làm lộ bãi cọc (`-35% MaxHP`, `MarchDisabled` 2 lượt, `CHAOS` 1 lượt) và tung phục binh hai bên bờ khép vây (`Flank` / `TrappedLevel`).
* **Sau trận:** Tổng kết 3 mốc Sao (Thắng / `<= 8` lượt / Tổn thất `<= 20%` HP), thống kê trong `CombatLog` và giải thích rõ nguyên nhân thắng/thua.

| Hoạt động trải nghiệm | Thời lượng mục tiêu |
|---|---:|
| Một trận Historical Scenario gọn (Slice-01: 10 lượt) | **8–15 phút** |
| Một trận chiến dịch quy mô lớn (có kinh tế P3) | **15–25 phút** |
| Thao tác người chơi trong 1 lượt trung bình | **45–90 giây** |
| Máy xử lý lượt AI (kèm hàng đợi nhịp hiển thị) | **1.5–3.0 giây** |

---

## 1.6. Anti-experience & Non-goals (Những điều tuyệt đối tránh)

* **Không có đánh trượt ngẫu nhiên vô lý (`miss`):** Mọi đòn trong tầm đánh lộ sáng đều trúng; `SeededRng` chỉ gieo lực công trong `[min_attack, max_attack]` và xét Crit.
* **Không giấu luật:** Hệ số công/thủ, sương mù, thủy triều, độ bền công trình đều hiển thị minh bạch qua `UnitInspector`, cảnh báo đầu vòng và `CombatLog`.
* **Không Pay-to-Win / Cày cuốc cưỡng ép:** Historical Scenario khóa `Preset Loadout` (`D-02`); P4+ áp dụng F2P thân thiện (`D-07`).
* **Không làm đại chiến lược vĩ mô hay RTS:** Không nội chính triều đình phức tạp, không thao tác thời gian thực, không PvP/Multiplayer ở Slice-01 và MVP (`P2–P5`).
