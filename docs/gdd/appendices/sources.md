# Phụ lục B. Danh mục Nguồn Sử liệu, Khảo cổ học & Benchmark

[← Quay lại Mục lục GDD](../00_index.md)

---

> **Quy tắc áp dụng bằng chứng:**
> * Các nguồn game tham chiếu (`[S1]–[S5]`, `[S8]–[S11]`, `[S17]`) chỉ phục vụ phân tích thiết kế, cấu trúc cơ chế (`DEC-028`) và UX tại [benchmark.md](benchmark.md); **tuyệt đối không gán `Evidence grade` lịch sử** cho nguồn game.
> * Các nguồn chính sử, chuyên khảo và khảo cổ (`[S6]–[S7]`, `[S12]–[S16]`) là cơ sở biên soạn `Dossier` và Codex tại [08_scenarios_history_narrative.md](../08_scenarios_history_narrative.md). `Evidence grade` (`A–D`) chấm theo **từng claim cụ thể**, kèm `modeling_type` tách biệt.

---

## B.1. Nhóm Nguồn Benchmark Thiết kế & Kiến trúc (`[S1]–[S5]`, `[S8]–[S11]`, `[S17]`)

| Mã Ref | Tên nguồn tham chiếu | Phạm vi sử dụng trong GDD | Ghi chú thẩm định |
| :---: |---|---|---|
| **`[S1]`** | *Great Conqueror 2: Shogun* — Tài liệu mô tả chính thức của EasyTech | Benchmark cấu trúc chiến dịch, thế lực, gộp cờ `TroopStack`, 4 bậc Sĩ khí và phân lớp 2D. | Benchmark thiết kế; không áp dụng grade lịch sử. |
| **`[S2]`** | *World Conqueror 4* — Tài liệu mô tả chính thức của EasyTech | Tham chiếu cấu trúc 4 chế độ chơi (*Scenario, Conquest, Legion, Domination*). | Benchmark thiết kế. |
| **`[S3]`** | *Panzer Corps 2* — Thông tin sản phẩm chính thức (Slitherine / Matrix Games) | Benchmark hình học lưới Hex, phân vai binh chủng, trinh sát, bao vây và bảo toàn lực lượng. | Benchmark thiết kế. |
| **`[S4]`** | *Unity of Command II* — Tài liệu thiết kế công khai (2x2 Games / Croteam) | Benchmark trực quan hóa tuyến tiếp tế và sương mù chiến tranh trên bản đồ. | Benchmark thiết kế. |
| **`[S5]`** | *Hearts of Iron IV* — Developer Diary về hậu cần (Paradox Interactive) | Tham khảo tư duy kho dự trữ và cắt tuyến lương cho kịch bản P3+. | Benchmark thiết kế. |
| **`[S8]`** | EasyTech — *Official Game Catalogue* | Danh mục đối chiếu tiến hóa dòng game wargame Á Đông (`[S1]`, `[S2]`, `[S9]`, `[S11]`, `[S17]`). | Chỉ mục đối chiếu. |
| **`[S9]`** | *European War 6: 1914* — Tài liệu mô tả chính thức của EasyTech | Benchmark nhiệm vụ theo giai đoạn, thử thách 3 sao và công trình trận đánh. | Benchmark thiết kế. |
| **`[S10]`** | *Panzer Corps 2 Official Game Manual* | Benchmark chi tiết luật `ZoC`, áp chế bao vây, rút lui và bảo toàn quân số. | Benchmark thiết kế. |
| **`[S11]`** | *European War 7: Medieval* — Tài liệu mô tả chính thức của EasyTech | Benchmark chiến tranh trung đại, kỹ năng chủ động, duyên phận (`Fetters`) và công thành. | Benchmark thiết kế. |
| **`[S17]`** | *Great Conqueror: Rome* — Tham chiếu cấu trúc cơ chế & kiến trúc kỹ thuật (`DEC-028`) | Tham chiếu cấu trúc công thức chiến đấu (`[min, max]`, `StrengthTable`, giáp bão hòa, phản kích mỗi đòn), EXP/cấp, công trình có HP, sương mù `FogDisk` và `AIArchetype` với **hằng số và bảng số liệu `Fixture` tự đặt riêng**. | Benchmark cấu trúc cơ chế (`IP-Clean`); không sao chép code, data hay asset gốc. |

---

## B.2. Nhóm Nguồn Chính sử, Chuyên khảo Quân sự & Khảo cổ học (`[S6]–[S7]`, `[S12]–[S16]`)

| Mã Ref | Nguồn sử liệu / Khảo cổ học | Phạm vi áp dụng chuẩn trong GDD & Dossier | Lưu ý phân định & Thẩm định |
| :---: |---|---|---|
| **`[S6]`** | Bảo tàng Lịch sử Quân sự Việt Nam — *“Bạch Đằng Giang: Nơi khí thiêng sông núi hội tụ”* | Khái quát địa chiến lược sông Bạch Đằng qua ba cuộc kháng chiến (938, 981, 1288). | Chấm `Evidence grade` theo từng claim cụ thể. |
| **`[S7]`** | Trung tâm Lưu trữ Quốc gia IV — *“Ngô Quyền và trận thủy chiến trên sông Bạch Đằng qua tài liệu Mộc bản triều Nguyễn”* | **Dành riêng cho trận Bạch Đằng năm 938** (Ngô Quyền phá quân Nam Hán). | **Không dùng `[S7]` suy diễn cho Bạch Đằng 1288.** |
| **`[S12]`** | Ngô Sĩ Liên & sử thần triều Lê — ***Đại Việt Sử Ký Toàn Thư*, Bản kỷ, Quyển V (Kỷ nhà Trần)** | **Trụ cột chính sử cho Slice-01 (`10101` — Bạch Đằng 1288)** và Gói Thời Trần: kế cắm cọc đợi triều rút của Trần Quốc Tuấn, trận vây bắt Ô Mã Nhi, Phàn Tiếp, Tích Lệ Cơ. | Nguồn gốc trọng yếu; chuyển thể lưới Hex `12×10` phải gắn rõ `modeling_type`. |
| **`[S13]`** | Lê Tắc (thế kỷ XIV) — ***An Nam Chí Lược*** | Tư liệu đương đại đối chiếu chéo niên biểu, danh xưng chức tước và tướng lĩnh thế kỷ XIII. | Đối chiếu phản biện chéo với `[S12]` và `[S14]`. |
| **`[S14]`** | Tống Liêm (chủ biên, triều Minh) — ***Nguyên Sử* (*Yuanshi*), Quyển 209 & Liệt truyện Ô Mã Nhi / Phàn Tiếp** | Chính sử phương Bắc xác thực lộ trình rút thủy quân **Đại Nguyên** do thiếu lương (sau trận Vân Đồn) và tổn thất trên sông Bạch Đằng 1288. | Đối chiếu chéo mạnh với `[S12]` cho `Evidence grade A/B`. |
| **`[S15]`** | GS. Hà Văn Tấn & PGS. Phạm Thị Tâm — ***Cuộc kháng chiến chống xâm lược Nguyên Mông thế kỷ XIII*** | Chuyên khảo quân sự phục dựng thế trận thủy–bộ nhà Trần, trận Vân Đồn, quy luật nhật triều Bạch Đằng và nghệ thuật hợp vây 1288. | Tài liệu học thuật nòng cốt cho Codex & 3 hồi. |
| **`[S16]`** | Viện Khảo cổ học VN, Bảo tàng Quảng Ninh & Hải Phòng — ***Báo cáo khai quật bãi cọc Yên Giang, Đồng Vạn Muối, Đồng Má Ngựa (Quảng Yên) & Cao Quỳ, Đầm Thượng (Thủy Nguyên)*** | Bằng chứng khảo cổ nhận diện bãi cọc gỗ đóng theo dải khóa lạch triều, cơ sở mô hình hóa `StakedWater` và các mũi phục kích. | Chuyển thể sang sa bàn `12×10` mang nhãn `abstraction / fixture`. |
