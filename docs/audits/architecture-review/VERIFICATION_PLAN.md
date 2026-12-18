# G0 và G2 · Kết quả kiểm chứng và điều kiện nghiệm thu

[Đường cơ sở](BASELINE.md) · [Lô đề xuất](MIGRATION_PLAN.md) · [Quyết định](DECISION_REGISTER.md)

## Đã chạy trên 09e3fc5

Lệnh workspace dùng wrapper cục bộ. Lệnh bản sao dùng đúng Godot 4.7.2 console trong wrapper và `--path` riêng. Không dùng wrapper trỏ cố định về workspace để thử lỗi. Mỗi môi trường có thư mục người dùng riêng.

```powershell
.\godot.cmd --headless --script res://tests/run_tests.gd -- --assets
& $godot --path $copy --headless --editor --quit
& $godot --path $copy --headless --quit-after 8
& $godot --path $copy --headless --quit-after 600 --script res://tests/run_tests.gd -- --suite=data_resources
& $godot --path $full --headless --quit-after 600 --script res://tests/run_tests.gd -- --suite=stress_sim_core
& $godot --path $full --headless --quit-after 600 --script res://tests/run_tests.gd -- --suite=stress_campaign
```

- Workspace đạt 100/100 kể cả asset. Smoke đi qua menu, campaign, briefing, chọn, inspector, hành quân, undo, đánh một chạm, tuyển, chiến thuật, lượt AI và kết quả. Có cả thao tác viewport và gọi trực tiếp FSM. Test profile, session, backup hỏng, replay và kinh tế đều đạt.
- Bản đủ, lần đầu `--suite=stress` chạm timeout ngoài tiến trình 320 giây sau khi log ghi đạt phần chiến dịch và 100 trận AI. Không tính lệnh đó là thành công. Chạy nguyên hai suite riêng, không thay test. Stress lõi **2/2** trong 284,43 giây, chiến dịch **1/1** trong 16,56 giây. Cả hai exit 0, không có ERROR hoặc WARNING. 12 dòng kết quả chiến dịch trùng lần đầu. Thời gian là thời gian thực của tiến trình tại máy kiểm tra.
- [Stress lõi](../../../tests/test_stress_sim_core.gd#L7) chạy 100 trận seed 3000–3099 qua bốn mức khó, rồi replay 50 lượt phe có viện quân. Test replay dài loại `arng` trước khi so. [Replay command](../../../tests/test_battle_commands_and_replay.gd) và phép lưu/nạp G0 kiểm fingerprint đủ hai RNG trong các trường hợp của chúng. Không suy ra đã chứng minh mọi lịch AI.
- Bản chỉ file Git và bản thiếu một frame đều **0/5** ở suite dữ liệu. Đó là lỗi có trước. Bảng [G0](BASELINE.md) phân biệt import, khởi động và tải registry. Không dùng exit code của editor làm tiêu chí duy nhất.

### Kết quả AI đối chứng, độ khó normal

| Màn | Seed | Phe thắng | Vòng | Lý do |
|---|---|---|---|---|
| 10101 | 1258 | F1 | 7 | `defeat_general_and_hold` |
| 10101 | 2258 | F2 | 7 | `general_defeated` |
| 10101 | 3258 | F1 | 5 | `defeat_general_and_hold` |
| 10102 | 1258 | F2 | 5 | `general_defeated` |
| 10102 | 2258 | F2 | 5 | `lose_facility` |
| 10102 | 3258 | F2 | 9 | `player_wiped_out` |
| 10103 | 1258 | F1 | 2 | `capture_facility` |
| 10103 | 2258 | F1 | 2 | `capture_facility` |
| 10103 | 3258 | F1 | 2 | `capture_facility` |
| 10104 | 1258 | F2 | 4 | `general_defeated` |
| 10104 | 2258 | F2 | 5 | `general_defeated` |
| 10104 | 3258 | F1 | 5 | `capture_facility` |

Đây là mốc chống trôi khi đổi tài nguyên. Mẫu không dùng kết luận về cân bằng.

## Tái tạo tập đầu vào

1. Ở mốc sạch, liệt kê `git ls-files -z -- project.godot icon.svg icon.svg.import default_bus_layout.tres export_presets.cfg ASSETS.md scenes ui data autoload game sim tests tools assets_clean`. Sao chép byte trên đĩa vào **thư mục mới trống**, giữ nguyên relative path. Đây là bản 718 file. Không sao chép cache.
2. Tạo bản đủ bằng cùng danh sách cộng mọi file hiện có dưới `assets_placeholder/`. Tạo bản thiếu một file bằng cách bỏ qua `assets_placeholder/gc_rome/units/infantry_spearman_frames.tres` trong lúc sao chép. Không xóa file khỏi nguồn. Với lô sau thêm file mới thuộc lô vào tập so sánh và ghi rõ chênh lệch cho phép.
3. Băm byte của từng file bằng SHA-256. Chuẩn hóa path tương đối dấu `/`, sắp theo thứ tự ký tự tăng, ghép từng dòng `path + dấu cách + hex thường của SHA-256 + LF`. Băm chuỗi UTF-8 không BOM để so số tổng G0. Tách riêng hash gói local để không che mất thay đổi ngoài Git.
4. Đặt APPDATA và LOCALAPPDATA của tiến trình vào thư mục tạm riêng trước khi chạy. Import từng bản. Bản đủ và bản Git được chạy thêm 8 frame. Chạy cùng suite dữ liệu trên cả ba bản. Ghi cả exit code, số suite, test, SCRIPT ERROR, ERROR, cảnh báo UID và lỗi tài nguyên.
5. Probe tạm chạy hai lần trong tiến trình độc lập trên bản đủ. Đo trước và sau `ResourceLoader.load("res://data/registry.tres")`, sau đó đọc `OS.get_static_memory_usage()`. Với mỗi StageDef, khởi tạo `BattleGameController.start_battle(stage, reg, 1258)`. SHA-256 của `ctx.compute_state_fingerprint()` cho cột trạng thái. Duyệt y ngoài, x trong, lấy `map_state.get_terrain(HexMath.odd_r_to_axial(Vector2i(x, y)))`, thêm vào PackedInt32Array rồi băm `str(array).sha256_text()`. Lưu bằng BattleSaveManager vào `user://audit_<stage_id>`, nạp lại vào BattleContext mới và so chuỗi fingerprint nguyên vẹn. Sau đó gọi auditor hai chế độ và nạp lần lượt các file gd, tres, tscn, gdshader của tập đầu vào.
6. Giữ bản save G0 làm đầu vào chỉ đọc cho phép thử bản mới. Không chỉ thử ghi và đọc bằng cùng phiên bản mới. Fingerprint không bao trọn fog, thứ tự lệnh, từng cờ kịch bản, vị trí UI hoặc mọi trường profile. Đối chiếu riêng khi chuyển lô.

## B0 · Đối chứng trước khi đổi nơi giữ tài nguyên

Ngày 18/12/2026, 971 đầu vào khớp G0 trước khi sửa. B0 chỉ thêm kiểm thử và hướng dẫn. Bản đủ đạt 102/102 với `--assets`, bao gồm nguyên 100 ca G0, hai phép kiểm mới và dev audit. Không có ERROR hay WARNING. Strict chặn đúng 79 lượt và hai preset. Cả hai bản thiếu file đều trượt 5/5 ở `data_resources` như G0, kể cả khi chỉ bỏ qua một frame. Không đưa kết quả lỗi này vào test như tiêu chí vĩnh viễn.

Nạp 425/425 file, đối chiếu 7 cặp hash trạng thái và địa hình, đọc lại 7 bản lưu của G0 và kiểm 7 bản ghi mới. Cả 12 tổ hợp AI trong `--suite=stress_campaign` khớp bảng trên. Test bảo vệ 40101 đã chạy với binding trực tiếp cũ trước khi chuyển phép kiểm sang hồ sơ theo D3.

## Điều kiện cho G3 và G4

| Mã | Thử nghiệm | Đạt khi |
|---|---|---|
| **V0 · phạm vi** | HEAD, trạng thái, diff staged/unstaged, untracked, hash gói local, UID, import, config, preset, class và autoload | Chỉ thay file đã duyệt trong lô. Tên, ID và UID hiện hữu không đổi. Không có bản sinh lại registry hoặc thay đổi asset vật lý. So riêng mọi khai báo liên kết được chuyển với sổ 67 mục. |
| **V1 · nạp và gói** | Import cô lập, nạp file thật, chạy 3 ca G0. Thêm gói thử thiếu atlas con, sai kiểu, trùng khóa, thiếu clip, sai hoa thường. | Bản đủ không lỗi. Bản hỏng bị kiểm tra gói phát hiện đúng khóa. Sau B1, riêng ca thiếu frame 40101 phải còn nạp được registry và scene. Sau B4, ca không có placeholder phải nạp được toàn bộ luật. Không yêu cầu test đủ hình đạt trên bản cố ý thiếu hình. |
| **V2 · mô phỏng** | Cùng phiên bản, seed, dữ liệu. So 7 cặp hash, tập ID và trường luật từng Def, replay, save cũ, backup, kết quả AI. | Khớp hoàn toàn mốc G0 cho cùng đầu vào. Không drift RNG chiến đấu hoặc thứ tự lệnh. Không sửa seed, test hoặc output để hợp thức hóa sai lệch. |
| **V3 · luồng** | Chọn suite liên quan trong lúc làm, chạy bộ chung khi chốt. Smoke, undo khi có/không lộ fog, AI nhanh, pause, tải lại, vào lại trận. | Bản đủ giữ toàn bộ hành vi đã qua, không bỏ trường hợp cũ. Mỗi thao tác sinh đúng một lệnh và không hiện kẻ địch ẩn. Không chờ animation để kết thúc lệnh. |
| **V4 · lính** | 40101 cạnh quân chưa chuyển, inspector, tuyển, ghim, cờ, lên tàu, quay lại bờ, attack/hurt/die, âm hành quân và tấn công. | So đúng path, UID nếu có, clip, frame, loop, hướng và âm với bản cũ. Thuyền đúng ở smoke dòng 211. Một binding thử không đổi quân khác. Không giữ hình cũ sau bind lại. |
| **V5 · nhóm** | Đổi thử từng nhóm bằng fixture tạm đã có. So thoại, thẻ tướng, Codex, công trình, biến thể trại, tactic và preview terrain. | Chỉ khóa được chọn thay đổi. Đổi lại và tải cảnh mới trả đúng bản trước. Chi phí, fog, chủ sở hữu, HP, biến thể theo ngữ cảnh và hiệu ứng không đổi. |
| **V6 · máy thật** | Chạy cùng thiết bị, độ phân giải, 10101 seed 1258, mật độ quân, đường camera, zoom và hoạt ảnh. Tách lần đầu và sau làm nóng. | Báo số mẫu, median/p95 frame time, thời gian tải, bộ nhớ đỉnh, draw call, CPU/GPU và kích thước gói. Mục tiêu dự án 60 FPS, khoảng 16,67 ms mỗi frame. Nếu bất lợi lặp lại vượt dao động baseline, dừng để đo lại và trình quyết định. |
| **V7 · release** | Kiểm graph ngoài sáu thư mục, UID, đường dẫn ghép, bộ lọc và nội dung gói Web/Android khi được phép. | Hiện phải chặn. Tương lai cần zero placeholder, không chứa bản thử, nguồn thô hoặc tài nguyên chưa được phép, đối chiếu cả nội dung gói, mở và lưu/nạp trên thiết bị. |

**Kỷ luật test.** Khi làm một phần, chọn `--suite=data_resources,unit_view,smoke` cho pilot hoặc bộ lọc tương ứng. Khi chốt lô chọn một lần bộ chung với `--assets` nếu tác động asset. Không tính test trùng, không lặp full ngay sau targeted chỉ để tăng số. V0–V3 áp dụng mỗi lô, V4–V7 theo phạm vi. Đối chiếu stress ở mốc thí điểm và chốt chuyển đổi hoặc khi có nghi vấn trôi trạng thái. Đối chiếu xem test thực sự được runner chọn. Chưa có quyền sửa test chạm hợp đồng cũ nếu D3 chưa duyệt.

**Chưa kiểm chứng.** Chưa F5, thử trình duyệt hay Android, đo FPS, thử bản export hoặc nạp save lịch sử ngoài bộ thử. Khi được phép kiểm tra hình, mở màn 10101, chọn lính giáo và đối chiếu với bảng tuyển. Di chuyển qua sông rồi quay về bờ, thử zoom và fog. Lưu, vào lại trận và kiểm tra đúng tướng, âm thanh và trạng thái. Không ký nghiệm thu thay người duyệt hình.

Căn cứ kỹ thuật cho phép kiểm là [quy trình import](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/import_process.html), [ResourceUID](https://docs.godotengine.org/en/stable/classes/class_resourceuid.html) và [tùy chọn export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html) của Godot. Metadata nguồn, cache, tham chiếu bằng chuỗi và nội dung gói cần được kiểm riêng.
