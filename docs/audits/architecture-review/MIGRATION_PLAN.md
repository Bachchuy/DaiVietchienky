# G2 · Kế hoạch chuyển tiếp và quay lui

[Quyết định D1–D4](DECISION_REGISTER.md) · [Kiến trúc B](TARGET_ARCHITECTURE.md) · [Phép kiểm](VERIFICATION_PLAN.md)

**Chốt Architecture Audit ở mốc dev B5c `1761305` ngày 20/12/2026.** B6 đã rà nguồn. [V7 còn chặn](VERIFICATION_PLAN.md#b6). Khi thay asset, kiểm lại nguồn, trạng thái duyệt, liên kết và bộ lọc theo V7. Trước phát hành, bắt buộc đạt V7 trên cả gói Web và Android. Không tự tái tạo registry, không sinh art, không xóa hoặc đưa gói local vào Git. Không chạy export trong đợt audit.

**Mốc 19/12/2026** · B1 thử 40101. B2 chuyển 11 loại còn lại cùng thuyền và animation chung. B3 tách 18 liên kết chân dung. Rà soát B2–B3 đã kiểm trường hợp thiếu chân dung và sửa briefing. B4 tách 13 liên kết còn lại của công trình và chiến thuật. Xem [đối chứng từng lô](VERIFICATION_PLAN.md).

Để quay lui riêng B4, hoàn tác commit B4 về trạng thái `bf7709e` cho 12 Def, ContentIcons, BattleAudioManager, các test và tài liệu cùng lô. Giữ bản sửa B2–B3. Chạy lại import và `--assets` trên gói đủ. Bản thiếu placeholder sẽ lại mất khả năng nạp registry ở mốc này.

**B5a, 19/12/2026** · Mốc vào `a48427c`. Tách cấu hình công trình và vật thể trang trí tại [MapVisuals](../../../game/battle/map/map_visuals.tres). Đổi thử trên bản sao cấu hình, nạp lại cảnh và kiểm lại liên kết cũ. Để quay lui, hoàn tác riêng commit B5a gồm bảng, ba script tiêu thụ, kiểm thử và tài liệu. Import và chạy lại `--assets`. B4 sẽ lại báo lỗi nạp khi thiếu tấm atlas công trình hoặc địa hình. Không phục hồi hay ghi đè tệp đồ họa.

**B5b, 19/12/2026** · Mốc vào `d28bfa7`. Chuyển vùng cắt của thẻ và bảng chi tiết vào [terrain_catalog.tres](../../../ui/battle_hud/terrain_catalog.tres). Thử thay ảnh theo ID trong bản sao, khởi động lại từng phép thử và phục hồi nguyên cấu hình. Muốn quay lui riêng B5b, hoàn tác commit của lô gồm TerrainCatalog, thao tác nạp ở TerrainInfoCard, kiểm thử và tài liệu. Import lại, chạy `--suite=map_view,hud,smoke,ui_design` và `--assets`. Giữ nguyên MapVisuals, TileSet và ảnh vật lý.

**B5c, 19/12/2026** · Mốc vào `cd12593`. Chuyển nhạc, hiệu ứng trận, âm chiến thuật mặc định và âm UI vào [audio_cues.tres](../../../game/audio/audio_cues.tres). Đổi từng khóa trong bản sao rồi khởi động lại, phục hồi cấu hình và so kết quả giải mã với bản đầu. Để quay lui, hoàn tác riêng commit B5c gồm AudioCues, hai nơi phát âm, kiểm thử và tài liệu. Import lại, chạy `--suite=juice,smoke,unit_visuals,placeholder_assets_content` và `--assets`. B5b có thể báo lỗi nạp khi thiếu clip con của nhóm ngẫu nhiên. Giữ nguyên tệp âm và bus.

## Trình tự và điểm dừng

Mỗi lô là một tập thay đổi độc lập trên cùng nhánh feature từ mốc đã kiểm. Trước khi làm, so Git và hash lại với mốc được giao. Chỉ nối các tài nguyên vốn đã có. Chi phí nhỏ/vừa/lớn theo số điểm tiêu thụ và mức phối hợp, không phải dự báo thời gian.

| Lô và ưu tiên | Phạm vi thay đổi đề nghị | Điều kiện đi tiếp ngoài kiểm tra chung | Tài liệu cùng lô và quay lui |
|---|---|---|---|
| **B0 · High · nhỏ** | Ghi phép đối chứng theo ID, bảo vệ load registry, frame và đường dẫn ghép. Xác nhận test gói tốt và gói lỗi trong thư mục tạm. Giới hạn ở tests, tools kiểm tra nếu cần. | V0, V1, V2 ghi đúng hai ca đỏ G0 mà không làm đỏ luồng dev đủ file. Strict vẫn chặn. Không biến lỗi hiện tại thành hành vi mong đợi vĩnh viễn. | README ghi cách chạy và thiếu gói. ASSETS ghi phạm vi kiểm. Hoàn tác riêng test và hướng dẫn mới. |
| **B1 · High · vừa** | Chỉ 40101. Bảng hồ sơ đơn vị đầu tiên, thay ba binding của lính giáo và gỡ cạnh bắt buộc trong unit_view.tscn. UnitLayer, UnitView, FX, inspector và recruit dùng chung kết quả. Không đổi công thức, thời lượng hay các ID khác. | V1–V4. Khi đủ gói, khớp từng resource cũ. Khi chỉ thiếu frame lính giáo, registry và scene vẫn nạp, mô phỏng giữ nguyên, dev có chỉ báo dự phòng và phép kiểm đủ gói báo thiếu. Bản không có cả thư mục vẫn bị chặn bởi ID khác. | ASSETS ghi 40101, GDD 12/13 ghi ranh giới đã đạt. Hoàn nguyên ba binding, scene, view, FX, HUD và test chuyển tiếp cùng nhau. |
| **B2 · High · vừa** | Sau khi chấp nhận B1, chuyển 11 loại quân còn lại theo nhóm, 33 binding. Đưa thuyền vận chuyển và animation chung về cấu hình trình diễn, giữ thứ tự ưu tiên. | V1–V4 cho từng nhóm, đủ 12 loại quân, lục quân lên/xuống thuyền, hải quân, phản kích, chết, AI nhanh và undo. Kiểm không còn cạnh media trong TroopDef đã chuyển. | ASSETS và mô tả hiển thị ở GDD 10/11. Khôi phục nhóm cuối và consumer tương ứng về mốc đã đạt. |
| **B3 · High · vừa** | Tách chân dung 11 tướng rồi 7 mục Codex theo hai không gian ID. Giữ 11 binding clean trong nhóm và 7 binding local. Đồng bộ ghim tướng, thoại, tutorial, inspector, bổ nhiệm, hàng tướng, campaign và briefing. | V1–V3, V5. Thiếu một chân dung không làm hỏng registry. Kiểm tướng bị bắt, sở hữu, đối thủ và portrait cùng tướng xuất hiện ở nhiều màn. | ASSETS và GDD 12. Hoàn nguyên theo nhóm ID với mọi nơi dùng, không sửa profile người chơi. |
| **B4 · High · vừa** | Tách 11 icon công trình cùng icon và âm chiến thuật. Giữ icon Capital hiện có. Sau lô này không còn 67 cạnh media từ 42 Def. | V1–V3, V5. Lặp ca không có placeholder, nạp registry, khởi tạo cả 7 màn và save/load phải đạt. Kiểm tra thiếu gói vẫn từ chối nghiệm thu đồ họa đầy đủ. | ASSETS, GDD 12/13. Hoàn nguyên binding facility và tactic đồng bộ. Không thay chi phí, HP hay hiệu ứng. |
| **B5 · Medium · chia nhỏ** | Chỉ nếu cần đổi độc lập bộ trình diễn. B5a tách bảng hình công trình và prop khỏi thông số bộ cũ. B5b giữ nguồn luật terrain, tách vùng cắt HUD khỏi kích thước tấm ảnh. B5c gom đường dẫn âm theo sự kiện ngay trong bộ phận audio. | V2, V3, V5, V6 cho từng phần. Đổi thử một binding bằng cấu hình tạm từ tài nguyên sẵn có, khôi phục ngay. Không đổi path tài nguyên thật, thuật toán vẽ, bus hay số lượt RNG. | ASSETS, GDD 10/11. Mỗi phần khôi phục bảng cũ và consumer tương ứng. Bỏ qua phần không chứng minh được nhu cầu. |
| **B6 · Critical trước release · riêng** | Đối chiếu file ngoài sáu thư mục, tài nguyên bắc cầu, bảng dev, trạng thái duyệt, filter hai preset và gói thực. Không làm trong G0–G2. | V7. Giữ chặn khi còn nguồn legacy. Chỉ kiểm định release sau khi có đủ tài nguyên hợp lệ và được phép build. | ASSETS, TASKS, DECISIONS theo P6-T2. Nếu sai, giữ chặn và quay về mốc dev, không phát hành. |

Nếu chưa được phép đổi hợp đồng test, dừng trước khi gỡ trường mà test đang đọc. Không sửa assertion thành chấp nhận null. Không cấy đường dẫn vào Sim hoặc UI để vượt kiểm tra. Không lấy một bộ khung trống làm bằng chứng đã bảo toàn hình.

### Quy tắc quay lui

1. Ghi mốc Git, file bẩn có sẵn, diff thuộc lô, checksum, UID và bộ save thử trước lô. Tách patch của lô khỏi thay đổi người dùng. Không tự commit.
2. Nếu thay đổi ngoài phạm vi, UID không khớp, mất ID, sai RNG, bản đồ, luồng thao tác hoặc phát sinh lỗi load, dừng lô và mọi lô phụ thuộc. Giữ log, thu nhỏ ca lỗi. Nếu giả định G2 sai, trình bằng chứng và xin duyệt lại.
3. Khi chỉ đổi binding, chọn lại hồ sơ đã được duyệt ở phiên bản trước và nạp cảnh mới. Nếu đổi hợp đồng, dùng patch đảo đúng lô cho cả mã, binding, metadata mới, test và mô tả. Kiểm tra xung đột trước, không reset cây làm việc hoặc ghi đè chỉnh sửa khác.
4. Chạy lại phép thử từng thất bại và đối chứng mốc trước. Không tuyên bố rollback thành công nếu chưa đối chiếu dữ liệu và tài nguyên. Không dùng fallback dev làm rollback cho release.

## Vòng đời của từng phiên bản tài nguyên

| Trạng thái | Cho phép và bằng chứng để chuyển |
|---|---|
| **legacy** | Gói đang duy trì hành vi cũ, được phép đúng phạm vi nội bộ của nó. Giữ nguyên path, import và quyền hiện có. Không tự nâng lên approved. |
| **experimental** | Thử tách biệt, có nguồn và người phụ trách. Chưa vào danh sách dùng mặc định. Xem xét lên candidate khi xác định ID, phiên bản, đầu vào, đầu ra và hash. |
| **candidate** | Có hồ sơ nguồn, bằng chứng quyền sử dụng cần kiểm, pivot, scale, hành vi và kết quả thử. Chỉ dùng trong bản kiểm định có chủ đích. Không đạt thì trả về experimental. |
| **approved** | Có người và ngày duyệt cho đúng mục đích, bằng chứng kỹ thuật, mỹ thuật và quyền sử dụng. Được chọn theo ID ở phạm vi đã duyệt. Duyệt nội bộ không tự cấp quyền phát hành. |
| **deprecated** | Đã có bản thay được chấp nhận hoặc bị rút. Chặn binding mới, giữ lịch sử và khả năng quay lui nếu quyền còn cho phép. Không tự xóa. |

Phân loại theo phiên bản và phạm vi, không theo tên thư mục. Giữ sổ ASSETS.md và manifest offline sẵn có. Mỗi thay đổi cần khóa miền, ID logic, revision hoặc SHA-256, nguồn và quyền, tài nguyên đầu ra, UID nếu có, trạng thái, người duyệt và bản quay lại. Không buộc runtime đọc TOML. Khi thay từng ID, bảo đảm chỉ một cấu hình mặc định hợp lệ cho từng vai trò và ngữ cảnh. Khi thay nhóm, chỉ chuyển cả nhóm sau khi mọi ID trong nhóm đạt. Sau khi thay toàn subsystem, xác minh không còn cạnh cũ rồi mới đề nghị chuyển trạng thái.

Ví dụ thực tế ở [manifest Mông Đồng](../../../assets_clean/gpt_bach_dang/manifests/dv_mong_dong.toml). ID 40201 có trong registry, hash source và output khớp. Trạng thái `preview_pending_visual_approval`, anchor còn ước lượng. Xếp vào khu vực thử nghiệm khi lập kế hoạch, chưa duyệt dùng, không đổi file và không dùng nó thay hình tàu.

## Mapping đề nghị

**Old path → new path của mọi file hiện có là giữ nguyên.** Di chuyển quan hệ giữa ID và media. Dòng dưới chỉ định nơi lưu quan hệ mới, không chuyển file ảnh, âm thanh hay scene. Tên mới là dự kiến của G2.

| Chủ cũ | Chủ binding đề xuất |
|---|---|
| `data/defs/troops/*.tres`, mặc định của `game/battle/units/unit_view.tscn` | `game/visuals/units/unit_visuals.tres` chứa hồ sơ theo troop_id và mặc định dev, khai báo kiểu cạnh file này |
| `data/defs/generals/*.tres`, `data/defs/codex/*.tres` | `game/visuals/portraits.tres` với hai bảng riêng theo general_id và entry_id |
| `data/defs/facilities/*.tres`, `data/defs/tactics/*.tres` | `game/visuals/content_icons.tres` cho icon theo miền, âm chiến thuật theo tactic_id ở bộ phận audio |
| `battle_map_view.gd`, `map_prop_layer.gd` | B5a chuyển ảnh, biến thể, tỷ lệ và độ lệch sang `game/battle/map/map_visuals.tres`. |
| `ui/battle_hud/terrain_catalog.gd` | B5b dùng `ui/battle_hud/terrain_catalog.tres` cho ảnh theo TerrainType. Giữ luật trong Sim và cách chọn hình nền của bản đồ. |
| `battle_audio_manager.gd`, `autoload/audio_service.gd` | B5c giữ hai nơi phát âm, tách trường trận và UI trong `game/audio/audio_cues.tres`. Giữ bus và singleton hiện có. |

### Sổ đối chứng trích từ G0

Cột đầu tương đối với `data/defs/`. P là `res://assets_placeholder/gc_rome/`, C là `res://assets_clean/`. Các ký hiệu frames, attack, move tương ứng với sprite_frames, attack_sound, move_sound. Đường dẫn là dữ liệu đối chứng, không dùng làm khóa mới.

| File hiện hữu | Lô · khóa logic | Media phải bảo toàn |
|---|---|---|
| `troops/40101_dai_viet_spear_infantry.tres` | B1 · `40101` | `attack=P/audio/sfx_melee_spear_rand.tres`<br>`move=P/audio/sfx_infantry_move.wav`<br>`frames=P/units/infantry_spearman_frames.tres` |
| `troops/40102_dai_viet_crossbow.tres` | B2 · `40102` | `attack=P/audio/sfx_ranged_bow_rand.tres`<br>`move=P/audio/sfx_infantry_move.wav`<br>`frames=P/units/archer_crossbow_frames.tres` |
| `troops/40103_dai_viet_scout_cavalry.tres` | B2 · `40103` | `attack=P/audio/sfx_melee_spear_rand.tres`<br>`move=P/audio/sfx_cavalry_move.wav`<br>`frames=P/units/cavalry_light_frames.tres` |
| `troops/40104_dai_viet_war_elephant.tres` | B2 · `40104` | `attack=P/audio/sfx_melee_sword_rand.tres`<br>`move=P/audio/sfx_cavalry_move.wav`<br>`frames=P/units/cavalry_elephant_frames.tres` |
| `troops/40201_dai_viet_light_warboat.tres` | B2 · `40201` | `attack=P/audio/sfx_ship_hit.wav`<br>`move=P/audio/sfx_naval_move.wav`<br>`frames=P/units/navy_galley_frames.tres` |
| `troops/40202_dai_viet_fire_boat.tres` | B2 · `40202` | `attack=P/audio/sfx_fire_burn.wav`<br>`move=P/audio/sfx_naval_move.wav`<br>`frames=P/units/navy_galley_frames.tres` |
| `troops/40502_dai_viet_river_ambush.tres` | B2 · `40502` | `attack=P/audio/sfx_melee_sword_rand.tres`<br>`move=P/audio/sfx_infantry_move.wav`<br>`frames=P/units/infantry_swordsman_frames.tres` |
| `troops/40601_siege_trebuchet.tres` | B2 · `40601` | `attack=P/audio/sfx_siege_fire.wav`<br>`move=P/audio/sfx_infantry_move.wav`<br>`frames=P/units/siege_catapult_frames.tres` |
| `troops/40901_dai_nguyen_heavy_warship.tres` | B2 · `40901` | `attack=P/audio/sfx_ship_hit.wav`<br>`move=P/audio/sfx_naval_move.wav`<br>`frames=P/units/navy_galley_frames.tres` |
| `troops/40902_dai_nguyen_flagship.tres` | B2 · `40902` | `attack=P/audio/sfx_ship_hit.wav`<br>`move=P/audio/sfx_naval_move.wav`<br>`frames=P/units/navy_heavy_ship_frames.tres` |
| `troops/40903_dai_nguyen_heavy_cavalry.tres` | B2 · `40903` | `attack=P/audio/sfx_melee_spear_rand.tres`<br>`move=P/audio/sfx_cavalry_move.wav`<br>`frames=P/units/cavalry_heavy_frames.tres` |
| `troops/40904_dai_nguyen_horse_archer.tres` | B2 · `40904` | `attack=P/audio/sfx_ranged_bow_rand.tres`<br>`move=P/audio/sfx_cavalry_move.wav`<br>`frames=P/units/cavalry_archer_frames.tres` |
| `generals/1001_tran_quoc_tuan.tres` | B3 · `1001` | `portrait=C/daiviet/portraits/tran_quoc_tuan.png` |
| `generals/1002_tran_quang_khai.tres` | B3 · `1002` | `portrait=C/daiviet/portraits/tran_quang_khai.png` |
| `generals/1003_tran_nhat_duat.tres` | B3 · `1003` | `portrait=C/daiviet/portraits/tran_nhat_duat.png` |
| `generals/1004_tran_khanh_du.tres` | B3 · `1004` | `portrait=C/daiviet/portraits/tran_khanh_du.png` |
| `generals/1008_tran_thai_tong.tres` | B3 · `1008` | `portrait=C/daiviet/portraits/tran_thai_tong.png` |
| `generals/1009_le_phu_tran.tres` | B3 · `1009` | `portrait=C/daiviet/portraits/le_phu_tran.png` |
| `generals/9001_o_ma_nhi.tres` | B3 · `9001` | `portrait=P/portraits/portrait_05.webp` |
| `generals/9002_thoat_hoan.tres` | B3 · `9002` | `portrait=P/portraits/portrait_03.webp` |
| `generals/9003_toa_do.tres` | B3 · `9003` | `portrait=P/portraits/portrait_06.webp` |
| `generals/9004_ngot_luong_hop_thai.tres` | B3 · `9004` | `portrait=P/portraits/portrait_02.webp` |
| `generals/9005_a_truat.tres` | B3 · `9005` | `portrait=P/portraits/portrait_08.webp` |
| `codex/bach_dang_1288.tres` | B3 · `bach_dang_1288` | `portrait=C/daiviet/portraits/tran_quoc_tuan.png` |
| `codex/bach_dang_938.tres` | B3 · `bach_dang_938` | `portrait=P/portraits/portrait_01.webp` |
| `codex/bach_dang_981.tres` | B3 · `bach_dang_981` | `portrait=P/portraits/portrait_01.webp` |
| `codex/binh_le_nguyen_1258.tres` | B3 · `binh_le_nguyen_1258` | `portrait=C/daiviet/portraits/tran_thai_tong.png` |
| `codex/dong_bo_dau_1258.tres` | B3 · `dong_bo_dau_1258` | `portrait=C/daiviet/portraits/tran_thai_tong.png` |
| `codex/phu_lo_1258.tres` | B3 · `phu_lo_1258` | `portrait=C/daiviet/portraits/le_phu_tran.png` |
| `codex/quy_hoa_1258.tres` | B3 · `quy_hoa_1258` | `portrait=C/daiviet/portraits/le_phu_tran.png` |
| `facilities/academy.tres` | B4 · `Academy` | `icon_texture=P/facilities/facility_academy.tres` |
| `facilities/camp.tres` | B4 · `Camp` | `icon_texture=P/facilities/camp_east_asian.tres` |
| `facilities/capital.tres` | B4 · `Capital` | `icon_texture=C/daiviet/props/dv_hue_citadel.png` |
| `facilities/city.tres` | B4 · `City` | `icon_texture=P/facilities/city_tier_1.tres` |
| `facilities/dock.tres` | B4 · `Dock` | `icon_texture=P/facilities/dock_ship_1.tres` |
| `facilities/farm.tres` | B4 · `Farm` | `icon_texture=P/facilities/facility_farm.tres` |
| `facilities/fort.tres` | B4 · `Fort` | `icon_texture=P/facilities/fort_tier_1.tres` |
| `facilities/granary.tres` | B4 · `Granary` | `icon_texture=P/facilities/facility_farm.tres` |
| `facilities/market.tres` | B4 · `Market` | `icon_texture=P/facilities/facility_market.tres` |
| `facilities/mine.tres` | B4 · `Mine` | `icon_texture=P/facilities/facility_mine.tres` |
| `facilities/temple.tres` | B4 · `Temple` | `icon_texture=P/facilities/facility_academy.tres` |
| `tactics/10001_hich_tuong_si.tres` | B4 · `10001` | `cast_sound=P/audio/sfx_horn.wav`<br>`icon_texture=P/ui/tactic_01.tres` |
