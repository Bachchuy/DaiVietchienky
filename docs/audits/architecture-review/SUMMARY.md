# Đại Việt Chiến Kỳ · Báo cáo kiến trúc và chuyển đổi tài nguyên

**Đã chốt Architecture Audit ở mốc dev B5c `1761305` ngày 20/12/2026.** Bộ kiểm dev đạt 120/120. [V7 vẫn chặn phát hành](VERIFICATION_PLAN.md#b6) và phải kiểm lại khi thay asset và trước khi phát hành.

Năm bảng trình diễn còn dùng 119 tài nguyên placeholder tính cả phụ thuộc. Hai preset chưa loại 72 tài nguyên placeholder khác và 62 tài nguyên kế thừa hoặc thử nghiệm ở `assets_clean/`. Chưa có bộ thay thế được duyệt đầy đủ. Chưa xuất hoặc nghiệm thu gói Web và Android.

## Bằng chứng ban đầu ở G0

| Phép thử | Kết quả | Ý nghĩa |
|---|---|---|
| Bản hiện tại đủ gói | 100/100 test, 21 suite gồm asset | Giữ mốc này để chống hồi quy. |
| Bản sao đủ gói, hai tiến trình | 425/425 file văn bản nạp được, 7/7 màn khớp trạng thái, terrain và lưu/nạp | Có mốc so sánh độc lập với hình. |
| Hai bản sao thiếu gói hoặc thiếu riêng frame 40101 | Mỗi bản 0/5 test dữ liệu, bản đủ 5/5 | Không thể xử lý chỉ bằng nhánh dự phòng ở view. |
| Stress | 2/2 lõi và 1/1 chiến dịch khi chạy riêng | Lệnh chung timeout 320 giây. Replay dài bỏ qua RNG AI khi so. |
| Cổng phát hành | Dev đạt, strict chặn 79 lượt tham chiếu và hai preset thiếu điều kiện loại trừ | Không phát hành, không suy từ tên assets_clean rằng đã đủ quyền. |

## Phạm vi đã duyệt

Chọn [phương án B](TARGET_ARCHITECTURE.md) và mở lần lượt các lô **B0–B4** theo [phiếu D1–D4](DECISION_REGISTER.md). B0 bảo vệ đối chứng. B1 thử đúng loại quân **40101**, cả hình, âm, inspector và tuyển quân. Khi đủ gói phải khớp bản hiện tại. Khi cố ý thiếu riêng frame này, luật và scene vẫn phải nạp được, đồng thời phép kiểm gói phải nêu đúng lỗi. Thí điểm đã được duyệt trước khi mở B2.

Giữ bốn tầng, luật, ID, save, tài nguyên vật lý, UID và luồng đánh một chạm. Các cơ chế đang có như UiIcons, BattleSession và strategic token được tận dụng theo đúng trách nhiệm. Chưa có lý do để thiết kế lại toàn bộ kiến trúc hoặc chọn công nghệ animation cuối cùng.

Không sử dụng `build_seed_data_tres.gd` để dựng lại dữ liệu. Công cụ hiện chỉ định nghĩa 6 tướng và 1 màn trong khi registry có 11 tướng và 7 màn. Không đưa gói local vào Git, không tạo hoặc thay hình.

## Tài liệu theo cổng

| Trạng thái | Nội dung và bằng chứng |
|---|---|
| G0 · Đã đo, có giới hạn | [Baseline](BASELINE.md) ghi Git, kiểm kê, hash, log tóm tắt và thử lỗi. Bản đủ chạy được, khả năng tái lập từ Git chưa đạt. |
| G1 · Đã đối chiếu trong phạm vi | [Kiến trúc và dependency](ARCHITECTURE_AUDIT.md), [tài liệu và chênh lệch](DOCUMENTATION_AUDIT.md). Không rà nội dung các phần bị AGENTS loại trừ. |
| G2 · Đã duyệt B | [So sánh A/B/C, công nghệ và nguồn khảo cứu](TARGET_ARCHITECTURE.md), [lô chuyển đổi, 67 binding, vòng đời và rollback](MIGRATION_PLAN.md), [phép kiểm](VERIFICATION_PLAN.md), [quyết định và rủi ro](DECISION_REGISTER.md). |
| B0 · Đã kiểm tra | Bản đủ 102/102. Hai bản thiếu đều 0/5 như G0. Xem [kết quả từng lô](VERIFICATION_PLAN.md). |
| B1 · Đã duyệt | Đủ gói 104/104. Thiếu riêng frame hoặc atlas con đều 5/5 test dữ liệu, 7/9 test placeholder. Bản chỉ có file Git vẫn 0/5. Strict chặn 77 lượt và hai preset. [Kết quả và giới hạn](VERIFICATION_PLAN.md). |

Nhánh `feature/p6-architecture-audit`. Chưa kiểm chứng mỹ thuật, hiệu năng thiết bị và gói phát hành.

## B2 đã kiểm chứng

Cả 12 loại quân dùng UnitVisuals, chuyển 33 liên kết còn lại. Thuyền vận chuyển và thư viện animation chung nằm trong cấu hình trình diễn. Bộ đầy đủ 104/104, 7 màn và save khớp B1.

## B3 · Chân dung

Đã chuyển 11 tướng và 7 mục Codex sang [portraits.tres](../../../game/visuals/portraits.tres). Hai bảng dùng ID riêng, đường dẫn ảnh tùy chọn. Khi rà B2–B3, đã bỏ tra lại trường trống của lính và sửa briefing để thay hoặc xóa ảnh lúc đổi người nói. Bản đủ đạt 107/107 sau sửa.

## B4 · Công trình và chiến thuật

Đã đối chiếu và chuyển 11 biểu tượng công trình, thẻ và âm chiến thuật `10001` sang [ContentIcons](../../../game/visuals/content_icons.tres) và [BattleAudioManager](../../../game/battle/effects/battle_audio_manager.gd). 42 Def giữ nguyên dữ liệu ngoài 67 liên kết media đã tách. Không có placeholder vẫn đạt 18/18 kiểm tra dữ liệu, kinh tế, lệnh, save và controller.

Ở mốc B4, khi tệp mô tả ảnh trại còn mà thiếu tấm atlas, bản đồ báo lỗi nạp. Ca này là cơ sở mở B5a.

## B5a · Hình bản đồ

[MapVisuals](../../../game/battle/map/map_visuals.tres) lưu 6 mẫu công trình và 16 nhóm trang trí. Đổi từng liên kết bằng cấu hình, giữ nguyên thuật toán vẽ, luật, RNG và thẻ nội dung. Khi mất hai atlas, bản đồ thử vẫn có dấu vị trí và tên của 4 công trình, bỏ qua vật thể thiếu ảnh và bộ kiểm gói tiếp tục từ chối. Không đổi tệp asset nào.

Trên Windows 1280 × 720, p95 sau làm nóng từ 4,92 lên 5,06 ms. Khung đầu vẫn chậm ở cả hai bản. Chưa kiểm hiệu năng Web/Android. Strict tiếp tục chặn phát hành vì gói tạm và hai preset. Xem [số đo, ca âm tính và giới hạn](VERIFICATION_PLAN.md).

## B5b · Xem trước địa hình

[TerrainCatalog](../../../ui/battle_hud/terrain_catalog.tres) dùng chung cho thẻ và bảng chi tiết. Mỗi ID chọn ảnh riêng hoặc một vùng atlas. Giữ nguyên luật trong Sim, TileSet bản đồ và tệp vật lý. Thử thay một ảnh bằng vùng 64 × 64 rồi khôi phục thành công. Ca sai vùng cắt và thiếu tấm ảnh bị kiểm tra gói từ chối.

Đã chuyển thời điểm đọc danh mục sang lúc khởi tạo thẻ sau khi đo độ trễ lần chạm đầu. Khi có thẻ trên màn hình, p95 sau làm nóng từ 6,54 lên 6,79 ms trên cùng máy. Số này dùng B5a đo lại với thẻ đang mở.

## B5c · Âm theo sự kiện

Đổi một âm qua [AudioCues](../../../game/audio/audio_cues.tres) rồi nạp lại bản thử. Đã thay riêng `capture`, `cast_skill` và `click`, kể cả khi nhiều sự kiện cùng dùng một tệp. Sau phục hồi, đường dẫn, UID, ba nhóm ngẫu nhiên và mẫu âm giải mã của 24 tệp khớp B5b. Khi thiếu một âm UI và một clip tiếng kiếm, trò chơi bỏ qua âm bị ảnh hưởng, bộ kiểm gói vẫn phát hiện cả hai.

Giữ nguyên dữ liệu và tệp vật lý. Kiểm tra phát hành còn chặn 159 lượt tham chiếu placeholder và hai preset. Chưa kiểm chứng nghe qua thiết bị thật, Web, Android hay bản xuất.
