# Bãi phế liệu và lời nhờ (BPL)

Bản thiết kế cho phần "ở nhà" của Bệ Phóng: quanh căn cứ có việc để làm, có thứ để hướng tới, và nhiệm vụ có người nhờ.

- Trạng thái: **đã duyệt ngày 2026-12-06** theo cả mười đề xuất ở mục 12. **Bước 1a và 1b đã có mã** (xem mục 11.1 và 11.2); 1c, 1d chưa làm.
- Ngày viết: 2026-12-06.
- Đi kèm hai bản đã duyệt: vận tải [tram-van-tai.md](tram-van-tai.md) (TVT) và cốt truyện [cot-truyen.md](cot-truyen.md) (CT). Yêu cầu của bản này đánh số **BPL-R…**.
- Bản này **mở lại hai chỗ đã duyệt**: vật tư Trái Đất của chế tạo (CT-R12, CT-R17) và nhiệm vụ thường (TVT mục 9, CT-R32). Xem [mục 9](#9-ảnh-hưởng-tới-hai-bản-đã-duyệt).
- Mọi con số là số khởi điểm, tính trên giấy, **chưa chơi thử**.
- Mười quyết định ở [mục 12](#12-quyết-định-cần-chốt) đã chốt theo cột "Đề xuất".

## 1. Vì sao cần bản này

Xem lại mã ngày 2026-12-06 thì thấy bốn chỗ làm game chưa cuốn:

| Chỗ yếu | Hiện trạng trong mã |
|---|---|
| Hết nội dung sớm | Chỉ Trạm quỹ đạo và Mặt Trăng chơi được; Mặt Trăng mở ở cấp 3, sau khoảng bốn chuyến đầy tàu |
| Căn cứ đứng yên | Ba trạm, một lộ trình lặp lại; tám công trình quanh căn cứ chỉ làm cảnh; xe không đi ra khỏi sân 14 × 14 ô |
| Nhiệm vụ là bộ đếm | Bốn kiểu (`deliver`, `earn`, `full`, `new`), đều đếm việc đang làm sẵn |
| Ngọc không có chỗ tiêu | Chỉ mua được chip dẫn đường, 3 ngọc |

Bản này không thay được việc mở thêm điểm đến (TVT giai đoạn 2 trở đi). Nó lo phần còn lại: cho người chơi một mục tiêu trung hạn nhìn thấy được ngay tại căn cứ.

Mục tiêu:

1. Lái xe ở căn cứ thành lối chơi có lựa chọn, không chỉ là quãng đường giữa ba trạm.
2. Có một chuỗi mục tiêu trung hạn mà mỗi nấc đổi cảnh căn cứ và cho một lợi ích thật.
3. Nhiệm vụ có người nhờ, có lý do, và đòi làm khác đi chứ không chỉ làm nhiều lên.
4. Ngọc có chỗ tiêu.
5. Chừa sẵn chỗ nối với vòng chế tạo của CT, nhưng chơi được mà không cần chờ chế tạo.

Ngoài phạm vi (để bước sau, chỉ nêu chỗ nối ở [mục 11](#11-lộ-trình)): mầm xanh và nhà kính, bão bụi, robot phụ việc, xây công trình tự do.

## 2. Nguồn ý tưởng và giới hạn

Ý tưởng lấy từ phim WALL-E ở mức chủ đề: một robot nhỏ lầm lũi dọn dẹp, ép phế liệu thành khối, nhặt giữ những món đồ của thế giới cũ.

- **BPL-R1.** Không dùng tên, nhân vật, hình dáng, câu thoại hay món đồ đặc trưng của phim. Xe là xe tự hành sáu bánh của bộ hình MARS 2060; đồ cũ là đồ đời thường của Việt Nam ([mục 5](#5-đồ-cũ)).
- **BPL-R2.** Giữ giọng kể của CT-R2: không tận thế, không đồng hồ đếm ngược. Phế liệu là đồ của thời khai thác cũ để lại; dọn nó là việc bình thường, hơi buồn cười, và có ích.

Lưu ý về lịch sử: các bản đầu của game từng có "cải tạo đất" (san lấp theo ngày, mở dần từng lô) và bản v2 đã bỏ. Bản này khác ở ba điểm: không có gì phải chờ theo ngày, không khoá trạm nào đang dùng, và việc dọn là thao tác trực tiếp của người chơi.

## 3. Chiếc xe là nhân vật

- **BPL-R3.** Chiếc xe ở căn cứ và chiếc xe robot đi giao trên hành tinh là **một**: lúc phóng nó lên tàu, lúc tàu rời hành tinh nó theo về. Hai cảnh vốn đã dùng chung ảnh xe; bản này chỉ nói rõ điều đó trong truyện và trong chữ.
- **BPL-R4.** Xe có tên gọi là **Bảy** (xe tự hành số 07 của trạm). Trưởng trạm (CT-R7) vẫn không có tên.
- **BPL-R5.** Xe tỏ thái độ bằng một bong bóng nhỏ trên đầu, hiện vài giây: dấu chấm than khi gom được đồ cũ, nốt nhạc khi vừa khôi phục xong một công trình, dấu ba chấm khi đứng yên lâu. Không có chữ, không có lời thoại.
- **BPL-R6.** Lúc bấm PHÓNG, xe không còn đứng ở cửa bệ: nó biến khỏi cảnh căn cứ cho tới khi chuyến bay chốt sổ, rồi hiện lại ở cửa bệ.

## 4. Bãi phế liệu

### 4.1. Vòng chơi

```
đống phế liệu ngoài bãi ──▶ xe gom (mỗi tải một chỗ trên thùng xe) ──▶ Trạm ép ──▶ khối ép
        ▲                                │                                          │
        │                                └──▶ thỉnh thoảng lòi ra một món đồ cũ      ▼
 mỗi ngày gió bới thêm vài đống                                    khôi phục công trình cũ quanh căn cứ
                                                                   (sau này: vật tư cho chế tạo)
```

Vòng này chạy song song với vòng vận tải của TVT mục 2 và dùng chung hai thứ: thùng xe và đồng hồ trạm. Vì đồng hồ vẫn chạy lúc xe đi gom, người chơi luôn phải chọn giữa gom thêm một chuyến và chở kiện ra bệ cho kịp hạn.

### 4.2. Bãi nằm ở đâu

Bản đồ `red_base` có khung nhìn 28 × 28 ô, trong đó sân căn cứ chiếm 14 × 14 ô ở giữa. Dải đất rộng 5 ô bên kia đường dịch vụ hiện chỉ để ngắm.

- **BPL-R7.** Xe đi được trên toàn khung nhìn 28 × 28 ô, kể cả đường dịch vụ. Tám công trình làm cảnh và các đống phế liệu là vật cản.
- **BPL-R8.** Dải đất quanh căn cứ chia thành bốn **khu bãi**, mỗi khu là một cạnh:

| Khu | Vị trí trên bản đồ | Công trình cũ trong khu | Mở ở cấp | Số đống lúc đầu |
|---|---|---|---|---|
| 1. Khu kho bãi | Cạnh x thấp (trên trái màn hình) | Kho chứa (thành Trạm ép), Nhà máy điện, Trung tâm hàng hóa | 1 | 18 |
| 2. Khu nghiên cứu | Cạnh y thấp (trên phải) | Phòng thí nghiệm, Trung tâm vận hành, Trạm quan trắc | 2 | 18 |
| 3. Khu đường băng | Cạnh x cao (dưới phải) | Tàu con thoi | 3 | 20 |
| 4. Khu ăng-ten | Cạnh y cao (dưới trái) | Vệ tinh thông tin | 4 | 20 |

- **BPL-R9.** Khu chưa mở thì đống phế liệu trong khu vẫn hiện nhưng mờ, chạm vào chỉ hiện "Mở ở cấp N". Ranh khu ghi trong gói bản đồ (actor kiểu `salvage_zone`: tên, khung ô, cấp mở), không ghi trong mã.

### 4.3. Đống phế liệu

- **BPL-R10.** Mỗi đống chiếm một ô, có **cỡ** 1, 2 hoặc 3 tải. Tỉ lệ lúc dựng ván: 50% cỡ 1, 35% cỡ 2, 15% cỡ 3. Vị trí và cỡ sinh từ hạt giống của ván, lưu trong file lưu.
- **BPL-R11.** Chạm vào một đống thì xe chạy tới ô cạnh nó và tự gom. Mỗi tải mất 1,2 giây và chiếm **một chỗ trên thùng xe**, chung với kiện hàng (TVT-R25: 3 chỗ, tới 8 khi nâng Thùng xe). Thùng đầy thì dừng gom.
- **BPL-R12.** Gom hết tải thì đống biến mất, ô đó đi lại được. Mỗi tải cho 1 kinh nghiệm.
- **BPL-R13.** Mỗi ngày trạm, ở mỗi khu đã mở sinh thêm 1 đống cỡ 1 tại một ô trống ngẫu nhiên, miễn là khu đó đang có dưới 6 đống. Nhờ vậy bãi không bao giờ cạn hẳn, nhưng nguồn chính vẫn là các đống ban đầu.

### 4.4. Trạm ép và khối ép

- **BPL-R14.** Kho chứa ở Khu kho bãi là **Trạm ép**, chạy được từ đầu ván. Xe tới cửa Trạm ép thì mọi tải phế liệu trên thùng thành khối ép, 1 tải ra 1 khối, không mất thời gian. Kiện hàng trên thùng không bị đụng tới.
- **BPL-R15.** Khối ép là một con số trong kho của trạm, không giới hạn, không bán được. HUD có ô khối ép cạnh ô xu, chỉ hiện từ khi có khối đầu tiên.

### 4.5. Khôi phục công trình cũ

Đây là chỗ tiêu khối ép ở bước này, và là chuỗi mục tiêu trung hạn của căn cứ.

- **BPL-R16.** Bảy công trình làm cảnh quanh căn cứ bắt đầu ở trạng thái **bỏ hoang**: ảnh vẽ tối và ngả nâu. Khôi phục xong thì ảnh trở lại bình thường và công trình cho một lợi ích vĩnh viễn.
- **BPL-R17.** Khôi phục tốn khối ép và xu, làm ở thẻ Trạm ép, xong ngay. Chỉ khôi phục được công trình thuộc khu đã mở.

| Công trình | Khu | Khối ép | Xu | Lợi ích |
|---|---|---|---|---|
| Nhà máy điện | 1 | 10 | 100 | Xe chạy nhanh hơn 15% ở căn cứ |
| Trung tâm hàng hóa | 1 | 14 | 250 | Thùng xe thêm 1 chỗ (cộng với nâng cấp Thùng xe) |
| Trung tâm vận hành | 2 | 16 | 400 | Bảng đơn chứa thêm 2 đơn; đơn mới về nhanh hơn 20% |
| Phòng thí nghiệm | 2 | 20 | 700 | Mẫu vật và đồ cũ cho gấp rưỡi kinh nghiệm |
| Trạm quan trắc | 2 | 16 | 400 | Vùng xanh lúc phóng rộng thêm bằng một cấp Dẫn đường |
| Tàu con thoi | 3 | 30 | 1.500 | Cứ 3 ngày trạm thả về một khoang có 3 khối ép, 30% kèm một món đồ cũ |
| Vệ tinh thông tin | 4 | 18 | 600 | Đơn mới có hạn giao dài thêm nửa ngày |

- **BPL-R18.** Tổng khối ép cần cho cả bảy công trình là 124. Tổng khối từ các đống ban đầu khoảng 125 (76 đống, trung bình 1,65 tải). Nghĩa là dọn sạch bốn khu thì vừa đủ khôi phục hết; khối từ các đống sinh thêm mỗi ngày là phần dư để dành cho chế tạo.

### 4.6. Tiến độ dọn bãi

- **BPL-R19.** Mỗi khu có một thanh tiến độ: số đống ban đầu đã dọn trên tổng số đống ban đầu. Dọn hết thì nền của khu đổi từ ô đá sang ô đất trơn và khu được ghi "Đã dọn sạch". Đống sinh thêm mỗi ngày không tính vào thanh này.
- **BPL-R20.** Dọn sạch một khu thưởng 2 ngọc và 30 kinh nghiệm × số thứ tự của khu.

## 5. Đồ cũ

- **BPL-R21.** Mỗi tải gom được có 8% khả năng lòi ra một **món đồ cũ** (đống cỡ 3: 15% cho mỗi tải). Món đồ không chiếm chỗ trên thùng xe; thẻ khám phá hiện ngay như thẻ mẫu vật.
- **BPL-R22.** Có 12 món, chia theo năm bậc hiếm đang dùng cho mẫu vật. Chúng nằm ở ngăn thứ tư của Bộ sưu tập, tên là "Trái Đất". Mỗi món có một dòng lời kể theo giọng của CT mục 7.7.
- **BPL-R23.** Món đã có rồi mà gặp lại thì chỉ cộng số lần và kinh nghiệm, không cho ngọc hay xu.

| Món | Bậc hiếm | Lời kể (mẫu giọng) |
|---|---|---|
| Ấm nhôm | Thường | Móp một bên. Vẫn đun được nước, nếu còn chỗ nào cho đun. |
| Hộp cơm inox | Thường | Ba ngăn, khoá vẫn sập. Ngăn dưới còn một cái thìa. |
| Đèn bão | Thường | Bấc khô cong. Lâm bảo đổ dầu vào là sáng. |
| Mũ bảo hộ thợ mỏ | Thường | Trên vành có khắc tay một cái tên và chữ "ca 3". |
| Xe đạp trẻ con | Thường | Còn một bánh phụ. Bánh kia chắc đã tới lúc tháo. |
| Băng cassette | Hiếm | Nhãn viết tay: "Nhạc đi đường". Chưa ai tìm ra máy để nghe. |
| Radio bán dẫn | Hiếm | Vặn hết dải chỉ có tiếng rè. Vân vẫn để nó trên bàn trực. |
| Bàn cờ tướng | Hiếm | Thiếu một quân tốt. Ai đó đã thay bằng một cái nắp chai. |
| Máy ảnh phim | Quý | Trong máy còn cuộn phim chụp dở. Chưa ai dám tráng. |
| Quả địa cầu | Quý | Biển còn xanh, và có vài nước mà giờ đã đổi tên. |
| Đồng hồ quả lắc | Sử thi | Lên dây thì chạy. Chậm mỗi ngày bốn phút, ai cũng bảo thế là vừa. |
| Lọ hạt giống | Huyền thoại | Nắp sáp còn nguyên. Nhãn ghi: "Giữ khô. Gieo khi có đất." |

Lọ hạt giống là chỗ nối sang phần mầm xanh ở bước sau: tìm được nó thì mở được nhà kính.

## 6. Lời nhờ

Thay cho ba nhiệm vụ đếm số hiện nay.

- **BPL-R24.** Trạm có tối đa **ba lời nhờ** cùng lúc. Mỗi lời nhờ gồm: người nhờ (một trong tám nhân vật của CT-R9), một câu nhờ, một điều kiện, phần thưởng, và một câu cảm ơn khi xong.
- **BPL-R25.** Mỗi điều kiện đòi **làm khác đi**, không chỉ làm nhiều lên. Chín kiểu:

| Kiểu | Điều kiện | Ví dụ |
|---|---|---|
| `haul` | Giao N đơn của một loại hàng tới một điểm đến | Giao 2 đơn Dễ hỏng tới Trạm quỹ đạo |
| `full` | Một chuyến đầy tàu tới một điểm đến | Một chuyến đầy tàu tới Mặt Trăng |
| `soft` | Hạ cánh êm bằng tay ở một điểm đến | Hạ cánh êm xuống Mặt Trăng |
| `clean` | Giao hết hàng trong một chuyến, xe còn từ 30% pin | Giao hết ở Trạm quỹ đạo, pin còn từ 30% |
| `sample` | Mang về một mẫu vật từ bậc Hiếm trở lên | Một mẫu vật bậc Hiếm trở lên từ Mặt Trăng |
| `cubes` | Nộp N khối ép (bị trừ khỏi kho) | Nộp 6 khối ép |
| `clear` | Dọn N đống ở một khu | Dọn 5 đống ở Khu nghiên cứu |
| `relic` | Tìm một món đồ cũ chưa có | Tìm một món đồ cũ mới |
| `restore` | Khôi phục một công trình | Khôi phục Nhà máy điện |

- **BPL-R26.** Lời nhờ lấy từ một bảng mẫu viết tay (khoảng 30 mẫu lúc đầu). Mỗi mẫu có điều kiện xuất hiện: cấp, điểm đến đã mở, khu đã mở, công trình chưa khôi phục. Không sinh lời nhờ mà người chơi không thể làm ở thời điểm đó.
- **BPL-R27.** Xong một lời nhờ thì nhận thưởng ngay tại chỗ, từ nút nhiệm vụ trên HUD; không phải lái về Đài chỉ huy. Chỗ trống được lấp bằng một lời nhờ mới khi sang ngày trạm kế tiếp.
- **BPL-R28.** Mỗi ngày trạm được **đổi** một lời nhờ miễn phí; đổi thêm tốn 1 ngọc.
- **BPL-R29.** Phần thưởng: xu = 30 × cấp người chơi; kinh nghiệm = 15 × cấp; thêm 2–4 khối ép cho các kiểu vận tải, hoặc 1 ngọc cho các kiểu `soft`, `clean`, `relic`, `restore`.
- **BPL-R30.** **Nhiệm vụ chương** của CT-R32 giữ nguyên chỗ: ghim phía trên ba lời nhờ. Trước khi có chế tạo, hai chương đang chơi được dùng mục tiêu tạm:

| Chương | Mục tiêu tạm | Mục tiêu thêm vào khi có chế tạo (theo CT) |
|---|---|---|
| 1. Bậc thềm | Giao 3 đơn tới Trạm quỹ đạo · Nhặt khoang hồi về đầu tiên · Khôi phục Nhà máy điện | Lắp và giao 1 Tấm pin tái chế |
| 2. Nước trên đá | Hạ cánh êm xuống Mặt Trăng · Dọn sạch Khu kho bãi | Giao 1 Mũi khoan băng · Gom 3 Băng Mặt Trăng |

Mẫu lời nhờ (giọng theo CT-R5):

| Người nhờ | Câu nhờ | Điều kiện | Câu cảm ơn |
|---|---|---|---|
| Kỹ sư trưởng Lâm | Mái Xưởng thủng một lỗ bằng cái mâm. Cho tôi xin ít khối ép. | `cubes` 6 | Kín rồi. Lần sau mưa bụi tôi khỏi phải che bằng bạt. |
| Điều phối viên Vân | Phòng trực thiếu một thứ gì đó để nhìn. Bảy mà nhặt được gì lạ thì mang về nhé. | `relic` | Tôi để nó cạnh cái radio. Hợp lắm. |
| Khuê | Rau gửi lên toàn tới lúc héo. Lần này cho hai chuyến tươi liền nhau được không? | `haul` 2 Dễ hỏng, Trạm quỹ đạo | Cả trạm ăn sa lát. Có người khóc, tôi không nói tên. |
| Khuê | Cổng ghép số 2 mới sơn. Ghép nhẹ tay giùm. | `soft` Trạm quỹ đạo | Không một vết xước. Tổ sơn gửi lời cảm ơn. |
| Thạch | Mỏ sắp đổi ca, cần đủ đồ trong một chuyến. Chất cho đầy vào. | `full` Mặt Trăng | Đủ cả. Ca mới xuống hố với đồ nghề mới. |
| Thạch | Bụi ở đây ăn pin lắm. Xem Bảy giao hết mà còn dư pin được không. | `clean` Mặt Trăng | Còn dư thật. Tôi thua cá với cả đội rồi. |
| Kỹ sư trưởng Lâm | Dãy pin mặt trời bên bãi vẫn còn dùng được, chỉ cần dọn và vá. | `restore` Nhà máy điện | Có điện. Bảy chạy nhanh hẳn, anh thấy không? |
| Điều phối viên Vân | Khu nghiên cứu bừa quá, máy đo không dựng được. Dọn giúp vài đống. | `clear` 5, Khu nghiên cứu | Gọn rồi. Giờ thì thấy cả đường chân trời. |

## 7. Ngọc tiêu vào đâu

- **BPL-R31.** Ngọc có năm chỗ tiêu:

| Chỗ tiêu | Giá | Ghi chú |
|---|---|---|
| Chip dẫn đường | 3 | Đã có (TVT mục 9) |
| Đổi thêm một lời nhờ | 1 | Sau lần đổi miễn phí trong ngày (BPL-R28) |
| Gia hạn một đơn đã nhận thêm 1 ngày | 2 | Mỗi đơn một lần |
| Gọi xe rác | 4 | Thả ngay 5 đống cỡ 2 vào một khu đã mở |
| Sơn xe | 8 mỗi màu | Năm màu; chỉ đổi màu, không đổi chỉ số |

- **BPL-R32.** Nguồn ngọc: lên cấp (+1, đã có), lời nhờ (BPL-R29), dọn sạch khu (BPL-R20), nhiệm vụ chương (CT-R32). Game không bán ngọc (TVT để mua bán bằng tiền thật ngoài phạm vi).

## 8. Giao diện

Theo đúng UI kit đã sửa ngày 2026-12-06 (README, mục "Bộ giao diện").

| Chỗ | Thay đổi |
|---|---|
| HUD phải trên | Thêm ô khối ép cạnh ô xu, hiện từ khối đầu tiên |
| Ô việc kế tiếp | Khi không còn việc vận tải: "Gom phế liệu ở Khu …" hoặc "Chở N tải ra Trạm ép"; chạm vào thì xe chạy tới |
| Cảnh căn cứ | Đống phế liệu vẽ như vật thể trên bản đồ; đang gom thì có vòng tiến độ và chữ "+1" bay lên; công trình bỏ hoang vẽ tối; bong bóng thái độ trên đầu xe |
| Thẻ Trạm ép (mới) | Số khối đang có; bốn thanh tiến độ khu; danh sách công trình với giá, lợi ích và nút Khôi phục |
| Thẻ Đài chỉ huy | Tab "Nhiệm vụ" đổi thành "Lời nhờ": nhiệm vụ chương ghim trên, ba lời nhờ bên dưới, nút Đổi |
| Bộ sưu tập | Thêm ngăn "Trái Đất" cho 12 món đồ cũ |
| Điện thoại | Thêm mục Sơn xe |

Hình cần thêm (chưa có trong bộ hình MARS 2060): ba cỡ đống phế liệu, khối ép, 12 món đồ cũ, năm bong bóng thái độ. Trước khi có ảnh, đống phế liệu và bong bóng vẽ bằng mã, đồ cũ dùng các kiểu hình vẽ bằng mã đang có (`Icons.draw_item`). Công trình bỏ hoang không cần ảnh mới: vẽ ảnh sẵn có với màu nhân tối.

## 9. Ảnh hưởng tới hai bản đã duyệt

| Chỗ | Đổi hay bổ sung | Nội dung |
|---|---|---|
| CT-R12, CT-R17 (vật tư Trái Đất là một khoản xu) | **Đổi**, nếu duyệt quyết định 4 | Vật tư Trái Đất trả bằng khối ép: 1 khối cho mỗi ô của món. Thiếu khối thì phần thiếu trả bằng xu theo đúng công thức CT-R17 (30% tiền công mỗi ô). Nhờ vế sau, CT-R25 (không bao giờ kẹt) vẫn đúng |
| CT hồi kết (vật tư giảm 20%) | Giữ | Áp lên số khối, làm tròn lên |
| CT-R32 (nhiệm vụ chương ghim trên ba nhiệm vụ thường) | Bổ sung | "Ba nhiệm vụ thường" thành ba lời nhờ; mục tiêu chương 1 và 2 dùng bảng tạm ở BPL-R30 cho tới khi có chế tạo |
| TVT mục 9 (ngọc từ nhiệm vụ và lên cấp; mua chip) | Bổ sung | Thêm nguồn và chỗ tiêu ở mục 7 |
| TVT mục 7 (xe chỉ chạy trong sân) | Bổ sung | Xe đi được cả khung nhìn 28 × 28 ô (BPL-R7) |
| TVT-R25 (xe chở 3 kiện) | Bổ sung | Tải phế liệu dùng chung chỗ với kiện (BPL-R11) |
| TVT mục 1, "ngoài phạm vi: xây thêm công trình tự do" | Giữ | Khôi phục công trình có sẵn ở chỗ cố định không phải xây tự do |

Hai bản kia đã được sửa theo bảng này ngày 2026-12-06.

## 10. Dữ liệu và mã

| Chỗ | Thêm gì |
|---|---|
| `maps/red_base/` (qua `tools/gen_map_mars.gd`) | Bốn actor `salvage_zone`; cửa của Trạm ép |
| `scripts/data.gd` | Bảng cỡ đống, `RESTORE` (bảy công trình: khu, khối, xu, lợi ích), `RELICS` (12 món), `REQUESTS` (bảng mẫu lời nhờ), `GEM_SHOP` |
| `scripts/game.gd` | Trạng thái mới trong `s`: `cubes`, `heaps`, `restored`, `relics`, `requests`, `paint`, `load` (tải phế liệu trên xe). Hàm: gom, ép, khôi phục, sinh đống theo ngày, lời nhờ (thay `_gen_quest`, `_quest_add`), chỗ tiêu ngọc. File lưu lên phiên bản 4, **chuyển** từ phiên bản 3 (thêm khoá mới, không xoá ván) |
| `scripts/world_view.gd` | Vùng đi lại theo khung nhìn bản đồ; vẽ đống, vòng gom, công trình bỏ hoang, bong bóng thái độ; chạm đống để gom |
| `scripts/ui/panels.gd`, `main.gd` | Thẻ Trạm ép, tab Lời nhờ, ngăn Trái Đất, ô khối ép, lời nhắc việc mới |
| `tools/smoke_test.gd` | Xem dưới |

Kiểm thử tự động cần có: tổng số đống và tổng khối khớp BPL-R18; gom đầy thùng thì dừng, kiện hàng không bị ép; khôi phục trừ đúng khối và xu, lợi ích có hiệu lực (tốc độ xe, chỗ trên thùng, cỡ bảng đơn, hạn giao); khu chưa mở không gom được; mỗi kiểu lời nhờ hoàn thành đúng điều kiện và không hoàn thành khi sai (ví dụ `soft` không tính khi bấm tự hạ cánh); không sinh lời nhờ bất khả thi; file lưu phiên bản 3 nạp lên còn nguyên tiến độ.

Ví dụ kiểm tra bằng tay:

- Ván mới, thùng xe 3 chỗ, Khu kho bãi có 18 đống. Gom một đống cỡ 3 mất 3,6 giây, thùng đầy. Tới Trạm ép: 3 khối. Bốn lượt như vậy được 12 khối, đủ khôi phục Nhà máy điện (10 khối, 100 xu), còn dư 2.
- Dọn sạch Khu kho bãi (18 đống, khoảng 30 khối) thì đủ cho Nhà máy điện và Trung tâm hàng hóa (24 khối), dư khoảng 6.

## 11. Lộ trình

| Bước | Nội dung | Chơi được gì sau bước |
|---|---|---|
| 1a | Xe đi cả khung nhìn; bốn khu; đống phế liệu; gom; Trạm ép; ô khối ép | Lái ra bãi, gom, ép, thấy bãi vơi dần |
| 1b | Bảy công trình bỏ hoang, khôi phục, bảy lợi ích; thanh tiến độ khu | Có chuỗi mục tiêu trung hạn, căn cứ sáng dần |
| 1c | Đồ cũ, ngăn Trái Đất, bong bóng thái độ | Gom có bất ngờ |
| 1d | Lời nhờ thay nhiệm vụ đếm; mục tiêu chương 1 và 2; chỗ tiêu ngọc | Nhiệm vụ có người nhờ, ngọc có giá |

Mỗi bước kết thúc bằng test tự động đạt và một lần chơi thử trên bản web.

### 11.1. Bước 1a đã làm gì

Làm ngày 2026-12-06. Mã: `Game` (mục "Bãi phế liệu": `salvage_zones`, `gather`, `compact`, `zone_progress`, sinh đống theo ngày), `WorldView` (`go_heap`, vẽ đống, vòng gom), thẻ Trạm ép ở `panels.gd`, bốn actor `salvage_zone` trong `maps/red_base/`. Test ở `tools/smoke_test.gd` (mục "Bãi phế liệu") và `tools/map_test.gd`.

Đã có: BPL-R7 tới R15 và thanh tiến độ của BPL-R19. File lưu lên phiên bản 4, ván phiên bản 3 được chuyển khi nạp.

Khác bản thiết kế hoặc chưa làm ở bước này:

| Chỗ | Hiện trạng | Để tới |
|---|---|---|
| Ô việc kế tiếp nhắc "Gom phế liệu ở Khu …" | Chỉ hiện khi bảng đơn trống, vì có đơn mới thì lời nhắc nhận đơn luôn đứng trước | Bước 1d, khi lời nhờ cho việc gom một lý do riêng |
| BPL-R9, đống ở khu chưa mở | Vẽ mờ; chạm vào thì hiện thông báo "Khu … mở ở cấp N" | Xong |
| BPL-R19, nền khu đổi sang đất trơn khi dọn sạch; BPL-R20, thưởng dọn sạch khu | Chưa làm | Bước 1b |
| BPL-R3 tới R6 (tên xe, bong bóng thái độ, xe lên tàu lúc phóng) | Chưa làm | Bước 1c |
| Hình đống phế liệu, khối ép | Vẽ bằng mã | Khi có ảnh nhóm K |

### 11.2. Bước 1b đã làm gì

Làm ngày 2026-12-06. Đã có BPL-R16 tới R20: bảy công trình bỏ hoang vẽ tối, khôi phục ở thẻ Trạm ép bằng khối ép và xu (`GameData.RESTORE`, `Game.restore`), bảy lợi ích có hiệu lực, dọn sạch khu thì thưởng ngọc, kinh nghiệm và nền khu đổi sang đất trơn. Test ở `tools/smoke_test.gd`, mục "Khôi phục công trình cũ" và "Dọn sạch một khu".

Điều thấy được khi làm:

- **Lợi ích "bảng đơn thêm 2 chỗ" gần như không có tác dụng.** Với nhịp sinh đơn và hạn giao hiện nay, bảng chỉ có trung bình khoảng 5 tới 6 đơn nên hiếm khi chạm trần 8. Phần có ích của Trung tâm vận hành là đơn về nhanh hơn 20%. Cần chỉnh lại khi cân bằng.
- Lợi ích của Phòng thí nghiệm mới áp cho mẫu vật; đồ cũ chưa có (bước 1c).
- Khoang của Tàu con thoi chưa có đồ cũ (bước 1c); nó chỉ thả khi bãi đang có dưới 2 khoang chờ nhặt, để không chặn việc phóng.
- Ô việc kế tiếp nhắc "Đủ khối ép: khôi phục …" khi có công trình khôi phục được và không còn việc vận tải dở dang.

Chỗ nối cho bước sau, chưa thiết kế chi tiết:

- **Mầm xanh:** Lọ hạt giống mở nhà kính; nguyên liệu các hành tinh gửi về nuôi cây; mỗi mốc thì một khu đã dọn sạch đổi sang nền có cây. Khớp hồi kết "Vòng khép" của CT.
- **Bão bụi:** Trạm quan trắc báo trước; bão tới thì không phóng được; bão tan thì thả thêm đống phế liệu (thay cho BPL-R13).
- **Robot phụ việc:** sửa từ khối ép; mỗi con tự làm một việc vặt, ví dụ chở kiện từ Kho ra Bệ.
- **Chế tạo (CT bước A–E):** khối ép thành vật tư Trái Đất.

## 12. Quyết định cần chốt

| # | Câu hỏi | Đề xuất | Phương án khác |
|---|---|---|---|
| 1 | Xe có tên không? | Có, tên "Bảy" | Không đặt tên; hoặc bạn chọn tên khác |
| 2 | Phế liệu và kiện hàng có chung thùng xe không? | Chung: mỗi tải chiếm một chỗ như một kiện | Thùng riêng 4 tải, không ảnh hưởng kiện hàng |
| 3 | Khối ép dùng vào đâu ở bước này? | Khôi phục bảy công trình cũ quanh căn cứ, mỗi cái một lợi ích | Chỉ để dành cho chế tạo; hoặc bán lấy xu |
| 4 | Vật tư Trái Đất của chế tạo (CT quyết định 4)? | Đổi sang khối ép, thiếu thì bù bằng xu | Giữ là một khoản xu như CT đã duyệt |
| 5 | Bãi có cạn không? | Đống ban đầu là hữu hạn; mỗi ngày mỗi khu sinh thêm 1 đống nhỏ | Mọc lại không giới hạn; hoặc hết hẳn |
| 6 | Khu bãi mở theo gì? | Theo cấp người chơi (1, 2, 3, 4) | Theo việc dọn sạch khu trước |
| 7 | Nhiệm vụ đếm số hiện nay? | Bỏ, thay hẳn bằng lời nhờ | Giữ, và thêm lời nhờ bên cạnh |
| 8 | Nhận thưởng ở đâu? | Ngay tại chỗ, từ nút trên HUD | Phải lái về Đài chỉ huy như hiện nay |
| 9 | Đồ cũ là gì? | 12 món đời thường Việt Nam ở mục 5 | Đồ chung chung không gắn nước nào; hoặc không làm đồ cũ |
| 10 | Hình còn thiếu? | Làm trước bằng hình vẽ bằng mã, viết prompt nhóm K để vẽ sau | Chờ có ảnh rồi mới làm |

## 13. Điều chưa biết

- Chưa có con số nào được chơi thử. Đáng ngờ nhất là nhịp gom: nếu gom quá nhanh so với kiếm xu thì khối ép thừa mà xu thiếu, và ngược lại.
- Thùng xe dùng chung (quyết định 2) có thể gây bực khi đơn sắp hết hạn mà thùng đang đầy phế liệu. Nếu chơi thử thấy vậy thì chuyển sang thùng riêng.
- Bản này không làm game dài hơn về số điểm đến: vẫn chỉ có Trạm quỹ đạo và Mặt Trăng cho tới khi làm TVT giai đoạn 2.
