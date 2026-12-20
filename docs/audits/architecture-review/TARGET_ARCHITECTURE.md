# G2 · Kiến trúc B đã duyệt cho B0–B1

[Tóm tắt](SUMMARY.md) · [Migration](MIGRATION_PLAN.md) · [Quyết định](DECISION_REGISTER.md)

## Lựa chọn theo cùng điều kiện

Mục tiêu là thay hình và âm thanh theo từng ID mà không làm hỏng tải luật, thao tác, save hay replay. Không sản xuất asset. Chi phí dưới đây là tương đối theo số miền phải can thiệp, chưa có benchmark của phương án mới.

| Tiêu chí | A · Giữ cấu trúc, kiểm file trước khi chạy | B · Tách binding tại nơi đã có sự cố | C · Viết lại sâu dữ liệu và trình diễn |
|---|---|---|---|
| Đúng hành vi | Giữ được khi đủ gói. Thiếu một frame vẫn hỏng registry | Có thể bảo toàn luật khi thiếu hình nếu gỡ đủ cạnh bắt buộc | Cần chứng minh lại nhiều hợp đồng |
| Bảo trì | Ít thay đổi, lỗi tải tiếp tục lan rộng | Mỗi khóa có một nơi khai báo và một chủ sở hữu | Nhiều lớp và hai hệ chuyển tiếp |
| Mở rộng | Thay loại animation ảnh hưởng Def lẫn HUD | Thay theo ID hoặc nhóm trình diễn | Linh hoạt về lý thuyết, chưa có nhu cầu tương ứng |
| Kiểm thử | Dễ đo hiện trạng, khó chạy Sim thiếu gói | Kiểm riêng luật, binding, tích hợp và đường dự phòng | Cần thêm test cho toàn bộ lớp mới |
| Hiệu năng | Giữ chi phí nạp hiện tại | Có thể giảm tải registry, có thể tăng độ trễ lần hiển thị đầu | Khó cô lập chi phí thay đổi |
| Phức tạp | Thấp | Vừa, có giới hạn theo miền | Cao |
| Công triển khai | Thấp | Vừa, chia nhỏ theo tập ID | Cao, xuyên nhiều hệ thống |
| Hồi quy | Ít thay đổi nhưng giữ lỗi đã tái hiện | Rủi ro chuyển binding, HUD, âm thanh và cache | Cả map, save, input và replay |
| Rollback | Bỏ bước kiểm tra | Hoàn nguyên trọn lô tiêu thụ cùng dữ liệu | Khó nếu đổi schema và chuyển hàng loạt |
| Phù hợp quy mô | Đủ nếu chấp nhận buộc cài đủ gói | Phù hợp 12 loại quân, 7 màn và đội nhỏ | Chưa có bằng chứng cần đầu tư |

**Đề nghị B**. Dùng bước kiểm kê của A trước khi tách thử một đơn vị. Dừng ở đó nếu không tái tạo đúng trải nghiệm hiện tại. Không đưa ECS, dịch vụ tìm kiếm toàn cục, plugin animation, trình đọc manifest runtime hoặc hệ thống mod vào kế hoạch.

## Cấu trúc và hướng phụ thuộc

```text
Hiện tại                              Mục tiêu B
data/defs, stages, maps, registry     giữ path và ID, bỏ dần cạnh tới media đã tách
sim/                                  giữ nguyên toàn bộ luật, save, RNG
game/battle/                          giữ Session, controller hiện hữu ở sim/loop
  units/, effects/, map/                giữ scene và điểm gọi, đổi nơi lấy tài nguyên
game/visuals/                         mới khi duyệt B1, chỉ chứa cấu hình trình diễn
  units/                                unit_visual_profile.gd, hồ sơ .tres, bảng tra theo ID
ui/, scenes/, autoload/               giữ cấu trúc, dùng cùng binding tại điểm tiêu thụ
assets_clean/, assets_placeholder/    giữ nguyên file, import, tên và UID
tests/, tools/                        giữ runner, bổ sung kiểm chứng giới hạn
```

```text
Mũi tên chỉ phụ thuộc sau chuyển đổi
UI, FSM ──lệnh──→ BattleSession → Controller → Context → DataRegistry → Def, Stage
    ↑                  │                             └→ WorldMapDef như hiện tại
    └──signal──────────┘
UnitView, Inspector, Recruit, FX → tra theo troop_id → UnitVisualProfile → media
Portrait UI → general_id / entry_id → bảng chân dung → Texture2D
Map view → TerrainType + ngữ cảnh / facility_type + biến thể → bảng cục bộ → tài nguyên
AudioService, BattleAudioManager → khóa sự kiện → AudioStream
```

Không có mũi tên Sim → bảng trình diễn. Các Def chưa chuyển vẫn dùng hợp đồng cũ. Giữ UnitView, strategic token, FX và input. Giữ các đường dẫn dữ liệu như `master_map_path` ở nguyên chỗ, tách khỏi quyết định đường dẫn hình. Không di chuyển file Godot trong bất kỳ lô nào.

## Hợp đồng tối thiểu

1. **Khóa.** Dùng `troop_id` để chọn mẫu, `unit_id` để định danh cá thể trong trận, `general_id` cho chân dung, `entry_id` cho Codex, `tactic_id`, `facility_type` và `BattleMapState.TerrainType` cho đối tượng tương ứng. Faction, đang lên thuyền, trại địch, nước, relief và cover chỉ là ngữ cảnh hiển thị khi đã có trong mã. Không đổi ID số sang slug, không dùng path, UID hoặc hàng atlas làm ID gameplay.
2. **Đơn vị.** Một loại Resource có kiểu cho hồ sơ đơn vị và danh sách nhỏ tra theo `troop_id`. Có thể dùng mảng trên Resource chứa danh sách và một hàm tra, không cần autoload. Bắt đầu với frame hiện hữu, liên kết âm tấn công và di chuyển, ảnh HUD tùy chọn. Chỉ lưu anchor/scale khi cần khác mặc định. Không khai báo sẵn các trường skeleton, mesh hay cây kỹ năng.
3. **Tải.** Registry luật không giữ tham chiếu tới profile. Tài nguyên bắt buộc đã được duyệt có thể dùng tham chiếu có kiểu trong profile độc lập. Tài nguyên local tùy chọn dùng path mềm giới hạn theo loại file tại cấu hình dev, kiểm tồn tại và kiểu khi nạp. Không để một `ExtResource` con của gói local kéo hỏng cả bảng. Kiểm trước cả phụ thuộc bắc cầu trên bản sao. Một file tồn tại vẫn có thể hỏng hoặc thiếu atlas. Khi đó ghi lỗi rõ ID và chặn nghiệm thu gói.
4. **Quyền sở hữu.** Scene cha cấp cấu hình cho các view theo quy ước `@export` hoặc hàm setup đã có. Chia sẻ profile chỉ đọc. Chọn animation, hướng, màu phe, tween và trạng thái chết trên instance. Tải lại cảnh sau khi đổi gói, không hứa hot reload. Cache thumbnail hiện theo troop_id phải làm mới theo lần bind nếu đổi bộ trong phiên thử.
5. **Nhóm đơn giản.** Bảng khóa → texture hoặc sound có kiểu ngay ở nơi dùng chung là đủ cho chân dung, icon và audio. Không tạo một lớp profile cho từng loại nếu chỉ có một giá trị. Không nhân đôi `UiIcons`, `TerrainCatalog`, bus hoặc bảng luật. Giữ giao diện `UnitView.play_unit_anim` và các event FX.
6. **Địa hình.** Bảo toàn kích thước ô logic và phép đổi pixel ↔ hex hiện tại trong migration. Khung nguồn có thể thay bằng vùng atlas, pivot và scale riêng. 128×148, bốn biến thể, atlas đóng gói 1024 và ngưỡng chuyển mesh chỉ thuộc bộ hiện tại. Không dùng chúng làm điều kiện cho tài nguyên tương lai. Biểu tượng địa hình và hình nền có thể dùng hai biểu diễn khác nhau của cùng khóa.

### Thứ tự chọn và lỗi

- Chọn biến thể theo ngữ cảnh trước. Với lục quân lên tàu, ưu tiên thuyền như trước. Hải quân giữ hình gốc. Theo từng vai trò, thử binding được duyệt rồi tới binding legacy tương ứng trong bản dev. ID chưa chuyển dùng trường cũ. Không gán nhầm một tướng khác khi thiếu chân dung.
- Nếu dev thiếu cả hai, giữ khả năng đọc luật. Dùng token chiến lược có sẵn cho quân đang được phép thấy, icon có sẵn hoặc tên cho UI, bỏ âm tùy chọn và prop trang trí. Không thay cả chế độ zoom để bật token. Không để lộ quân trong fog. Nếu mất thông tin thiết yếu như vị trí công trình mà không có cách biểu diễn rõ, chặn vào trận với chẩn đoán thay vì mở một bản đồ sai.
- Phân biệt **mô phỏng có thể chạy thiếu gói** với **nghiệm thu hiển thị đủ gói**. Bản đủ mất một binding bắt buộc phải bị phép kiểm gói từ chối, kể cả khi token hiện được. Bản phát hành cấm đi vào fallback legacy. Thiếu resource gameplay, trùng khóa hay thiếu trạng thái bắt buộc đều là lỗi, không đoán ID thay thế.

## Đánh giá công nghệ, chưa chọn renderer cuối

| Dạng | Cách thử bằng Godot | Hạn chế cần đo |
|---|---|---|
| Sprite nguyên khối | Sprite2D hoặc frame đơn, thumbnail riêng | Rẻ về số node, ít diễn tả chuyển động. Không giả vờ có đủ năm trạng thái. |
| Spritesheet | AnimatedSprite2D + SpriteFrames và vùng AtlasTexture | Tương thích baseline. Tốn texture khi nhiều hướng, phải đo bộ nhớ và khoảng hở atlas. |
| Modular sprite | Nhiều Sprite2D cùng pivot hoặc track AnimationPlayer | Thay trang bị được, tăng node, draw call, lỗi xuyên lớp và lệch khớp. |
| Cutout | Scene Node2D, các phần con và AnimationPlayer | Có thể tái sử dụng chuyển động. Cần chuẩn trục, phân lớp, kiểm mép và dáng ở zoom thấp. |
| Skeletal 2D | Skeleton2D, Bone2D, Polygon2D khi cần biến dạng | Tốn công gán trọng số. Đo chi phí CPU/GPU, lỗi biến dạng và số quân khả dụng trên thiết bị đích. |

Chỉ thử công nghệ mới ở một đợt mỹ thuật riêng sau khi có yêu cầu chuyển động, số hướng, mức tái dùng, mật độ quân và thiết bị đại diện. So cùng cảnh, zoom, AI nhanh, thao tác và điều kiện đo. Kiểm silhouette, chân chạm nền, trượt khi hành quân, frame time, bộ nhớ, tải và kích thước gói. Một clip lặp không phát `animation_finished` như clip một lần. Không chờ tín hiệu đó để giải quyết chiến đấu.

## Căn cứ lựa chọn

- [Godot Resources](https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html) và [ResourceLoader](https://docs.godotengine.org/en/stable/classes/class_resourceloader.html) giải thích chia sẻ, cache và phụ thuộc. Dùng Inspector và cấu hình chỉ đọc. Không để bảng mặc định kéo cả gói tùy chọn.
- [Scene organization](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html) hỗ trợ để scene cha nối phụ thuộc. [Bài thực hành chiến thuật của GDQuest](https://www.gdquest.com/library/tactical_rpg_movement/) tách board, đường đi và overlay. Dự án đã có vai trò tương ứng trên lưới hex. Không mang thuật toán, code hay hình vào repo. [Giấy phép demo](https://github.com/gdquest-demos/godot-2d-tactical-rpg-movement/blob/main/LICENSE) phân biệt mã MIT và art CC BY-NC-SA 4.0.
- [Sprite animation](https://docs.godotengine.org/en/stable/tutorials/2d/2d_sprite_animation.html), [AnimatedSprite2D](https://docs.godotengine.org/en/stable/classes/class_animatedsprite2d.html), [cutout](https://docs.godotengine.org/en/stable/tutorials/animation/cutout_animation.html) và [skeleton 2D](https://docs.godotengine.org/en/stable/tutorials/animation/2d_skeletons.html) là căn cứ về khả năng engine. Chưa có bằng chứng hiệu năng hay duyệt mỹ thuật cho lựa chọn mới.
