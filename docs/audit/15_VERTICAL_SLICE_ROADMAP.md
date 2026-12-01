# 15 — LỘ TRÌNH VERTICAL SLICE CHUẨN (VERTICAL SLICE ROADMAP)

---

## 1. Nguyên tắc Khóa Phạm vi (Scope Gate)

- **Cấm mở rộng nội dung** sang Chương II (1285), Chương III (1288), chế độ *Conquest/Legion/Domination* hay thêm hàng chục binh chủng mới cho tới khi **Vertical Slice 01 đạt 100% tiêu chí nghiệm thu** bên dưới.
- Sử dụng ngay nền tảng **Trận `10101` Bình Lệ Nguyên 1258** (`16×12`, sông Cà Lồ, đã có dữ liệu kịch bản và cân bằng bước đầu) làm Vertical Slice duy nhất để đóng vòng trọn vẹn toàn bộ pipeline: **Code → Data → Art Đại Việt → Animation → Audio → UI/UX → Testing → Web/Android Export**.

---

## 2. Phạm vi Đề xuất cho Vertical Slice `10101` Hoàn chỉnh

| Thành phần | Phạm vi khóa chặt cho Vertical Slice |
|---|---|
| **Bản đồ & Địa hình** | Sa bàn `16×12` Bình Lệ Nguyên với sông Cà Lồ (hiện sông vector + `water_flow` tọa độ world), rừng Đông phục kích, đồi, đồng bằng, cầu/bến và Đồn Bình Lệ / Trại Phù Lỗ / Tiền đồn Mông Cổ. |
| **Hai phe** | Phe 1: **Đại Việt** (Trần Thái Tông, Lê Phụ Trần) vs Phe 2: **Quân Mông Cổ** (Ngột Lương Hợp Thai và cánh quân tiên phong). |
| **Tập hợp Unit giới hạn (5–6 loại)** | Bộ binh Trường giáo, Cung nỏ, Kỵ binh trinh sát, Tượng binh, Thuyền chiến nhẹ / Thuyền vận tải, Công thành nhẹ (chỉ những unit thực sự xuất hiện trên sa bàn `10101`). |
| **Tướng lĩnh & Kỹ năng thật** | `3` tướng xuất hiện trực tiếp trong màn (`Trần Thái Tông`, `Lê Phụ Trần`, `Ngột Lương Hợp Thai`), mỗi tướng có **1 kỹ năng chủ động khác nhau rõ rệt** thay cho stub `+1` sĩ khí hiện tại. |
| **Kinh tế tinh gọn** | Giữ Chiêu mộ + `+1 ĐỘI` tại Đồn/Trại (`enable_economy` tinh gọn). **Tạm ẩn** 5 phân khu × 10 công trình phụ, `Mana` và `Tech` trong trận ngắn `10` vòng để giữ nhịp chiến thuật sắc nét. |
| **Luật lõi đầy đủ** | Movement + `ZoC`/`CoC` + vượt sông 2 lượt + `FogDisk` + `Flank`/`Trapped` + `Morale` + `Stack Shrink` + Phản kích + Phục binh Vòng 4 + 2 nhánh thắng / 4 điều kiện thua / 3 sao + Save/Load + Undo. |
| **Mỹ thuật & Âm thanh Đại Việt** | **0% asset *GC Rome*** — 5–6 unit Đại Việt/Mông Cổ + 3 chân dung + bộ công trình + 1 bộ UI 9-slice + SFX/BGM nhẹ (`.ogg`, `~1–2 MB`) đồng nhất phong cách vẽ tay lịch sử theo `art_style_guide.md`. |
| **UI/UX & Input** | Main Menu → Campaign (rõ trạng thái 1 màn chơi được) → Briefing → Battle (`UnitInspector` đầy đủ địa hình/% sĩ khí/lội sông, `CombatLog` gọn, tiếng Việt hóa `ResultModal`, `acted_dim` bật lại) → Touch pan & pinch-zoom đầy đủ. |

---

## 3. Tiêu chí Nghiệm thu Vertical Slice

### 3.1. Tiêu chí Định lượng (Quantitative Exit Criteria)
1. **IP & Asset Purity:** `AssetIpAuditor --strict-release` đạt **`0` tệp** tham chiếu `assets_placeholder/` hoặc `hexcrown/`; `0` lỗi hoa/thường đường dẫn `res://`.
2. **Resource & Test Coverage:**
   - `audit_resource_scan`: `0` lỗi load, `0` lỗi UID.
   - `run_tests.gd`: **100% suite trong `AGENTS.md` chạy `EXIT=0`** (0 suite hỏng alias), fast suite `< 5s` (hoặc tách rõ lớp UI smoke), bao phủ đầy đủ `GPL-01`, `GPL-02`, `ARC-02`, `ARC-03`, `UIX-03`.
3. **Runtime Stability:** Chơi liên tục từ Round 1 tới kết thúc (cả nhánh Thắng và nhánh Thua) + Save/Load giữa trận cho `0` lỗi script trong log, `0` trường hợp kẹt lượt hay mismatch fingerprint.
4. **Hiệu năng đo trên Thiết bị mục tiêu:**
   - **Desktop (`gl_compatibility`):** `>= 60 FPS`, **Texture Memory `< 120 MB`** (giảm từ `350.49 MB`), AI turn `fast_ai` `< 50 ms`.
   - **Web (HTML5/WebGL2 trên Chrome Desktop/Mobile):** Tải ban đầu `< 15 MB` (nén BGM & atlas), khởi chạy được không cần COOP/COEP nếu không dùng threads, `>= 60 FPS` (hoặc `>= 30–60 FPS` ổn định trên mobile browser).
   - **Android (APK/AAB ký chuẩn trên thiết bị thật hoặc thiết bị tham chiếu):** `>= 60 FPS`, chạm/pan/pinch mượt, nút tương tác `>= 44×44 dp`.

### 3.2. Tiêu chí Định tính (Qualitative Exit Criteria)
1. **Tính nhất quán thị giác:** Nhìn vào màn hình trận đánh thấy **1 ngôn ngữ hội họa thống nhất** mang rõ sắc thái Đại Việt thời Trần (không còn cảm giác ghép ảnh La Mã + chân dung AI + ô màu phẳng).
2. **Độ rõ ràng UX (`Playtest`):** Người chơi mới không đọc GDD có thể:
   - Phân biệt ngay quân đã đi / còn lượt, địa hình rừng/đồi/đầm/sông, và tầm di chuyển/tấn công.
   - Hiểu được nguyên nhân thắng/thua (không có chuỗi code thô) và nguyên nhân sát thương/sĩ khí thay đổi qua `UnitInspector` + `CombatLog`.
3. **Cảm giác chiến thuật:** Trận `10101` tạo được cao trào thực sự giữa việc giữ bờ Nam Sông Cà Lồ, kìm kỵ binh xuống nước và đón cú thọc sườn Vòng 4 của Lê Phụ Trần.
