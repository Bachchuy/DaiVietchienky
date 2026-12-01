# 04 — KIỂM TOÁN GAME DESIGN & SẢN PHẨM (GAME DESIGN & PRODUCT AUDIT)

Đánh giá dưới góc độ Game Designer và người chơi thực tế, tách biệt rõ 4 lớp: **Ý tưởng → Tài liệu (GDD) → Implementation (Code/Scene/Data) → Trải nghiệm thực tế**.

---

## Phân tích 4 lớp tổng thể

- **Ý tưởng:** Một game chiến thuật theo lượt lục giác lấy bối cảnh lịch sử Việt Nam (trọng tâm thời Trần), kết hợp cảm giác tiếp cận nhanh kiểu EasyTech (*Great Conqueror: Rome*) với chiều sâu chiến thuật địa hình sông nước (thủy triều, bãi cọc, phục binh) và đồ họa 2D vẽ tay lịch sử độc lập.
- **Tài liệu (GDD v4.0):** Đóng khung khá bài bản (18 module) theo cấu trúc cơ chế tham khảo *GC Rome* kèm bảng số liệu riêng (`DEC-028`), nhưng còn ôm 4 chế độ chơi (*Campaign*, *Conquest*, *Legion*, *Domination*) và 3 Chương 13 màn Thời Trần (`DEC-031`), đồng thời chưa đồng bộ sau chuyển hướng `10101` Bình Lệ Nguyên (`DOC-01`).
- **Implementation (`v0.2.0-slice01`):** Lõi chiến thuật `sim/` (Hex, ZoC, Sĩ khí 4 bậc, Stack Shrink, FogDisk, Thủy-bộ, Kinh tế 5 phân khu) đã dựng rất chặt và có thể chơi trọn 1 màn `10101` Bình Lệ Nguyên; nhưng kỹ năng tướng còn là stub, `Tactic`/`Tech`/`Campaign progression` chưa có, và 100% sprite quân/thành/thuyền/UI (trừ 2 chân dung + 1 nền map) vẫn là placeholder La Mã.
- **Trải nghiệm thực tế:** Nhịp chạm 1 lần để đánh + hiệu ứng rung/text khá gọn, AI biết chủ động vượt sông đánh gục người chơi nếu đứng yên. Tuy nhiên người chơi mới gặp rào cản lớn: không biết luật ẩn vì `UnitInspector` mặc định giấu và thiếu thông số địa hình/khắc chế/lội sông, kết thúc trận hiện chuỗi code thô `"general_defeated"`, và cảm quan thị giác vẫn giống bản mod La Mã nói tiếng Việt.

---

## Trả lời 12 câu hỏi bắt buộc (Phase 3)

### 1. Game này thực sự thuộc thể loại nào?
- **GDD:** *Historical Turn-Based Hex Wargame* (lai giữa EasyTech và wargame PC như *Panzer Corps 2* / *Unity of Command II*).
- **Implementation / Trải nghiệm:** Thực chất là **EasyTech-style Tactical Hex Wargame pha City-Builder mini ngay trong trận** (nâng thành Lv1–4, xây 5 phân khu × 2 công trình phụ, chiêu mộ/`+1 ĐỘI` tại Đồn/Trại). Các lớp Grand Strategy (*Conquest*, ngoại giao) chưa tồn tại trong code.

### 2. Core Gameplay Loop hiện tại là gì?
- **GDD:** Chọn chế độ → Briefing & bố trí đội hình/gắn tướng → Vòng lặp 7 pha trên sa bàn (Quan sát → Di chuyển/Đánh → Kỹ năng/Mưu lược → Xây thành) → Tổng kết & mở khóa màn tiếp theo.
- **Thực tế (`v0.2.0-slice01`):** `MainMenu` → `Campaign` (duy nhất màn `10101` mở, các màn/chương khác và `Sử sách` bị khóa) → `StageBriefing` (thoại tĩnh + mũi tên chỉ hướng, **không có bước bố trí quân/tướng**) → `Battle` (chơi trọn màn `10101` 10 vòng có Fog, phục binh Vòng 4, xây thành) → `ResultModal` (chỉ có Chơi lại / Về Menu, chưa lưu sao chiến dịch).

### 3. Người chơi đưa ra những quyết định có ý nghĩa nào?
- **Có quyết định chiến thuật thực chất ở lõi di chuyển & vị trí:** Giữ bến/cầu sông (`ZoC`/`CoC` kìm kỵ binh địch, ép đối phương xuống nước chịu `is_embarked`: `-50%` công và nhận `×1.35` sát thương từ chiến thuyền), tạo thế `Flank 120°/180°` và bao vây `TrappedLevel 0..3` để bẻ gãy sĩ khí, bảo toàn ngưỡng cờ (`StrengthTable`), cân nhắc tiến vào sương mù `FogDisk` (lộ địch sẽ khóa `1-Step Undo`).
- **Quyết định bị suy giảm ở phần mở rộng:** Kỹ năng tướng chưa khác biệt (`CastSkillCommand` mọi tướng đều chỉ `+1` sĩ khí), `ApplyTactic` (`Mana`) & `UnlockBattleTech` (`Tech`) chưa có để tiêu tài nguyên, và lượng `Coin 450 / Food 2400` ban đầu ở `10101` quá dư so với 10 vòng nên áp lực lương thực (`Starvation`) mờ nhạt.

### 4. Điều gì khiến game hấp dẫn?
- Điểm hấp dẫn nhất nằm ở **mô phỏng chiến thuật sâu nhưng nhịp độ nhanh**: hệ thống rụng cờ phi tuyến kết hợp dây chuyền suy sụp sĩ khí (nhất là mất chủ tướng `Decapitation Shock`), bất đối xứng thủy-bộ qua sông, đòn phục binh kịch bản có điểm nhấn (Vòng 4 Lê Phụ Trần), cùng tương tác đánh ngay 1 chạm có `Hit-Stop`, `Trauma` và nút `⚡ NHANH` (`fast_ai`).

### 5. Game có bản sắc riêng hay chỉ là sự tập hợp cơ chế từ những game khác?
- **Đánh giá thẳng thắn: Hiện tại thiên về lắp ghép cơ chế EasyTech nhiều hơn bản sắc riêng.** Khung 5 phân khu × 10 công trình phụ, `StrengthTable`, `MoraleTable`, giáp bão hòa, `1-Step Undo`, 5 cờ tướng và UI 9-slice đều mang dấu ấn *GC Rome* rõ rệt. Về nghe-nhìn, phần lớn đồ họa và âm thanh vẫn là *GC Rome* ghép với 2 chân dung AI-generated. Điểm bản sắc Việt hiện tại mới nằm ở cốt truyện `10101`, lời thoại, đơn vị Tượng binh (`devoid_zoc`), còn "vũ khí bản sắc" lớn nhất (thủy triều rút & bãi cọc Bạch Đằng) lại chưa xuất hiện trong bản chơi được.

### 6. Có sự mâu thuẫn giữa tactical strategy, grand strategy và 4X không?
- **Có mâu thuẫn trực tiếp về nhịp độ.** GDD `01_overview_vision.md` khẳng định không làm đại chiến lược vĩ mô, nhưng `02_core_loop_modes.md` vẫn giữ chế độ *Conquest* tới `240×480` hex có ngoại giao. Ngay trong trận `10101` dài vỏn vẹn `10` vòng (`2★ <= 8 vòng`), việc nhồi hệ thống xây thành **5 phân khu × 3 cấp + 10 công trình phụ** (mỗi công trình tốn `80–90 Coin + Tech` và mất `6–10` lượt mới hoàn vốn) xung đột với nhịp đánh nhanh chiến thuật — chính GDD `01`/`14` từng yêu cầu tắt kinh tế ở Slice-01 (`enable_economy = false`).

### 7. Những cơ chế nào đang được thêm vào nhưng không đóng góp cho trải nghiệm chính?
1. **5 phân khu × 10 công trình phụ** trong màn chiến thuật ngắn 10 vòng (gây quá tải UI và chậm nhịp trận).
2. **`Mana` và `Tech` dang dở:** `Temple` sinh `Mana` nhưng chưa có `ApplyTactic`; `Mine`/`Academy` sinh `Tech` nhưng chưa có cây công nghệ `UnlockBattleTech`.
3. **Nút `Sử sách` (Codex) & bản đồ `WorldMapDef 171×247`:** `ArchiveButton` bị `disabled`, còn bản đồ lớn mới dùng cắt base terrain thô cho 1 màn duy nhất.

### 8. Game có quá phức tạp so với năng lực của đội ngũ không?
- **Có — đang over-scoped rõ rệt.** Lộ trình đặt ra 4 chế độ chơi, 13 màn Thời Trần + nhiều thời đại khác, tự sản xuất hàng loạt Cutout Rig Đại Việt (`P5-T1`), ma trận 6×5 + 20 mốc `StrengthTable` + 5 phân khu + export Web/Android 60 FPS + kiểm định IP 100%. Lịch sử phát triển đã phải tái cấu trúc qua nhiều đời (`v3.5 → R1–R5 → P0–P6`), đổi mục tiêu Slice-01 (`DEC-031`), và kéo sớm kinh tế Pha 5 vào Pha 4 (`P4-T3`).

### 9. MVP tối thiểu nhưng đủ hấp dẫn nên bao gồm những gì?
- **1 Mini-Campaign 3 màn liên hoàn đỉnh cao (ví dụ cụm Chương I 1258 hoặc cụm Bạch Đằng 1288)** với:
  - Luật chiến thuật lõi sạch (`Hex`, `ZoC`, `Sĩ khí`, `Stack Shrink`, `FogDisk`, vượt sông).
  - **1 cơ chế lịch sử độc bản thật sự chơi được** (thủy triều & bãi cọc Bạch Đằng hoặc hỏa công/phục kích rừng).
  - Mỗi danh tướng có **1 kỹ năng chủ động khác nhau thật sự** (không phải stub `+1` sĩ khí).
  - Chiêu mộ/`+1 ĐỘI` tinh gọn (bỏ 5 phân khu phức tạp trong trận ngắn).
  - Bộ asset Đại Việt Mẫu B đồng bộ tối thiểu cho đúng 5–6 loại quân + 4–5 tướng + 1 bộ UI sạch bản quyền.

### 10. Nếu bỏ một nửa số tính năng, game có trở nên tốt hơn không?
- **Chắc chắn có.** Cắt bỏ tạm thời: (1) 5 phân khu & 10 công trình phụ, (2) 3 chế độ Conquest/Legion/Domination trên giấy, (3) `Tech`/`Mana` cho tới khi có hệ thống tiêu thụ hoàn chỉnh, (4) mục tiêu 13 màn. Việc tinh gọn này giải phóng nguồn lực để sửa UX dạy luật, làm khác biệt kỹ năng tướng và thay sạch asset placeholder La Mã.

### 11. Người chơi có thể hiểu luật chơi mà không cần đọc tài liệu bên ngoài không?
- **KHÔNG — đây là lỗ hổng UX nghiêm trọng nhất (`UIX-02`).**
- Kiểm chứng riêng chính sách **`DEC-026` (bỏ `CombatPreviewBox` & `AimingTarget`, thay bằng `UnitInspector` + đánh ngay 1 chạm)**:
  - *Thiết kế:* Hứa minh bạch toàn bộ thông số để người chơi tự tính toán mà không cần hộp dự báo sát thương.
  - *Implementation & Trải nghiệm thực tế ([07_unit_inspector.png](evidence/screens/07_unit_inspector.png), [11_after_turns.png](evidence/screens/11_after_turns.png)):*
    1. `UnitInspector` mặc định **ẩn**, chỉ mở khi chọn ô rồi bấm `[!]`; không hiện tóm tắt nhanh khi chạm vào địa hình trống hay kẻ địch ngoài tầm.
    2. `UnitInspector` **thiếu hàng loạt luật cốt lõi ảnh hưởng trực tiếp tới sát thương**: loại địa hình ô đang đứng & `%` giảm/phạt sát thương, thưởng `fond_terrain`, trạng thái `is_embarked` (giảm 50% công, chịu ×1.35 từ chiến thuyền), `%` tác động của Sĩ khí (chỉ ghi chữ `"Ổn định"`), ma trận khắc chế 6×5, và `devoid_zoc`/kỹ năng tướng.
    3. Không có `CombatLog`, không có `TutorialOverlay`, `Sử sách` bị khóa, và màn kết thúc hiện chuỗi code thô `"Kết quả: general_defeated"`. Người chơi bình thường sẽ thấy sát thương nhảy khó hiểu, mất `Undo` bất ngờ khi lộ địch trong sương mù, và không biết tại sao đơn vị tụt sĩ khí.

### 12. Đâu là điểm khác biệt có ý nghĩa của bối cảnh lịch sử Việt Nam đối với gameplay?
- **Đã có nền tảng tốt ở ý tưởng và màn `10101`:** Bến sông Cà Lồ ép kỵ binh Mông Cổ xuống nước thành mục tiêu dễ đánh chìm, Tượng binh có `devoid_zoc` phá khóa trận hình, và phục binh rừng Đông Vòng 4 của Lê Phụ Trần mang đúng tinh thần chiến thuật Đại Việt.
- **Khoảng trống hiện tại:** Cơ chế mang tính biểu tượng cao nhất là **thủy triều lên xuống & bãi cọc ngầm** (`StakedWater`) hiện mới có enum/ô đất thử nghiệm (và phạt `-15%` đang bị lỗi clamp `GPL-01`), chưa có màn chơi nào vận hành cơ chế thủy triều đổi địa hình theo vòng (từng định làm ở Bạch Đằng 1288 trước khi dời sang `P6-T1`). Khi lính và thuyền vẫn mang hình ảnh La Mã, bối cảnh lịch sử Việt Nam chưa chuyển hóa trọn vẹn thành trải nghiệm người chơi.
