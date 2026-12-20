# G0 · Đường cơ sở ngày 18/12/2026

[Tóm tắt](SUMMARY.md) · [Phân tích](ARCHITECTURE_AUDIT.md) · [Cách kiểm lại](VERIFICATION_PLAN.md)

## Mốc đối chứng

- `develop` tại `09e3fc5d71349e671a0966dc22249ccfccf90b0f`, Git sạch trước chạy. So với ref cục bộ `origin/develop` tại `08faaea`, phần tăng là sửa một đường dẫn trong ASSETS.md. Không fetch. Nhánh báo cáo `feature/p6-architecture-audit` tách cùng mốc. Worktree Bạch Đằng không nằm trong phạm vi.
- Windows, Godot `4.7.2.stable.official.ed1daf0bf`, GL Compatibility, viewport 1280×720, stretch canvas_items/expand. Main `res://scenes/main_menu.tscn`. Autoload AudioService và SceneRouter, 13 action InputMap khai báo riêng. Web và Android là hai đích trong preset.
- Đo headless với APPDATA/LOCALAPPDATA riêng. Bản sao kiểm tra không có cache sẵn, không chạy trình tạo dữ liệu. Không dùng save của người chơi, không chụp hay xem ảnh. Không export.

## Kiểm kê

Git theo dõi 801 file, gồm 141 GDScript, 147 `.uid`, 123 `.import`, 123 `.tres`, 26 scene, 6 shader file, 1 `.res` và 75 Markdown. Thống kê tên và phần mở rộng từ index. Kích thước dưới đây là byte nội dung file trên máy trước khi thêm báo cáo.

| Khu vực | File trên máy | Byte | Vai trò |
|---|---:|---:|---|
| data | 109 | 544466 | 24 script Resource, 57 tres, registry, stage, map nhị phân và metadata |
| sim | 72 | 257672 | 31 script, 30 trực tiếp RefCounted và một kế thừa BattleCommand |
| game | 49 | 203123 | 22 script, 3 scene trận |
| ui | 86 | 329025 | 30 script, 20 scene và theme |
| scenes, autoload | 7 + 5 | 21942 + 5470 | menu, map preview và dịch vụ |
| tests, tools | 50 + 14 | 251490 + 137454 | 25 script test gồm runner và base, 5 script Godot và 4 Python ở tools |
| assets_clean | 320 | 13104552 | 142 file daiviet, 111 hexcrown, 6 gpt_bach_dang và các nhóm khác |
| assets_placeholder | 253 | 20145372 | 0 được theo dõi. 129 tres, 35 WebP, 26 WAV, 1 MP3, 62 import |
| Assets | 4244 | 287816131 | Tư liệu cục bộ bị loại bằng Git và .gdignore, chỉ kiểm kê và băm |
| .godot | 3756 | 229560947 | Cache tại thời điểm đo, không dùng làm nguồn |
| .agents, .ai | 729 + 1 | 4573508 + 1578 | Hướng dẫn và handoff, gồm plugin cục bộ |
| docs thuộc phạm vi | 20 | 183674 | 19 Markdown và công cụ tổng hợp. Không chạy công cụ |

Không thấy thư mục addons ở gốc. Không đọc nội dung cache, tài liệu cấm, archive, phụ lục, mục lục, tầm nhìn, roadmap GDD hay catalog bị loại trừ. Đã phân tích tự động nhóm runtime, test, resource văn bản, import và UID. Đọc có chọn lọc hàm, ví dụ dữ liệu và mục tài liệu liên quan. Không kiểm chứng từng dòng, nội dung nghe nhìn, quyền sử dụng thực tế hay mọi nhánh động.

## Kết quả được chạy

| Môi trường | Phép thử thực tế | Kết quả |
|---|---|---|
| Workspace ban đầu | `tests/run_tests.gd -- --assets` | Exit 0. **100 đạt, 0 lỗi, 21 suite**, không có SCRIPT ERROR hay ERROR. Bao gồm 92 ca fast trong 19 suite như handoff và 8 ca bổ sung. Không chạy lại fast riêng. |
| Bản đủ 971 file | Import editor, khởi động 8 frame, `--suite=data_resources` | Exit 0 cho cả ba. 5/5. Import không thêm hay sửa file nguồn. |
| Bản 718 file Git | Import, khởi động 8 frame, cùng suite | Hai lệnh đầu exit 0. Suite exit 1, **0/5**. Thiếu `portraits/portrait_01.webp` từ Codex, nạp registry thất bại. |
| Bản 970 file | Chỉ không sao chép `units/infantry_spearman_frames.tres` của placeholder | Import exit 0. Suite exit 1, **0/5**. Cảnh báo UID `uid://cppt12ewunx3t`, đường dẫn dự phòng không tồn tại. |
| Bản đủ, hai tiến trình | Probe tạm gọi ResourceLoader và kiểm tra script | Mỗi lần nạp được 425/425 file gồm 141 gd, 252 tres, 26 tscn, 6 gdshader. Script qua can_instantiate. WorldMapDef nhị phân được dùng riêng khi khởi tạo màn. Không đồng nghĩa instance mọi scene hay biên dịch shader trên GPU thật. |
| Bản đủ, hai tiến trình | Đo ngay quanh lần gọi nạp registry đầu tiên, đọc OS.get_static_memory_usage sau đó | 850267 và 862848 µs. Cả hai báo 326277458 byte bộ nhớ tĩnh Godot tại điểm đo. Chỉ hai mẫu, không phải lượng RAM riêng của registry, RSS, peak, CPU profile hay FPS. |
| Bản đủ | `AssetIpAuditor.audit_project(false/true)` | Dev đạt. Strict trả false với 79 lượt placeholder và thiếu bộ lọc ở cả hai preset. Giữ chặn phát hành. |

Bản Git là tập file phục vụ chạy được sao chép từ cây làm việc sạch, không phải clone từ mạng. Bản đủ thêm nguyên 253 file local. Hai bản dùng cùng executable, không mang theo `.godot`, tài liệu ngoài ASSETS.md hoặc nguồn R&D. Lỗi lặp nhiều dòng log không đại diện cho số lỗi độc lập.

### Trạng thái đầu màn và save

Nạp đúng 12 loại quân, 11 tướng, 11 công trình, 1 chiến thuật, 7 mục Codex, 4 archetype AI và 7 màn. Hai tiến trình cùng seed 1258 cho kết quả giống nhau trên cả 7 màn. Mỗi lần ghi file mới rồi nạp lại thành công và khớp fingerprint đầy đủ. Chưa dùng save của phiên bản cũ do người chơi cung cấp.

| Màn | Ô | Dùng map gốc | SHA-256 fingerprint | SHA-256 terrain |
|---|---|---|---|---|
| 10101 | 16x12 | Có | `1bbf5ed2c0543ac3c7f796801531e489938c2fbbf8f82bfae2fe0e350bc097e6` | `f0c3cc72a2f8c1ff9063a21f6abbc51267855a2b789306c4080a7450b8b4d72f` |
| 10102 | 14x12 | Có | `581bfdeb5fe4a58507f5c18b0f6782958af339afef1a5ae5383f5a0b35507cca` | `1240ed0376c55acc23e347efe4d9b721c6f5dc0ea070867cf294852e0396a69c` |
| 10103 | 14x12 | Có | `935c20730bbea1e70cee993e55fb8d62262f9fb56745b1165b7834707c06d812` | `fb5c60d5a1a7c08c6ce23cd1b072119307d0e80256d4be128267ec789ce62093` |
| 10104 | 14x12 | Có | `21eee374bfe0d2811ebbbb208a582195f3ac0452f411e7c13d03fd24bbb8e01f` | `e900b07c842abe0dc81f44f4a72ea7f707a1266505a16407a0f1a2e91e69f3a1` |
| 90101 | 8x6 | Không | `075826974c7c76a2a288c7be42d007a0a9ea43ce322893e66500c8cfb4385e3e` | `0d7941fb468fb77369a492b4ed7906ab3c427436a2a42b0cacc8b911de4833f5` |
| 90102 | 9x7 | Không | `a86aba202d64159c28baa590f3396fe0123d0154cece39bd59fce6a1b361f8ea` | `f6c3f3b3797617c7d0703ab90b51eb2edd0b09fd81f189fe131140619cd35934` |
| 90103 | 10x8 | Không | `666a05a865dc22fd968b779716f4ead8cd4b06716633ec4294866973a3bb0d4c` | `44ec7f6103c9728aac34286bda712c65dcef9d436472efc919990859dbd27f6f` |

### Tính toàn vẹn

- Sáu thư mục runtime có 489 lượt `res://` theo regex của auditor, 79 lượt dưới placeholder, gồm cả tiền tố thư mục. Không thấy thiếu path tĩnh trên bản đủ. Đã mở rộng 47 tên prop, 5 tên công trình placeholder và 37 khóa UiIcons thành file thực có trên máy.
- Toàn bộ 592 khai báo ExtResource trỏ bằng path trong tập scene/tres văn bản có đích đúng hoa thường, 42 khai báo có UID và đều khớp nguồn. Có 355 UID văn bản phân biệt từ header, sidecar và import, không trùng. Chưa tính UID trong binary/cache. 230 tres và 25 scene thiếu UID ngay tại header. Đây là lý do tránh dời file, không phải lệnh sinh lại hàng loạt.
- SHA-256 của 383 file ngoài metadata trong hai thư mục asset runtime không trùng byte. Không suy ra khác nhau về mặt thị giác. Theo phép tìm chuỗi path đầy đủ trong script và resource, 98 file clean và 115 placeholder không hiện trực tiếp. Có ghép path, manifest, test và export toàn dự án, nên không có danh sách cho phép xóa.
- SHA-256 tập 718 file Git là `33de9f598ab9ff7935ad422f448b6735cc357a92c494525021fdcb928ef0fa30`. Riêng 253 file local là `452016226c98d36d180c9f804060b5c211b1b419ec959f4286896d90b4e5ff7c`. Cả 971 file là `302d4af3a668d7484a9b9ecf980b106c37d4d4673eebc34c62c9de69fb55b540`. Xem [quy trình tái đo](VERIFICATION_PLAN.md).

Kết quả stress và giới hạn chấp nhận nằm trong [kế hoạch kiểm chứng](VERIFICATION_PLAN.md). Không có bản runtime mới để so sánh trước/sau G3.
