# Phụ lục C. Ma trận Đối chiếu Benchmark & Checklist Định lượng UX

[← Quay lại Mục lục GDD](../00_index.md)

---

## C.1. Bảng Đối chiếu 8 Game Benchmark (`Feature Reference Matrix`)

Các tựa game dưới đây cung cấp tham chiếu về cấu trúc cơ chế, ngôn ngữ không gian và trải nghiệm người chơi (kèm quy định ranh giới IP tại [13_asset_pipeline_ip.md](../13_asset_pipeline_ip.md) và nguồn tại [sources.md](sources.md)):

| Game Benchmark | Bài học đáng nghiên cứu | Ứng dụng trong Đại Việt Chiến Kỳ v4.0 | Tuyệt đối không sao chép |
|---|---|---|---|
| **Great Conqueror: Rome** `[S17]` | Cấu trúc công thức `[min, max]`, `StrengthTable (1..300%)`, rụng cờ, giáp bão hòa, phản kích mỗi đòn, `MoraleTable`, EXP/cấp, công trình có HP che chắn đồn trú, sương mù `FogDisk`, `AIArchetype` & hàng đợi theo nhịp. | Áp dụng cấu trúc cơ chế & dạng công thức toán học để chiều sâu chiến thuật chặt chẽ và quen thuộc với fan wargame Á Đông, dùng **bộ hằng số & số liệu `Fixture` tự đặt riêng**. | Mã nguồn, đường dẫn, tên hàm nội bộ, bảng số liệu/JSON rút từ APK thương mại, bối cảnh La Mã và asset gốc. |
| **Great Conqueror 2: Shogun** `[S1]` | Tổ chức chương chiến dịch, thế lực, gộp cờ `TroopStack`, 4 bậc Sĩ khí và kiến trúc phân lớp 2D. | Khung vận hành trận đánh, nhịp gộp cờ `1x–3x` và trình bày chiến dịch Á Đông. | Tên gọi, mỹ thuật, UI, dữ liệu JSON thương mại và bối cảnh Nhật Bản. |
| **European War 7: Medieval** `[S11]` | Chiến tranh trung đại, kỹ năng chủ động danh tướng, duyên phận (`Fetters`) và công thành phong kiến. | Khắc họa vai trò danh tướng chỉ huy, liên kết lịch sử và nhịp công thành. | Khóa cứng danh tướng lịch sử sau paywall nạp tiền (`D-07`) hoặc lấy trang bị đè chiến thuật. |
| **European War 6: 1914** `[S9]` | Cấu trúc chương hồi, thử thách 3 sao và công trình kinh tế trong trận. | Mục tiêu phụ có hạn lượt (2 Sao `<= 8` lượt) và cơ sở hậu cần P3. | Vòng lặp cày cuốc lặp lại hoặc ép nâng cấp ngoại trận để qua ải lịch sử. |
| **Panzer Corps 2** `[S3]`, `[S10]` | Hình học Hex, phân vai khắc chế, `ZoC`, bao vây và giá trị bảo toàn quân lực. | Kỷ luật vị trí, `TrappedLevel` và tiêu chí 3 Sao tổn thất `<= 20%`. | Biên chế sư đoàn Thế chiến II, mật độ thông số phức tạp. |
| **Unity of Command II** `[S4]` | Chuyển hóa tuyến hậu cần, trinh sát và sương mù thành bài toán không gian dễ đọc. | Thể hiện nguy cơ đứt lương (`Starvation` P3) và tầm nhìn trực quan trên bản đồ. | Mô phỏng mạng lưới vận tải chiến dịch quá nặng cho nhịp 10–25 phút. |
| **Hearts of Iron IV** `[S5]` | Nguồn phát sinh hậu cần, kho dự trữ và điểm nghẽn chiến lược. | Tư duy cắt kho/thuyền lương (Vân Đồn, *Vườn không nhà trống* ở P3+). | Hệ thống công nghiệp quốc phòng và nội chính vĩ mô. |
| **World Conqueror 4** `[S2]` | Hệ sinh thái 4 chế độ chơi (*Scenario, Conquest, Legion, Domination*). | Khung mở rộng vòng đời sản phẩm hậu MVP trên cùng bộ luật cốt lõi. | Bối cảnh hiện đại thế kỷ XX và mô hình thương mại cũ. |

---

## C.2. Checklist Đo lường Định lượng UX, Chiến thuật & Hiệu năng

Áp dụng cho kiểm định từ `M1` / Gate `P2` (Slice-01) tới Gate `P5` (Release MVP) trên Web (`gl_compatibility` / Wasm) và Android tầm trung:

| Hạng mục đo lường | Chỉ số mục tiêu (`Target Metric`) | Phương pháp kiểm chứng |
|---|---|---|
| **1. Chi phí thao tác** | **Đánh ngay 1 chạm** vào địch trong tầm Đỏ sau khi chọn quân (`DEC-026`, bỏ xác nhận 2 bước). | Đếm chạm trên chuột & màn hình cảm ứng; kiểm tra qua `assert_button_reachable()`. |
| **2. Độ rõ `UnitInspector`** | Hiển thị 100% thông số thô (`HP / số cờ`, `[eff_min_atk–eff_max_atk]`, Giáp `D`, Cấp/EXP, Sĩ khí, HP công trình) mà **không dự báo sát thương**. | Kiểm tra scene `unit_inspector.tscn` & playtest xem người chơi có tự tính được thế đánh. |
| **3. Hiệu năng khung hình** | Duy trì **`>= 60 FPS`** (`<= 16.67 ms/frame`), tự chuyển `StrategicTokenLayer` khi `zoom < 0.65`. | Profiler Godot 4.7 trên Web và Android với 20–50 đơn vị hoạt động. |
| **4. Tốc độ lượt AI** | Toàn bộ lượt AI hoàn tất trong **`1.5 – 3.0 giây`** (tính toán `< 1.5s`, phát hàng đợi `0.22s`/`0.12s`, có `fast_ai`). | Log headless simulation `--stress` và đo thực tế Slice-01. |
| **5. Tỷ lệ bản đồ (Map-First)** | Sa bàn chiếm **`>= 80%`** màn hình ở trạng thái bình thường; đọc rõ Sương mù 3 cấp, công trình hư hại và `StakedWater`. | Kiểm tra layout `16:9` (Web/PC) và `19.5:9`–`20:9` (Android). |
| **6. Thấu hiểu luật (`[D-17]`)** | **`>= 4/5` (80%)** người chơi ngoài dev tự nêu đúng điều kiện thắng/thua và giải thích được kết quả trận. | Biên bản playtest độc lập tại Gate `P2`. |

---

## C.3. Bộ Câu hỏi Sàng lọc Tính năng Mới (`Feature Admission Gate`)

Mọi đề xuất cơ chế mới phải trả lời thuyết phục 4 câu hỏi sau trước khi vào backlog:
1. **Quyết định:** Tạo ra sự đánh đổi chiến thuật mới nào trong lượt đi?
2. **Bản sắc:** Làm nổi bật đặc trưng quân sự / địa hình Việt Nam ở thời kỳ nào?
3. **Độ rõ UX:** Người chơi nhận biết nó trên bản đồ (`TileMapLayer` / `UnitView`) và `UnitInspector` ra sao?
4. **Kiểm chứng:** Có thể kiểm thử tự động bằng headless test và đánh giá qua playtest trong 15 phút không?
