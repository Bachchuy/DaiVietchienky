# Tài liệu thử nghiệm asset GPT — Bạch Đằng 1288

Nhánh làm việc: `experiment/gpt-asset-pipeline`.
Trạng thái: đã hoàn tất audit và đề xuất; chưa triển khai pipeline hoặc tích hợp ảnh mới.

## Thứ tự đọc

| Tài liệu | Nội dung |
|---|---|
| [asset_spec.md](asset_spec.md) | Audit repository, hình học hex, xung đột với hệ thống hiện có, kế hoạch xử lý và tích hợp |
| [art_style_guide.md](art_style_guide.md) | Phong cách vẽ, màu sắc, tỷ lệ, ánh sáng, giới hạn lịch sử và chiến lược ảnh tham chiếu |
| [asset_catalog.md](asset_catalog.md) | 9 terrain ID, 12 troop ID hiện có, các file MVP, kích thước và pivot đề xuất |
| [asset_generation_prompts.md](asset_generation_prompts.md) | 16 prompt tiếng Anh hoàn chỉnh để dùng với ChatGPT Images |
| [asset_qa_checklist.md](asset_qa_checklist.md) | Kiểm tra PNG, alpha, atlas, tọa độ, Godot và hiệu năng Web/Android |
| [asset_manifest.template.toml](../../assets_clean/gpt_bach_dang/manifests/asset_manifest.template.toml) | Mẫu khai báo nguồn ảnh, prompt, kích thước, pivot, scale, provenance và trạng thái QA |

## Kết luận kỹ thuật cần giữ

- Giữ kiến trúc Data → Sim → BattleSession → Presentation và các ID gameplay hiện có.
- Grid hiện tại dùng TileSet 32×22, stage scale ×2: mặt ô trong world space là 64×44; canvas tile là 64×64 trước camera zoom.
- Dùng pointy-top và odd_r; không đổi sang flat-top. Kích thước canvas không phải kích thước ô logic.
- Ảnh mới 128×128 không thể thay trực tiếp vào animator đang chia frame 32×32.
- Stage hiện bật ảnh nền và ẩn tile bằng opacity 0; phải kiểm tra trong scene thử riêng trước khi thay hiển thị màn chơi.
- Dùng namespace `assets_clean/gpt_bach_dang/`; tránh tạo `assets/` vì xung đột chữ hoa/thường với `Assets/` trên Windows.
- Chưa tạo ảnh, chưa thay asset gốc, chưa chỉnh gameplay, chưa commit hoặc merge.

## Các quyết định chờ duyệt trước triển khai

1. Thử ảnh độ phân giải cao trong scene preview riêng; chọn phương án migration hoặc downsample tương thích trước khi tích hợp production.
2. Thành bên bám đường viền phía dưới của hex, tách khỏi footprint và hit-test; không giới hạn thành bên vào một dải chữ nhật rời.
3. Map `dn_lau_thuyen.png` vào troop 40902 (soái hạm), phân biệt với 40901 (chiến thuyền nặng).
4. Thêm chế độ sprite tĩnh và metadata hiển thị; chốt màu phe, thứ tự che khuất và xử lý shader cũ trong phạm vi riêng.

## Bằng chứng kiểm tra

Audit ngày 2026-11-21: suite `hex` chạy trên Godot 4.7.2 đạt 10/10 test, 4.851 assertions; có lỗi ghi `user://logs/godot.log` lúc khởi động. Manifest TOML được parse thành công; file prompt có đủ 16 mục.

Chưa kiểm tra ảnh mới, chưa chạy full suite hoặc export và chưa đo FPS trên Web/Android. Các tài liệu là đề xuất để review, không phải chứng nhận asset đã sẵn sàng phát hành.
