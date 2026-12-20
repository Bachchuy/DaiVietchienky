# G1 · Đối chiếu tài liệu với bản đang chạy

[Tóm tắt](SUMMARY.md) · [Bằng chứng](BASELINE.md) · [Phân lô](MIGRATION_PLAN.md)

Ngày 18/12/2026, mốc `09e3fc5`. Chỉ các báo cáo trong thư mục này được viết. Không cập nhật ngược đặc tả để khớp mã khi chưa có quyết định. So sánh dưới đây dùng các mục liên quan, không phải nghiệm thu toàn văn GDD.

## Nguồn chuẩn và hành động đề nghị

| Nguồn | Dùng để trả lời | Đối chiếu và xử lý sau duyệt |
|---|---|---|
| `AGENTS.md` và skill kiến trúc | Quy tắc làm việc | Giữ quy tắc bốn tầng và kiểm thử. Bảng chỉ dẫn nhắc `sim/data/` chưa có. Ví dụ TerrainDef của skill không phải lớp runtime. Đề nghị sửa liên kết ở đợt bảo trì riêng nếu được phép. |
| `DECISIONS.md` | Vì sao chọn, thay đổi gì | Giữ lịch sử DEC-022, 026, 028, 030, 033, 034. Ghi quyết định mới sau duyệt. DEC-034 mở cho tới khi có cả bằng chứng kỹ thuật và quyết định phát hành. |
| `STATE.md`, `TASKS.md`, `.ai/HANDOFF.md` | Pha, backlog, kết quả gần nhất | Khớp 3 tutorial và 4 màn Chương 1. P6-T2 dòng 143 còn trỏ tới `sim/rules/asset_ip_auditor.gd`, `tests/test_release_export_and_perf.gd`. Thực tế ở [tools](../../../tools/asset_ip_auditor.gd) và [tests](../../../tests/test_release_export.gd). Đề nghị sửa chỉ dẫn khi làm batch kiểm toán. Handoff cũ đo fast, không thay bằng tổng gồm test asset. |
| `README.md`, `godot.cmd` | Onboarding | Wrapper cục bộ bị Git bỏ qua, dùng đường dẫn tuyệt đối tới project và Godot. Bổ sung cách dùng executable trực tiếp và điều kiện local trong batch đầu. Không hứa máy mới chơi được. |
| `ASSETS.md` | Sổ nguồn gốc, phạm vi dùng, duyệt | Dòng 5 và mục 2.1 cảnh báo HexCrown. Mục 3 gom tài nguyên theo nhóm. Ở mốc này bộ đếm biểu thức chính quy tìm 169 lượt path, 164 lượt file và 163 file riêng, còn lại là thư mục. Không thể suy từ số 160 cũ rằng thiếu file hoặc tất cả file đều có hồ sơ. Giữ sổ và thêm trạng thái khi thực sự đổi binding. |
| `docs/PROJECT_PITCH.md` | Giới thiệu và tầm nhìn | Có Windows Desktop cùng Web/Android. Chỉ có hai preset Web, Android. Không bổ sung preset để khớp pitch. |
| `docs/art/` | Nghiên cứu Bạch Đằng | README ghi rõ thử nghiệm. Giữ nguyên spec, style guide, catalog đề xuất, prompt và QA tại chỗ. Không coi đây là bộ asset đã duyệt hoặc lệnh sản xuất. |
| `docs/audits/architecture-review/` | Bằng chứng theo mốc và đề xuất | Chỉ là báo cáo. Sau khi duyệt, ghi quyết định vào ADR của dự án và cập nhật tài liệu sở hữu từng miền cùng batch. Không tạo thêm nguồn luật song song. |

## Đối chiếu GDD theo miền

| Chương trong `docs/gdd/` | Mã và test liên quan | Kết luận trong phạm vi kiểm tra |
|---|---|---|
| 02, 03, 04, 09 | Controller, command, CombatResolver, TroopDef, FSM, inspector, smoke | Giữ đánh một chạm, chỉ số thô, phản kích và RNG. Đặc tả binh chủng không quyết định layout sprite. |
| 05, 12 | BattleMapState, WorldMapDef, navigator, [TileSet](../../../assets_clean/daiviet/map/daiviet_terrain_tileset.tres#L183) | Chương 12 dòng 24 nêu các lớp cost và giảm sát thương. TileSet thật có `terrain_type`, `visual_kind`, `is_water`. Luật nằm ở Sim. Ghi nhận khác biệt, không nhân đôi hay chuyển nguồn luật. |
| 06, 07 | AIVisibleMapView, AIUtilityScorer, economy, profile, các test AI và kinh tế | Có kiểm thử tầm nhìn, giao dịch, tiến triển. Giữ tách AI RNG, kho trận và profile. Không suy ra toàn bộ nội dung tương lai đã có. |
| 08 | `registry.tres`, StageDef, scenario và campaign | Bối cảnh nhiều thời kỳ là thiết kế. Đã nạp 7 màn. Các Chương 2–3 trong backlog không phải lỗi thiếu tài nguyên ở G0. |
| 10, 11, 13 | UnitView, AudioService, BattleAudioManager, FX, P5-T1 | Mẫu B và cutout được nhắc trong kế hoạch. Hiện dùng AnimatedSprite2D và AnimationPlayer. Chỉ thị mới để ngỏ công nghệ animation. Không tự thay định hướng mỹ thuật. |
| 12, lưu trữ và editor | project.godot, DataRegistry, test save/load | Có hai autoload thực tế. Một scene map màn 10101 chỉ instance battle map. Không thấy script `@tool` trong nhóm runtime. Không đánh dấu quy trình biên tập Marker2D đã hoàn tất. |
| 13, kiểm toán | `tools/asset_ip_auditor.gd`, `tests/test_release_export.gd` | Kiểm vài mục sổ và regex path, không đối chiếu toàn bộ provenance, file động, file ngoài sáu thư mục hay từng byte gói. Strict là tham số hàm. Runner không có nhánh xử lý cờ CLI `--strict-release`. Test xanh hiện yêu cầu strict trả lỗi. |

## Quy tắc duy trì

Mỗi batch ghi lại ID bị tác động, path/UID trước và sau, phép thử, lỗi còn mở và điểm quay lại. GDD giữ ý định sản phẩm, DECISIONS ghi lựa chọn, ASSETS giữ nguồn gốc, test bảo vệ hành vi, handoff trỏ tới kết quả. Không gộp hoặc archive tài liệu ở G2. Không đụng tài liệu lưu trữ, phụ lục, catalog bị loại trừ hoặc bản GDD tổng hợp. Công cụ ghép tài liệu không được chạy.
