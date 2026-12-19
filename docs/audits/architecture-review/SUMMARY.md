# Đại Việt Chiến Kỳ · Báo cáo kiến trúc và thí điểm 40101

**B và D1–D4 đã duyệt cho B0–B1** · 18/12/2026 · G0 tại `09e3fc5` · Godot 4.7.2

**Sau B1, thiếu riêng frame lính giáo vẫn nạp được registry và vào trận.** Bản dev dùng token cho quân đang được phép thấy. Bộ kiểm tra gói vẫn báo thiếu, đúng như yêu cầu. Trên bản đủ, 104/104 test đạt. Dừng ở 40101, chưa chuyển loại quân tiếp theo.

## Bằng chứng ban đầu ở G0

| Phép thử | Kết quả | Ý nghĩa |
|---|---|---|
| Bản hiện tại đủ gói | 100/100 test, 21 suite gồm asset | Giữ mốc này để chống hồi quy. |
| Bản sao đủ gói, hai tiến trình | 425/425 file văn bản nạp được, 7/7 màn khớp trạng thái, terrain và lưu/nạp | Có mốc so sánh độc lập với hình. |
| Hai bản sao thiếu gói hoặc thiếu riêng frame 40101 | Mỗi bản 0/5 test dữ liệu, bản đủ 5/5 | Không thể xử lý chỉ bằng nhánh dự phòng ở view. |
| Stress | 2/2 lõi và 1/1 chiến dịch khi chạy riêng | Lệnh chung timeout 320 giây. Replay dài bỏ qua RNG AI khi so. |
| Cổng phát hành | Dev đạt, strict chặn 79 lượt tham chiếu và hai preset thiếu điều kiện loại trừ | Không phát hành, không suy từ tên assets_clean rằng đã đủ quyền. |

## Phạm vi đã duyệt

Chọn [phương án B](TARGET_ARCHITECTURE.md) và chỉ mở **B0–B1** theo [phiếu D1–D4](DECISION_REGISTER.md). B0 bảo vệ đối chứng. B1 thử đúng loại quân **40101**, cả hình, âm, inspector và tuyển quân. Khi đủ gói phải khớp bản hiện tại. Khi cố ý thiếu riêng frame này, luật và scene vẫn phải nạp được, đồng thời phép kiểm gói phải nêu đúng lỗi. Dừng để trình kết quả trước khi chuyển thêm ID.

Giữ bốn tầng, luật, ID, save, tài nguyên vật lý, UID và luồng đánh một chạm. Các cơ chế đang có như UiIcons, BattleSession và strategic token được tận dụng theo đúng trách nhiệm. Chưa có lý do để thiết kế lại toàn bộ kiến trúc hoặc chọn công nghệ animation cuối cùng.

Không sử dụng `build_seed_data_tres.gd` để dựng lại dữ liệu. Công cụ hiện chỉ định nghĩa 6 tướng và 1 màn trong khi registry có 11 tướng và 7 màn. Không đưa gói local vào Git, không tạo hoặc thay hình.

## Tài liệu theo cổng

| Trạng thái | Nội dung và bằng chứng |
|---|---|
| G0 · Đã đo, có giới hạn | [Baseline](BASELINE.md) ghi Git, kiểm kê, hash, log tóm tắt và thử lỗi. Bản đủ chạy được, khả năng tái lập từ Git chưa đạt. |
| G1 · Đã đối chiếu trong phạm vi | [Kiến trúc và dependency](ARCHITECTURE_AUDIT.md), [tài liệu và chênh lệch](DOCUMENTATION_AUDIT.md). Không rà nội dung các phần bị AGENTS loại trừ. |
| G2 · Đề xuất | [So sánh A/B/C, công nghệ và nguồn khảo cứu](TARGET_ARCHITECTURE.md), [lô chuyển đổi, 67 binding, vòng đời và rollback](MIGRATION_PLAN.md), [phép kiểm](VERIFICATION_PLAN.md), [quyết định và rủi ro](DECISION_REGISTER.md). |
| B0 · Đã kiểm tra | Bản đủ 102/102. Hai bản thiếu đều 0/5 như G0. Xem [kết quả từng lô](VERIFICATION_PLAN.md). |
| B1 · Dừng tại pilot | Đủ gói 104/104. Thiếu riêng frame hoặc atlas con đều 5/5 test dữ liệu, 7/9 test placeholder. Bản chỉ có file Git vẫn 0/5. Strict chặn 77 lượt và hai preset. [Kết quả và giới hạn](VERIFICATION_PLAN.md). |

Nhánh `feature/p6-architecture-audit`. Chưa kiểm chứng mỹ thuật, hiệu năng thiết bị và gói phát hành.

## B2 đã kiểm chứng

Cả 12 loại quân dùng UnitVisuals, chuyển 33 liên kết còn lại. Thuyền vận chuyển và thư viện animation chung nằm trong cấu hình trình diễn. Bộ đầy đủ 104/104, 7 màn và save khớp B1. Chưa chuyển chân dung, Codex, công trình hay chiến thuật. Dừng trước B3.

## B3 · Chân dung

Đã chuyển 11 tướng và 7 mục Codex sang [portraits.tres](../../../game/visuals/portraits.tres). Hai bảng dùng ID riêng, đường dẫn ảnh tùy chọn. B4 chưa triển khai.
