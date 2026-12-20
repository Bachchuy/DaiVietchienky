# G1 · Những ranh giới cần giữ và cần sửa

[Báo cáo chính](SUMMARY.md) · [Số liệu G0](BASELINE.md) · [Đề xuất G2](TARGET_ARCHITECTURE.md)

## Một lỗi nạp lan sang cả trò chơi

Thử trên ba bản sao cùng nguồn. Khi đủ file, năm phép thử dữ liệu qua hết. Khi chỉ thiếu file khung hình của lính giáo, cả năm đều trượt, kể cả bảng cân bằng và công trình. Khi thiếu cả thư mục placeholder, lỗi đầu tiên lại là chân dung trong Codex. Cả ba lần import đều thành công. Xem điều kiện ở [G0](BASELINE.md).

```text
Hướng mũi tên là bên gọi hoặc bên giữ tham chiếu → phụ thuộc
main_menu.tscn → SceneRouter → campaign / briefing / battle.tscn
battle.gd → HUD, FSM, camera, FX, map, UnitLayer → unit_view.tscn → frames lính giáo
FSM / modal → BattleSession → BattleGameController → BattleContext → bản đồ, quân, RNG
                  ├→ AIFactionTurnPlanner          └→ DataRegistry → định nghĩa
                  └→ BattleSaveManager → user://                        ├→ gameplay
BattleSession / scene menu → data/registry.tres ────────────────────────┴→ ảnh và âm thanh
BattleMapState → StageDef.master_map_path → WorldMapDef → HexMath.SQRT3
```

Ví dụ cụ thể ở [40101](../../../data/defs/troops/40101_dai_viet_spear_infantry.tres#L6). Dòng 6 khai báo file kèm UID, dòng 21 gắn vào thuộc tính. Khi file mất, Godot thử lại bằng path rồi dừng nạp định nghĩa và registry. [UnitView](../../../game/battle/units/unit_view.gd#L144) chỉ có thể chọn thuyền, khung riêng hoặc bộ mặc định **sau** khi nạp thành công. [Scene](../../../game/battle/units/unit_view.tscn#L5) còn bắt buộc cùng file mặc định. Chỉ sửa nhánh xử lý null trong view sẽ bỏ sót cả hai cạnh.

## Đồ thị và mức độ chắc chắn

- 111 script trong sáu thư mục runtime. Đối chiếu token tên lớp và hai autoload sau khi bỏ comment và chuỗi nháy kép, bỏ cạnh tự tham chiếu và gộp cặp file trùng. Thu được 544 cạnh gợi ý. Đây là đồ thị tĩnh gần đúng, có cả kiểu tham số và lời gọi. Không suy diễn số lần gọi hoặc vòng đời đối tượng.
- Sim → Data có 65 cặp. Không thấy Sim gọi lớp game/UI, autoload hoặc phụ thuộc SceneTree. UI → Sim có 66 cặp và game ngoài Session → Sim có 30 cặp, gồm đọc ngữ cảnh, kiểu lệnh và hằng số. Ví dụ [modal tuyển quân](../../../ui/battle_hud/recruit_modal.gd#L327) gửi lệnh qua Session. Getter trả đối tượng có thể sửa nên hợp đồng chỉ đọc vẫn dựa vào kỷ luật.
- Data → Sim có một ngoại lệ. [WorldMapDef](../../../data/defs/world_map_def.gd#L121) dùng hằng hình học của HexMath. [BattleMapState](../../../sim/map/battle_map_state.gd#L109) tự tra và nạp bản đồ logic qua chuỗi. Nếu thiếu map, nhánh crop bị bỏ qua, sau đó vẫn áp override. Đây là rủi ro thay đổi gameplay âm thầm suy ra từ mã, chưa thử phá file map. Không dùng chính sách bỏ qua trang trí cho bản đồ logic.
- Bốn cặp tham chiếu hai chiều được đối chiếu tại mã. BattleCommands ↔ BattleCommandFactory có lối gọi tương thích và tạo command con. BattleMapState ↔ BattleMapFog, BattleMapView ↔ BattleMapFacilityLayer và CampaignScreen ↔ CampaignStagePins đều truyền kiểu chủ vào helper. Không có chu trình giữa các `ExtResource` văn bản đã quét. Chưa có bằng chứng lỗi tải do các cặp lớp này, giữ nguyên.
- [Battle](../../../game/battle/battle.gd#L58) tập trung 51 vị trí kết nối signal. FSM tháo kết nối cũ khi bind lại, [FX bridge](../../../game/battle/battle_fx_bridge.gd#L32) kiểm tra kết nối lặp. Giữ vòng đời theo scene, kiểm thử khi vào lại trận. Chưa chứng minh rò bộ nhớ. Bảy script gần 400 dòng không tự tạo lý do tách.

## Đối chiếu trách nhiệm và bất biến

| Miền | Nơi quyết định hiện tại | Điều phải bảo toàn |
|---|---|---|
| Khởi động và chuyển cảnh | `project.godot`, `autoload/scene_router.gd`, `scenes/main_menu.gd` | Router giữ tham số chờ, seed và đích quay lại. Session sở hữu phiên đấu. Không đưa state sống lên singleton. |
| Input và HUD | `battle_input_fsm.gd`, `battle_input_rules.gd`, `battle.gd`, `ui/battle_hud/` | Một chạm tấn công, inspector chỉ đọc, khóa input khi modal/AI, undo có điều kiện. |
| Lượt và lệnh | [Session](../../../game/battle/battle_session.gd#L153), [controller](../../../sim/loop/battle_game_controller.gd#L78), `sim/commands/` | Controller xác nhận và thi hành, phát sự kiện qua callback. Session chuyển thành signal. Không để kết thúc animation quyết định lượt. |
| Di chuyển, tầm nhìn | `sim/math/hex_math.gd`, `sim/map/` | Odd-r ↔ axial, đồ thị AStar2D, chi phí, ZoC, Fog, vị trí quân và footprint do Sim quyết định. Không lấy luật từ pixel. |
| Combat và quân | `sim/combat/`, `BattleContext` | HP, cờ, phản kích, morale, EXP, chết và RNG chiến đấu giữ nguyên. VFX không tiêu thụ RNG này. |
| AI | [AIVisibleMapView](../../../sim/ai/ai_visible_map_view.gd#L17), planner, scorer, director | Lọc quân địch theo tầm nhìn, giữ thông tin công trình như hiện tại, seed AI riêng. Không suy ra toàn bộ AI đã được chứng minh không đọc dữ liệu ẩn. |
| Kinh tế và meta | `sim/economy/`, `sim/campaign/`, `ui/court/` | Phân biệt kho trận với profile, giữ giá, cấp công trình, slot, hàng tướng và mở khóa. |
| Kịch bản | `StageDef`, `sim/scenario/`, controller | Giữ thứ tự trigger, cờ đã chạy, điều kiện thắng/thua, sao và phân chương. |
| Lưu và phát lại | [BattleSaveManager](../../../sim/save/battle_save_manager.gd#L87), controller | Lưu theo ID, hai trạng thái RNG, JSON và bản dự phòng. I/O ở lớp lưu riêng trong Sim. Không đổi schema hay lịch lưu. |
| Trình diễn | `battle_fx_bridge.gd`, `unit_view.gd`, `battle_map_view.gd` | Tách tín hiệu hiển thị khỏi xử lý lệnh. Giữ lớp vẽ, hướng, tướng, fog, AI nhanh và thời điểm giải phóng view. |

## Asset và công cụ

| Điểm nối | Bằng chứng và giới hạn | Kết luận |
|---|---|---|
| Định nghĩa | 55 cạnh trực tiếp trong 30 file. Troop 36, facility 10, general 5, Codex 2, tactic 2. Tính bắc cầu từ registry qua `ExtResource` có 80 file Data kể cả gốc, 56 placeholder, 7 clean. | **High**. Cô lập toàn bộ nhóm gây lỗi. Một đơn vị thí điểm chưa giải quyết clone sạch. |
| Lính và HUD | [Inspector](../../../ui/battle_hud/unit_inspector.gd#L262) tự lấy frame đầu, xử lý atlas. View dùng `idle/move/attack/hurt/die`, đổi `death` sang `die`, thêm animation chung và hẹn giải phóng 0,46 giây. FX lấy âm thanh từ TroopDef. | **High**. Đổi lính phải kiểm tra đồng thời inspector, hành quân, lên thuyền, phản kích, âm thanh và chết. |
| Địa hình và vật thể | [Map view](../../../game/battle/map/battle_map_view.gd#L114) chọn hàng theo cả nước, độ cao, che phủ và bến. GroundPainter dùng màu và shader. [TerrainCatalog](../../../ui/battle_hud/terrain_catalog.gd#L55) cắt ảnh 128×148. [Prop layer](../../../game/battle/map/map_prop_layer.gd#L93) ghép atlas lúc chạy, có hai đường vẽ theo số prop. | **Medium**. Không hợp nhất hình nền và biểu tượng thành cùng một chỉ số bắt buộc. Chưa đo chi phí GPU để biện minh thay renderer. |
| Công trình, UI và audio | Map giữ scale, offset và biến thể trại. 16 hằng đường dẫn ở BattleAudioManager và 2 ở AudioService. UiIcons có bộ nhớ đệm theo khóa. | **Medium**. Giữ API sẵn có. Chỉ chuyển bảng tra liên quan khi cần. |
| Công cụ sinh mẫu | [Seed builder](../../../tools/build_seed_data_tres.gd#L30) ghi lại registry. Dòng 199–210 có 6 tướng, 294–389 trả một màn. Bản chạy có 11 tướng, 7 màn. | **High**. Không chạy builder trên nguồn thật. Chưa có bằng chứng mất dữ liệu. Nếu cần tái sinh, phải có đề xuất riêng và đối chiếu ID trong bản sao. |
| Phát hành | [Auditor](../../../tools/asset_ip_auditor.gd#L40) bắt chuỗi trong sáu thư mục và kiểm vài mục bắt buộc, không duyệt trọn đồ thị hay nội dung gói. Cả hai preset chọn `all_resources`. | **Critical đối với phát hành**. Duy trì chặn. Đường dẫn ghép và gói chưa được kiểm toán đầy đủ. |

Không kết luận file chết từ thiếu tham chiếu tĩnh. Không tìm bằng chứng cần thay Sim, viết lại input, dời thư mục hoặc đổi công nghệ animation. [Phương án G2](TARGET_ARCHITECTURE.md) giới hạn thay đổi vào các phụ thuộc đã có phản chứng.
