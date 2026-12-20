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

## B1 · Đối chiếu ngày 18/12/2026

Trước khi đổi nơi đọc, nạp cả hai đường dẫn trên cùng bản sao. 12/12 loại quân dùng cùng đối tượng SpriteFrames, âm tấn công, âm di chuyển và cùng atlas, vùng ảnh thu nhỏ. Probe đầu tiên gọi UI trước khi autoload sẵn sàng, báo lỗi biên dịch dù tiến trình trả 0. Kết quả đó bị loại. Phép so trên chạy lại sau khi SceneTree khởi tạo, không có lỗi.

| Trường hợp | G0 / B0 | B1 |
|---|---|---|
| Đủ gói, bao gồm asset | 100/100 và 102/102 | 104/104, 22 suite. Import workspace và bản sao thành công. Bộ lọc data_resources, unit_visuals, unit_view, smoke, placeholder_assets đạt 25/25 trên bản sao. Không cộng lại các ca trùng. |
| Thiếu riêng frame 40101 | Mỗi bản 0/5 dữ liệu | 5/5 dữ liệu. Gói placeholder trượt 2/9, báo file và ID. |
| Thiếu sheet con cùng metadata import | Chưa đo tại G0 | 5/5 dữ liệu. Gói placeholder trượt 2/9. Probe nạp cưỡng bức mọi resource thấy đúng một file hỏng là bộ frame trỏ tới sheet đã bỏ qua. Auditor dev chỉ quét path nên vẫn trả true ở ca này. |
| Chỉ có file Git | 0/5 dữ liệu | 0/5, vẫn thiếu chân dung Codex và các tài nguyên ngoài B1. |
| Đủ gói, dev / strict | 489 lượt path, 79 placeholder | 490 lượt, 77 placeholder. Dev đạt, strict vẫn chặn placeholder và thiếu exclude trên Web lẫn Android. Trong data còn 52 lượt thay vì 55. |

- **V0.** So SHA-256 5.191 file ban đầu, chỉ 10 file mã, test, scene và định nghĩa đúng phạm vi thay đổi trong tập đó. Giữ byte của assets_clean, 253 file placeholder, sidecar và UID có sẵn. 590 tham chiếu ExtResource văn bản có đích đúng hoa thường, cả 40 khai báo có UID đều khớp. 359 UID nguồn phân biệt. 40101 chỉ bỏ ba khai báo media và ba phép gán tương ứng. Không đổi các trường luật.
- **V1.** Hai tiến trình trên bản đủ nạp 429/429 file. Phép kiểm gói từ chối từng lỗi được tiêm riêng trong bộ nhớ gồm trùng hồ sơ, sai kiểu tài nguyên, thiếu clip attack và sai hoa thường. Kiểm cũ trên TroopDef vẫn áp dụng với 11 loại quân. Riêng 40101, test dữ liệu kiểm đã tách ba trường, test gói kiểm đúng tài nguyên bên mới, UID, atlas, 40 frame, FPS, loop và vùng HUD. Không dùng chỉ riêng 5 test dữ liệu để kết luận đủ gói.
- **V2.** Bản đủ, bản thiếu frame và bản thiếu atlas cùng khớp 7 cặp hash G0 ở seed 1258. Mỗi bản nạp lại được cả 7 save của G0 và 7 lần ghi mới. Không dùng file lưu cá nhân.
- **Stress sau B1.** Lõi 2/2 gồm 100 trận AI và replay 50 lượt phe, 308,78 giây. Chiến dịch 1/1 trong 19,37 giây. Cả 12 dòng kết quả khớp G0 về màn, seed, phe thắng, vòng và lý do. Giới hạn so RNG của replay dài vẫn như ở G0.
- **V3–V4.** Thử headless màn 10101 với đủ gói, thiếu frame và thiếu sheet. Kiểm hiện thân, hướng, ghim tướng, HUD, zoom, thuyền và lên bờ, chết, vào lại trận và 8 đơn vị bị che. Mỗi ca nhận đúng bốn yêu cầu phát stream khi mô phỏng sự kiện hành quân, đánh và hai chiều phản kích. Kiểm bằng bộ ghi lời gọi, không nghe loa thật. Hai ca thiếu phát cảnh báo 40101, vẫn giữ lọc fog, không giữ sprite cũ. Đổi thử hồ sơ bằng tài nguyên sẵn có trong bộ nhớ không thay đổi quân khác.
- **Giới hạn.** Hai mẫu B1 nạp registry trong 871405 và 1023547 µs, cùng 303188683 byte bộ nhớ tĩnh ngay sau nạp. Có tác vụ chạy đồng thời. Chưa kết luận về tốc độ, RAM đỉnh hay hiệu năng hiển thị. Chưa kiểm định F5, Web, Android, export hoặc công nghệ animation tương lai.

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

## B2 · Kết quả đối chiếu

- B1 và B2 đều đạt 104/104, 22 suite với --assets. Bộ kiểm gói đối chiếu 12 ID, path, UID có sẵn, crop HUD, clip, tốc độ và số frame. 33 liên kết chuyển khỏi 11 TroopDef.
- Probe 429 file nạp thành công. 7 fingerprint, hash terrain và save cũ/mới khớp B1. Đối chiếu byte cho thấy asset và trường luật giữ nguyên.
- Nhóm lục quân đạt kiểm tra headless cho từng ID. Kiểm tra cuối cho 40101 và bốn ID hải quân đạt luồng thuyền, phản kích, chết, HUD, fog và bốn yêu cầu phát âm. Kiểm tra nhanh AI và undo nằm trong smoke.
- Bản sao thiếu cavalry_light_frames vẫn đạt 5/5 dữ liệu. Probe ép nạp file bị bỏ qua nên báo một lỗi dự kiến. Auditor và kiểm gói phải báo thiếu. Lần import thử trùng UID đã sửa ở bản thử và nhập lại sạch. Probe quan sát đầu có lỗi sinh mã, đã sửa và chạy lại.
- Strict vẫn chặn placeholder và hai preset. Chưa kiểm F5, nghe âm thật, Web/Android hay FPS. B3 chưa triển khai.

## B3 · Đối chiếu chân dung

- Godot headless với --assets đạt 106/106, 23 suite, so với B2 104/104. Bộ lọc portraits, data_resources, smoke, session, hud, tran_campaign, ui_design đạt 26/26.
- Kiểm 18 đường dẫn theo bản B2, hai không gian ID và trường hợp thiếu ảnh. Đối chiếu 18 Def giữ nguyên mọi trường ngoài portrait. Không đổi asset, UID hay sim.
- Chưa kiểm trực quan F5, Web hoặc Android. B4 chưa triển khai.

## Rà soát B2–B3 trước B4 · 19/12/2026

Mốc `9fd1134` khớp origin, chỉ có `tests/test_portraits.gd.uid` chưa vào Git. Giữ nguyên UID này. SHA-256 tài nguyên trong hai thư mục asset khớp bản đo trước B2.

- **B2.** Bỏ đọc lại ba trường media trống của TroopDef trong UnitVisuals. Tra âm với đầu vào null trả null. Kiểm lại 12 bộ tài nguyên theo bảng cố định và chạy lại luồng 40101, 40103, 40202, 40902 trên màn 10101. Mỗi ca ghi nhận 4 yêu cầu phát âm và 8 đơn vị ẩn. Thiếu frame 40103 trên bản sao vẫn có token, không lộ quân.
- **B3.** Test mới đổi người nói trên cùng một briefing đã bắt được ảnh cũ của 1001. Bản thiếu `tran_thai_tong.png` và frame 40103 còn báo hai lỗi khi nạp scene và chỉ đạt 4/5 test dữ liệu. Gỡ ảnh bắt buộc của scene, gán lại cả khi kết quả null. Kiểm tra đầy đủ chân dung theo path và ID nằm trong suite portraits, dữ liệu kiểm các trường portrait rỗng. Đối chiếu slot, hàng tướng, đổi ảnh riêng từng bảng và ghim, thoại, inspector qua chuỗi 1008 → 9004 → 1001 → 9001 → 1008.
- **Sau sửa.** 52/52 kiểm tra liên quan. Toàn bộ `--assets` đạt 107/107 trong 23 suite so với 106/106 ở B3. Import sạch trên bản sao và workspace với APPDATA riêng. Lỗi safe save trước đó không ghi tên tệp, chưa xác định nguyên nhân. Giữ nguyên thiết lập lưu an toàn. Bản đủ nạp 426 tệp gd, tscn, tres với 0 lỗi. Phép đo này không tính 6 gdshader ở phép đo B2.
- **Thử lỗi.** Thiếu cả hai tệp hoặc chỉ ảnh 1008 đều đạt 5/5 dữ liệu, 7/7 hash trạng thái và terrain khớp B1–B2, nạp save G0 và save mới thành công. Riêng thiếu ảnh 1008, hai phép kiểm ảnh từ chối đúng ID và hai khóa Codex dùng chung. Bản không có thư mục placeholder vẫn 0/5 trước B4. Probe đầu giả định ghim của 1008 luôn hiện đã được tách ca khi chính ảnh đó thiếu. Probe thoại chạy lại sau khi autoload sẵn sàng.

## B4 · Đối chiếu với G0 và mốc rà soát `bf7709e` · 19/12/2026

Godot 4.7.2 headless. Bản sao chỉ chứa các thư mục chạy game, test và tệp cấu hình cần thiết, dùng cache import và thư mục người dùng riêng. Bỏ tệp khi sao chép, giữ nguyên mọi tài nguyên trong workspace. Bản đủ và bản thiếu cả gói được import mới bằng `--headless --editor --quit`.

| Điều kiện | Kết quả thực đo | Đánh giá |
|---|---|---|
| Bản đủ trước khi gỡ liên kết | 11 biểu tượng công trình, thẻ và âm 10001 ở hai nơi cùng trả về đúng 13 đối tượng Godot | Cho phép chuyển kiểm tra gói sang chủ mới |
| Bản đủ sau B4 | Nạp 435/435 tệp gd, gdshader, tres, tscn. Bộ liên quan trong lúc làm đạt 27/27. Chốt `--assets` đạt 110/110 trong 24 suite, không ERROR hay WARNING | Đạt V1 và V3, gồm smoke, AI, undo, HUD, thẻ địa hình, fog và luồng dùng chiến thuật |
| Không có `assets_placeholder/` | Trước B4, dữ liệu 0/5, lỗi đầu ở `city_tier_1.tres`. Sau B4, dữ liệu 5/5. Nạp đủ 113 tệp Data và Sim. Bản sao mới đạt 18/18 với `--suite=data_resources,economy,commands,save,controller` | Đạt phần luật. `--suite=placeholder_assets_content,release_export` từ chối gói, 4/4 test báo lỗi đúng dự kiến |
| Chỉ thiếu `infantry_spearman_frames.tres` | 5/5 dữ liệu, 434/434 tệp còn lại nạp được. Cảnh báo 40101, token, 8 đơn vị bị ẩn và 4 yêu cầu phát âm. Kiểm tra gói báo thiếu | Duy trì hành vi B1 |
| Bỏ hai tấm `facilities_atlas.webp` và `tactic_cards_atlas.webp` cùng tệp import | 10/10 dữ liệu và kinh tế. Tra tài nguyên thiếu phụ thuộc hoặc sai kiểu trả null, Capital còn nguyên. Kiểm tra gói từ chối cả 3 ca | Đạt giới hạn B4. Khi dựng trại, lớp bản đồ cũ vẫn nạp trực tiếp AtlasTexture và báo lỗi vì thiếu tấm ảnh |
| Cố ý đổi hoa thường `facility_market.tres` trong cấu hình bản sao | 1/3 test nội dung phát hiện lỗi ngay trên Windows. Đã phục hồi nguyên cấu hình. Bản đủ đạt 3/3 | Phát hiện sai đường dẫn |

**V2 · Luật và save.** Với seed 1258, bản đủ, bản thiếu cả gói và bản thiếu frame 40101 đều khớp trực tiếp 7 dấu vân tay trạng thái và 7 hash địa hình G0. Mỗi bản đọc được 7 save G0 và ghi rồi đọc đúng 7 save mới. Chạy riêng `stress_sim_core` đạt 2/2, `stress_campaign` đạt 1/1 trên bản sao có mã runtime trùng bản chốt. 12 kết quả chiến dịch khớp bảng G0 ở trên. Giữ giới hạn so sánh `arng` của replay dài đã ghi ở G0.

**V5 · Thay thử.** [Test gói B4](../../../tests/test_placeholder_assets_content.gd) kiểm đường dẫn, UID có sẵn và vùng atlas. Đổi Farm rồi khôi phục, Granary vẫn dùng ảnh cũ. Đổi thẻ và âm 10001 trên cấu hình thử, giữ âm `cast_skill`. Đổi trại phe 1 → 2 → 1, kiểm sprite theo phe, HP 75 và biểu tượng nội dung riêng. Giữ HUD, âm nút, chi phí, hồi chiêu, hiệu ứng và replay của Hịch Tướng Sĩ. Không thêm lệnh phát âm hoặc hiển thị mới.

**Đối chiếu tĩnh.** So với `09e3fc5`, nội dung 42 Def khớp sau khi loại đúng 67 khai báo media và phép gán tương ứng (36 quân, 11 tướng, 7 Codex, 11 công trình, 2 chiến thuật). Duyệt 80 tệp từ registry qua ExtResource không tới thư mục asset, game hoặc UI. 527 đường dẫn ExtResource đúng hoa thường, 34 UID tham chiếu khớp đích, 363 UID riêng biệt. SHA-256 của 573 tệp tài nguyên và metadata khớp trước rà soát. Không đổi Sim, preset hay seed builder.

**Giới hạn.** Kiểm tra IP dev qua trên gói đủ. Strict vẫn chặn 76 tham chiếu placeholder (trước B4 là 77) và hai preset thiếu quy tắc loại trừ. Đây là số tham chiếu do auditor ghi nhận, có thể dùng chung tệp. Chưa F5, nghe âm thật, đo FPS, thử Web/Android hoặc export. Dừng trước B5.

## B5a · Hình công trình và vật thể bản đồ · 19/12/2026

**Đạt phạm vi B5a trên máy kiểm thử.** Bộ liên quan 25/25 ở B4, 29/29 sau chuyển. Chốt `--assets` đạt 114/114 trong 25 suite so với 110/110 ở B4. Không ERROR hoặc WARNING trên bản đủ. Import riêng và nạp 438/438 tệp nguồn và tài nguyên Godot thuộc danh sách kiểm. Dừng trước B5b.

### Phương pháp đối chứng B5a

- Mốc `a48427c` khớp GitHub. Trước khi sửa, toàn bộ SHA-256 trong danh sách tệp chạy và kiểm thử trùng bản chốt B4. Hai bản dùng Godot 4.7.2, import riêng và thư mục người dùng cô lập. Giữ nguyên Sim, cấu hình xuất, seed builder, ảnh, âm và UID hiện có.
- **V1, V3.** Dùng `--suite=map_view,placeholder_assets,smoke` trên B4 và trong lúc làm B5a. Giữ kiểm tra đường dẫn ghép, City và Capital ở nơi sở hữu mới. [Bộ kiểm B5a](../../../tests/test_placeholder_assets_map.gd) đối chiếu từng loại với bảng cũ, thứ tự 77 biến thể, tỷ lệ, độ lệch, UID tấm ảnh và vùng cắt hợp lệ. Kiểm gói đủ bằng `--assets`.
- **V5.** Đổi riêng City sang hình Fort trên bản sao cấu hình rồi khôi phục. Kiểm vị trí, tỷ lệ, màu khi vỡ tường, hình Fort và thẻ City. Đổi biến thể đầu của high_mountain, giữ nguyên mountain_range dùng chung ảnh, các biến thể khác và bản gốc. Nạp lại trên cùng lớp, kiểm vùng cắt để bắt trường hợp dùng cache của bộ trước. Giữ phép thử đổi phe trại 1 → 2 → 1, HP, thẻ địa hình và fog.
- **Đối chiếu cảnh.** 10/10 ca khớp SHA-256 các thuộc tính sprite, bảng vùng ảnh, mảng đỉnh, UV, màu, chỉ số mesh và công trình. Gồm bản đồ thế giới (12.362 vật thể, 43 mesh, 3 thành lớn), cả 7 màn và dữ liệu thử 600 sprite / 601 vật thể ở 2 mesh. Đây là so sánh dữ liệu vẽ, chưa duyệt mỹ thuật từng pixel.
- **Thử mất atlas.** Sao chép thiếu `facilities_atlas.webp`, `terrain_atlas.webp` cùng hai tệp import, giữ nguyên các AtlasTexture. Cả hai bản đều bị `--suite=placeholder_assets_content` từ chối. Trên B4 có 255 dòng `ERROR:`, một phụ thuộc có thể gây nhiều dòng lỗi. Trên B5a, bộ kiểm vẫn đỏ nhưng không còn lỗi nạp từ engine. Thử riêng 10101 cho thấy cả 4 công trình còn đúng ô, tên, vị trí cờ, dấu thành và trạng thái mô phỏng. Thiếu trang trí thì bỏ qua cả ở chế độ mesh. Probe đầu sai khai báo kiểu, đã sửa và chạy lại.

- **V2.** B4, B5a đủ gói và B5a thiếu toàn bộ placeholder đều khớp 7 hash trạng thái và 7 hash địa hình G0 ở seed 1258. Trên từng bản, 7 save G0 và 7 save mới nạp đúng. Bản thiếu toàn bộ gói nạp 113/113 tệp Data và Sim, đạt 18/18 với `--suite=data_resources,economy,commands,save,controller`. Có replay, AI và undo trong bộ chung. Không chạy lại stress dài của B4 trong lô trình diễn này.
- **Đối chiếu tĩnh và IP.** Toàn bộ 83 lượt chọn ảnh bản đồ (53 đường dẫn riêng) khớp B4 theo đúng thứ tự. SHA-256 của 573 tệp tài nguyên và metadata giữ nguyên. 528 ExtResource đúng đường dẫn, 34 UID tham chiếu khớp đích, 365 UID riêng biệt. Auditor dev qua. Strict vẫn chặn hai preset và 156 tham chiếu placeholder. Trước đây chỉ đếm hai tiền tố thư mục, nay đếm đủ 82 đường dẫn placeholder ở bảng, nên 76 − 2 + 82 = 156. Không thêm asset.

### V6 · Đo B4 và B5a trên cùng máy

Windows, Ryzen 5 6600H, RTX 2050, Godot 4.7.2 OpenGL Compatibility, cửa sổ ngoài vùng làm việc 1280 × 720, tắt VSync, audio Dummy. Màn 10101, seed 1258, 19 đơn vị, 90 vật thể, 4 công trình, hoạt ảnh mặc định. Cùng đường camera theo chỉ số khung, zoom 0,60–1,30. Mỗi lần khởi tạo tiến trình mới, tạo trận, đo vòng đầu 180 khung rồi hai vòng nóng 360 khung. Không xóa cache hệ điều hành. So dấu vân tay đầu và cuối của cả 20 tiến trình. Không đo song song hai bản.

Mỗi ô thời gian ghi trung vị / p95 (ms) theo thứ hạng gần nhất cho p95. Thời gian khung đo giữa hai tín hiệu `frame_post_draw` liên tiếp, khung đầu tính từ khi tạo xong trận. CPU và GPU là thời gian render viewport từ [RenderingServer](https://docs.godotengine.org/en/stable/classes/class_renderingserver.html#class-renderingserver-method-viewport-get-measured-render-time-cpu). CPU ở đây chỉ tính phần vẽ.

| Đại lượng, số mẫu mỗi bản | B4 | B5a |
|---|---:|---:|
| Nạp đồng bộ scene, registry, tạo trận, 10 | 3586,01 / 4684,08 | 3719,68 / 4732,83 |
| Khung đầu tiên, 10 | 81,41 / 1507,87 | 85,32 / 103,54 |
| Vòng đầu gồm khung đầu, 1.800 | 3,00 / 9,63 | 3,68 / 9,96 |
| Sau làm nóng, 3.600 | 2,95 / 4,92 | 3,02 / 5,06 |
| CPU render nóng, 3.600 | 1,52 / 2,77 | 1,55 / 2,80 |
| GPU render nóng, 3.600 | 0,72 / 1,41 | 0,76 / 1,41 |
| Draw calls nóng, 3.600 | 157 / 194 | 157 / 194 |
| Đỉnh bộ nhớ tĩnh Godot lớn nhất, byte | 122.813.075 | 122.827.307 |

- Đợt 1 gồm 4 cặp luân phiên, trung vị vòng đầu 2,89 → 4,47 ms, p95 nóng 5,10 → 5,52 ms. Dừng để đo lại 6 cặp, đảo thứ tự bản chạy trước. Trung vị vòng đầu 3,03 → 3,19 ms, p95 nóng 4,75 → 4,49 ms. Trung vị vòng đầu B5a của 5/6 lượt đo lại nằm trong khoảng B4 cùng đợt. Chưa thấy bất lợi lặp lại nhất quán ngoài dao động baseline. Bảng giữ đủ hai đợt, kể cả hai khung đầu B4 trên 1 giây.
- Mỗi bản có 10 khung đầu vượt 16,67 ms và 0/3.600 khung nóng vượt ngưỡng. Chưa kết luận đạt 60 FPS trên thiết bị đích. Không chạy export theo giới hạn G2 nên chưa có kích thước gói Web/Android hay số đo trên thiết bị đó.
- Lần thử script ban đầu tải BattleScreen trước autoload. Đã chuyển sang khởi tạo sau autoload. Khi thoát ngay sau hai frame, cả B4 và B5a từng báo còn `bgm_battle.mp3` và 6 đối tượng âm thanh. Xác định bằng log verbose. Tất cả lượt trong bảng đều chờ 350 ms sau khi giải phóng scene, ngoài thời gian đo, không có ERROR hoặc WARNING. Mã âm thanh giữ nguyên. Chưa giải quyết việc thoát nhanh của audio.

- Dung lượng mã và tài nguyên văn bản của các thư mục chạy game (`.gd`, `.tscn`, `.tres`, `.gdshader`, ngoài hai thư mục asset) từ 994.039 lên 998.847 byte. Phép đo này không dự báo dung lượng bản xuất. Để quay lui xem [kế hoạch B5a](MIGRATION_PLAN.md).

## B5b · Ảnh xem trước địa hình · 19/12/2026

**Mốc B5a.** `d28bfa7` khớp origin. SHA-256 của 995 tệp trong danh sách đối chứng khớp lần chốt B5a. Godot 4.7.2 trên các bản sao có cache import và thư mục người dùng độc lập. Giữ phương thức gọi của thẻ địa hình và bảng chi tiết. Dùng cùng ảnh sạch cho 10 vùng `AtlasTexture` của [TerrainCatalog](../../../ui/battle_hud/terrain_catalog.tres).

### Kiểm chứng chức năng

- **V1, V3.** Chạy `--suite=map_view,hud,smoke,ui_design`. Baseline 17/17, sau khi thêm [kiểm tra tài nguyên và HUD](../../../tests/test_battle_ui_and_fx_terrain.gd) đạt 20/20. Kiểm tra mở thẻ bằng thao tác trên ô, nút chi tiết, fog, undo và AI nằm trong bộ hiện có. Dùng `--assets` cho bản chốt.
- **V5.** Thử 10 ID đúng, ID âm và 999, mỗi ID có hai trạng thái khám phá và hai trường hợp tên địa danh. So tài nguyên, UID, vùng cắt, lề, lọc, hiển thị, tiêu đề, phòng thủ, di chuyển và hiệu ứng giữa hai phiên bản. Khớp 48/48 ca trên cả thẻ và bảng chi tiết. ID 9 giữ hàng 13. ID âm và ô chưa khám phá không có ảnh. Giữ cách hiển thị ảnh đồng bằng của B5a cho ID dương ngoài danh sách. Mất liên kết của ID hợp lệ thì ẩn ảnh.
- **Thử thay và quay lại.** Đổi riêng FOREST sang `ic_city.tres` 64 × 64 trên bản sao, nạp lại tiến trình. Chỉ hai ca FOREST đã khám phá thay đổi ảnh. Nội dung giữ nguyên. Đẩy vùng cắt núi cao vượt đáy ảnh một pixel, chỉ hai ca núi cao đã khám phá mất hình. Bộ kiểm nhận ra cả hai cấu hình sai. Trả lại tệp nguyên gốc và nạp lại, 48/48 ca khớp. Ảnh rời cũng được thử trong bộ nhớ.
- **Thiếu tấm ảnh.** Bỏ `terrain_hex_atlas.png` và tệp import khi tạo bản sao. Hai màn HUD hiển thị chữ và ẩn ảnh đúng như B5a trong 48/48 ca. Bộ kiểm gói từ chối. Đây chỉ là kiểm tra HUD cô lập. TileSet của bản đồ dùng chung tấm ảnh bắt buộc, chưa thể dùng phép thử này để kết luận trận đầy đủ chạy được khi mất tấm đó.
- **Bản đồ.** Khớp dữ liệu vẽ 10/10 ca so với B5a, gồm bản đồ thế giới, 7 màn, 600 sprite và 601 vật thể vẽ bằng mesh. Không thay thuật toán, phép đổi tọa độ, vùng logic, dữ liệu TileSet hay cấu hình B5a.
- **V2.** So sánh trực tiếp với G0 ở seed 1258. Cả 7 dấu vân tay trạng thái và 7 hash địa hình khớp. Đọc đúng 7 save cũ, ghi và đọc lại 7 save mới. Bản thiếu toàn bộ placeholder đạt 21/21 (18 kiểm tra dữ liệu và mô phỏng cùng 3 kiểm tra HUD) với `--suite=data_resources,economy,commands,save,controller,battle_ui_and_fx_terrain`. Replay, lệnh, AI và undo có trong các bộ kiểm. Không lặp stress dài trong lô chỉ đổi ảnh HUD.
- **Tệp và IP.** 530 đường dẫn ExtResource đúng cả hoa thường, 35 UID tham chiếu khớp, 366 UID riêng biệt. SHA-256 của 573 tệp ảnh, âm, tài nguyên liên quan và metadata giữ nguyên. Bảng tên, mô tả hiệu ứng và hàm `get_terrain_details` giữ nguyên nội dung. Không sửa Sim, data, map, scene, luồng âm thanh, preset hay công cụ. IP dev đạt, strict còn 156 tham chiếu placeholder và 2 preset thiếu quy tắc loại trừ.
- **Kết quả chốt.** Nạp 440/440 tệp trong danh sách nguồn. `--assets` đạt 117/117 trong 26 suite, không có ERROR hay WARNING. Mốc B5a đạt 114/114 trong 25 suite. Dừng trước B5c.

### V6 · Độ trễ khi mở thẻ và thời gian khung hình

Dùng lại phép đo B5a trên cùng máy và cùng cấu hình. Trong cả hai bản, thêm thao tác hiển thị thẻ FOREST ngay sau khi tạo trận 10101 seed 1258. Xác nhận đang dùng đúng vùng ảnh và thẻ hiển thị. Đo thời gian đồng bộ của riêng thao tác này, đồng thời tính cả chi phí khởi tạo HUD và mở thẻ vào tổng thời gian nạp. Giữ 19 đơn vị, 90 vật thể và 4 công trình. Đối chiếu trạng thái trận và RNG trước và sau 540 khung hình.

- **Lần thử đầu.** Đọc danh mục lần đầu khi mở thẻ làm tăng thời gian thao tác từ 0,78 lên 4,13 ms theo trung vị 6 cặp chạy. Cả 6 lần B5b đều vượt giá trị lớn nhất của B5a trong đợt đó. Dừng nghiệm thu cách nạp này. Chuyển thời điểm đọc cùng danh mục sang lúc khởi tạo TerrainInfoCard, vẫn dùng chung cho cả hai nơi.
- **Đo lại.** Chạy thêm 6 cặp tiến trình trên hai bản, đổi thứ tự bản chạy trước. Mỗi lần gồm một vòng đầu 180 khung và 360 khung sau làm nóng. Dùng Windows, Ryzen 5 6600H, RTX 2050, Godot 4.7.2 OpenGL Compatibility, 1280 × 720 ngoài vùng làm việc, VSync tắt, audio Dummy, camera và zoom 0,60–1,30 như B5a. Hai đợt đo tách riêng. Bảng sau giữ đủ 6 cặp của bản chốt, gồm cả hai lượt cuối chậm ở cả hai bản. Trung vị / p95, đơn vị ms trừ khi ghi khác.

| Phép đo và số mẫu mỗi bản | B5a | B5b |
|---|---:|---:|
| Tổng nạp đến khi mở thẻ, 6 | 3863,45 / 7011,83 | 3290,80 / 7325,70 |
| Riêng lời gọi mở thẻ lần đầu, 6 | 0,92 / 2,83 | 0,79 / 2,32 |
| Khung đầu sau khi mở thẻ, 6 | 93,52 / 220,82 | 89,77 / 180,41 |
| Vòng đầu, 1.080 | 4,49 / 10,08 | 4,17 / 9,97 |
| Sau làm nóng, 2.160 | 3,70 / 6,54 | 3,23 / 6,79 |
| CPU render viewport nóng, 2.160 | 2,04 / 3,76 | 1,70 / 3,82 |
| GPU render viewport nóng, 2.160 | 1,06 / 1,94 | 0,86 / 2,02 |
| Draw calls nóng, 2.160 | 170 / 207 | 170 / 207 |
| Bộ nhớ tĩnh đỉnh lớn nhất, byte | 122.830.482 | 122.850.317 |

Trong 1.080 khung vòng đầu, B5a có 7 và B5b có 8 khung vượt 16,67 ms. Sau làm nóng, mỗi bản có 1/2.160 khung vượt ngưỡng. Hết bất lợi lặp lại của lần mở thẻ đầu. P95 nóng tăng 0,25 ms, nằm trong dao động giữa các lượt. Thời gian nạp và khung đầu biến động lớn, chưa đủ bằng chứng kết luận tăng tốc hay bảo đảm 60 FPS. Chưa duyệt hình thủ công hoặc đo Web/Android. Không chạy export theo G2, chưa có kích thước gói.
Dung lượng tệp nguồn văn bản chạy game `.gd`, `.tscn`, `.tres` và `.gdshader` ngoài hai thư mục asset tăng từ 998.847 lên 1.001.022 byte. Xem [cách quay lui riêng B5b](MIGRATION_PLAN.md).

## B5c · Âm theo sự kiện · 19/12/2026

**Mốc B5b `cd12593`.** Git sạch trên `feature/p6-architecture-audit`. SHA-256 của 998 tệp đầu vào khớp bản chốt B5b. Dùng Godot 4.7.2, cache và thư mục lưu riêng cho từng bản. Các phép thử thay và bỏ tệp dưới đây đều dùng bản sao. [Phạm vi và quay lui](MIGRATION_PLAN.md).

### Đối chứng chức năng

- **V0.** Hai nơi phát âm từng giữ 18 đường dẫn riêng biệt. [AudioCues](../../../game/audio/audio_cues.tres) chứa 21 liên kết tới cùng 18 đường dẫn. `capture` dùng cùng tệp với `occupy`, `cast_skill` và chiến thuật 10001 dùng cùng tệp với `horn`. Đổi một khóa không còn cần sửa điểm phát. Bài kiểm B4 dùng trực tiếp tên tệp `sfx_occupy.wav` thay cho hằng số đã gỡ, giữ nguyên kỳ vọng.
- **V1.** Import sạch, nạp 443/443 tệp so với 440/440. 531 đường dẫn ExtResource khớp cả hoa thường, 35 UID tham chiếu khớp và 368 UID riêng biệt. Giữ nguyên UID cũ và SHA-256 của 573 tệp asset cùng metadata, Sim, data, scene, bus và preset. IP dev đạt với 581 đường dẫn kiểm tra. Strict vẫn chặn vì số lượt tham chiếu placeholder tăng từ 156 lên 159 do ba liên kết tách riêng ở trên, cùng hai preset thiếu loại trừ.
- **V2.** Seed 1258, 7 cặp hash trạng thái và địa hình khớp G0, đọc được 7 save G0, ghi và đọc lại 7 save mới. Chiến dịch `stress_campaign` đạt 1/1, 12 dòng kết quả khớp G0 và B4. `stress_sim_core` đạt 2/2 trong 541,3 giây, gồm 100 trận AI và replay 50 lượt. Bài replay dài loại `arng` khi so theo thiết kế hiện tại. So save và trạng thái trước, sau chuỗi gọi âm giữ cả hai RNG.
- **V3.** `--suite=juice,smoke,unit_visuals,placeholder_assets_content,placeholder_assets_audio` đạt 17/17 ở B5b (5 suite), 20/20 ở B5c (6 suite). Bộ `--assets` tại workspace đạt 120/120 trong 27 suite so với 117/117 trong 26 suite tại B5b. Không ERROR hoặc WARNING trên bản đủ.
- **V4 và V5.** So lại 40101, 40103, 40202 trong hai bản. Mỗi loại giữ 4 luồng âm và 8 ca ẩn, không lỗi. Khớp 48/48 ca thẻ và bảng chi tiết địa hình, 10/10 ca dữ liệu vẽ với B5b.

### Âm và các tình huống lỗi

- So 17 sự kiện trận, 2 thao tác UI, chiến thuật 10001 và 3 trạng thái nhạc. Khớp đường dẫn, UID, loại, độ dài, cấu hình và trọng số của 3 nhóm ngẫu nhiên có 9 clip. Giữ bus UI 6 kênh, SFX 24 kênh, nhạc −10 dB, âm nhấn −2 dB. Trên gói đủ, `gunfire` và `naval_gun` bị chặn năm 1399, cho phép năm 1400. Khóa lạ vẫn dùng tiếng kiếm. Dấu vân tay gồm RNG không đổi sau chuỗi gọi.
- Giải mã riêng từng tệp bằng [AudioStreamPlayback.mix_audio](https://docs.godotengine.org/en/stable/classes/class_audiostreamplayback.html#class-audiostreamplayback-method-mix-audio). Mẫu thử 8.192 khung đầu của nhạc còn im lặng, nên đo lại cả hai bản với tối đa 441.000 khung mỗi tệp hoặc hết độ dài tệp nếu ngắn hơn. Cả 23 WAV và 1 MP3 có tín hiệu và khớp SHA-256 của phần đã giải mã. Không suy ra đã so toàn bộ bản nhạc hay nghe qua loa.
- Lần lượt trỏ `capture` sang `victory`, `cast_skill` sang `occupy` và `click` sang `cancel` rồi nạp lại từng bản sao. Mỗi lần chỉ khóa được chọn đổi âm. Bộ kiểm gói báo sai ở cả ba cấu hình. Phục hồi nguyên byte sau mỗi lần. Log 27 tài nguyên sau phục hồi khớp từng byte với B5b và B5c ban đầu.
- Bỏ `sfx_ui_cancel.wav` và `sfx_sword_2.wav` cùng tệp import. B5b thoát mã 0 nhưng ghi 30 lỗi và 6 cảnh báo. B5c bỏ qua âm hủy và nhóm kiếm thiếu clip, còn 22 tài nguyên truy cập được, không lỗi hoặc cảnh báo khi chạy. Bộ kiểm gói phát hiện đúng hai âm thiếu. Đường dẫn sai kiểu cũng trả về null trong ca thử độc lập.
- Viết sai hoa thường của `sfx_level_up.wav` gây cảnh báo và bị từ chối đúng khóa. Đổi tên `capture` thành `occupy` tạo khóa trùng, còn 16 khóa. Lần đầu bộ kiểm báo thiếu `capture` nhưng bài thử thay âm còn truy cập trực tiếp khóa đã mất, gây lỗi script. Đã sửa thao tác đọc ở bài thử và kiểm thêm số khóa UI. Chạy lại vẫn từ chối cả hai cấu hình sai, không còn lỗi script. Phục hồi gói đủ đạt 3/3.
- Bỏ toàn bộ placeholder. Nạp 113/113 tệp Sim và data, 7 màn và save vẫn khớp. `--suite=data_resources,economy,commands,save,controller,battle_ui_and_fx_terrain` đạt 21/21. Phép thử âm trả 0 tài nguyên, trạng thái giữ nguyên. `--suite=placeholder_assets_audio,release_export` trượt 4/4 như dự kiến. Chưa xác nhận chơi đầy đủ khi thiếu cả hình và âm.

### V6 · Windows có gọi âm

Sáu cặp chạy đảo thứ tự trên Ryzen 5 6600H và RTX 2050, GL Compatibility, cửa sổ 1280 × 720, tắt VSync, driver âm thanh Dummy. Màn 10101, seed 1258, 19 quân, 90 vật thể, 4 công trình, thẻ rừng mở, cùng đường camera và zoom 0,60–1,30. Mỗi tiến trình chạy 3 vòng × 180 khung, nhận 51 yêu cầu âm trận thành công, gọi UI 6 lần và đi qua 3 trạng thái nhạc. Log sự kiện và trạng thái trận khớp. Đo lại B5b với cùng chuỗi gọi âm. Số liệu là trung vị / p95, p95 lấy theo hạng làm tròn lên.

| Phép đo và số mẫu mỗi bản | B5b | B5c |
|---|---:|---:|
| Nạp cảnh, vào trận và mở thẻ, 6 (ms) | 3.247,08 / 3.625,91 | 3.378,14 / 3.753,67 |
| Khung đầu, 6 (ms) | 80,51 / 128,20 | 87,40 / 123,26 |
| Vòng đầu gồm khung đầu, 1.080 (ms) | 3,67 / 8,02 | 3,71 / 8,37 |
| Hai vòng sau, 2.160 (ms) | 3,02 / 5,91 | 3,02 / 5,80 |
| Draw call sau làm nóng | 170 / 207 | 170 / 207 |
| CPU dựng hình sau làm nóng (ms) | 1,58 / 2,95 | 1,58 / 2,83 |
| GPU sau làm nóng (ms) | 0,75 / 1,51 | 0,77 / 1,47 |
| Bộ nhớ tĩnh đỉnh Godot (byte) | 122.857.446 | 122.860.683 |

Vòng đầu có 8 → 10 khung vượt ngân sách 60 FPS. Hai vòng sau đều có 0/2.160 khung vượt. Trung vị nạp tăng 131 ms, các lượt đo hai bản có khoảng dao động chồng lấn. Khung đầu vẫn chậm. Chưa đủ bằng chứng kết luận tăng tốc hoặc bảo đảm 60 FPS. Giữ khoảng chờ 350 ms sau phép đo ở cả hai bản vì hiện tượng nhạc chưa giải phóng khi thoát nhanh từng gặp ở B5a. Chưa xử lý vòng đời phát âm hay nghe trên thiết bị thật.

Nguồn văn bản chạy game theo cách tính B5b tăng từ 1.001.022 lên 1.001.480 byte. Không xuất gói theo G2, chưa có dung lượng bản xuất hoặc phép đo Web/Android. Dừng trước B6.

<a id="b6"></a>
## B6 · Đối chiếu nguồn trước phát hành · 20/12/2026

**V7 chưa đạt.** Đã kiểm nguồn và cấu hình tại `1761305`. Giữ chặn Web và Android. Chưa có bộ thay thế được duyệt đầy đủ. Không có bản xuất tại hai đường dẫn cấu hình, không chạy export và chưa thử gói trên thiết bị. P6-T2 và DEC-034 còn mở.

### Từ bảng trình diễn tới tệp con

Tại mốc vào, local và GitHub khớp, cây làm việc sạch. So SHA-256 của 1.003 tệp đầu vào với B5c, gồm 573 tệp asset và metadata. Godot 4.7.2 import bản sao đầy đủ với thư mục lưu riêng. `AssetIpAuditor.audit_project(false)` đạt với 581 lượt đường dẫn. `audit_project(true)` chặn 159 lượt placeholder và cả hai preset thiếu `assets_placeholder/*`. Đây là kết quả mong đợi của [bài kiểm dev](../../../tests/test_release_export.gd).

`--suite=release_export,tran_campaign` đạt 19/19 trong 5 suite. Chạy `--assets` trên workspace sau khi cập nhật sổ, đủ 120/120 trong 27 suite, tên và kết quả từng ca khớp B5c. Không lỗi hoặc cảnh báo trong hai lượt. Nạp 443/443 tệp thuộc danh sách B5c. Bảy cặp hash trạng thái và địa hình, 7 save G0 và 7 save mới khớp trước và sau. Mã chạy game, bộ kiểm, asset, metadata và hai preset giữ nguyên.

| Cấu hình | Lượt ghi đường dẫn placeholder | Đích trực tiếp riêng | Kể cả tài nguyên con |
|---|---:|---:|---:|
| [Hồ sơ quân](../../../game/visuals/units/unit_visuals.tres) | 38 | 21 | 41 |
| [Chân dung](../../../game/visuals/portraits.tres) | 7 | 6 | 6 |
| [Biểu tượng công trình và thẻ](../../../game/visuals/content_icons.tres) | 11 | 9 | 11 |
| [Bản đồ](../../../game/battle/map/map_visuals.tres) | 82 | 52 | 54 |
| [Âm thanh](../../../game/audio/audio_cues.tres) | 21 | 18 | 27 |
| **Gộp và loại đường dẫn trùng giữa các bảng** | **159** | **96** | **119** |

- Đếm riêng liên kết mềm theo văn bản và phụ thuộc do [ResourceLoader.get_dependencies](https://docs.godotengine.org/en/stable/classes/class_resourceloader.html#class-resourceloader-method-get-dependencies) trả về. Duyệt 629 tài nguyên nguồn, gồm cả bản đồ nhị phân `data/maps/vietnam_master_map.res`. Kiểm 532 liên kết, 35 liên kết có UID khớp đường dẫn và 368 UID riêng biệt. Đối chiếu thêm `project.godot`, bus mặc định, hai cây asset và các tệp kiểm thử, công cụ. Từ registry luật có 80 nút, 0 placeholder.
- [UiIcons](../../../ui/common/ui_icons.gd) ghép tên lúc chạy. Nạp đủ 37 khóa và kiểm cả 37 vùng cắt nằm trong atlas 384 × 448. Sửa số 36 và 384 × 384 cũ trong sổ. Đối chiếu 190 tài nguyên trong `assets_clean/` với [ASSETS.md](../../../ASSETS.md), gồm 108 đường dẫn ghi đầy đủ, 42 tệp style, 37 icon và 3 tên rút gọn. Ghi sổ chưa xác nhận quyền phát hành.

### Phạm vi bộ lọc

Đối chiếu hai [preset](../../../export_presets.cfg) theo [tùy chọn tài nguyên của Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html). Cả hai dùng `all_resources`, không có include bổ sung. Áp mẫu loại trừ trên tập nguồn đo được còn 592/629 tài nguyên ở mỗi nền tảng. Đây là dự báo theo đường dẫn. Chưa đo danh sách tệp thực trong bản xuất, các bản chuyển định dạng hoặc tải động ngoài các trường hợp đã nêu.

| Nhóm cần chặn | Tài nguyên chưa bị bộ lọc loại ở mỗi preset | Bằng chứng |
|---|---:|---|
| `assets_placeholder/gc_rome/` | 191 | 119 tìm đến từ bảng dev, 72 ngoài chuỗi đó gồm 55 `.tres`, 15 WebP và 2 WAV. Không tính thêm 62 tệp `.import`. |
| `assets_clean/hexcrown/` | 56 | Tài nguyên kế thừa tạm theo mục 2.1 của sổ. 111 tệp nếu kể cả metadata. |
| `assets_clean/units/spearman_demo/` | 5 | Bộ thử nghiệm lính giáo. |
| `assets_clean/gpt_bach_dang/processed/` | 1 | SHA-256 của nguồn và ảnh đã xử lý khớp [manifest](../../../assets_clean/gpt_bach_dang/manifests/dv_mong_dong.toml). Trạng thái `preview_pending_visual_approval`, điểm neo ước lượng. Bộ lọc chỉ loại ảnh nguồn trong `source_ai/`. |

Thử trừ trên danh sách nguồn, giữ nguyên hai preset. Chỉ loại 119 tài nguyên đã lần được thì còn 134 tài nguyên tạm hoặc thử nghiệm đã biết. Loại toàn bộ thư mục placeholder vẫn còn 62 ở `assets_clean/`. Không tự gán `approved` theo tên thư mục, hash hoặc vì không tìm thấy liên kết. `Assets/` có `.gdignore` và được loại trong cả hai preset. Tập đầu vào không có `.bin` hoặc `.xml`.

### Điều kiện kiểm lại

Giữ mốc dev B5c. Sau khi có tài nguyên thay thế đã duyệt, kiểm từng khóa và phụ thuộc, giữ nguyên kiểm tra gói lỗi, rà cả tệp ngoài chuỗi tham chiếu và bộ lọc hai nền tảng. Chỉ khi đủ điều kiện và được phép build mới đối chiếu danh mục thật trong từng gói, xác nhận không có nguồn thô, legacy, bản thử hay tệp chưa duyệt, rồi thử vào trận, lưu và nạp lại trên thiết bị. Nếu sai, giữ chặn và quay lại cấu hình dev đã kiểm.

<a id="integration-review"></a>
## Sửa sau review tích hợp · 20/12/2026

Đối chiếu `origin/develop` tại `08faaea`, feature trước sửa tại `09d5dc7` và bản sửa trên cùng nhánh. Hai bài hồi quy mới đều tái hiện lỗi trên mã cũ. Kiểm tra sau sửa cho thấy 10 lần gọi `Portraits.defaults()` dùng 1 bảng thay vì 10. Bảng chỉ giữ các đường dẫn. Khi bỏ riêng hồ sơ 40202 trên bản sao danh mục, UnitView hiện token, không còn hình lính giáo và HUD không giữ ảnh cũ. Giữ ưu tiên thuyền vận chuyển khi lục quân lên tàu. Hồ sơ mặc định chỉ áp dụng khi không truyền TroopDef.

### Chi phí đồng bộ quân trong cảnh trận

Dùng Godot 4.7.2 headless trên Windows, cảnh `battle.tscn`, màn 10101 seed 1258, 19 quân, 3 tướng và 11 quân hiện trên bản đồ. Chạy tuần tự, luân phiên thứ tự ba bản qua ba lượt. Mỗi lượt đo 30 lần gọi `BattleFxBridge._sync_all_unit_views()` sau 4 lần làm nóng, mỗi khung gọi một lần. Bảng ghi trung vị và p95 theo hạng làm tròn lên, tổng cộng 90 mẫu mỗi bản ở giai đoạn không giữ thêm tham chiếu từ script đo.

| Bản | Trung vị (ms) | p95 (ms) |
|---|---:|---:|
| develop | 2,14 | 3,50 |
| Feature trước sửa | 16,06 | 20,75 |
| Feature sau sửa | 1,95 | 2,74 |

Khi script đo giữ rồi thả bảng, trung vị bản cũ lần lượt là 2,80 và 14,84 ms. Bản sửa giữ mức 2,23 và 2,26 ms. Cả 9 tiến trình giữ nguyên dấu vân tay trận và số quân hiện. Kết quả đo chi phí một lần đồng bộ, chưa xác nhận FPS toàn trận hoặc hiệu năng Web và Android.

### Kiểm thử đủ gói và thiếu gói

- Bản đủ đạt 13/13 ca liên quan. `--assets` đạt 122/122 so với 120/120 trước sửa và 100/100 trên develop. Khớp 67 liên kết gốc, 18 trường hợp âm trận, 3 trạng thái nhạc, 10 vùng địa hình và 12 kết quả chiến dịch AI. Cả 7 màn, save cũ và mới khớp mốc review.
- Bản chỉ có Git chạy bộ mặc định đạt 102/102. Trước sửa đạt 95/100 và gặp 2 lỗi script. Sau sửa vẫn có cảnh báo thiếu tài nguyên dev, không có lỗi script. Smoke đi tiếp qua tuyển quân, lên tàu và kết quả trận.
- Với `--assets --suite=unit_visuals,portraits,smoke,court_and_generals` trên bản thiếu cả gói, 5 ca yêu cầu hình vẫn trượt đúng dự kiến. Bản chỉ bỏ chân dung 9004 và tệp import cũng bị 2 ca phát hiện dù không truyền `--assets`. Cả hai phép thử âm tính đều không có lỗi script.
- V7 vẫn chặn phát hành. Không có thay đổi ở Sim, asset, UID, dữ liệu và hai preset.
