# 13 — PHÂN TÍCH NGUYÊN NHÂN GỐC (ROOT CAUSE ANALYSIS)

---

## 1. Các Nguyên nhân Gốc Hệ thống (Meta Root Causes — Giải quyết đồng thời nhiều lỗi)

Phân tích toàn bộ 35 findings cho thấy các vấn đề không rời rạc mà tụ về **5 nguyên nhân gốc chung**:

1. **RC-A — Thiếu cổng kiểm soát tự động sau mỗi lần AI Agent đổi hướng / tinh gọn (`DOC-01`, `TST-01`, `AST-01`, `AST-02`, `AST-03`, `ARC-01`):**
   - Dự án chuyển mục tiêu liên tục (`v3.5 → R1–R5 → P0–P6`, đổi Slice-01 từ Bạch Đằng sang Bình Lệ Nguyên, kéo kinh tế Pha 5 vào Pha 4, xóa 9 file test ở `P4-T3`), nhưng chỉ cập nhật cục bộ `STATE.md`/`DECISIONS.md`, bỏ quên `README.md`, `GDD`, `AGENTS.md`, `ASSETS.md`, `export_presets.cfg`, `tools/build_seed_data_tres.gd` và chưa xây `AssetIpAuditor`.
2. **RC-B — Chiến lược "Placeholder *GC Rome* trong Git" thiếu hàng rào cô lập ngay từ Pha 0 (`SEC-01`, `ARC-04`, `ART-01`, `AST-05`):**
   - Đưa 253 asset thương mại vào nhánh chính dưới `LICENSE` GPL-3.0 và để `BattleEconomy` / `BattleMapView` / `theme.tres` bám chặt vào chúng, khiến mọi thứ trông "đang chạy" nhưng thực tế bị trói chặt vào tài nguyên vi phạm bản quyền và lệch tông mỹ thuật Đại Việt.
3. **RC-C — Tách rời vòng đời trình diễn với thực thi `sim/` đồng bộ & thiếu khóa trạng thái (`ARC-02`, `ARC-03`, `ARC-08`, `UIX-05`, `PRF-02`):**
   - `sim/` thực thi mọi lệnh tức thời nhưng `BattleFxBridge`, `UnitLayer`, `BattleInputFSM` và `BattleCameraController` không có cơ chế đồng bộ vòng đời animation/modal lock thống nhất, dẫn tới xóa `UnitView` trước khi diễn anim chết, lọt phím `Space`/`WASD` qua modal, và AI đồng bộ gây hitch main thread.
4. **RC-D — Nhân bản công thức & rò rỉ dữ liệu giữa `Sim` / `AI` / `Data` (`ARC-01`, `ARC-05`, `GPL-01`, `GPL-03`, `GPL-05`):**
   - `registry.tres` nhúng bản sao nội tuyến thay vì `ExtResource`; `AIUtilityScorer` và `BattleInputRules` tự viết lại logic thay vì dùng 1 nguồn duy nhất từ `CombatResolver` / `BattleMapState`; `CombatResolver` & `HexGridNavigator` thiếu test biên (`terrain_red < 0`, `TurnStart` spawn, `is_in_enemy_coc` visibility).
5. **RC-E — Nhồi độ phức tạp hệ thống trước khi hoàn thiện trải nghiệm dạy luật cốt lõi (`GDS-01`, `UIX-01`, `UIX-02`, `GPL-07`):**
   - Dồn công sức vào 5 phân khu xây thành trong trận 10 lượt, `Mana`/`Tech` chưa có đầu ra, trong khi bỏ qua `UnitInspector` đầy đủ, `CombatLog`, `Tutorial`, phân hóa kỹ năng tướng, và điều khiển cảm ứng mobile.

---

## 2. Bảng Phân tích 11 Trường cho Toàn bộ Issue Critical & High

### `SEC-01` — Tài sản thương mại *GC Rome* được git-track trong repo GNU GPL-3.0
| Trường | Nội dung |
|---|---|
| **Issue ID** | `SEC-01` |
| **Severity** | **Critical** |
| **Confidence** | Confirmed |
| **Evidence** | `LICENSE:1-3`; `assets_placeholder/gc_rome/*` (`253` file git-tracked, `19.21 MB`); `tools/import_rome_placeholders.py:1-10`; `git remote -v` (`github.com/Bachchuy/DaiVietchienky.git`) |
| **Symptom** | Repo mang giấy phép GPL-3.0 đang lưu trữ và phân phối qua Git toàn bộ 253 file hình ảnh, UI, âm thanh tách từ game thương mại *GC Rome*, đồng thời 100% trải nghiệm trận đấu phụ thuộc vào kho này. |
| **Root Cause** | **5 Whys:** (1) Cần hình ảnh tạm chạy P0–P4 → (2) Chạy `import_rome_placeholders.py` tách asset *GC Rome* vào `assets_placeholder/` → (3) Commit vào Git để tiện chia sẻ giữa máy/worktree thay vì để `.gitignore` như `Assets/` → (4) Repo giữ sẵn `LICENSE` GPL-3.0 → (5) Thiếu cổng kiểm soát IP từ Pha 0 (`DEC-030` dời sang Pha 6). |
| **Impact** | Blocker pháp lý cấp cao nhất: vi phạm điều khoản GPL-3.0 và nguy cơ DMCA nếu remote GitHub ở chế độ Public hoặc khi xuất bản build. |
| **Recommendation** | Kiểm tra ngay quyền truy cập remote GitHub (đặt Private nếu đang Public); gỡ `assets_placeholder/gc_rome/` khỏi Git tracking (hoặc đẩy nhanh thay thế 100% bằng asset Đại Việt sạch trước mọi chia sẻ công khai); đưa `AssetIpAuditor` lên P0. |
| **Estimated Effort** | **M** (gỡ Git & cô lập local) / **XL** (thay toàn bộ asset Đại Việt) |
| **Dependencies** | Quyết định của chủ dự án về lưu trữ local vs làm ngay asset Pha 5. |
| **Acceptance Criteria** | `git ls-files assets_placeholder` = `0` (hoặc repo thay sạch bằng `assets_clean/daiviet/`), lịch sử/remote không lộ asset thương mại công khai, `AssetIpAuditor` pass. |

---

### `AST-01` — `AssetIpAuditor` & suite `release_export` chưa tồn tại
| Trường | Nội dung |
|---|---|
| **Issue ID** | `AST-01` |
| **Severity** | **High** |
| **Confidence** | Confirmed |
| **Evidence** | `tests/run_tests.gd:22`; `STATE.md:21`; `AGENTS.md:28`; `docs/gdd/13_asset_pipeline_ip.md:18-20`; `03_suite_alias_check.log:23` |
| **Symptom** | Chạy `--suite=release_export` thất bại (`No matching test files`); không có công cụ nào kiểm tra tự động rò rỉ placeholder, sai hoa/thường `res://` hay đồng bộ `ASSETS.md`. |
| **Root Cause** | Đẩy toàn bộ việc cài đặt `AssetIpAuditor` sang nhiệm vụ cuối cùng `P6-T2`, bỏ trống lớp bảo vệ trong suốt P0–P5. |
| **Impact** | Lọt asset `hexcrown/`, `source_ai/`, lệch `ASSETS.md` (`AST-03`) và nguy cơ lỗi case-sensitive trên Web/Android `.pck`. |
| **Recommendation** | Triển khai `AssetIpAuditor` (chế độ `dev` và `--strict-release`) cùng `tests/test_release_export.gd` ngay ở P0. |
| **Estimated Effort** | **S** |
| **Dependencies** | Cập nhật `ASSETS.md` và `export_presets.cfg`. |
| **Acceptance Criteria** | `.\godot.cmd --headless --script res://tests/run_tests.gd -- --suite=release_export` chạy `EXIT=0` ở chế độ dev và chặn đúng `assets_placeholder/` khi bật `--strict-release`. |

---

### `AST-02` — `export_presets.cfg` lọt `tools/*`, `source_ai/*`, `hexcrown/*` vào `.pck`
| Trường | Nội dung |
|---|---|
| **Issue ID** | `AST-02` |
| **Severity** | **High** |
| **Confidence** | Confirmed |
| **Evidence** | `export_presets.cfg:10,50`; `assets_clean/gpt_bach_dang/source_ai/dv_mong_dong_source.png.import`; `tools/import_rome_placeholders.py:880`; `tools/_build_vnciv_map_manifest.json` |
| **Symptom** | Khi export Web/Android với `export_filter="all_resources"`, các script tool chứa parser nhị phân `BILE`, file JSON `1.01 MB`, ảnh nguồn AI có `.import` và 111 file `hexcrown/` đều bị đóng gói vào `.pck`. |
| **Root Cause** | `exclude_filter` chỉ liệt kê 4 thư mục cũ (`Assets/*,tests/*,.ai/*,docs/*`), không cập nhật khi sinh thêm `tools/` và thư mục thử nghiệm trong `assets_clean/`. |
| **Impact** | Phình dung lượng Web/Android và rò rỉ công cụ/asset nháp vào bản phát hành. |
| **Recommendation** | Bổ sung `tools/*,assets_clean/gpt_bach_dang/source_ai/*,assets_clean/hexcrown/*` vào `exclude_filter` (và `assets_placeholder/*` cho bản release). |
| **Estimated Effort** | **S** |
| **Dependencies** | Không. |
| **Acceptance Criteria** | Kiểm tra danh sách file `.pck` hoặc script `AssetIpAuditor` xác nhận 0 file từ `tools/`, `source_ai/`, `hexcrown/` được phép export. |

---

### `ARC-01` — `data/registry.tres` nhúng nội tuyến gây Dual Source of Truth
| Trường | Nội dung |
|---|---|
| **Issue ID** | `ARC-01` |
| **Severity** | **High** |
| **Confidence** | Confirmed |
| **Evidence** | `data/registry.tres:63-1605`; `data/stages/10101_binh_le_nguyen/stage_10101.tres`; `data/defs/troops/*.tres`; `tools/build_seed_data_tres.gd:58-62` |
| **Symptom** | Toàn bộ dữ liệu `StageDef`, `TroopDef`, `GeneralDef`, `FacilityDef` nằm nhân bản bên trong `registry.tres` dưới dạng `[sub_resource]` thay vì trỏ `ExtResource` tới các file `.tres` rời. Chỉnh `stage_10101.tres` trong Editor không đổi được game. |
| **Root Cause** | Script generator ban đầu gom sub_resource vào 1 file; các đợt sửa tay về sau phải vá trùng cả 2 nơi hoặc bỏ quên một bên. |
| **Impact** | Phá vỡ quy trình Editor-First (`DEC-023`), gây lệch dữ liệu âm thầm khi thêm màn/quân mới ở Pha 5–6. |
| **Recommendation** | Tái cấu trúc `data/registry.tres` dùng 100% `ExtResource` trỏ về `data/defs/**/*.tres` và `data/stages/**/*.tres`, kèm test kiểm tra tính đồng nhất. |
| **Estimated Effort** | **M** |
| **Dependencies** | Rà soát diff giữa `registry.tres` hiện tại và các `.tres` lẻ để giữ bản cân bằng mới nhất (`v0.2.0-slice01`). |
| **Acceptance Criteria** | `registry.tres` không chứa `[sub_resource]` định nghĩa `TroopDef/GeneralDef/FacilityDef/StageDef`; sửa 1 thuộc tính trên `stage_10101.tres` phản ánh ngay khi chạy game. |

---

### `ARC-02` — Xóa `UnitView` trước khi phát FX chết & lệch tên anim `&"die"`/`&"death"`
| Trường | Nội dung |
|---|---|
| **Issue ID** | `ARC-02` |
| **Severity** | **High** |
| **Confidence** | Confirmed |
| **Evidence** | `game/battle/battle_fx_bridge.gd:102-104,141-209`; `game/battle/units/unit_layer.gd:36-42`; `game/battle/units/unit_view.gd:337`; `assets_placeholder/gc_rome/units/infantry_spearman_frames.tres:222` |
| **Symptom** | Khi hạ gục quân địch (hoặc quân công chết do phản công), không có animation chết, không hit-flash, số damage và hạt nổ nhảy sai về tọa độ kẻ tấn công hoặc `(0,0)`. |
| **Root Cause** | `BattleFxBridge` gọi `unit_layer.sync_all_units()` (`queue_free` đơn vị chết ngay lập tức) trước `_handle_attack_fx()`, cộng thêm `UnitView.play_unit_anim` kiểm `&"death"` trong khi `SpriteFrames` đặt tên `&"die"`. |
| **Impact** | Mất hoàn toàn phản hồi thị giác ở khoảnh khắc quan trọng nhất (kết liễu mục tiêu). |
| **Recommendation** | Trì hoãn `queue_free()` `UnitView` tới sau khi phát xong anim `&"die"` + `die_fade`; lấy `target_pos` từ `map_view.axial_to_pixel(target_hex)` thay vì phụ thuộc node còn sống. |
| **Estimated Effort** | **M** |
| **Dependencies** | Không. |
| **Acceptance Criteria** | Unit test/smoke test kiểm tra đòn kết liễu phát đúng `&"die"`, floating text xuất hiện đúng tọa độ `target_hex`, không phát sinh null reference. |

---

### `ARC-03` — Modal đang mở không khóa phím tắt `BattleInputFSM` & `BattleCameraController`
| Trường | Nội dung |
|---|---|
| **Issue ID** | `ARC-03` |
| **Severity** | **High** |
| **Confidence** | Confirmed |
| **Evidence** | `game/battle/battle.gd:132-138`; `game/battle/battle_input_fsm.gd:55-84,180`; `game/battle/battle_camera_controller.gd:138-196` |
| **Symptom** | Khi `PauseModal`, `BriefingModal`, `UnitInspector` hoặc `RecruitModal` đang mở, nhấn `Space` vẫn kết thúc lượt ngầm, `WASD`/cuộn chuột vẫn điều khiển camera, và `Esc` trong modal không có nút Cancel bị bỏ rơi. |
| **Root Cause** | Guard modal chỉ đặt trong `BattleScreen._unhandled_input` cho click chuột trái, chưa đồng bộ sang `BattleInputFSM` và `BattleCameraController`. |
| **Impact** | Người chơi bấm nhầm `Space` khi đang đọc nhiệm vụ hoặc tạm dừng sẽ mất cả lượt chơi. |
| **Recommendation** | Tạo phương thức tập trung `BattleScreen._sync_modal_input_lock()` tắt `fsm.set_process_unhandled_input` và bật `camera.set_camera_locked` khi bất kỳ overlay/modal nào hiển thị. |
| **Estimated Effort** | **S** |
| **Dependencies** | Không. |
| **Acceptance Criteria** | Test giả lập bấm `Space`/`WASD` khi `PauseModal`/`BriefingModal`/`UnitInspector`/`RecruitModal` mở không làm đổi lượt hay di chuyển camera. |

---

### `GPL-01` — `clampi(..., 0, 80)` triệt tiêu phạt sát thương địa hình âm (`SWAMP`, `SHALLOW_RIVER`, `STAKED_WATER`)
| Trường | Nội dung |
|---|---|
| **Issue ID** | `GPL-01` |
| **Severity** | **High** |
| **Confidence** | Confirmed (Reproduced in [12_sim_repro.txt](evidence/12_sim_repro.txt)) |
| **Evidence** | `sim/combat/combat_resolver.gd:186`; `sim/map/battle_map_state.gd:9-12,161-162`; `12_sim_repro.txt` `[REPRO-B]` |
| **Symptom** | Quân đứng trên Đầm lầy (`-10%`), Sông cạn (`-10%`), Bãi cọc (`-15%`) nhận sát thương y hệt đứng trên Đồng bằng (`0%`). |
| **Root Cause** | Code biểu diễn phạt địa hình bằng số âm nhưng lại dùng `clampi(..., 0, 80)` khiến mọi giá trị `< 0` bị kẹp lên `0`. |
| **Impact** | Làm mất giá trị chiến thuật cốt lõi của địa hình bất lợi (đặc biệt là `STAKED_WATER` cho Bạch Đằng và `SHALLOW_RIVER` cho Bình Lệ Nguyên). |
| **Recommendation** | Đổi cận dưới thành `clampi(..., -50, 80)` hoặc tách phạt địa hình âm thành hệ số nhân riêng khỏi trần giảm thương dương `[0, 80]`. |
| **Estimated Effort** | **S** |
| **Dependencies** | Kiểm tra lại cân bằng số liệu màn `10101`. |
| **Acceptance Criteria** | Unit test `test_combat_resolver.gd` chứng minh đứng trên `SWAMP`/`SHALLOW_RIVER`/`STAKED_WATER` nhận sát thương cao hơn `PLAINS` đúng `+10%`/`+15%`. |

---

### `GPL-02` — Quân tăng viện `SpawnReinforcements` ở pha `TurnStart`/`AfterAction` có `current_mp == 0`
| Trường | Nội dung |
|---|---|
| **Issue ID** | `GPL-02` |
| **Severity** | **High** |
| **Confidence** | Confirmed (Reproduced in [12_sim_repro.txt](evidence/12_sim_repro.txt)) |
| **Evidence** | `sim/scenario/scenario_event_manager.gd:236-240`; `sim/loop/battle_game_controller.gd:33-53`; `sim/combat/battle_unit.gd:35,53-79`; `12_sim_repro.txt` `[REPRO-C]` |
| **Symptom** | Mọi đơn vị được triệu hồi bằng sự kiện ở pha `TurnStart` hoặc `AfterAction` cho phe đang đi bị kẹt `current_mp = 0`, không thể di chuyển trong lượt xuất hiện. |
| **Root Cause** | `BattleUnit.setup()` để `current_mp = 0`, còn `begin_turn()` chạy trước `_run_scenario_phase(&"TurnStart")`. |
| **Impact** | Phá hỏng thiết kế kịch bản tăng viện theo điều kiện trong lượt (chỉ tình cờ không bị ở `10101` vì Lê Phụ Trần dùng pha `RoundStart`). |
| **Recommendation** | Gọi `unit.begin_turn(ctx.registry.morale_table)` ngay bên trong `_exec_spawn_reinforcements()` nếu là lượt của phe đó (hoặc luôn cấp đủ MP khởi điểm khi sinh). |
| **Estimated Effort** | **S** |
| **Dependencies** | Không. |
| **Acceptance Criteria** | Test kịch bản sinh viện binh ở `TurnStart` và `AfterAction` cho phe đang đi xác nhận `current_mp > 0` và `MarchCommand` hợp lệ ngay trong lượt đó. |

---

### `GPL-03` — `AIUtilityScorer._estimate_exchange` đánh giá `move_attack` theo hex cũ & bỏ qua nhiều hệ số
| Trường | Nội dung |
|---|---|
| **Issue ID** | `GPL-03` |
| **Severity** | **High** |
| **Confidence** | Likely (code trace) |
| **Evidence** | `sim/ai/ai_utility_scorer.gd:283-333` (đặc biệt dòng `291`); `sim/combat/combat_resolver.gd:167` |
| **Symptom** | Khi AI chấm điểm nước đi `move_attack`, sức tấn công/phản kích được tính theo `attacker.hex` cũ thay vì ô đích `dest`, đồng thời bỏ qua `calc_situational_damage_mult` (thủy-bộ/cung nỏ 1 ô), `Flank` và `ambush_forest`. |
| **Root Cause** | Tự sao chép một phần công thức trong `_estimate_exchange()` thay vì tách hàm tính exchange thuần dùng chung với `CombatResolver`. |
| **Impact** | AI đưa ra quyết định chiến thuật sai khi vượt sông, leo đồi hoặc dùng quân phục kích rừng. |
| **Recommendation** | Truyền `origin_hex` & trạng thái `is_embarked` tại `dest` vào ước lượng, và dùng chung hàm thuần từ `CombatResolver` / `CombatResolver.can_retaliate`. |
| **Estimated Effort** | **M** |
| **Dependencies** | Sửa `GPL-01` trước để công thức chuẩn đồng bộ. |
| **Acceptance Criteria** | Unit test AI chứng minh điểm `move_attack` phân biệt chính xác ô đích lên đồi vs xuống sông và nhận diện `ambush_forest` không bị phản kích. |

---

### `UIX-01` — Thiếu điều khiển cảm ứng Mobile (Touch Pan / Pinch-Zoom) & gãy chuột phải hủy chọn
| Trường | Nội dung |
|---|---|
| **Issue ID** | `UIX-01` |
| **Severity** | **High** |
| **Confidence** | Confirmed |
| **Evidence** | `game/battle/battle_camera_controller.gd:138-160`; `game/battle/battle.gd:139-150`; `docs/gdd/09_ui_ux.md:10` |
| **Symptom** | Trên Android mục tiêu (không chuột/bàn phím), người chơi không thể pan hoặc pinch-zoom bản đồ; trên desktop chuột phải hủy chọn không chạy vì bị camera nuốt. |
| **Root Cause** | `BattleCameraController` mới cài input chuột + `WASD`, chưa cài `InputEventScreenTouch` / `InputEventScreenDrag`. |
| **Impact** | Chặn khả năng chơi thực tế trên thiết bị Android mục tiêu. |
| **Recommendation** | Cài đặt quản lý chạm đa điểm (1 ngón kéo vượt ngưỡng → pan, dưới ngưỡng → tap hex; 2 ngón → pinch zoom) và phân tách click vs drag cho chuột phải. |
| **Estimated Effort** | **M** |
| **Dependencies** | `ARC-03` (khóa camera khi mở modal). |
| **Acceptance Criteria** | Kiểm thử giả lập `InputEventScreenTouch`/`ScreenDrag` trong test & kiểm tra thực tế trên thiết bị cảm ứng/trình giả lập Android. |

---

### `UIX-02` — Thiếu minh bạch luật chơi hậu `DEC-026` & hiển thị key thô `general_defeated`
| Trường | Nội dung |
|---|---|
| **Issue ID** | `UIX-02` |
| **Severity** | **High** |
| **Confidence** | Confirmed (Observed in [07_unit_inspector.png](evidence/screens/07_unit_inspector.png), [11_after_turns.png](evidence/screens/11_after_turns.png)) |
| **Evidence** | `ui/battle_hud/unit_inspector.gd:90-143`; `ui/battle_hud/battle_modals.gd:144-153` |
| **Symptom** | `ResultModal` hiện `"Kết quả: general_defeated"`; `UnitInspector` ẩn mặc định và thiếu địa hình/`%` phòng thủ/sĩ khí `%`/`is_embarked`/khắc chế/`Phe 1` thô; không có `CombatLog` hay `TutorialOverlay`, `Sử sách` bị khóa. |
| **Root Cause** | Áp dụng `DEC-026` (bỏ hộp dự báo sát thương) nhưng không xây dựng bù lớp UI giải thích luật và thiếu bảng dịch reason string kết thúc trận. |
| **Impact** | Người chơi mới không hiểu tại sao sát thương tăng/giảm, tại sao mất Undo hay tại sao thua trận. |
| **Recommendation** | Dịch toàn bộ `result_reason` sang tiếng Việt; mở rộng `UnitInspector` hiện địa hình + `%` phòng thủ + trạng thái lội sông + `%` sĩ khí + tên phe thật; thêm nút xem nhanh ô địa hình trống và `CombatLog` gọn. |
| **Estimated Effort** | **M** |
| **Dependencies** | Không. |
| **Acceptance Criteria** | Không còn chuỗi snake_case tiếng Anh trên UI; `UnitInspector` hiển thị đủ địa hình/sĩ khí %/trạng thái thủy-bộ; playtest nội bộ đọc hiểu luật không cần GDD. |

---

### `ART-01` — Mất nhất quán phong cách thị giác (4 style pha trộn) & phụ thuộc sprite *GC Rome*
| Trường | Nội dung |
|---|---|
| **Issue ID** | `ART-01` |
| **Severity** | **High** |
| **Confidence** | Confirmed (Observed in `screens/01..11` & `assets_clean/`) |
| **Evidence** | [01_main_menu.png](evidence/screens/01_main_menu.png), [05_battle_map_idle.png](evidence/screens/05_battle_map_idle.png), [09_facility_modal.png](evidence/screens/09_facility_modal.png), [spearman_clean.png](../../assets_clean/units/spearman_demo/spearman_clean.png), [tran_thai_tong.png](../../assets_clean/daiviet/portraits/tran_thai_tong.png) |
| **Symptom** | Game pha trộn 4 phong cách (sprite La Mã *GC Rome*, chân dung AI tả thực mềm, thử nghiệm `spearman_demo` viền mực dày, và `terrain_hex_atlas` phẳng + nền shader mờ), mất bản sắc Đại Việt. |
| **Root Cause** | Dừng ở cổng Pha 5 (`DEC-022`), chưa chốt 1 Master Style duy nhất áp xuống cả unit, chân dung, địa hình và UI. |
| **Impact** | Chất lượng thị giác chưa đạt chuẩn Vertical Slice mang bản sắc Việt Nam. |
| **Recommendation** | Thực hiện Cổng Pha 5 cùng chủ dự án: chốt 1 bộ style master thống nhất (gợi ý phong cách mực/vẽ tay thống nhất giữa unit & portrait theo `art_style_guide.md`), thay sạch bộ unit/UI/công trình của màn `10101`. |
| **Estimated Effort** | **XL** |
| **Dependencies** | `SEC-01`, `AST-04`, `ARC-01`, sự phê duyệt mẫu từ chủ dự án. |
| **Acceptance Criteria** | 100% asset hiển thị trong Vertical Slice đến từ `assets_clean/daiviet/`, đồng bộ ánh sáng trên-trái, bảng màu, tỷ lệ và nền trong suốt sạch. |

---

### `PRF-01` — Texture Memory `350.49 MB` cho màn `16×12` & Shader FBM nặng cho Mobile/Web
| Trường | Nội dung |
|---|---|
| **Issue ID** | `PRF-01` |
| **Severity** | **High** |
| **Confidence** | Confirmed on Desktop / Unverified on Web-Android |
| **Evidence** | [11_perf_capture.json](evidence/11_perf_capture.json); `game/battle/map/map_ground_painter.gd:23-80`; `map_fog_painter.gd:6-30`; `map_edge_clouds.gd:5-43`; `assets_placeholder/gc_rome/units/*.import` |
| **Symptom** | Màn `16×12` trên desktop ngốn `350.49 MB` texture memory, `131` draw calls, `925` nodes; shader FBM đa tầng chạy mỗi pixel/frame không early-out; `bgm_battle.mp3` nặng `10.06 MB`. |
| **Root Cause** | Toàn bộ sprite sheet `400×360`/frame để `compress/mode=0` không nén VRAM, không mipmaps, mỗi `UnitView` `.duplicate()` material, và shader procedural tính toán lại mỗi frame. |
| **Impact** | Nguy cơ cao tràn VRAM / giật khung hình dưới 60 FPS khi chạy trên trình duyệt WebGL2 hoặc Android tầm trung. |
| **Recommendation** | Cắt khít sprite atlas (`tight-packed`), bật mipmaps + nén VRAM (`for_mobile=true`) cho atlas lớn, thêm `discard` sớm cho `FogPainter`/`EdgeClouds`, bake nền đất tĩnh hoặc giảm octave FBM, nén BGM sang `.ogg` `~1–2 MB`. |
| **Estimated Effort** | **L** |
| **Dependencies** | `AST-05` & bộ asset Pha 5. |
| **Acceptance Criteria** | Đo lại trên Desktop giảm Texture Memory xuống `< 120 MB` cho 1 trận và đo đạt `>= 60 FPS` thực tế trên build Web/Android mục tiêu. |

---

### `TST-01` — `10/23` `--suite=` hỏng, fast suite chậm (`16–22s`), và bỏ lọt bug tầng Presentation/`Sim`
| Trường | Nội dung |
|---|---|
| **Issue ID** | `TST-01` |
| **Severity** | **High** |
| **Confidence** | Confirmed |
| **Evidence** | [01_test_fast.log](evidence/01_test_fast.log); [02_test_assets_stress.log](evidence/02_test_assets_stress.log); [03_suite_alias_check.log](evidence/03_suite_alias_check.log); `AGENTS.md:6-19`; `tests/run_tests.gd:8-23` |
| **Symptom** | `46/46` và `55/55` báo xanh nhưng `10/23` suite alias lỗi `EXIT=1`, fast suite vượt chuẩn `< 2s` gấp 8–11 lần (`16–22s`), `--stress` mất `6.2 phút`, và bỏ lọt các bug `GPL-01`, `GPL-02`, `ARC-02`, `ARC-03`, `UIX-03`. |
| **Root Cause** | Xóa 9 file test cũ ở `P4-T3` mà không đồng bộ `AGENTS.md` và không viết test bù cho tầng FX/FSM/Input và các nhánh biên mới. |
| **Impact** | Tạo cảm giác an toàn giả tạo ("55/55 pass") che khuất lỗi thực tế khi người chơi chạm vào game. |
| **Recommendation** | Khôi phục các suite kiểm thử tối thiểu cho FSM/FX/Modal/Campaign/Terrain biên, tối ưu `test_battle_smoke_e2e` / `hex_navigator` để giữ fast suite gọn, tách `stress` 100 trận ra khỏi luồng thường xuyên, và sửa bảng `--suite=` trong `AGENTS.md`. |
| **Estimated Effort** | **M** |
| **Dependencies** | Sửa các lỗi tương ứng (`GPL-01`, `GPL-02`, `ARC-02`, `ARC-03`, `UIX-03`, `AST-01`). |
| **Acceptance Criteria** | `23/23` `--suite=` (hoặc danh sách đã chốt trong `AGENTS.md`) đều chạy `EXIT=0`; mỗi bug P0/P1 đều có test hồi quy tương ứng. |

---

### `GDS-01` — Over-scope tính năng & Mâu thuẫn nhịp độ trận ngắn
| Trường | Nội dung |
|---|---|
| **Issue ID** | `GDS-01` |
| **Severity** | **High** |
| **Confidence** | Confirmed |
| **Evidence** | `docs/gdd/02_core_loop_modes.md`; `docs/gdd/01_overview_vision.md`; `sim/economy/battle_economy.gd`; `ui/battle_hud/city_construction_view.gd`; `data/stages/10101_binh_le_nguyen/stage_10101.tres` |
| **Symptom** | Tham vọng 4 chế độ + 13 màn + 5 phân khu xây thành trong trận `10` vòng + `Mana`/`Tech` dang dở làm đội ngũ dàn trải và làm loãng giá trị cốt lõi. |
| **Root Cause** | Thiết kế ban đầu mô phỏng đầy đủ hệ thống của một game thương mại lớn (*GC Rome*) và kéo sớm các module Pha 5 vào Slice-01 (`P4-T3`). |
| **Impact** | Làm tăng gấp bội khối lượng asset Pha 5 và khiến trải nghiệm trận `10101` vừa thừa cơ chế kinh tế, vừa thiếu kỹ năng tướng và thiếu UX dạy luật. |
| **Recommendation** | Khóa phạm vi MVP xuống 1 Mini-Campaign 3–4 màn (hoàn thiện trọn vẹn Bình Lệ Nguyên + Bạch Đằng), tạm ẩn/hoãn 5 phân khu + `Mana`/`Tech` + Conquest cho tới sau Vertical Slice chuẩn. |
| **Estimated Effort** | **M** (tinh gọn cấu hình & UI) |
| **Dependencies** | Quyết định phạm vi từ chủ dự án. |
| **Acceptance Criteria** | GDD, `TASKS.md` và bản chạy thống nhất 1 danh sách tính năng MVP gọn; không còn tài nguyên/nút chết hay hệ thống sinh tiền vô dụng trong trận. |

---

### `DOC-01` — Tài liệu thiết kế, quản trị và cấu hình lệch khỏi thực tế code
| Trường | Nội dung |
|---|---|
| **Issue ID** | `DOC-01` |
| **Severity** | **High** |
| **Confidence** | Confirmed |
| **Evidence** | `README.md:3,25-30,39-44`; `STATE.md:5,21-22`; `AGENTS.md:6-19,24-25`; `docs/gdd/00_index.md`, `01_overview_vision.md`, `14_production_roadmap_risks.md`; `10_platform_check.txt` |
| **Symptom** | Tài liệu hướng dẫn mô tả sai tên/map/kinh tế của Slice-01, sai đường dẫn asset (`Assets/` vs `assets_placeholder/`), sai tình trạng cài đặt Export Templates, sai danh sách `--suite=`, và sai thực tế triển khai bản đồ (`TileMapLayer` đang `visible=false`). |
| **Root Cause** | Tài liệu cập nhật chắp vá sau các lần đổi hướng (`DEC-031`, `DEC-032`). |
| **Impact** | Gây hiểu lầm cho chính chủ dự án và làm AI Agent sinh code sai hướng ở các bước sau. |
| **Recommendation** | Đồng bộ 1 lần toàn bộ `README.md`, `STATE.md`, `AGENTS.md`, `ASSETS.md` và `docs/gdd/00, 01, 14` về đúng một sự thật duy nhất khớp code và quy chuẩn kiểm toán. |
| **Estimated Effort** | **S** |
| **Dependencies** | Chốt phương án phục hồi. |
| **Acceptance Criteria** | Không còn mâu thuẫn giữa `README`, `STATE`, `AGENTS`, `ASSETS.md` và implementation thực tế. |
