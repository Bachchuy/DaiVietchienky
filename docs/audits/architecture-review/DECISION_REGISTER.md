# G2 · Phiếu duyệt và rủi ro

[Tóm tắt](SUMMARY.md) · [Lựa chọn A/B/C](TARGET_ARCHITECTURE.md) · [Kế hoạch từng lô](MIGRATION_PLAN.md)

**Quyết định ngày 20/12/2026** — B và D1–D4 ban đầu áp dụng cho B0–B1. Chủ dự án lần lượt duyệt B2, B3, rà B2–B3, B4, B5a–B5c và tiếp tục B6. Sau khi [đối chiếu nguồn](VERIFICATION_PLAN.md#b6), chủ dự án chốt Architecture Audit ở mốc dev B5c `1761305` và duyệt commit, push riêng tài liệu B6 lên `feature/p6-architecture-audit`. Chưa merge. V7 chưa đạt và vẫn bắt buộc khi thay asset và trước phát hành.

**B5c.** Hai nơi phát âm từng giữ 18 đường dẫn. Đổi riêng `capture` sẽ phải sửa code vì dùng chung nhánh xử lý với `occupy`. Chọn một Resource có trường riêng cho trận và UI, giữ đường dẫn tùy chọn để nạp được khi thiếu gói dev. Mỗi BattleAudioManager sao chép bảng mặc định của chiến thuật để vẫn cho phép ghi đè riêng. Giữ ba [AudioStreamRandomizer](https://docs.godotengine.org/en/stable/classes/class_audiostreamrandomizer.html) và kiểm tra clip con trực tiếp trước khi nạp. Không thêm dịch vụ, bộ nhớ đệm hoặc cơ chế phát âm mới.

**B5b.** Giữ một TerrainCatalog dùng chung cho HUD. Mỗi ID chọn `Texture2D` trong Resource. Dùng [AtlasTexture](https://docs.godotengine.org/en/stable/classes/class_atlastexture.html) cho vùng cắt hiện tại để có thể thay riêng từng ảnh và giữ cách hiển thị độc lập với TileSet. Tái sử dụng ảnh sạch đã có. Ưu tiên nạp khi khởi tạo thẻ sau khi phép đo cho thấy nạp lần đầu lúc chạm làm tăng độ trễ.

**Áp dụng D3 ở B4** — Trên bản đủ, 13/13 liên kết ở vị trí mới trả đúng đối tượng đang gắn trên Def trước khi gỡ. Kiểm tra gói tiếp tục yêu cầu đủ hình và âm. Giữ đường hiển thị bản đồ, nút HUD và phát âm hiện hành. Không bật thêm hiệu ứng từ những trường cũ chưa được dùng khi chơi.

## Quyết định ban đầu của thí điểm

| ID | Nội dung đề nghị | Giới hạn |
|---|---|---|
| D1 | Chọn B, giữ bốn tầng, ID, save, gameplay và mọi path vật lý. Tách quan hệ từ dữ liệu sang media bằng cấu hình Godot ở phía trình diễn. | Chưa chọn công nghệ animation, không đổi thiết kế, cấu trúc lớn hoặc thêm dependency. |
| D2 | Chỉ mở B0 và B1. Sau B0 phải đạt tiêu chí riêng mới chuyển thử 40101, một scene lính và các nơi tiêu thụ liên quan. | 11 loại quân khác, nhóm tướng, công trình, bản đồ, preset, seed builder và phát hành chưa được sửa. |
| D3 | Cho phép chuyển đúng phép kiểm binding của 40101 sang nơi sở hữu mới sau khi có bằng chứng tương đương. Giữ hoặc tăng kiểm tra ID, đường dẫn, UID, nội dung và trạng thái. | Không xóa test, đổi số liệu, chấp nhận null ở bản đủ, hay bỏ lỗi để có kết quả xanh. Nếu chưa duyệt D3, B0 vẫn thực hiện được, B1 dừng trước thay hợp đồng. |
| D4 | Bản dev thiếu hình lính có thể dùng token vốn có sau khi đã lọc fog. Gói đủ phải hiện đúng sprite, gói lỗi phải được báo rõ. | Không coi fallback là đạt QA hình ảnh. Chưa mở quyền xuất gói hoặc đưa tài nguyên local lên Git. |

## Để lại cho đợt sau

- B6 dừng trước xuất gói vì còn tài nguyên tạm và bản thử. Chưa mở sản xuất mỹ thuật. Cần nghe thử trên thiết bị thật và đánh giá riêng hiện tượng giữ nhạc khi thoát nhanh đã ghi ở B5a.
- Việc tái tạo dữ liệu mẫu, xử lý đường dẫn bản đồ logic, đổi luật từ Sim sang TileSet hay ngược lại đều nằm ngoài lô thí điểm. Nếu chứng minh lỗi chức năng, lập ca tái hiện và trình riêng.
- Không chọn tự động giữa đưa placeholder vào Git và thay sạch. B đề nghị gỡ phụ thuộc bắt buộc để Sim có thể chạy khi thiếu gói. Nghiệm thu đồ họa đầy đủ vẫn cần gói hợp lệ. DEC-034 tiếp tục mở.
- Không sửa quy định hiện hành, tài liệu nguồn hoặc trạng thái duyệt asset ở giai đoạn báo cáo. Không tự động commit, push, merge hay deploy.

## Rủi ro và tín hiệu phải dừng

| Mức | Rủi ro, độ chắc chắn | Cách phát hiện và phản ứng |
|---|---|---|
| Critical · release | Strict từ chối hai preset và 79 lượt đường dẫn ở G0, 159 lượt ở B6. Chưa có phép thử nội dung gói. | Chặn build phát hành, đối chiếu nguồn, trạng thái duyệt và nội dung hai gói khi được phép. |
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
