# Đại Việt Chiến Kỳ (*Dai Viet Chronicles*) — Giới Thiệu Ý Tưởng & Tìm Đồng Đội

> **Thể loại:** Game chiến thuật quân sự theo lượt trên lưới lục giác (*Turn-Based Hex Wargame*, Single-player)  
> **Bối cảnh:** Lịch sử quân sự Việt Nam — từ thời dựng nước & Bắc thuộc đến thế kỷ XVIII (Triều Tây Sơn)  
> **Nền tảng mục tiêu:** Web (HTML5), Android & Windows Desktop (Godot 4.7 — mượt 60 FPS)

---

## 1. Ý Tưởng Cốt Lõi: Game Chơi Như Thế Nào?

**Đại Việt Chiến Kỳ** mang nhịp chơi **gọn nhẹ, vào trận nhanh, điều quân đầm tay** của dòng wargame chiến dịch Á Đông (*Great Conqueror: Rome / Shogun*, *European War*), kết hợp với **chiều sâu địa hình, sương mù và hậu cần** của wargame chiến thuật cổ điển (*Panzer Corps 2*, *Unity of Command II*).

Bạn vào vai người tổng chỉ huy trên sa bàn lục giác (Hex):
- **Đọc địa hình & sương mù chiến tranh:** Rừng rậm che phục binh, đồi cao mở rộng tầm nhìn và tăng hỏa lực cung nỏ, đầm lầy làm sa lầy kỵ binh và pháo, bến thuyền đưa bộ binh vượt sông.
- **Điều quân có đánh đổi:** Mỗi đạo quân chỉ có số điểm di chuyển (`MP`) giới hạn và **1 hành động chính mỗi lượt** (đánh hoặc tung kỹ năng tướng). Khi tiến sát vào tầm kiểm soát (`ZoC`) của địch, quân bạn bị ghìm chân ngay — muốn đánh bọc hậu phải biết phối hợp các mũi tiến công.
- **Chạm 1 lần là đánh — minh bạch, không may rủi vô lý:** Không có chuyện "bắn hụt vô duyên". Chỉ cần nhìn bảng thông số trực quan của đạo quân (công, thủ, cấp, sĩ khí, độ bền công trình) và chạm vào mục tiêu trong tầm, trận giao tranh nổ ra ngay lập tức kèm phản kích và biến động sĩ khí theo thời gian thực.

---

## 2. Những Cơ Chế Gameplay Làm Nên Bản Sắc

### 🚩 Quân Đoàn Gộp Cờ & Cơ Chế "Rụng Cờ"
Mỗi đạo quân trên bản đồ không chỉ là một thanh máu vô hồn, mà gồm **1 đến 3 cờ quân** gộp lại.
- Khi mất máu quá ngưỡng, đơn vị bị **rụng cờ**: sức đánh giảm theo số cờ còn lại và trần máu tối đa cũng thu hẹp theo.
- Người chơi buộc phải biết **giữ quân và xoay vòng lực lượng**, rút đạo quân sứt mẻ về thành trì/doanh trại để **bổ sung cờ (`Replenish`)** thay vì lao lên thí quân.

### 🔥 Sĩ Khí 4 Bậc, Bao Vây & Sốc Mất Tướng
Chiến thắng không chỉ bằng việc bào hết HP mà bằng cách **làm gãy ý chí chiến đấu của địch**:
- Sĩ khí có 4 bậc: **Cao → Bình thường → Thấp → Hỗn loạn (`CHAOS`)**.
- Đánh từ 2 hướng kẹp sườn, dùng voi/kỵ binh bọc hậu, chứng kiến đồng đội gục ngã cạnh bên, hay **hạ gục tướng chỉ huy địch** sẽ kéo tụt sĩ khí hàng loạt xung quanh.
- Đơn vị rơi vào **Hỗn loạn** sẽ mất lượt di chuyển/tấn công và nhận sát thương nặng hơn.

### ⚔️ 5 Nhánh Binh Chủng & Danh Tướng Lịch Sử
| Binh chủng | Đặc trưng trên chiến trường |
|---|---|
| **Bộ binh** | Xương sống giữ tuyến, tạo vùng kiểm soát chặn địch, trực tiếp xung phong chiếm thành trì/cửa ải. |
| **Cung / Nỏ** | Hỏa lực tầm xa, hưởng lợi lớn khi chiếm cao điểm đồi núi để chế áp quân tiến công. |
| **Kỵ binh & Tượng binh** | Kỵ binh cơ động mở sương mù, tập kích bọc hậu; **Voi chiến** có khả năng phá vùng kìm kẹp của địch để mở đường đột phá. |
| **Công thành (Pháo / Hỏa hổ)** | Chuyên bào độ bền tường thành và công sự từ xa để mở cửa cho bộ binh tràn vào. |
| **Thủy quân** | Thuyền nhẹ, mông đồng, lâu thuyền, bè lửa — làm chủ sông ngòi, khóa bến đỗ và đánh thủy trại. |

- **Danh tướng & Kỹ năng:** Mỗi đạo quân có thể gắn 1 danh tướng (Trần Hưng Đạo, Trần Quang Khải, Lê Phụ Trần, Ngô Quyền, Lý Thường Kiệt, Quang Trung...). Tướng mang theo **Hào quang chỉ huy** (tăng sức đánh/chống chịu cho quân xung quanh) và **Kỹ năng chủ động** riêng.
- **Mưu lược Quân sư:** Mệnh lệnh chiến thuật cấp toàn phe (như *Hịch Tướng Sĩ*...), tiêu tốn bể **Khí lực (`Mana`)** và kích hoạt tức thì mà **không làm mất lượt** của quân đang đánh.
- **Kinh nghiệm trong trận:** Đạo quân càng đánh càng dày dạn, lên tối đa **6 cấp** ngay trong trận để mở khóa sức mạnh bước ngoặt.

### 🏰 Công Trình Có Độ Bền Tường Thành & Bẫy Địa Hình Đặc Trưng Việt Nam
- **Thành trì, Đồn ải, Doanh trại, Bến thuyền:** Đều có thanh HP riêng của tường thành. Khi tường còn nguyên, quân đồn trú được giảm sát thương nặng và hồi máu cuối lượt; khi tường vỡ, lớp phòng ngự sụp đổ và ô cứ điểm mở toang để chiếm giữ.
- **Biến cố chiến trường theo hồi:** Ví dụ ở trận **Bạch Đằng**, đầu vòng cao trào thủy triều rút để lộ **Bãi cọc ngầm**, gây sát thương xuyên giáp và khóa di chuyển hạm đội địch, tạo thời cơ cho phục binh hai bên bờ khép vòng vây.

### 🌾 Hậu Cần & Cắt Lương Thảo (Trong Chiến Dịch Lớn)
- Trên các bản đồ quy mô vừa và lớn, quân đội tiêu thụ **Lương thảo** mỗi vòng dựa theo **số cờ còn sống** của từng binh chủng (tượng binh và kỵ binh ăn nhiều hơn bộ binh).
- Chiếm Nông điền, Chợ, Mỏ, Kho lương hoặc dùng khinh kỵ đánh úp cướp lương; nếu để cạn lương rơi vào **Nạn đói**, quân toàn phe giảm sức đánh, tụt sĩ khí và không thể hồi phục — tái hiện trực tiếp nghệ thuật *Vườn không nhà trống* và tập kích hậu cần (như trận Vân Đồn).

---

## 3. Bốn Chế Độ Chơi (100% Single-Player)

1. **Scenario (Chiến dịch Lịch sử):** Các trận đánh dàn dựng chặt chẽ với cốt truyện, sự kiện địa hình/thời tiết theo từng hồi và thử thách 3 sao (Thắng / Thắng nhanh trong số lượt / Giữ tổn thất thấp).
   - *Chiến dịch mở đầu — Nhà Trần chống Nguyên Mông (3 Chương, 13 trận):* từ **Bình Lệ Nguyên, Phù Lỗ, Đông Bộ Đầu (1258)** qua **Ải Nội Bàng, Vạn Kiếp, Hàm Tử, Chương Dương, Thăng Long (1285)** đến **Vân Đồn và Đại Chiến Bạch Đằng (1288)**; trước khi mở rộng sang các thời kỳ từ Dựng nước đến Tây Sơn.
2. **Conquest (Chinh phạt Toàn cục):** Chọn một thế lực trên bản đồ dọc đất nước (Bắc – Nam), tự do ngoại giao, phát triển kinh tế – lương thảo, chiêu mộ quân và viết lại cục diện lịch sử.
3. **Legion (Thử thách Tác chiến):** Các màn giải đố chiến thuật ngắn với điều kiện ngặt nghèo (tử thủ, hộ tống, phá kho lương) và trần giới hạn cấp độ để thử tài cầm quân thuần túy.
4. **Domination (Tổng hành dinh):** Nơi người chơi bồi dưỡng danh tướng (Cấp độ, Quan tước, Tước vị, Khí vận), sưu tầm 5 loại bảo vật chuẩn niên đại (*Thuận Thiên Kiếm*, *Nỏ Liên Châu*, *Thớt Voi Chiến*, *Binh Thư Yếu Lược*...) và kích hoạt **Duyên phận lịch sử** khi các danh tướng cùng ra trận (*Trần Triều Tam Kiệt*, *Tây Sơn Tam Kiệt*...).

> **Cam kết trải nghiệm:** Không Pay-to-Win, không khóa danh tướng dân tộc sau paywall — mọi danh tướng đều có thể mở khóa qua chơi game và tích lũy thưởng vượt ải.
