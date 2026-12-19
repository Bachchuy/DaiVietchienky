# G2 · Phiếu duyệt và rủi ro

[Tóm tắt](SUMMARY.md) · [Lựa chọn A/B/C](TARGET_ARCHITECTURE.md) · [Kế hoạch từng lô](MIGRATION_PLAN.md)

**Trạng thái ngày 18/12/2026** — Chủ dự án đã duyệt B và D1–D4, sau đó duyệt thí điểm 40101 và B2. B3 đã triển khai. Dừng trước B4. Được commit và push riêng nhánh feature khi cả hai lô đạt, chưa được merge.

## Quyết định đã duyệt

| ID | Nội dung đề nghị | Giới hạn |
|---|---|---|
| D1 | Chọn B, giữ bốn tầng, ID, save, gameplay và mọi path vật lý. Tách quan hệ từ dữ liệu sang media bằng cấu hình Godot ở phía trình diễn. | Chưa chọn công nghệ animation, không đổi thiết kế, cấu trúc lớn hoặc thêm dependency. |
| D2 | Chỉ mở B0 và B1. Sau B0 phải đạt tiêu chí riêng mới chuyển thử 40101, một scene lính và các nơi tiêu thụ liên quan. | 11 loại quân khác, nhóm tướng, công trình, bản đồ, preset, seed builder và phát hành chưa được sửa. |
| D3 | Cho phép chuyển đúng phép kiểm binding của 40101 sang nơi sở hữu mới sau khi có bằng chứng tương đương. Giữ hoặc tăng kiểm tra ID, đường dẫn, UID, nội dung và trạng thái. | Không xóa test, đổi số liệu, chấp nhận null ở bản đủ, hay bỏ lỗi để có kết quả xanh. Nếu chưa duyệt D3, B0 vẫn thực hiện được, B1 dừng trước thay hợp đồng. |
| D4 | Bản dev thiếu hình lính có thể dùng token vốn có sau khi đã lọc fog. Gói đủ phải hiện đúng sprite, gói lỗi phải được báo rõ. | Không coi fallback là đạt QA hình ảnh. Chưa mở quyền xuất gói hoặc đưa tài nguyên local lên Git. |

## Để lại cho đợt sau

- B3–B5 chỉ trình sau khi đối chiếu lô trước. Nếu không cần chỉnh một nhóm, giữ nguyên. B6 và sản xuất mỹ thuật là các quyết định riêng.
- Việc tái tạo dữ liệu mẫu, xử lý đường dẫn bản đồ logic, đổi luật từ Sim sang TileSet hay ngược lại đều nằm ngoài lô thí điểm. Nếu chứng minh lỗi chức năng, lập ca tái hiện và trình riêng.
- Không chọn tự động giữa đưa placeholder vào Git và thay sạch. B đề nghị gỡ phụ thuộc bắt buộc để Sim có thể chạy khi thiếu gói. Nghiệm thu đồ họa đầy đủ vẫn cần gói hợp lệ. DEC-034 tiếp tục mở.
- Không sửa quy định hiện hành, tài liệu nguồn hoặc trạng thái duyệt asset ở giai đoạn báo cáo. Không tự động commit, push, merge hay deploy.

## Rủi ro và tín hiệu phải dừng

| Mức | Rủi ro, độ chắc chắn | Cách phát hiện và phản ứng |
|---|---|---|
| Critical · release | Strict đang từ chối hai preset và 79 lượt path. Chưa có phép thử nội dung gói. | Chặn build phát hành, đối chiếu manifest, provenance và gói khi được phép. Không chỉ thêm bộ lọc rồi coi là xong. |
| High | Đã tái hiện mất một frame khiến 5/5 test dữ liệu hỏng. | B1 kiểm đồng thời registry và scene. Nếu mất frame còn làm hỏng luật, dừng trước B2. |
| High | UID không cứu được file không tồn tại. Phần lớn ExtResource văn bản không khai báo UID. | Giữ file tại chỗ và so cặp path, UID trước/sau. Nếu thay ngoài danh sách hoặc Godot tự sinh thay đổi liên đới, cô lập diff và dừng. |
| High | Công cụ seed có thể hạ số tướng và màn khi ghi lại registry. Chưa chạy ghi. | Không sử dụng như nguồn chuẩn. Kiểm toàn bộ tập ID, thứ tự, tham chiếu và hash trường luật trước khi tiếp tục. |
| High | Test hiện đụng thẳng Def, cache thumbnail giữ theo troop_id, smoke kiểm đúng hình thuyền. | D3, hai nơi hiển thị và cache phải khớp. Mất chân dung, sai thuyền hoặc lộ quân thì hoàn nguyên lô. |
| High | Thiếu map gốc có thể làm thay đổi terrain khi nạp lại. Suy ra từ mã. | So hash theo ô riêng vì fingerprint không chứa cả lưới. Không chữa bằng fallback ảnh. |
| High | 111 file HexCrown và preview chưa được chứng minh đủ điều kiện phát hành. | Tách ghi nhận kỹ thuật khỏi duyệt quyền. Cấm nâng trạng thái theo tên thư mục hay hash. |
| Medium | Đẩy tải sang lần xuất hiện đầu có thể gây giật, thay thứ tự FX hoặc bỏ âm. | Đo cùng thiết bị và cảnh. Khi bất lợi lặp lại, khoanh vùng trước khi thêm cache. |
| Medium | Đổi tên signal hoặc nối lại scene có thể tạo phản hồi đôi. | Vào lại trận, chọn, undo, đánh, đổi zoom, kết thúc, xác nhận mỗi lệnh chỉ xử lý một lần. |
| Low | Helper gọi qua lại hoặc file sát giới hạn dòng. | Theo dõi khi phải sửa đúng miền. Không tách chỉ vì số dòng hay đồ thị tên lớp. |

Dừng khi gặp giả định mới làm thay đổi kiến trúc hoặc tiêu chí. Ghi ca tái hiện, phạm vi bị ảnh hưởng, đối chứng và phương án xử lý rồi trình lại. Những phần chưa duyệt không được coi là tự động mở khi test xanh.
