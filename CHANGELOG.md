# Danh sách cập nhật

Ghi lại những gì mới trong từng giai đoạn phát triển, mới nhất ở trên cùng.

## [Chưa phát hành]
- **Bản demo:** bản xuất lưu tiến trình ở thư mục riêng (%APPDATA%/DemNguyenDemo), nên tải về luôn bắt đầu từ đầu; mặc định tiếng Anh khi chưa chọn ngôn ngữ. Ảnh chụp trang itch.io chụp lại bằng tiếng Anh.
- **Cân bằng:** máu quái cuối trận giảm nhẹ (late_hp_accel 1.0 → 0.7), tinh anh x5 → x4.5 máu, mỗi trùm sau +60% → +50% máu.
- Sửa: tên mục tiêu trên bản đồ nhỏ (Đèn trời, tên trùm) chưa được dịch.
- **Chuẩn bị demo itch.io:** icon game mới (đèn lồng đỏ dưới trăng khuyết, cả file .ico cho exe), xuất bằng export template chính thức, ảnh bìa + 4 ảnh chụp trong `docs/itch/`, nội dung trang ở `docs/itch_page.md`.
- **Món mới "Ăn hồn":** cứ 30 lần hạ quái hồi 3 máu (tối đa 3 cấp), thuộc bộ Huyết mạch, thay cho hút máu đã bị giảm.
- **Nhạc riêng cho Vô tận:** dồn dập hơn nhạc trùm, điệu oán, chiêng dày.
- Cài đặt: mục Ngôn ngữ chỉ hiện một thứ tiếng; bỏ dòng "Game chưa có âm thanh" đã cũ. Sát thương quái cuối trận bớt gắt một chút (0.08 → 0.04 × phút²).
- **Mở rương kiểu máy xèng:** ô món đồ nhảy nhanh rồi chậm dần kèm tiếng tách cao dần, dừng lại thì bật to + pháo giấy; nền tia sáng xoay sau khung (rương vàng vàng rực, xoay nhanh); cuối cùng mưa đồng xu. Bấm Nhận giữa chừng để bỏ qua. Bật tắt ở F1.
- **Cân bằng:** tinh anh rớt rương 30% → 15%; giá gánh hàng rong gần gấp đôi (30 + 7/đợt, vũ khí mới x1.5; gà nướng 18 + 4/đợt); bấm "Lên đường" là gánh đi luôn. Hút máu 0.3% → 0.2% mỗi cấp, giới hạn 1% → 0.6%; Bùa ngải +1% (vượt giới hạn) nhưng quái khỏe hơn 25%. Cuối trận: máu quái tăng nhanh hơn, thêm sát thương theo phút², quái tối thiểu +14/phút, bù quái nhanh hơn.
- **Sửa:** lớp tranh mực đè mất mọi hiệu ứng trong suốt (tia chuông gió, mưa, hạt, vùng phép) → giờ vẽ trước chúng. Viền mực mảnh hơn: chỉ vẽ một phía ở vật nằm trước, mặc định dày 1px, đậm 0.7.
- **Font viết tay Pangolin** (Google Fonts, giấy phép OFL, `fonts/OFL-Pangolin.txt`) cho nút, menu và tên thẻ lên cấp; hỗ trợ tiếng Việt và tiếng Nga. Tiêu đề tiếng Nga dùng Pangolin thay font hệ thống.
- **Bớt "mùi AI":** lớp hậu kỳ tranh mực (`ink_post.gd`): viền mực đều cho mọi vật thể theo độ sâu, kéo màu về bảng 12 màu riêng, vân giấy dó nhẹ; bật tắt ở Cài đặt > Nét mực vẽ tay, chỉnh ở F1. Glow giảm còn nhẹ. Viền khung UI (thẻ, nút, ô) vẽ tay lượn nhẹ, đậm nhạt như nét cọ; nút chữ gạch chân bằng nét cọ đầu to đuôi nhọn.
- **Nhân vật xem trước không bị che:** camera tự canh để nhân vật đứng giữa khoảng trống bên cạnh trang giấy, cửa sổ rộng hẹp gì cũng vậy. Khung chọn nhân vật cố định ở mọi ngôn ngữ.
- **Xóa toàn bộ tiến trình:** nút ở Cài đặt > Dữ liệu, hỏi xác nhận 2 lần (mặc định chọn Hủy), giữ lại cài đặt.
- **Thêm 5 ngôn ngữ:** 简体中文, 日本語, 한국어, Español, Русский (chữ Trung/Nhật/Hàn dùng font hệ thống). Dịch nốt chỉ số nhân vật, dòng đợt/thời gian; bộ dịch hiểu thêm cụm từ đứng đầu + số và ký hiệu đầu dòng.
- **Màn chọn nhân vật:** các ô đều nhau, chữ thẳng hàng; nhân vật khóa có ổ khóa, nhân vật đang dùng có dấu ấn ở mép phải.
- **Sống động hơn:** ngọc kinh nghiệm thành pha lê bát diện, đổi màu theo giá trị (lục, lam, tím hồng); bụi đất tung sau gót khi chạy; hồn ma nhạt bay lên khi quái chết (chỉnh ở F1).
- **Đa ngôn ngữ:** Tiếng Việt và English, chọn ở Cài đặt > Ngôn ngữ. Bản dịch ở `assets/lang/en.json` (hơn 1000 câu); thêm ngôn ngữ mới chỉ cần thêm file json và một dòng trong `I18n.LANGS`.
- **Hiệu ứng vũ khí bớt hình tròn:** vùng phép thành ấn bùa bát giác có hình vuông xoay và vạch quẻ; sóng lan thành nét mực đứt quãng, méo, có tia văng; hạt nổ và chớp trúng đòn thành tia sao bốn cánh xoay.
- **Dopamine:** rương vàng hiếm (12%, trùm luôn rớt): thêm 2 món, vàng x3, pháo hoa nhiều màu; bùa hút hiếm rơi từ quái hút toàn bộ ngọc trên bản đồ; danh hiệu liên sát ở mốc 25/60/120/250/500.
- **Gánh hàng rong (mới, học từ Brotato):** cứ 3 đợt ghé gần người chơi 35 giây. Bước vào vòng để mua nâng cấp bằng vàng trong trận (giữ nguyên mô tả), luôn có gà nướng hồi máu; đổi hàng tốn vàng tăng dần; nút Giữ để giữ món cho lần ghé sau. Chỉnh trong F1.
- **Sửa lỗi** "Lambda capture ... was freed / Invalid access to 'size' on Nil" khi mở rương mới lúc rương trước còn đang quay số.
- Thẻ kỹ năng bắt đầu bằng phím (vd. [Space]) giờ cũng hiện tộc hệ bằng icon.
- **Đã tay hơn:** khựng hình khi hạ tinh anh/trùm/mốc liên sát, vết mực loang chỗ quái chết, ngọc và vàng văng ra rồi hút vèo về, tiếng nhặt cao dần theo chuỗi, thanh kinh nghiệm chớp sáng, số vàng nảy lên.
- **Mở rương:** rương lắc, bật nắp, cột sáng vàng phụt lên, thời gian chậm lại; phần thưởng hiện từng món kèm tiếng leng keng.
- **Miếu thờ (mới):** thỉnh thoảng mọc gần người chơi, đứng trong vòng thắp nhang 3 giây để chọn 1 trong 3 phúc lành vĩnh viễn có độ hiếm (Thường/Hiếm/Quý/Thần). Chỉnh trong F1.
- **Intro:** lớp phim nhựa (hạt nhiễu, viền tối, vết xước), chớp sét kèm sấm, vàng mã bay, tên game hiện như nét bút lông; thêm tiếng cồng, sáo, sấm trước đây bị thiếu.
- **Bớt chữ, bỏ emoji:** thẻ lên cấp dùng icon cho ô trống, tộc hệ và nút Đổi/Bỏ/Loại (mô tả vũ khí giữ nguyên); cửa hàng, cây bùa, bảng tộc hệ, bảng sát thương và menu dùng icon vẽ tay thay emoji.
- **Cân bằng 9 vũ khí mới / vừa đổi** bằng bài đo sát thương từng món đứng riêng: Chuông gió mạnh lên nhiều (trước yếu nhất), Gậy trúc cấp tối đa thêm 1 mũi đâm, Bút lông bớt mạnh ở cấp cao, Gạo muối, Đàn bầu, Chùy xích giảm nhẹ.
- **Âm thanh riêng:** Đàn bầu gảy rồi luyến tiếng, có tiếng ngân khi vang; Lưới cá vút rồi phịch xuống, siết thì kêu dây; Chùy xích cạch sắt khi trúng.
- **3 vũ khí mới:** Đàn bầu (sóng âm uốn lượn, chỗ trúng ngân lại tiếng vang), Lưới cá (chụp chỗ quái đông, giữ chân, kéo dồn rồi siết), Chùy xích (văng theo quán tính, chạy nhanh đánh đau hơn). Có mô hình, icon và tiến hóa riêng.
- **Đổi cơ chế 6 vũ khí bị trùng:** Chuông gió (sét hồn nảy chuỗi, khác Sấm sét), Gậy trúc (đâm liên hoàn 3 nhát, khác Trống), Hoa sen (nở phóng cánh tỏa mọi hướng + hồi máu, khác Vòng vôi), Gạo muối (vãi thành mìn, khác Kiếm), Bút lông (vòng ấn đóng dấu, quái bị dấu nhận thêm 25% sát thương, khác Nỏ), Lưỡi liềm (3 liềm xoắn ốc tỏa ra + chảy máu, khác Nón lá).
- **Mượt hơn:** sửa lỗi viền quái khai báo lệch thông số làm Godot báo cảnh báo mỗi lần quái sinh ra, gây khựng ~0.13 giây liên tục. Khung chậm nhất cuối trận (300 quái) từ 150ms xuống ~30ms. Ánh trăng không còn quét cả cảnh mỗi khung.
- **Hoạt ảnh:** nhân vật nhún theo bước chạy, chúi người khi chạy, lắc hông, thở khi đứng, phồng nhẹ khi bắn, ngửa ra khi trúng đòn, kéo dài người khi lướt. Quái đi bộ nhún và lắc theo nhịp, quái bay đung đưa, sát người chơi thì chồm tới, chết thì ngã ngửa, xẹp và chìm dần. Bật tắt trong F1.
- **Cảnh sống động:** cây thông, tre, đa, cỏ, hoa đung đưa theo gió với từng cơn gió lướt qua (chỉnh trong F1). Menu có lá tre rơi, sương là là mặt đất, chữ menu hiện dần, tên game ánh vàng nhè nhẹ, người canh đêm đứng lắc lư.
- Màn chọn bản đồ: nút "Chơi" tách riêng thành nút to bên dưới danh sách, mỗi bản đồ chỉ còn nút "Chọn".
- Nhân vật có vũ khí riêng giờ chỉ bắt đầu với vũ khí đó, không kèm Bùa phóng nữa (Người canh đêm vẫn dùng Bùa phóng).
- Đồ họa bớt máy móc: trang menu thành giấy dó nhuộm mực có mép xé và nét cọ; bản đồ có tranh nhỏ vẽ theo màu đất, ao, trăng; nhân vật chưa mở vẫn hiện tên mờ; ô vũ khí trống trên HUD mờ dần.
- **Chế độ Vô tận:** thắng xong bấm "Tiếp tục: Vô tận" để chơi tiếp trong đêm không bao giờ sáng (2 phút một trùm, kẹt ở canh khuya). Điểm = quái hạ + 10 mỗi giây sống thêm + 25 mỗi cấp. Bảng 10 điểm cao nhất ở màn kết thúc và Sổ tay > Thống kê.
- **Cây bùa trong Cửa hàng:** mỗi nhân vật có cây riêng 3 nhánh × 3 bậc (ví dụ Bà đồng: Đồng thiếp, Gọi hồn, Lên đồng), mở bậc trước mới mua được bậc sau, chỉ có hiệu lực khi chơi nhân vật đó. Giá chỉnh trong F1.
- **Đêm trôi qua 5 canh:** ánh trăng đổi từ cam chạng vạng sang xanh thẫm nửa đêm rồi hồng lúc gần sáng, trăng lên cao dần; báo "Canh một... Canh năm" trên màn hình. Canh ba, canh tư quái gây thêm tới 15% sát thương (chỉnh trong F1).
- **Màn trùm xuất hiện:** game dừng lại, viền điện ảnh, camera lia tới trùm, tên trùm bút lông kèm danh xưng (Chúa tể bóng đêm, Ác thần dưới đáy sông, Yêu hồ nghìn năm), rồi lia về. Bấm phím bất kỳ để bỏ qua; tắt hoặc chỉnh trong F1.
- **Nhóm Triệu hồi có hình riêng:** 5 mô hình Blender mới (hình nhân giấy, chó đá, quạ, ông Địa, âm binh) và 7 biểu tượng vẽ tay thay emoji.
- **Nhóm Triệu hồi mới** (tộc 🎎 Triệu hồi: lính mạnh hơn, sống lâu hơn, bậc 3 thêm 1 lính):
  - Vũ khí: Hình nhân giấy (tiến hóa Thiên Binh Giấy), Chó đá giữ cổng (cắn làm choáng, tiến hóa Nghê Đá Thần), Bầy quạ đen (bổ nhào mổ quái, tiến hóa Quạ Lửa).
  - Kỹ năng: Gọi Thần Đất [T] (ông Địa dậm đất làm choáng), Âm binh [Y] (hàng âm binh càn quét theo hướng chạy).
  - Nâng cấp phụ: Bùa sai khiến, Nhang triệu hồi. Rồng giấy giờ cũng thuộc tộc Triệu hồi.
- **Nút "Chơi"** thay "Bắt đầu": chọn nhân vật, bấm "Chọn bản đồ", chọn bản đồ là vào trận. Nút "Chuẩn bị" đổi thành "Cửa hàng".
- **Menu gọn còn 5 nút:** Bắt đầu, Chuẩn bị (nhân vật, bản đồ, cửa hàng), Sổ tay (bộ sưu tập, thành tích, thống kê, xem lại phim mở đầu), Cài đặt, Thoát. Bỏ trang Hướng dẫn và các gợi ý trận đầu.
- **Phim mở đầu không còn phụ đề:** camera rung nhẹ như quay tay, đom đóm, sương bò trên bãi tha ma, tàn lửa từ đèn lồng, người canh đêm bước tới ở cảnh cuối.
- **Quái hiện hình theo từng loại** khi ra trong màn hình: ma thường trồi đất kèm khói, ma trơi lóe xanh, trâu ma tung bụi, ma lửa bùng lửa, ma da bắn nước, cương thi đất mộ văng, quỷ bộc khói đỏ, ma gương lấp lánh.
- **Dễ nhìn hơn** (Cài đặt > Dễ nhìn): cỡ chữ giao diện 80-150%, viền tối quanh quái, vòng sáng dưới chân người chơi.
- **Bớt máy móc:** quái đi lượn lắc lư và tản ra vây quanh thay vì lao thẳng hàng; thanh máu, kinh nghiệm chạy mượt và nảy nhẹ khi mất máu. Chỉnh độ lượn trong F1.
- **Màn hình chờ khi mở game:** nền đen mực, chữ "Đêm Nguyên", đèn lồng đỏ đung đưa, thanh tải và mẹo chơi; mờ dần vào menu khi nhạc đã sẵn sàng.
- **Màn tải trận:** bấm Bắt đầu hiện tên bản đồ, đèn lồng và 1 trong 16 mẹo chơi trong lúc tạo bản đồ; game chỉ chạy khi màn tải mờ hết.
- **Phim mở đầu (~43 giây):** 6 cảnh quay bằng cảnh 3D, có viền điện ảnh, phụ đề hiện dần, tiếng động (đèn đình tắt, ma kéo về, người canh đêm thắp đèn, Ma Chúa gầm, rung màn hình) và tên game hiện cuối. Chỉ tự chạy lần đầu, bấm phím bất kỳ để bỏ qua, xem lại trong Hướng dẫn hoặc F1.

## [0.9.0] - bản demo (2026-12-18)
- **Hướng dẫn chơi lần đầu:** trận đầu tiên hiện lần lượt 7 gợi ý nhỏ (di chuyển, nhặt ngọc, lên cấp, lướt, rương báu, phím tắt, cách thắng). F1 có nút "Xem lại hướng dẫn chơi".
- **Số phiên bản** ở góc trái dưới màn hình chính.
- **Bản chạy Windows:** `tools/build_exe.ps1` đóng gói ra `exports/DemNguyen-v0.9.0-demo-windows.zip` (DemNguyen.exe + DemNguyen.pck), giải nén là chơi.
- **Cân bằng bằng bot tự chơi** (tools/balance_bot.gd, chạy bằng tools/balance_bot.ps1, dùng save riêng): 3 bản đồ khó ngang nhau, nhưng cuối trận trước đây quá dễ (thắng ở cấp 80-118 mà gần đầy máu). Giờ "cuối trận" bắt đầu từ phút 6 thay vì 8, máu quái cuối trận tăng mạnh hơn nhiều, và từ cấp 10 trở đi lên cấp chậm hẳn (thắng ở khoảng cấp 50-58). Chỉnh trong F1.
- Sửa lỗi hiệu ứng Đốt đôi khi báo lỗi khi quái đang cháy bị xóa.
- **Khó hơn:** quái đánh đau hơn ngay từ đầu (sát thương x1,4) và tăng nhanh gấp đôi theo thời gian; máu quái tăng nhanh hơn khoảng 40%; quái ra dày hơn và nhanh dần đều. Lên cấp cần nhiều kinh nghiệm hơn, cấp càng cao càng chậm. Chỉnh tất cả trong F1.
- **4 vũ khí mới:** Gạo muối (rắc hình quạt về phía quái gần nhất), Tù và (thổi sóng âm đẩy lùi), Con quay (những con quay tự đuổi quái), Chông tre (cắm hàng chông dưới chân quái). Mỗi món có một dạng tiến hóa: Gạo Nếp Thần, Tù Và Gọi Gió, Con Quay Gió Lốc, Trận Chông Bát Quái.
- **2 kỹ năng mới:** Chiêng đồng [X] (đánh chiêng làm choáng quái quanh mình) và Nén hương [B] (cắm hương tạo vùng hồi máu, làm chậm và đốt quái). Cả hai đều tiến hóa được.
- **6 nâng cấp phụ mới:** Ống tiền, Khăn rằn, Nghé con, Sừng trâu, Hạt sen, Vòng bạc (mỗi món là "cặp" tiến hóa của một vũ khí/kỹ năng mới).
- **2 nhân vật mới:** Ngư phủ (chạy nhanh, hút đồ xa, khởi đầu với Tù và; mở khi gặp 5 sự kiện) và Mục đồng (thêm kinh nghiệm và may mắn, khởi đầu với Con quay; mở khi hạ Hồ ly chín đuôi). Có mô hình Blender riêng.
- **12 thành tích mới:** thắng từng bản đồ, hạ trùm mới, diệt quái mới, gặp sự kiện, lên cấp 50...
- **Nhạc riêng từng bản đồ:** Bãi tha ma trầm buồn có trống đều, Đầm lầy sen thong thả nhẹ nhàng. Nghe thử trong F1.
- 12 biểu tượng mới cho vũ khí/kỹ năng/nâng cấp; Hướng dẫn thêm phím X và B.
- **Bản đồ nhỏ** góc phải trên: hồ, núi đá, quái (tinh anh màu cam, trùm màu tím), rương và Đèn trời; bấm M để ẩn/hiện.
- **Mũi tên chỉ đường** ở mép màn hình cho trùm, rương và Đèn trời khi chúng nằm ngoài tầm nhìn, kèm khoảng cách.
- **Sự kiện giữa trận** (mỗi 2-3 phút, không ra lúc đánh trùm): Mưa đêm (quái chậm 20%, sương dày), Nguyệt thực (trời đỏ, quái ra dồn dập, kinh nghiệm x2), Đoàn rước ma (một hàng ma cầm đèn đi ngang qua, hạ được rớt nhiều vàng).
- **Lên cấp có sóng đẩy:** chọn thẻ xong thì cột sáng vàng bừng lên và đẩy lùi quái xung quanh cho dễ thở.
- Menu F1: bật/tắt và chỉnh sự kiện, bản đồ nhỏ, mũi tên, lực đẩy khi lên cấp; nút gọi từng sự kiện.
- **2 bản đồ mới:** Bãi tha ma (mộ đất, đèn lửa ma, sương xám dày, nhiều Cương thi và Ma gương, trùm mở màn Hồ ly) và Đầm lầy sen (hồ nối hồ, sen nở khắp nơi, bụi tre, nhiều Ma da, trùm mở màn Thủy quái). Mỗi bản đồ có màu đất, màu sương và cảnh vật riêng.
- **Chọn bản đồ** ở menu chính; thắng bản trước thì mở bản sau (có thông báo khi mở). Tên bản đồ hiện trên con dấu đỏ.
- **5 loại quái mới, mỗi con một cách đánh:** Ma lửa (đứng xa bắn cầu lửa), Ma da (lặn dưới đất nước rồi trồi lên vồ), Cương thi (nhảy cóc), Quỷ bộc (châm ngòi rồi nổ, bị hạ cũng nổ), Ma gương (vỡ thành hai con nhỏ). Xuất hiện dần từ đợt 3 đến đợt 8.
- **2 trùm mới:** Thủy quái (phun nước theo vạch, gọi Ma da, vòng sóng) và Hồ ly chín đuôi (quạt lửa đuôi, lướt ngang, gọi ảo ảnh). Mỗi trận các trùm ra theo thứ tự ngẫu nhiên, không trùng nhau.
- Mô hình Blender riêng cho 7 loại mới, tiếng riêng (phụt lửa, ngòi nổ, nổ, tõm nước, gương vỡ, trùm gầm), mục "Ma quỷ" trong Hướng dẫn.
- Menu F1: chỉnh tốc bắn, sát thương đạn quái, bán kính nổ, số con khi vỡ, nhịp chiêu trùm; nút gọi từng trùm.
- **Bờ hồ chặn đúng chỗ nhìn thấy:** hình bờ hồ và bãi đá giờ tính mịn từng 0,5 m, dùng chung cho hình vẽ và va chạm, nên không còn bị chặn giữa trời hay lội được ra nước. Lau sậy mọc đúng mép nước.
- **Bọt sóng ven bờ trở lại:** viền bọt mỏng sát mép và lằn sóng nhỏ vỗ vào bờ; chỉnh hoặc tắt trong F1.
- **Dọn cảnh báo:** sửa hết 15 cảnh báo GDScript (biến trùng tên, chia số nguyên, biến không dùng).
- **Hồ và núi lồi lõm tự nhiên:** mép hồ và bãi đá không còn vuông theo ô, có bờ nước nông màu bùn và gợn bọt; núi đá to dần vào giữa, thấp dần ra mép.
- **Sửa lỗi:** bấm Tab bị lỗi khi có vũ khí không có trạng thái tiến hóa.
- **Đấu trường rộng hơn:** bản đồ 180 x 180 (trước 120 x 120). Viền đá xám thay bằng rặng tre hai lớp. Bên ngoài là làng quê: ruộng lúa, nhà tranh, cổng làng 4 phía, đình làng, cây đa, đống rơm, đèn lồng.
- **Sông hồ thật:** mặt nước gợn sóng, phản chiếu cảnh vật (SSR), lấp lánh ánh trăng, có lá sen và lau sậy ven bờ.
- **Mặt đất:** cỏ và hoa dại mọc thành đám; bãi đá thành vách đá chồng tảng.
- **Tiến hóa có hình mới:** 18 vũ khí tiến hóa có mô hình riêng (đèn hồn xanh, trống quấn sét, nón vàng có dải lụa, ấn ngọc...), kèm cột sáng, vòng bùa và chữ tên mới.
- **Mượt hơn:** quái trồi lên khi xuất hiện và bẹp-nảy khi trúng đòn; số sát thương bật ra; ngọc nhấp nhô, xoay, có quầng sáng; camera nhìn trước hướng chạy, rung mềm hơn.
- **Gameplay sinh động hơn:** đếm Liên sát (mốc 50 mạng hút ngọc + thưởng vàng); sự kiện Đèn trời hạ xuống, chạm vào nhận phúc lành ngẫu nhiên.
- **Phân thân mới:** bóng ma là bản sao trong suốt của nhân vật đang chơi, viền phát sáng, chân tan thành khói, quay mặt về phía quái khi bắn.
- **Bảng Tab mới:** "Sổ tay trận đấu" 3 cột: chỉ số nhân vật, vũ khí kèm cấp và thanh sát thương, các hệ và bộ kèm mốc kích hoạt.
- **Âm thanh dân gian:** làm lại toàn bộ tiếng bằng cách tự tổng hợp tiếng mõ, chiêng, trống cơm, chuông gió, xu đồng, đàn tranh, sáo trúc. Mỗi vũ khí và kỹ năng có tiếng riêng; thêm tiếng vỡ đồ, mua đồ, chọn nâng cấp; boss xuất hiện có chiêng lớn và trống dồn.
- **Nhạc nền mới:** 3 bài (menu, trận, boss) có câu nhạc rõ ràng theo ngũ cung, với sáo, đàn bầu, đàn tranh, trống cơm, mõ và chiêng.
- Giới hạn số âm kêu cùng lúc (mặc định 24) để không tụt FPS; mọi âm được tạo sẵn ở luồng phụ nên không khựng.
- Menu F1 có mục Âm thanh: chỉnh âm lượng, số âm tối đa, tắt hiệu ứng âm, nghe thử từng tiếng và từng bài nhạc.
- Đưa project lên GitHub, thêm README và danh sách cập nhật này.
- **Cảnh vật mới:** 9 mô hình Blender cho bản đồ trong trận: cây thông, bụi tre, cây đa rễ rủ, tảng đá rêu, mộ đất có nhang, đụn rơm, đèn đá lửa ma, miếu nhỏ mái cong, giếng làng.
- Lưỡi liềm có hình lưỡi cong và cán gỗ thật.
- **Vũ khí có hình thật:** 18 mô hình Blender mới: đèn lồng giấy, trống đồng có sao và cóc, phi tiêu tre, tên nỏ, nón lá, gương bát quái, bánh pháo, ấn đồng, quạt ba tiêu, chuông gió, hũ hồn, bút lông, gậy trúc, gươm, bình vôi, hoa sen, rồng giấy (đầu và đốt thân uốn theo đường bay).

## Giai đoạn 7: Âm thanh, đánh bóng, cân bằng (đang làm)
- **Hiệu ứng:** vùng phép có vòng bùa phát sáng, nhát chém hình cung, vệt mực, tia sét, vệt đuôi cho đạn; tắt được ở chất lượng Thấp.
- **Giao diện mới:** phong cách mực tàu và ấn đỏ cho menu, cửa hàng, nhân vật, HUD, thẻ lên cấp dạng lá bùa, rương, màn tạm dừng và màn kết thúc. 82 biểu tượng SVG tự vẽ.
- **Menu chính:** cảnh 3D riêng với nhân vật, đèn lồng, đình làng, tre và trăng.
- **Mô hình 3D:** 7 nhân vật và các loại quái low-poly làm bằng Blender.
- **Đồ hoạ:** môi trường đêm, phát sáng, sương mù, đèn lồng của nhân vật, đom đóm; chỉnh chất lượng Thấp/Vừa/Cao.
- **Nội dung:** thêm 3 nhân vật, 14 vũ khí mới (pháo, roi, nỏ, quạt, sen, chuông gió, nến, bút lông, rồng, gậy, liềm...), các kỹ năng Nước thánh [C], Phân thân [V], Hoá rồng [Z], Bẫy [G] cùng tiến hoá tương ứng.
- **Hệ phái và bộ vật phẩm:** 8 hệ cho vũ khí/kỹ năng (mốc 2/4/6), 7 bộ cho vật phẩm bị động (mốc 2/4); xem bằng Tab.
- **Cân bằng:** đo DPS từng vũ khí, giảm hồi máu/hút máu/giáp, quái tăng máu nhanh hơn về cuối, tối đa 300 quái, đám đông đôi sau phút 10, trùm mạnh dần.
- **Hiệu năng:** quái không va chạm vật lý với nhau, gộp ngọc kinh nghiệm, giảm giới hạn hiệu ứng; khung hình nhẹ hơn khoảng một nửa.
- **Âm thanh:** hiệu ứng âm thanh và nhạc ngũ cung tự tổng hợp, thay được bằng file riêng trong `sounds/`; chuyển cảnh mờ dần, tiếng tim đập khi máu thấp.
- Đạn dừng lại khi gặp tường; vật phá được trúng mọi loại vũ khí.

## Giai đoạn 6: Tiến trình lâu dài
- Chọn độ khó (ảnh hưởng máu, sát thương quái và vàng nhận được).
- Mở khoá vũ khí/kỹ năng trong cửa hàng, thành tựu thưởng vàng, trang thống kê.
- Màn kết thúc có bảng sát thương theo từng vũ khí.
- Menu chính mới: chọn nhân vật, bộ sưu tập, 14 thành tựu, cài đặt, tạm dừng bằng Esc.

## Giai đoạn 5: Hệ thống nâng cấp sâu
- Chỉ số chung mọi vũ khí cùng dùng: vùng, hồi chiêu, số lượng, thời gian, tốc độ đạn, may mắn.
- Giới hạn ô vũ khí và vật phẩm, vật phẩm có cấp.
- Tiến hoá vũ khí qua rương.
- Đổi / Bỏ qua / Loại bỏ thẻ (giới hạn lượt).
- Độ hiếm cho thẻ, vật phẩm có đánh đổi, bộ thưởng theo nhãn vũ khí.
- Vũ khí mới: Nón (bay vòng về), Gương (tia xoay); kỹ năng Phong ấn [F]; vật phẩm phản sát thương, né đòn.

## Giai đoạn 4: Trùm và điều kiện thắng
- Thắng khi sống đủ 12 phút.
- Trùm "Ma Chúa" xuất hiện mỗi 5 phút, có báo trước khi lao tới.
- Rương rơi từ quái tinh anh và trùm, cho 1-3 nâng cấp.
- Vàng và cửa hàng nâng cấp vĩnh viễn; vũ khí Trống đồng, Phi tiêu tre, Rắc vôi.

## Giai đoạn 3.5: Thế giới sinh ngẫu nhiên
- Hồ nước, bãi đá, chướng ngại vật và tường bao bản đồ.

## Giai đoạn 1-3: Nền tảng
- Di chuyển, camera nghiêng cố định, quái đuổi theo.
- Tự động bắn, máu, kinh nghiệm, lên cấp chọn thẻ.
- 3 loại quái, đợt quái và quái tinh anh, 4 vũ khí, 4 kỹ năng chủ động, vật phẩm bị động.
- Bảng chỉnh thông số F1, màn hình chỉ số.
