# Cốt truyện và vòng chế tạo (CT)

Bản thiết kế cốt truyện cho Bệ Phóng: vì sao trạm tồn tại, mỗi hành tinh cần gì và cho lại gì, và việc **chế tạo** gắn vào vòng chơi vận tải thế nào.

- Trạng thái: **đã duyệt ngày 2026-12-06** theo cả mười đề xuất ở mục 11. Chưa có dòng mã nào cho bản này; bước A–E ở [mục 10](#10-lộ-trình) chưa làm.
- Ngày viết: 2026-12-06.
- Đi kèm bản thiết kế vận tải [tram-van-tai.md](tram-van-tai.md) (TVT, đã duyệt 2026-12-05). Yêu cầu của bản này đánh số **CT-R…** để không trùng với TVT-R….
- Mọi con số cân bằng trong bản này là số khởi điểm, tính trên giấy, **chưa chơi thử**.
- Sửa ngày 2026-12-06 theo [bai-phe-lieu.md](bai-phe-lieu.md) (BPL, đã duyệt cùng ngày): vật tư Trái Đất trả bằng khối ép (CT-R12, CT-R17), và ba nhiệm vụ thường thành ba lời nhờ (CT-R32).
- Mười quyết định ở [mục 11](#11-quyết-định-cần-chốt) đã chốt theo cột "Đề xuất".
- Lưu ý khi đọc: lúc viết bản này, `scripts/data.gd` đã có danh sách điểm giao (`PLANETS[].surface.sites`) và chú thích TVT-R35, TVT-R36 của màn giao hàng, nhưng file TVT chưa có mục 8.4. Những chỗ bản này dựa vào màn giao hàng đều ghi rõ là giả định.

## 1. Mục tiêu

1. Cho mỗi đơn hàng một lý do: ai cần món này, ở đâu, vì trời đất nơi đó ra sao.
2. Thêm việc thứ hai của người chơi bên cạnh vận chuyển: **chế tạo** món hàng trước khi chở.
3. Khép vòng: Trái Đất làm ra thứ các hành tinh cần; các hành tinh gửi về nguyên liệu để Trái Đất làm tiếp.
4. Giữ game tối giản: truyện kể bằng tên đơn, lời nhắn một dòng và thẻ mở chương. Không có đoạn cắt cảnh, không có hội thoại dài.

Ngoài phạm vi: lồng tiếng, ảnh chân dung nhân vật, nhánh truyện theo lựa chọn, cây công nghệ, dựng tên lửa từ linh kiện (TVT cũng để ngoài).

## 2. Bối cảnh và giọng kể

### 2.1. Bối cảnh

Tài nguyên Trái Đất cạn dần. Không phải sụp đổ: chỉ là mỗi năm mỏ sâu thêm một chút, giếng xa thêm một chút. Sau nhiều năm nghiên cứu sao Hỏa và các hành tinh khác, con người đã tìm ra cách sinh sống ở đó.

Nhưng mỗi nơi một kiểu trời đất. Mặt Trăng có bụi sắc và đêm dài hai tuần. Sao Hỏa có bão bụi. Sao Kim có mây axit. Europa có bức xạ. Sao Thủy có nắng nung 430 độ. Mỗi nơi cần những thứ riêng, và những thứ đó vẫn phải lắp ráp, chế tạo ở Trái Đất rồi đưa lên.

Ngược lại, mỗi nơi có thứ Trái Đất đang thiếu. Muốn chế tạo món cho hành tinh xa, trạm cần nguyên liệu từ những hành tinh gần hơn gửi về.

Một câu tóm cả game, dùng được làm khẩu hiệu ở màn tải:

> Trái Đất làm, các hành tinh dùng. Các hành tinh gửi, Trái Đất làm tiếp.

### 2.2. Giọng kể

- **CT-R1.** Mỗi lời nhắn tối đa hai dòng trên điện thoại (khoảng 90 ký tự). Thẻ mở chương tối đa ba câu.
- **CT-R2.** Kể bằng việc làm, không kể bằng nỗi sợ. Không có đồng hồ đếm ngược của Trái Đất, không có chữ "tận thế", không có chỉ số "Trái Đất còn bao nhiêu phần trăm".
- **CT-R3.** Không ai chết, không ai bị thương nặng (khớp TVT-R32). Thất bại là chuyện nghề: hàng mất, tàu nằm xưởng, người an toàn.
- **CT-R4.** Không có kẻ xấu. Cái khó duy nhất là trời đất của từng nơi và cái đồng hồ của trạm.
- **CT-R5.** Giọng ấm, hơi khô, có chút hài. Cư dân nói với trạm như đồng nghiệp ở xa, không như khách hàng.
- **CT-R6.** Bộ sưu tập chỉ gồm mẫu địa chất và hiện vật có thật (chốt lại ngày 2026-12-06, khi đưa bộ hình MARS 2060 vào game). Ba mẫu huyền thoại trước đây (Kẻ quá giang quỹ đạo, Thỏ ngọc, Sâu cát đỏ) được thay bằng Mảnh thiên thạch vi mô, Dăm kết va chạm và Thiên thạch sắt; Lá cờ bạc màu và Hóa thạch vi khuẩn (?) được thay bằng Đá anorthosit vùng cao và Đất sét lòng hồ cổ. Truyện không có sinh vật lạ: cái lạ nằm ở chính đất đá của từng nơi.

## 3. Vai của người chơi, của trạm, và nhân vật

- **CT-R7.** Người chơi là **Trưởng trạm** của Bệ Phóng. Không có tên riêng, không có giới tính, không có ảnh; game chỉ gọi là "Trưởng trạm".
- **CT-R8.** Bệ Phóng là một trạm **chế tạo và vận chuyển**: nhận yêu cầu từ các điểm định cư, lắp ráp món họ cần, chở tới tận điểm giao, rồi nhận nguyên liệu họ gửi về.
- **CT-R9.** Nhân vật chỉ là một cái tên và những dòng chữ. Mỗi người gắn với đúng một chỗ trong giao diện, để người chơi biết ai đang nói mà không cần ảnh.

| Nhân vật | Ở đâu trong game | Lý do tồn tại trong lối chơi |
|---|---|---|
| Điều phối viên Vân | Đài chỉ huy (`ctrl`) | Giọng của bảng đơn, thẻ mở chương, lời nhắc cửa sổ sắp mở, hướng dẫn đầu game |
| Kỹ sư trưởng Lâm | Nhà lắp ráp (`asm`) và Xưởng (`shop`) | Giọng của công thức, báo thiếu nguyên liệu, báo lắp xong, báo tàu bảo dưỡng xong |
| Khuê, trạm trưởng | Trạm quỹ đạo | Ký tên dưới lời nhắn của tuyến này |
| Thạch, đội trưởng mỏ băng | Mặt Trăng | như trên |
| Bác sĩ An | Sao Hỏa, Khu định cư | như trên |
| Phong, hoa tiêu khí cầu | Sao Kim, Bến khí cầu | như trên |
| Giang, nhà hải dương học | Sao Mộc (Europa), Phòng thí nghiệm biển | như trên |
| Tổ máy số 1 | Sao Thủy | Trạm tự động, không có người (khớp TVT mục 6.2). Nói cụt như bản báo cáo máy, là chỗ gây cười |

Sáu "người liên lạc" có việc thật: mỗi tuyến có một giọng, nên lời nhắn giao xong, lời nhắn trễ hạn và thanh uy tín của tuyến (TVT-R33) đều có một gương mặt để gắn vào.

Hành khách (TVT giai đoạn 3) trong truyện là người đổi ca: kỹ sư, bác sĩ, giáo viên, nhà nghiên cứu, và gia đình của họ. Sao Thủy không có khách vì ở đó không có người.

## 4. Sáu điểm đến

Mỗi điểm đến giữ nguyên năm chỉ số của TVT mục 4. Mục này chỉ thêm lý do và nội dung.

- **CT-R10.** Mỗi điểm đến có **hai nguyên liệu** riêng. Trong bốn điểm giao của nó (`PLANETS[].surface.sites`), hai điểm là **điểm sản xuất** (giao hàng tới đó thì được gửi lại nguyên liệu), hai điểm là **điểm sinh hoạt** (gửi lại lời nhắn).
- **CT-R11.** Hàng chở thẳng (không cần chế tạo) đặt tên theo nhu cầu của từng nơi, thay cho một danh sách tên dùng chung như hiện nay ([mục 7.3](#73-tên-đơn-hàng)).

### 4.1. Trạm quỹ đạo (cấp 1)

Bậc thềm của mọi chuyến đi xa: gần nhất, rẻ nhất, luôn mở, chỉ cần ghép nối (năng lượng 1, bay 1 ngày, hạ cánh 1, môi trường 1). Không có thời tiết. Trạm bay một vòng Trái Đất mỗi 90 phút nên thấy mặt trời mọc 16 lần một ngày; cái đáng ngại là mảnh vụn quỹ đạo và việc thứ gì cũng phải chở lên.

Cư dân: tổ lắp ghép, nhà nghiên cứu, người đổi chuyến đi xa hơn.

| Điểm giao | Ai ở đó | Cần từ Trái Đất | Gửi lại |
|---|---|---|---|
| Mô-đun nhà ở | Tổ lắp ghép, người chờ chuyến | Lõi lọc khí, nước uống, thuốc men | lời nhắn |
| Phòng thí nghiệm | Nhà nghiên cứu vi trọng lực | Thiết bị thí nghiệm, mẫu sinh học | **Tinh thể vi trọng lực** |
| Kho trạm | Thủ kho, đội gom vệ tinh hết hạn | Tấm pin tái chế, cuộn dây cáp | **Linh kiện thu hồi** |
| Vườn thủy canh | Người trồng rau | Khay thủy canh, hạt giống | lời nhắn |

### 4.2. Mặt Trăng (cấp 3)

Không gió, không mưa, không khí quyển: hạ cánh chỉ trông vào nhiên liệu hãm (hạ cánh 3). Ngày dài 14 ngày Trái Đất rồi đêm dài 14 ngày, nóng 120 độ rồi lạnh âm 170 độ. Bụi sắc như thủy tinh, bám vào mọi khớp máy (môi trường 2). Gần nên luôn mở, bay 2 ngày.

Cư dân: thợ mỏ băng ở các hố tối cực nam, nhà thiên văn, người trồng rau.

| Điểm giao | Ai ở đó | Cần từ Trái Đất | Gửi lại |
|---|---|---|---|
| Trạm Hằng Nga | Trạm chính, nơi tách khí từ bụi | Phụ tùng xe mỏ, trái cây, áo chống bụi | **Helium-3** |
| Mỏ băng cực nam | Thợ mỏ băng | Mũi khoan băng | **Băng Mặt Trăng** |
| Đài quan sát | Nhà thiên văn | Gương thiên văn | lời nhắn |
| Nhà kính | Người trồng rau | Khung nhà kính, hạt giống | lời nhắn |

### 4.3. Sao Hỏa (cấp 5)

Khí quyển mỏng, gần như toàn CO₂, lạnh trung bình âm 60 độ. Mỗi mùa bụi có thể che mặt trời nhiều tuần; gió giật làm vùng an toàn lúc hạ cánh nhảy đột ngột (hạ cánh 4). Hai hành tinh chỉ thẳng hàng thuận lợi một lần mỗi chu kỳ dài, nên cửa sổ thưa nhất game: 20 ngày mới mở 3 ngày, bay 7 ngày.

Một chi tiết của luật chơi tự nó thành truyện: hàng Dễ hỏng chỉ đi được chuyến tối đa 5 ngày (TVT mục 6.1), nên **rau tươi không tới được sao Hỏa**. Vì vậy sao Hỏa phải tự trồng, tự làm ra không khí và nước, và thứ họ đặt là máy móc để tự lo.

Cư dân: những gia đình định cư đầu tiên. Đây là nơi duy nhất trong game có trẻ con và lớp học.

| Điểm giao | Ai ở đó | Cần từ Trái Đất | Gửi lại |
|---|---|---|---|
| Khu định cư | Các gia đình, lớp học, phòng khám | Màng lọc bụi, thuốc men, sách vở | lời nhắn |
| Trạm khoan | Đội khoan nước ngầm | Cần khoan sâu | **Oxit sắt** |
| Nhà máy khí | Thợ tách ôxy | Máy tách khí | **Muối perclorat** |
| Trạm thời tiết | Người canh bão bụi | Cảm biến, pin dự phòng | lời nhắn |

### 4.4. Sao Kim, trạm mây (cấp 7)

Mặt đất 460 độ, áp suất gấp 90 lần Trái Đất, nên không ai xuống. Ở độ cao khoảng 50 km thì nhiệt độ và áp suất dịu gần như Trái Đất, và người ta sống trên những trạm treo dưới khí cầu. Khí quyển dày nên hãm rất dễ (hạ cánh 2). Cái giá là mây axit sunfuric và gió cuốn quanh hành tinh bốn ngày một vòng: môi trường 4, chuyến có người bắt buộc mang lớp chắn (TVT-R10). Cửa sổ 15 ngày mở 3 ngày, bay 5 ngày.

Cư dân: hoa tiêu khí cầu, thợ lọc khí, nhà khí tượng.

| Điểm giao | Ai ở đó | Cần từ Trái Đất | Gửi lại |
|---|---|---|---|
| Khoang nghiên cứu | Nhà khí tượng, nhà hóa học | Bình sinh ôxy, thiết bị thí nghiệm | **Cacbon mây** |
| Bến khí cầu | Hoa tiêu khí cầu | Khung khí cầu, dây neo | lời nhắn |
| Kho trạm mây | Thủ kho | Sơn chống axit, mặt nạ lọc, rau tươi | lời nhắn |
| Trạm lọc khí | Thợ lọc khí | Vỏ chống axit | **Axit sunfuric** |

### 4.5. Sao Mộc, mặt trăng Europa (cấp 9)

Một quả cầu băng nằm trong vành đai bức xạ của sao Mộc: môi trường 5, cao nhất game. Bề mặt âm 160 độ, băng nứt theo nhịp triều. Nắng yếu chỉ còn khoảng một phần hai mươi lăm so với Trái Đất nên pin mặt trời gần như vô dụng; mọi thứ chạy bằng lõi năng lượng chở từ Trái Đất. Không có khí quyển (hạ cánh 3). Xa nhất: bay 14 ngày, tàu vắng mặt ít nhất 28 ngày (TVT-R7). Cửa sổ 10 ngày mở 2 ngày.

Cư dân: đội khoan và nhà hải dương học, sống trong hầm dưới băng. Ít người, đổi ca rất lâu mới một lần, nên một kiện phim nhạc cũng quý như một kiện thuốc.

| Điểm giao | Ai ở đó | Cần từ Trái Đất | Gửi lại |
|---|---|---|---|
| Trạm khoan băng | Đội khoan | Mũi khoan nhiệt | **Muối magie** |
| Phòng thí nghiệm biển | Nhà hải dương học | Thiết bị thí nghiệm | **Khoáng biển ngầm** |
| Trạm tiếp năng lượng | Thợ điện | Lõi năng lượng | lời nhắn |
| Hầm trú bức xạ | Nơi cả trạm ngủ | Tấm chắn bức xạ, thuốc men, phim nhạc | lời nhắn |

### 4.6. Sao Thủy (cấp 11)

Gần mặt trời nhất nên tốn năng lượng nhất (năng lượng 5: tàu phải hãm ngược lại sức hút của mặt trời), nhưng quay quanh mặt trời nhanh nên cửa sổ dày nhất: 3 ngày mở 1 ngày, bay 4 ngày. Ngày 430 độ, đêm âm 180 độ, và một ngày ở đây dài 176 ngày Trái Đất. Nắng mạnh gấp khoảng bảy lần Trái Đất: khổ cho máy móc (môi trường 4), nhưng là nguồn điện gần như vô tận cho lò luyện.

Cư dân: không có người. Một trạm khai khoáng tự động, do Tổ máy số 1 trông coi. Đây là nơi có thứ Trái Đất thiếu nhất: kim loại.

| Điểm giao | Ai ở đó | Cần từ Trái Đất | Gửi lại |
|---|---|---|---|
| Mỏ quặng | Máy đào | Tay máy khai khoáng | lời nhắn (báo cáo máy) |
| Lò luyện | Lò chạy bằng nắng | Tấm chắn nhiệt | **Silic tinh luyện** |
| Trạm pin mặt trời | Dàn pin | Pin lưu điện | lời nhắn (báo cáo máy) |
| Kho quặng | Robot xếp hàng | Dầu bôi trơn, bánh răng, cảm biến nhiệt | **Kim loại hiếm** |

### 4.7. Tổng hợp: cần gì, cho gì

| Điểm đến | Trời đất | Cần từ Trái Đất (món chế tạo) | Cho lại (nguyên liệu) | Nguyên liệu dùng để làm món cho |
|---|---|---|---|---|
| Trạm quỹ đạo | Không trọng lực, cái gì cũng thiếu | Lõi lọc khí, Khay thủy canh, Tấm pin tái chế | Linh kiện thu hồi, Tinh thể vi trọng lực | Mặt Trăng, sao Hỏa và về sau |
| Mặt Trăng | Bụi sắc, đêm hai tuần | Mũi khoan băng, Khung nhà kính, Gương thiên văn | Băng Mặt Trăng, Helium-3 | Sao Hỏa, Europa |
| Sao Hỏa | Bão bụi, lạnh, trời loãng | Màng lọc bụi, Máy tách khí, Cần khoan sâu | Oxit sắt, Muối perclorat | Sao Kim, Europa |
| Sao Kim | Mây axit, gió xoáy | Vỏ chống axit, Bình sinh ôxy, Khung khí cầu | Axit sunfuric, Cacbon mây | Europa, sao Thủy |
| Sao Mộc (Europa) | Bức xạ, băng, thiếu nắng | Tấm chắn bức xạ, Mũi khoan nhiệt, Lõi năng lượng | Muối magie, Khoáng biển ngầm | Sao Thủy |
| Sao Thủy | Nắng nung, đêm băng | Tấm chắn nhiệt, Tay máy khai khoáng, Pin lưu điện | Kim loại hiếm, Silic tinh luyện | Trái Đất (hồi kết) |

Chuỗi này cố ý đi một chiều: món cho hành tinh mới cần nguyên liệu từ những hành tinh đã mở trước. Hệ quả mong muốn là **tuyến cũ không chết**: lên tới cấp 9 vẫn có lý do bay Trạm quỹ đạo, vì Tay máy khai khoáng cần Linh kiện thu hồi.

## 5. Vòng chế tạo

### 5.1. Vòng chơi sau khi thêm chế tạo

```
Bảng đơn ở Đài chỉ huy ──▶ đơn chở thẳng ─────────────────────────┐
        │                                                         ▼
        └──────────────▶ đơn chế tạo ──▶ Nhà lắp ráp ──▶ kiện chờ ở Nhà lắp ráp
                                          ▲                       │
                              nguyên liệu │                       ▼
                                          │              xe chở kiện ra bệ ──▶ phóng
   xe nhặt khoang hồi về ◀── tàu về ◀── xe robot giao tới điểm giao ◀── hạ cánh
   (nguyên liệu + mẫu vật)
```

Phần mới chỉ là nhánh giữa: Nhà lắp ráp và dòng nguyên liệu quay về. Mọi thứ khác là vòng chơi của TVT mục 2.

### 5.2. Nguyên liệu

- **CT-R12.** Có hai nguồn đầu vào cho một món chế tạo:
  - **Vật tư Trái Đất**: trả bằng **khối ép** (BPL mục 4.4) lúc bắt đầu lắp. Thiếu khối thì phần thiếu trả bằng xu (CT-R17), nên không bao giờ kẹt vì thiếu khối.
  - **Nguyên liệu hành tinh**: 12 loại ở bảng dưới, đếm theo **đơn vị**, nằm trong kho nguyên liệu của trạm.
- **CT-R13.** Kho nguyên liệu không có giới hạn ở bản đầu. Nguyên liệu không bán được, không hỏng.

| Nguyên liệu | Từ | Điểm sản xuất | Trong truyện |
|---|---|---|---|
| Linh kiện thu hồi | Trạm quỹ đạo | Kho trạm | Tháo từ vệ tinh hết hạn; đỡ phải đào quặng mới |
| Tinh thể vi trọng lực | Trạm quỹ đạo | Phòng thí nghiệm | Tinh thể nuôi trong không trọng lực, làm cảm biến và gương |
| Băng Mặt Trăng | Mặt Trăng | Mỏ băng cực nam | Nước sạch cho máy điện phân và làm mát |
| Helium-3 | Mặt Trăng | Trạm Hằng Nga | Nhiên liệu cho lõi năng lượng ở nơi thiếu nắng |
| Oxit sắt | Sao Hỏa | Trạm khoan | Đất đỏ, luyện thành thép |
| Muối perclorat | Sao Hỏa | Nhà máy khí | Phần dư sau khi tách ôxy; nung lên lại ra ôxy |
| Axit sunfuric | Sao Kim | Trạm lọc khí | Lọc từ mây, dùng cho pin và hóa chất |
| Cacbon mây | Sao Kim | Khoang nghiên cứu | Tách từ CO₂, kéo thành sợi cacbon chịu nhiệt |
| Muối magie | Sao Mộc (Europa) | Trạm khoan băng | Lõi khoan băng, luyện thành hợp kim nhẹ |
| Khoáng biển ngầm | Sao Mộc (Europa) | Phòng thí nghiệm biển | Khoáng từ đại dương dưới băng, làm chất điện phân |
| Kim loại hiếm | Sao Thủy | Kho quặng | Thứ Trái Đất thiếu nhất |
| Silic tinh luyện | Sao Thủy | Lò luyện | Luyện bằng nắng, làm pin mặt trời và mạch |

Nguyên liệu khác mẫu vật: "Băng Mặt Trăng" là hàng cư dân gửi theo lô, còn "Băng hố tối vĩnh cửu" là một món lạ ghi vào bộ sưu tập. Xem [mục 5.6](#56-khoang-hồi-về-nguyên-liệu-và-mẫu-vật).

### 5.3. Chế tạo ở đâu

Danh mục công trình hiện có 16 mục (12 nhà, 3 xe và 1 vệ tinh); bản đồ có 8 chỗ đặt: `ctrl`, `pad1`–`pad3`, `shop`, `asm`, `wx`, `fuel`.

- **CT-R14.** Chế tạo diễn ra ở chỗ đặt **`asm`**. Công trình ở chỗ này trong danh mục vốn đã là `hangar`, tên "Nhà lắp ráp"; TVT đang cho nó vai "Kho hàng". Đề xuất gọi lại đúng tên **Nhà lắp ráp**, với hai việc: lắp ráp món hàng, và giữ kiện chờ xe tới chở.
- **CT-R15.** Xưởng (`shop`) giữ nguyên vai của TVT: mua tàu, nâng cấp, bảo dưỡng.

Lý do chọn `asm` thay vì Xưởng:

| | Nhà lắp ráp (`asm`) | Xưởng (`shop`) |
|---|---|---|
| Quãng lái xe | Lắp xong, kiện nằm ngay chỗ kiện vẫn chờ; không thêm chặng nào | Phải chở món từ Xưởng sang Kho rồi mới ra bệ, hoặc thêm luật cho kiện chờ ở hai nơi |
| Tên và hình | Khớp sẵn tên trong danh mục và sprite đang dùng | Danh mục gọi là "Xưởng sửa chữa" |
| Độ đông của thẻ | Thẻ Kho hàng hiện chỉ có một danh sách | Thẻ Xưởng đã có tàu và bốn hạng nâng cấp |
| Truyện | "Lắp ráp, chế tạo" là đúng việc của trạm | Xưởng lo cho tàu, không lo cho hàng |

### 5.4. Công thức và dây chuyền

- **CT-R16.** Một **công thức** gồm: tên món, điểm đến và điểm giao, loại hàng và số ô (theo TVT mục 6.1), nguyên liệu hành tinh (0–3 đơn vị, tối đa 2 loại), vật tư Trái Đất (khối ép, CT-R17), thời gian lắp (ngày trạm).
- **CT-R17.** Vật tư Trái Đất = **1 khối ép cho mỗi ô** của món. Mỗi khối còn thiếu được thay bằng xu: 30% × tiền công mỗi ô của tuyến (TVT-R15), làm tròn tới 5 xu.
- **CT-R18.** Nhà lắp ráp có **một dây chuyền**: mỗi lúc lắp một món, xếp hàng chờ thêm tối đa 2 món. Thời gian lắp chạy theo đồng hồ trạm (TVT-R1, R2), nghĩa là dây chuyền chạy trong lúc người chơi lái xe và đứng yên khi mở thẻ.
- **CT-R19.** Bấm lắp là trừ ngay nguyên liệu và xu. Hủy món đang lắp thì hoàn nguyên liệu, không hoàn xu.
- **CT-R20.** Công thức mở theo chương ([mục 6](#6-mạch-truyện-theo-chương)): mở hành tinh nào thì có ngay các công thức loại Thường của hành tinh đó. Công thức Cồng kềnh và Nhạy mở khi tuyến đạt 2 sao uy tín, khớp TVT-R33; trước khi có uy tín tuyến (TVT giai đoạn 5) thì chúng mở cùng lúc với các công thức Thường.
- **CT-R21.** Ba công thức của Trạm quỹ đạo dùng rất ít hoặc không dùng nguyên liệu hành tinh, để vòng chế tạo tự khởi động được từ ván mới.

### 5.5. Đơn hàng trên bảng

Bảng đơn (TVT-R22) có hai loại đơn:

| | Đơn chở thẳng | Đơn chế tạo |
|---|---|---|
| Là gì | Hàng có sẵn: nước, rau, thuốc, phụ tùng | Một món trong bảng công thức, do một điểm giao cụ thể đặt |
| Sau khi nhận | Kiện có ngay ở Nhà lắp ráp (như TVT-R25) | Đơn nằm ở thẻ Nhà lắp ráp, chờ người chơi bấm lắp; lắp xong mới thành kiện |
| Tiền công | Như TVT-R15 | × 1,8 |
| Hạn giao | Như hiện nay | Hạn thường + thời gian lắp + 1 ngày |
| Uy tín (TVT-R33) | +1 điểm | +2 điểm |
| Nguyên liệu gửi lại | 1 đơn vị nếu tới điểm sản xuất | 2 đơn vị nếu tới điểm sản xuất |

- **CT-R22.** Mỗi đơn, cả hai loại, có thêm một **điểm giao** lấy từ `surface.sites` của điểm đến. Đơn chế tạo lấy điểm giao theo công thức; đơn chở thẳng lấy theo bảng hàng ở [mục 7.3](#73-tên-đơn-hàng). (Giả định: màn giao hàng cho xe robot chở từng kiện tới điểm giao của nó.)
- **CT-R23.** Khi người chơi đã có ít nhất một công thức, mỗi đơn mới sinh ra có 35% khả năng là đơn chế tạo. Bảng không bao giờ có quá 3 đơn chế tạo cùng lúc.
- **CT-R24.** Đơn chế tạo chỉ sinh ra cho công thức đã mở và vừa với tàu lớn nhất đang có (đúng cách `_gen_order` đang lọc theo `best_capacity`). Game **không** kiểm tra người chơi có đủ nguyên liệu hay không: thiếu thì đi chở tuyến có nguyên liệu đó, đấy chính là quyết định của người chơi.
- **CT-R25.** Bảng luôn có ít nhất 2 đơn chở thẳng tới Trạm quỹ đạo. Cùng với nhiên liệu miễn phí của tuyến này (TVT-R34), người chơi không bao giờ kẹt vì thiếu nguyên liệu.
- **CT-R26.** Bỏ đơn chế tạo đã nhận: mất cọc 20% như TVT-R24. Nếu món đã lắp xong thì món mất theo.

### 5.6. Khoang hồi về: nguyên liệu và mẫu vật

- **CT-R27.** Giữ **song song**. Khoang hồi về (TVT-R27) từ nay chứa hai thứ:
  - một **lô nguyên liệu**: tổng số đơn vị mà các điểm sản xuất gửi lại trong chuyến đó (CT-R10, bảng ở mục 5.5), cộng 1 đơn vị nếu chuyến đầy tàu (TVT-R16);
  - một **mẫu vật** như hiện nay, cho bộ sưu tập, giữ nguyên độ hiếm, khối lượng và thẻ khám phá.
- **CT-R28.** Lái xe ra nhặt khoang thì nguyên liệu vào thẳng kho nguyên liệu; không phải chở về Nhà lắp ráp.
- **CT-R29.** Chuyến không giao được đơn nào tới điểm sản xuất thì khoang chỉ có mẫu vật.
- **CT-R30.** Mỗi mẫu vật có thêm một dòng "lời kể" trên thẻ khám phá ([mục 7.7](#77-lời-kể-trên-thẻ-mẫu-vật)). Đây là chỗ kể chuyện thong thả nhất của game.

Vì sao không biến mẫu vật thành nguyên liệu: mẫu vật rơi ngẫu nhiên theo độ hiếm, mà chế tạo cần nguồn chắc chắn. Cần Băng mà mở khoang ra Dăm kết va chạm thì vui một lần, bực mười lần. Tách đôi thì bộ sưu tập giữ được cái bất ngờ, còn nguyên liệu thì tính trước được.

### 5.7. Bảng công thức khởi điểm

Số trên giấy, chưa chơi thử. Vật tư tính theo CT-R17; tiền công = số ô × tiền công mỗi ô × hệ số loại hàng × 1,8.

| Món | Giao tới | Loại, số ô | Nguyên liệu hành tinh | Vật tư (xu) | Lắp (ngày) | Tiền công (xu) |
|---|---|---|---|---|---|---|
| **Trạm quỹ đạo** | | | | | | |
| Lõi lọc khí | Mô-đun nhà ở | Thường, 2 | không | 10 | 0,5 | 72 |
| Khay thủy canh | Vườn thủy canh | Thường, 1 | không | 5 | 0,5 | 36 |
| Tấm pin tái chế | Kho trạm | Thường, 3 | 1 Linh kiện thu hồi | 20 | 1 | 108 |
| **Mặt Trăng** | | | | | | |
| Mũi khoan băng | Mỏ băng cực nam | Thường, 2 | 1 Linh kiện thu hồi | 40 | 1 | 234 |
| Gương thiên văn | Đài quan sát | Thường, 1 | 1 Tinh thể vi trọng lực | 20 | 1 | 117 |
| Khung nhà kính | Nhà kính | Cồng kềnh, 4 | 1 Linh kiện thu hồi + 1 Tinh thể vi trọng lực | 80 | 1,5 | 562 |
| **Sao Hỏa** | | | | | | |
| Màng lọc bụi | Khu định cư | Thường, 1 | 1 Linh kiện thu hồi | 110 | 1 | 666 |
| Máy tách khí | Nhà máy khí | Thường, 2 | 1 Tinh thể vi trọng lực + 1 Băng Mặt Trăng | 220 | 1,5 | 1.332 |
| Cần khoan sâu | Trạm khoan | Cồng kềnh, 4 | 2 Linh kiện thu hồi + 1 Helium-3 | 445 | 2 | 3.197 |
| **Sao Kim** | | | | | | |
| Bình sinh ôxy | Khoang nghiên cứu | Thường, 1 | 2 Muối perclorat | 80 | 1 | 486 |
| Vỏ chống axit | Trạm lọc khí | Thường, 2 | 2 Oxit sắt | 160 | 1,5 | 972 |
| Khung khí cầu | Bến khí cầu | Cồng kềnh, 4 | 2 Oxit sắt + 1 Linh kiện thu hồi | 325 | 2 | 2.333 |
| **Sao Mộc (Europa)** | | | | | | |
| Mũi khoan nhiệt | Trạm khoan băng | Thường, 1 | 1 Cacbon mây + 1 Helium-3 | 405 | 1,5 | 2.430 |
| Tấm chắn bức xạ | Hầm trú bức xạ | Thường, 2 | 2 Cacbon mây + 1 Oxit sắt | 810 | 2 | 4.860 |
| Lõi năng lượng | Trạm tiếp năng lượng | Nhạy, 2 | 2 Helium-3 + 1 Băng Mặt Trăng | 810 | 2 | 6.804 |
| **Sao Thủy** | | | | | | |
| Tấm chắn nhiệt | Lò luyện | Thường, 1 | 2 Cacbon mây | 270 | 1,5 | 1.620 |
| Pin lưu điện | Trạm pin mặt trời | Thường, 1 | 1 Khoáng biển ngầm + 1 Axit sunfuric | 270 | 1,5 | 1.620 |
| Tay máy khai khoáng | Mỏ quặng | Thường, 2 | 1 Muối magie + 1 Linh kiện thu hồi | 540 | 2 | 3.240 |

Ghi chú:

- Không có món chế tạo nào thuộc loại Dễ hỏng: đồ tươi là hàng chở thẳng.
- Lõi năng lượng thuộc loại Nhạy nên chỉ có từ TVT giai đoạn 3 và cần lớp chắn khi tới Europa (TVT-R10).
- Kim loại hiếm và Silic tinh luyện chưa có công thức nào dùng: chúng dành cho hồi kết ([mục 6](#6-mạch-truyện-theo-chương)).
- Cả 10 nguyên liệu còn lại đều được dùng ít nhất một lần; Linh kiện thu hồi được dùng nhiều nhất (7 món), có chủ ý: nó giữ cho tuyến gần nhất luôn có việc.

### 5.8. Ví dụ kiểm tra

| Trường hợp | Phép tính | Kết quả |
|---|---|---|
| Mũi khoan băng tới Mặt Trăng, Chim Sẻ (3 ô) | 2 ô; tốn 1 Linh kiện thu hồi + 40 xu, lắp 1 ngày; tiền công 2 × 65 × 1,8 = 234 | Lời 194 xu, so với 130 xu của một đơn chở thẳng 2 ô. Giao xong được gửi lại 2 Băng Mặt Trăng |
| Khung nhà kính tới Mặt Trăng | Cồng kềnh 4 ô; Chim Sẻ chỉ chở 3 ô | Đơn chỉ hiện khi đã có Chim Cắt (7 ô) |
| Tấm chắn bức xạ tới Europa, Thần Ưng (4 ô) | 2 ô; tốn 2 Cacbon mây + 1 Oxit sắt + 810 xu, lắp 2 ngày; tiền công 2 × 1.350 × 1,8 = 4.860 | Lời 4.050 xu, so với 2.700 xu của đơn chở thẳng. Cần đã từng bay sao Kim và sao Hỏa |
| Tay máy khai khoáng tới sao Thủy | 2 ô; Chim Cắt chỉ chở 1 ô tới sao Thủy | Cần Thần Ưng (2 ô, vừa khít) |
| Cửa sổ sao Hỏa, một dây chuyền | Đơn hiện 5 ngày trước khi cửa sổ mở, cửa sổ mở 3 ngày (TVT-R6): có 8 ngày; mỗi món lắp 1–2 ngày | Kịp khoảng 4–5 món cho một cửa sổ nếu đã gom sẵn nguyên liệu |
| Ván mới, chưa có nguyên liệu nào | Lõi lọc khí và Khay thủy canh không cần nguyên liệu hành tinh; vật tư 10 và 5 xu, ván mới có 60 xu | Chế tạo được ngay từ chuyến đầu |

Điểm cần xem lại khi chơi thử: tỉ lệ nguyên liệu. Khoảng một nửa số điểm giao là điểm sản xuất, mỗi đơn cho 1–2 đơn vị, trong khi một món cần trung bình gần 2 đơn vị. Trên giấy, cứ khoảng hai chuyến chở tuyến cũ thì đủ cho một món của tuyến mới. Nếu chơi thử thấy quá chậm thì tăng số đơn vị gửi lại, không giảm công thức.

## 6. Mạch truyện theo chương

- **CT-R31.** Mỗi lần một hành tinh mở (đạt cấp ở cột "Mở ở cấp" của TVT mục 4 và tuyến đã chơi được) là một **chương**. Khi mở, game hiện một **thẻ mở chương**: tên chương, đoạn dẫn tối đa ba câu của Điều phối viên Vân, các công thức mới.
- **CT-R32.** Mỗi chương có một **nhiệm vụ chương** gồm 2–3 mục tiêu, ghim phía trên ba lời nhờ (BPL mục 6) trong tab Lời nhờ của Đài chỉ huy. Trước khi có chế tạo, chương 1 và 2 dùng mục tiêu tạm ở BPL-R30. Xong thì nhận ngọc và một dòng kết chương.
- **CT-R33.** Chương **không khóa tiến trình**: hành tinh vẫn mở theo cấp như TVT. Nhiệm vụ chương của chương sau chỉ hiện khi chương trước đã xong; thẻ mở chương thì hiện ngay khi hành tinh mở.

| Chương | Mở ở cấp | Điểm đến | Mục tiêu chương | Thưởng |
|---|---|---|---|---|
| 1. Bậc thềm | 1 | Trạm quỹ đạo | Giao 3 đơn tới Trạm quỹ đạo · Nhặt khoang hồi về đầu tiên · Lắp và giao 1 Tấm pin tái chế | 3 ngọc |
| 2. Nước trên đá | 3 | Mặt Trăng | Giao 1 Mũi khoan băng · Gom 3 Băng Mặt Trăng | 3 ngọc |
| 3. Mùa bụi | 5 | Sao Hỏa | Giao 2 món chế tạo trong cùng một cửa sổ sao Hỏa · Gom 3 Oxit sắt | 4 ngọc |
| 4. Thành phố trên mây | 7 | Sao Kim | Giao 1 Vỏ chống axit · Gom 3 Cacbon mây | 4 ngọc |
| 5. Dưới lớp băng | 9 | Sao Mộc (Europa) | Giao 1 Tấm chắn bức xạ · Gom 2 Khoáng biển ngầm | 5 ngọc |
| 6. Lò rèn mặt trời | 11 | Sao Thủy | Giao 1 Tấm chắn nhiệt · Gom 5 Kim loại hiếm và 5 Silic tinh luyện | 5 ngọc |
| Hồi kết. Vòng khép | sau chương 6 | Trái Đất | Lắp "Lô hàng Vòng khép" ở Nhà lắp ráp: 10 Kim loại hiếm + 10 Silic tinh luyện | Vật tư Trái Đất của mọi công thức giảm 20%; đoạn kết |

Đoạn dẫn của từng chương (lời Điều phối viên Vân, hiện trên thẻ mở chương):

| Chương | Đoạn dẫn |
|---|---|
| 1. Bậc thềm | Chào Trưởng trạm. Trạm quỹ đạo là chỗ gần nhất và thiếu thốn nhất. Ta bắt đầu từ đó: họ cần gì, mình làm nấy. |
| 2. Nước trên đá | Mặt Trăng mở tuyến. Dưới hố tối cực nam có băng, mà có băng là có nước, có nước là ở lại được. Họ cần mũi khoan. |
| 3. Mùa bụi | Sao Hỏa. Hai mươi ngày mới có một cửa sổ, và rau tươi không sống nổi bảy ngày bay. Ở đó họ phải tự lo, nên họ đặt máy. |
| 4. Thành phố trên mây | Sao Kim. Không ai xuống mặt đất cả, người ta sống trên khí cầu. Trời dịu, nhưng mây là axit. Thép của sao Hỏa sẽ có việc. |
| 5. Dưới lớp băng | Europa. Chuyến đi mười bốn ngày, và bức xạ không tha thứ gì. Họ khoan xuống một đại dương chưa ai thấy đáy. Mình lo phần che chắn. |
| 6. Lò rèn mặt trời | Sao Thủy. Không có ai ở đó, chỉ có máy. Nhưng thứ Trái Đất đang cạn thì ở đó có cả núi. Giữ cho lò đừng tắt. |
| Hồi kết. Vòng khép | Lô này làm hoàn toàn bằng thứ từ ngoài kia gửi về. Không đào thêm một mét nào ở nhà. Vòng đã khép, Trưởng trạm. Mai vẫn có đơn. |

Dòng kết chương (hiện khi xong nhiệm vụ chương):

| Chương | Dòng kết |
|---|---|
| 1 | Khuê: "Tấm pin làm từ đồ cũ của chính bọn tôi. Chạy tốt. Lần sau gửi thêm nhé." |
| 2 | Thạch: "Mũi khoan mới chạm băng lúc sáng. Chiều nay trạm có nước uống tự làm." |
| 3 | Bác sĩ An: "Lớp học hôm nay không ai ho. Bọn trẻ hỏi Trái Đất có bụi không." |
| 4 | Phong: "Vỏ mới chịu được ba vòng mây rồi. Trên này bắt đầu có người trồng hoa." |
| 5 | Giang: "Mũi khoan qua lớp băng đêm qua. Bên dưới có nước, và nước đang chuyển động." |
| 6 | Tổ máy số 1: "Lò: chạy. Quặng: đủ. Yêu cầu: không có. Ghi chú: cảm ơn." |

Sau hồi kết, game chơi tiếp không giới hạn: bảng đơn, cửa sổ và uy tín vẫn chạy như thường.

Mạch truyện gói trong một câu cho mỗi chặng: gần và thiếu (chương 1), có nước thì ở lại được (2), phải tự lo (3), sống ở nơi không ai nghĩ sống được (4), đi xa nhất để tìm hiểu (5), tìm thấy thứ Trái Đất thiếu (6), và mang nó về (hồi kết).

## 7. Chữ dùng trong game

Chữ viết sẵn để chép vào `data.gd` hoặc một file chữ riêng. `%s`, `%d` là chỗ game điền vào.

### 7.1. Đoạn mở đầu

Bốn màn, mỗi màn một chạm, hiện một lần khi bắt đầu ván mới. Có nút "Bỏ qua".

1. Trái Đất không cạn trong một ngày. Chỉ là mỗi năm, mỏ sâu thêm một chút, giếng xa thêm một chút.
2. Sau nhiều năm nghiên cứu sao Hỏa và những hành tinh khác, con người đã biết cách sống ở đó.
3. Nhưng mỗi nơi một kiểu trời đất: nơi bụi, nơi axit, nơi băng, nơi lửa. Mỗi nơi cần một thứ riêng, và thứ đó vẫn phải làm ở đây.
4. Đây là Bệ Phóng. Việc của trạm: làm ra thứ họ cần, và đưa tới tận nơi. Chào mừng Trưởng trạm.

Dòng ở màn tải: "Trái Đất làm, các hành tinh dùng. Các hành tinh gửi, Trái Đất làm tiếp."

### 7.2. Mô tả điểm đến

Hiện trong thẻ Bệ phóng dưới tên điểm đến, và trên thẻ mở chương.

| Điểm đến | Mô tả |
|---|---|
| Trạm quỹ đạo | Bậc thềm của mọi chuyến đi xa. Mỗi ngày thấy mặt trời mọc 16 lần, và lần nào cũng thiếu một thứ gì đó. |
| Mặt Trăng | Ngày dài hai tuần, đêm dài hai tuần, bụi sắc như thủy tinh. Dưới hố tối cực nam có băng. |
| Sao Hỏa | Trời loãng, lạnh, và mỗi mùa bụi che mặt trời cả tháng. Những gia đình đầu tiên đã ở lại đây. |
| Sao Kim | Mặt đất nóng chảy chì, nên người ta sống trên mây. Ở độ cao 50 km trời dịu như ở nhà, chỉ có mây là axit. |
| Sao Mộc (Europa) | Một quả cầu băng dưới bầu trời bức xạ. Bên dưới lớp băng là đại dương chưa ai thấy đáy. |
| Sao Thủy | Ngày 430 độ, đêm âm 180 độ. Không ai ở đây cả, chỉ có máy, và máy không biết than. |

Dòng báo tuyến chưa mở (thay cho "Tuyến này chưa mở"): "Chưa có đường bay tới %s. Mở ở cấp %d."

### 7.3. Tên đơn hàng

Mẫu tên:

| Loại đơn | Mẫu | Ví dụ |
|---|---|---|
| Chở thẳng | `<hàng> · <điểm giao>` | Nước uống · Mô-đun nhà ở |
| Chế tạo | `<món> cho <điểm giao>` | Mũi khoan băng cho Mỏ băng cực nam |
| Hành khách (TVT giai đoạn 3) | `<số> <khách> tới <điểm giao>` | 2 kỹ sư đổi ca tới Trạm khoan |

Trên dòng đơn ở bảng, đơn chế tạo có nhãn "Chế tạo" và một dòng phụ là lý do đặt hàng.

Hàng chở thẳng theo từng nơi (CT-R11), thay cho danh sách `names` dùng chung trong `CARGO_TYPES`:

| Điểm đến | Thường | Dễ hỏng (chuyến tối đa 5 ngày) | Cồng kềnh |
|---|---|---|---|
| Trạm quỹ đạo | Nước uống, Cuộn dây cáp, Thiết bị thí nghiệm, Hạt giống | Rau tươi, Thuốc men, Mẫu sinh học | Mô-đun nhà ở |
| Mặt Trăng | Áo chống bụi, Phụ tùng xe mỏ, Hạt giống | Trái cây, Thuốc men | Xe mỏ |
| Sao Hỏa | Sách vở, Thuốc men, Cảm biến, Pin dự phòng | không có (bay 7 ngày) | Mô-đun nhà ở |
| Sao Kim | Sơn chống axit, Mặt nạ lọc, Dây neo | Rau tươi, Thuốc men | Giỏ khí cầu |
| Sao Mộc (Europa) | Thuốc men, Phim nhạc, Đèn sưởi, Thiết bị thí nghiệm | không có (bay 14 ngày) | Buồng ngủ |
| Sao Thủy | Dầu bôi trơn, Bánh răng, Cảm biến nhiệt | Keo tản nhiệt | Băng chuyền |

Thuốc men tới sao Hỏa và Europa xếp vào loại Thường (thuốc đóng gói bảo quản lâu), vì hai tuyến này không nhận hàng Dễ hỏng.

Lý do đặt hàng của từng món chế tạo (dòng phụ trên bảng đơn):

| Món | Lý do |
|---|---|
| Lõi lọc khí | Lõi cũ chạy quá hạn ba tháng rồi. Không khí bắt đầu có mùi tất. |
| Khay thủy canh | Xà lách lứa này lớn nhanh quá, hết chỗ trồng. |
| Tấm pin tái chế | Đồ cũ gửi xuống, đồ mới gửi lên. Coi như huề. |
| Mũi khoan băng | Mũi cũ mòn rồi. Băng thì vẫn còn đó. |
| Gương thiên văn | Trời ở đây không nháy. Chỉ thiếu cái gương cho xứng. |
| Khung nhà kính | Đêm hai tuần thì cây cần một mái nhà tử tế. |
| Màng lọc bụi | Mùa bụi sắp về. Bọn trẻ cần thở cho dễ. |
| Máy tách khí | Không khí ở đây có đủ ôxy, chỉ là nó đang dính vào cacbon. |
| Cần khoan sâu | Nước nằm sâu hơn bọn tôi tưởng. Cho xin cần dài hơn. |
| Bình sinh ôxy | Phòng khi máy lọc nghỉ. Trên mây không có cửa sổ để mở. |
| Vỏ chống axit | Vỏ cũ thủng lỗ chỗ như phô mai. Mây ở đây ăn thép. |
| Khung khí cầu | Thêm một quả cầu là thêm một khu phố. |
| Mũi khoan nhiệt | Còn tám cây số băng nữa. Cần mũi nóng hơn. |
| Tấm chắn bức xạ | Sao Mộc đẹp thật, nhưng nhìn lâu thì hại. |
| Lõi năng lượng | Mặt trời ở đây chỉ là một ngôi sao hơi to. Cần lửa riêng. |
| Tấm chắn nhiệt | Lò: nóng. Vỏ lò: nóng quá mức cho phép. Yêu cầu: tấm chắn. |
| Pin lưu điện | Ngày: thừa điện. Đêm: thiếu điện. Đêm dài 88 ngày. Yêu cầu: pin. |
| Tay máy khai khoáng | Tay máy số 4: gãy. Tay máy số 5: mỏi. Yêu cầu: tay máy. |

### 7.4. Lời nhắn khi giao xong

Hiện trên thẻ kết quả chuyến, hoặc ngay tại điểm giao trong màn giao hàng. Mỗi tuyến ba câu, game chọn ngẫu nhiên; câu thứ ba dành cho điểm sản xuất.

| Tuyến | Lời nhắn |
|---|---|
| Trạm quỹ đạo | Khuê: "Nhận đủ. Trên này nhìn xuống thấy trạm của Trưởng trạm sáng đèn đấy." |
| | Khuê: "Hàng tới đúng lúc hết. Như mọi lần." |
| | Khuê: "Nhận đủ. Gửi lại %d %s, coi như trả công." |
| Mặt Trăng | Thạch: "Kiện nguyên, không dính hạt bụi nào. Ở đây thế là hiếm." |
| | Thạch: "Nhận rồi. Trái Đất hôm nay tròn lắm, tiếc là bên đó không thấy." |
| | Thạch: "Nhận đủ. %d %s đã lên khoang về." |
| Sao Hỏa | Bác sĩ An: "Nhận đủ. Bảy ngày bay mà còn nguyên tem." |
| | Bác sĩ An: "Bọn trẻ ra tận bãi đáp xem xe robot. Giao xong rồi nó vẫn bị giữ lại chơi." |
| | Bác sĩ An: "Nhận đủ. %d %s gửi về, đất ở đây không thiếu." |
| Sao Kim | Phong: "Nhận rồi. Hôm nay gió đẹp, tàu hạ nhẹ như thả lông." |
| | Phong: "Kiện khô ráo. Ở đây khô ráo là một lời khen." |
| | Phong: "Nhận đủ. %d %s đóng bình kín rồi, cứ yên tâm mà mở." |
| Sao Mộc (Europa) | Giang: "Nhận đủ. Mười bốn ngày chờ, đáng từng ngày." |
| | Giang: "Cả hầm ra đón kiện. Ở đây lâu lắm mới có thứ gì từ nhà tới." |
| | Giang: "Nhận đủ. %d %s gửi về, lấy từ độ sâu chưa ai tới." |
| Sao Thủy | Tổ máy số 1: "Kiện: nhận. Tình trạng: nguyên. Cảm xúc: không áp dụng." |
| | Tổ máy số 1: "Nhận đủ. Nhiệt độ ngoài trời: 430. Phàn nàn: không có." |
| | Tổ máy số 1: "Nhận đủ. Gửi lại: %d %s. Hết." |

Lời khi hạ cánh êm bằng tay (TVT-R35, thưởng 10%): "Hạ êm. Cư dân %s vỗ tay, kiện không xê một ly."

Lời khi chở khách tới nơi với độ hài lòng trên 90% (TVT-R21): "Khách xuống tàu còn hỏi bao giờ có chuyến về. Thưởng thêm 20% tiền vé."

### 7.5. Lời nhắn khi hỏng hoặc trễ

| Tình huống | Lời nhắn |
|---|---|
| Phóng hỏng (TVT-R28) | Hủy phóng. Hàng mất, không ai bị gì. Đền %d xu. |
| Phóng hỏng, trên tàu có món chế tạo | Lâm: "Món %s đi theo chuyến đó rồi. Nguyên liệu không lấy lại được, tay nghề thì còn." |
| Hạ cánh hỏng (TVT-R31) | Tàu chạm đất quá mạnh. Kiện vỡ, tàu về xưởng nằm lâu hơn. Đền %d xu. |
| Hạ cánh mạnh, xe robot còn 70% pin (TVT-R35) | Hạ hơi mạnh tay. Xe robot chỉ còn 70% pin, chọn đường mà đi. |
| Xe robot hết pin, còn điểm chưa giao | Xe robot hết pin giữa đường. %s chưa nhận được hàng. |
| Đơn quá hạn (TVT-R24) | Đơn "%s" quá hạn: mất %d xu tiền cọc. |
| Đơn quá hạn, dòng thứ hai theo tuyến | Khuê: "Không sao, bọn tôi vá tạm được." · Thạch: "Lỡ rồi. Mỏ nghỉ một ca." · Bác sĩ An: "Bọn tôi đợi cửa sổ sau vậy." · Phong: "Gió không đợi ai, nhưng bọn tôi đợi được." · Giang: "Ở đây quen chờ rồi." · Tổ máy số 1: "Đơn: trễ. Ghi nhận. Không giận." |
| Bỏ đơn đã nhận (TVT-R24) | Đã bỏ đơn "%s": mất %d xu tiền cọc. |
| Chuyến có người hỏng (TVT-R32) | Khoang thoát hiểm đã bung. Cả %d khách an toàn, đang uống trà ở Nhà ga. Hoàn vé 100%. |
| Lỡ cửa sổ (TVT-R6) | Cửa sổ %s vừa đóng. Lần tới mở sau %d ngày. |
| Tàu chưa tới được tuyến | %s không đủ sức tới %s. Cần tàu lớn hơn. |

### 7.6. Chế tạo và khoang hồi về

| Tình huống | Lời nhắn |
|---|---|
| Lần đầu mở thẻ Nhà lắp ráp | Lâm: "Họ cần gì, mình làm nấy. Thiếu gì, mình nhờ họ gửi về." |
| Thiếu nguyên liệu | Thiếu %d %s. Thứ này có ở %s (%s). |
| Thiếu xu vật tư | Chưa đủ xu mua vật tư: cần %d xu. |
| Dây chuyền đang bận, đã xếp hàng | Đã xếp %s vào hàng chờ. |
| Hàng chờ đầy | Dây chuyền kín rồi. Chờ xong một món đã. |
| Bắt đầu lắp | Đã lên dây chuyền: %s. Xong sau %s. |
| Lắp xong | Lâm: "%s đã đóng kiện, đang chờ xe." |
| Mở công thức mới | Công thức mới: %s. |
| Nhặt khoang hồi về có nguyên liệu | Khoang từ %s: %d %s và một món lạ. |
| Nhặt khoang hồi về không có nguyên liệu | Khoang từ %s: một món lạ. |
| Nguyên liệu lần đầu thấy | Nguyên liệu mới: %s. Lâm: "Cái này làm được khối thứ." |

Ví dụ dòng thiếu nguyên liệu sau khi điền: "Thiếu 1 Helium-3. Thứ này có ở Mặt Trăng (Trạm Hằng Nga)."

### 7.7. Lời kể trên thẻ mẫu vật

Mỗi mẫu vật một dòng, hiện dưới tên trên thẻ khám phá. Viết sẵn cho 24 món đang có khi làm tới; dưới đây là mẫu giọng.

| Mẫu vật | Lời kể |
|---|---|
| Bu lông trạm vũ trụ | Rơi ra từ đâu đó trên trạm. Khuê nhắn: "Đừng hỏi từ đâu." |
| Găng tay phi hành gia | Chiếc bên trái. Chiếc bên phải vẫn đang bay một vòng 90 phút. |
| Mảnh thiên thạch vi mô | Nhỏ hơn hạt đậu, nhanh hơn viên đạn. Tấm chắn của trạm giữ nó lại, cách cửa sổ một gang tay. |
| Băng hố tối vĩnh cửu | Chưa thấy ánh mặt trời lần nào trong hai tỉ năm. Hôm nay là lần đầu. |
| Đá anorthosit vùng cao | Mảnh vỏ đầu tiên của Mặt Trăng, nổi lên từ thuở nó còn là biển đá nóng chảy. Trắng nhất trong khay mẫu. |
| Dăm kết va chạm | Nhiều loại đá bị một cú va nén lại thành một. Thợ mỏ ở Trạm Hằng Nga gọi nó là cuốn sổ của Mặt Trăng. |
| Đất sét lòng hồ cổ | Đất sét chỉ thành hình ở nơi nước đọng lâu. Bác sĩ An bảo: "Vậy là từng có hồ. Cứ để đấy đã." |
| Thiên thạch sắt | Nằm trên mặt cát từ lâu hơn mọi thứ con người mang tới. Bọn trẻ ở Khu định cư xếp hàng để được sờ một cái. |

## 8. Ảnh hưởng tới bản thiết kế vận tải

Từng chỗ của TVT bị đổi hoặc cần bổ sung nếu bản này được duyệt. Chỗ nào không nêu là giữ nguyên.

| Chỗ trong TVT | Đổi hay bổ sung | Nội dung |
|---|---|---|
| Mục 1, mục tiêu | Bổ sung | Thêm mục tiêu: trạm chế tạo món hàng theo nhu cầu từng hành tinh. "Dựng tên lửa từ linh kiện" vẫn ngoài phạm vi |
| Mục 2, vòng chơi | Bổ sung | Thêm nhánh Nhà lắp ráp và dòng nguyên liệu quay về (sơ đồ ở mục 5.1 bản này) |
| TVT-R6 | Giữ | Đơn hiện 5 ngày trước cửa sổ vẫn đủ cho khoảng 4–5 món với một dây chuyền; xem lại khi chơi thử |
| TVT-R10 | Giữ | Lõi năng lượng (Nhạy) tới Europa phải có lớp chắn: đúng luật sẵn có |
| TVT-R15 | Bổ sung | Đơn chế tạo: tiền công × 1,8 (CT mục 5.5) |
| Mục 6.1, loại hàng | Đổi | Tên hàng chở thẳng theo từng điểm đến thay cho `names` dùng chung (CT-R11, mục 7.3) |
| TVT-R22 | Bổ sung | Bảng 8 đơn gồm hai loại; tối đa 3 đơn chế tạo; luôn có ít nhất 2 đơn chở thẳng tới Trạm quỹ đạo (CT-R23, R25) |
| TVT-R23 | Bổ sung | Uy tín tuyến còn mở công thức Cồng kềnh và Nhạy của tuyến đó (CT-R20) |
| TVT-R24 | Bổ sung | Bỏ đơn chế tạo: mất cọc như cũ, món đã lắp mất theo (CT-R26) |
| TVT-R25 | Đổi | Kiện của đơn chở thẳng có ngay sau khi nhận; kiện của đơn chế tạo chỉ có sau khi lắp xong. Nơi kiện chờ gọi là Nhà lắp ráp |
| TVT-R27 | Bổ sung | Khoang hồi về chứa thêm lô nguyên liệu; mẫu vật giữ nguyên (CT-R27 tới R30) |
| TVT-R28, R31 | Bổ sung | Món chế tạo trên chuyến hỏng mất cùng nguyên liệu đã dùng; tiền đền vẫn 50% tiền công, tính trên tiền công đã nhân 1,8 |
| TVT-R32 | Giữ | Là nền của giọng kể (CT-R3) |
| TVT-R33 | Bổ sung | Đơn chế tạo giao đúng hạn: +2 điểm uy tín |
| TVT-R34 | Giữ | Cùng CT-R21 và CT-R25 bảo đảm người chơi không kẹt |
| Mục 7, bảng công trình | Đổi | `asm`: "Kho hàng" thành "Nhà lắp ráp" (lắp ráp và kiện chờ). Các chỗ khác giữ nguyên |
| Mục 8.4, màn giao hàng (TVT-R35, R36; đang viết) | Bổ sung | Mỗi đơn có điểm giao; điểm sản xuất gửi lại nguyên liệu; lời nhắn tại điểm giao (CT-R10, R22). Hạ cánh mạnh làm xe robot thiếu pin thì có thể không tới được điểm sản xuất: mất nguyên liệu của chuyến, không cần luật phạt riêng |
| Mục 9, tiền | Bổ sung | Xu có thêm khoản chi vật tư Trái Đất. Ngọc có thêm nguồn từ nhiệm vụ chương. Không bán cách "lắp xong ngay" bằng ngọc |
| Mục 10, giao diện | Bổ sung | Thẻ Nhà lắp ráp có hai tab (Lắp ráp, Kiện chờ) và dải nguyên liệu; dòng đơn có nhãn "Chế tạo" và điểm giao; thẻ kết quả chuyến có dòng nguyên liệu gửi lại và lời nhắn; thêm thẻ mở chương; tab Nhiệm vụ ghim nhiệm vụ chương |
| Mục 11, dữ liệu và mã | Bổ sung | Xem [mục 9](#9-dữ-liệu-và-mã) bản này |
| Mục 12, giai đoạn 5 | Đổi | "Mẫu vật mới" cho sao Kim, Europa, sao Thủy viết theo mục 4 bản này, mỗi món có lời kể |

## 9. Dữ liệu và mã

Phác thảo để ước lượng khối lượng việc; chưa viết mã.

- `scripts/data.gd`:
  - `MATERIALS`: 12 nguyên liệu (id, tên, hành tinh, điểm sản xuất, màu).
  - `RECIPES`: 18 công thức (id, tên, điểm đến, điểm giao, loại hàng, số ô, nguyên liệu, số ngày lắp, lý do đặt hàng).
  - `CHAPTERS`: 6 chương và hồi kết (hành tinh, tên, đoạn dẫn, mục tiêu, thưởng, dòng kết).
  - `PLANETS[]`: thêm `desc` (mô tả), `goods` (tên hàng chở thẳng theo loại), `voice` (người liên lạc và các lời nhắn), `gives` (điểm giao nào cho nguyên liệu nào). Giữ nguyên mảng `surface.sites` để không phá mã màn giao hàng.
  - Hằng số: `CRAFT_PAY` 1,8; `CRAFT_COST` 0,3; `CRAFT_CHANCE` 0,35; `CRAFT_BOARD_MAX` 3; `LINE_QUEUE` 2.
- `scripts/game.gd`:
  - Trạng thái thêm `mats` (kho nguyên liệu), `line` (dây chuyền và hàng chờ), `recipes` (công thức đã mở), `chapter`, `seen` (thẻ và lời nhắn đã hiện). Thêm bằng giá trị mặc định khi tải ván, để ván bản 3 vẫn dùng được.
  - Đơn có thêm `site`, `recipe` ("" là đơn chở thẳng), và trạng thái `at: "craft"` trước khi lắp xong.
  - Hàm mới: `craft_block(order)`, `start_craft(order_id)`, `cancel_craft(order_id)`, phần dây chuyền trong `tick()`, `mat_count(id)`, `chapter_goals()`, `claim_chapter()`.
  - `_gen_order` chọn giữa hai loại đơn; `finish_launch` (hoặc hàm kết thúc màn giao hàng) tính lô nguyên liệu; `pickup` cộng nguyên liệu vào kho.
- `scripts/ui/panels.gd`: thẻ Nhà lắp ráp, thẻ mở chương, nhãn và dòng phụ trên bảng đơn, dòng nguyên liệu trên thẻ kết quả.
- `scripts/world_view.gd`: không cần hình mới ở bản đầu. Về sau có thể thêm khói hoặc đèn nhấp nháy ở Nhà lắp ráp khi dây chuyền đang chạy.

Kiểm thử (`tools/smoke_test.gd`): mọi `RECIPES` trỏ tới nguyên liệu, điểm đến và điểm giao có thật; vật tư và tiền công khớp bảng mục 5.7; sáu ví dụ ở mục 5.8; ván mới chế tạo được mà không cần nguyên liệu; dây chuyền chạy đúng số ngày và đứng yên khi đồng hồ dừng; khoang hồi về cộng đúng nguyên liệu; món chế tạo mất khi phóng hỏng; không lời nhắn nào dài quá 90 ký tự sau khi điền.

## 10. Lộ trình

Chia năm bước, đánh chữ A–E để khỏi lẫn với năm giai đoạn của TVT. Hai bước đầu gần như chỉ là chữ nên làm được ngay, không phải chờ TVT.

| Bước | Nội dung | Là chữ hay cơ chế | Đi cùng TVT | Chơi được gì sau bước này |
|---|---|---|---|---|
| A | Đoạn mở đầu, mô tả điểm đến, tên hàng theo từng nơi, đơn có điểm giao, lời nhắn giao xong / hỏng / trễ, khẩu hiệu màn tải | Chỉ là chữ và dữ liệu | Giai đoạn 1 và màn giao hàng | Mỗi đơn có người nhận và có lời đáp |
| B | Thẻ mở chương, nhiệm vụ chương (chỉ mục tiêu giao hàng), lời kể trên thẻ mẫu vật | Chữ, cộng một cơ chế nhỏ (nhiệm vụ ghim) | Giai đoạn 1 | Lên cấp mở hành tinh có đoạn dẫn và mục tiêu |
| C | Nguyên liệu trong khoang hồi về, kho nguyên liệu, Nhà lắp ráp, dây chuyền, đơn chế tạo; 6 công thức của Trạm quỹ đạo và Mặt Trăng; mục tiêu chương có phần chế tạo | **Cơ chế mới** | Sau màn giao hàng | Vòng chế tạo đầy đủ trên hai tuyến đang chơi được |
| D | 6 công thức của sao Hỏa và sao Kim; chương 3 và 4 | Dữ liệu, cân bằng | Giai đoạn 2 (cửa sổ, thời gian bay) | Gom nguyên liệu tuyến gần để kịp cửa sổ tuyến xa |
| E | 6 công thức của Europa và sao Thủy; chương 5, 6; hồi kết; mẫu vật mới của ba hành tinh kèm lời kể; cân bằng lại tỉ lệ nguyên liệu | Dữ liệu, một cơ chế nhỏ (hồi kết) | Giai đoạn 3 (Nhạy, lớp chắn) và giai đoạn 5 | Bản đầy đủ, có kết |

Mỗi bước kết thúc bằng test tự động đạt và một lần chơi thử trên bản web, như TVT.

Bước A có thể làm ngay cả khi các quyết định về chế tạo (mục 11, câu 1 tới 5) chưa chốt.

## 11. Quyết định cần chốt

Cả mười câu đã chốt theo cột "Đề xuất" ngày 2026-12-06.

| # | Câu hỏi | Đề xuất | Phương án khác |
|---|---|---|---|
| 1 | Chế tạo ở đâu? | Chỗ đặt `asm`, gọi lại là **Nhà lắp ráp** (lắp ráp và kiện chờ); Xưởng giữ việc của tàu | Thêm tab "Chế tạo" trong Xưởng (`shop`); hoặc thêm một chỗ đặt mới trên bản đồ cho Phòng thí nghiệm (`research_lab`) |
| 2 | Mẫu vật và nguyên liệu | **Song song**: khoang hồi về có lô nguyên liệu chắc chắn và một mẫu vật ngẫu nhiên cho bộ sưu tập | Mẫu vật chính là nguyên liệu (bỏ kho riêng, chấp nhận may rủi); hoặc bỏ bộ sưu tập, chỉ còn nguyên liệu |
| 3 | Nguyên liệu tới từ đâu? | Theo **điểm giao**: giao tới điểm sản xuất thì điểm đó gửi lại nguyên liệu của mình | Ngẫu nhiên theo hành tinh, không cần biết điểm giao; hoặc có loại đơn "thu mua" riêng, phải cho tàu đi lấy |
| 4 | Vật tư Trái Đất | Gộp thành **xu**, trả lúc bấm lắp | Nguyên liệu Trái Đất là mặt hàng riêng, phải mua và trữ |
| 5 | Lắp theo đơn hay lắp sẵn? | **Lắp theo đơn**: có đơn mới lắp, một dây chuyền, hàng chờ 2 | Cho lắp sẵn vào kho thành phẩm rồi chờ đơn (hợp với cửa sổ thưa, nhưng thêm một kho và một màn) |
| 6 | Có còn đơn chở thẳng không? | **Còn**, là phần nền; đơn chế tạo chiếm khoảng một phần ba bảng và lời hơn | Mọi đơn đều phải chế tạo |
| 7 | Chương có khóa tiến trình không? | **Không**: hành tinh vẫn mở theo cấp như TVT; chương chỉ thêm đoạn dẫn và nhiệm vụ | Phải xong nhiệm vụ chương mới mở hành tinh kế |
| 8 | Nhân vật | Tám cái tên ở mục 3, **chỉ là chữ**, không ảnh; người chơi là "Trưởng trạm" không tên | Không có nhân vật, mọi lời nhắn vô danh; hoặc có ảnh chân dung (cần vẽ thêm) |
| 9 | Mức "Trái Đất cạn kiệt" | Chỉ là **bối cảnh**: không đồng hồ đếm ngược, không chỉ số Trái Đất | Thêm chỉ số "Trữ lượng Trái Đất" giảm dần, làm vật tư đắt lên theo thời gian |
| 10 | Game có kết không? | **Có hồi kết** "Vòng khép" sau sao Thủy, thưởng giảm 20% vật tư, rồi chơi tiếp tự do | Không có kết, chỉ sáu chương |

## 12. Cơ sở thực tế

Số liệu dùng để viết mục 4, đã làm tròn cho dễ đọc. Chỉ dùng làm ý tưởng; game không cần chính xác.

- Trạm quỹ đạo thấp bay một vòng khoảng 90 phút, tức khoảng 16 lần mặt trời mọc mỗi ngày.
- Mặt Trăng: một ngày đêm dài khoảng 29,5 ngày Trái Đất; bề mặt từ khoảng 120 độ tới âm 170 độ; có băng nước trong các hố tối vĩnh cửu ở cực; bụi regolith có chứa Helium-3 do gió mặt trời để lại.
- Sao Hỏa: khí quyển khoảng 95% CO₂, áp suất dưới 1% Trái Đất, nhiệt độ trung bình khoảng âm 60 độ; đất có oxit sắt và muối perclorat; bão bụi có thể phủ cả hành tinh nhiều tuần.
- Sao Kim: bề mặt khoảng 460 độ và 90 atm; ở độ cao khoảng 50–55 km, nhiệt độ và áp suất gần với Trái Đất; mây là axit sunfuric; tầng mây quay quanh hành tinh khoảng bốn ngày một vòng.
- Europa: bề mặt băng khoảng âm 160 độ, nằm trong vành đai bức xạ của sao Mộc, có đại dương dưới lớp băng; trên bề mặt có dấu vết muối magie. Ánh nắng ở khoảng cách sao Mộc chỉ bằng khoảng 1/25 tới 1/27 ở Trái Đất.
- Sao Thủy: ngày khoảng 430 độ, đêm khoảng âm 180 độ; một ngày mặt trời dài 176 ngày Trái Đất; nắng mạnh gấp khoảng 5–10 lần ở Trái Đất tùy vị trí trên quỹ đạo.
- Muối clorat và perclorat được dùng trong các bình sinh ôxy hóa học (loại dùng trên máy bay và tàu ngầm).

Phần hư cấu, không có cơ sở thực tế: việc chở nguyên liệu giữa các hành tinh có lời; "Tinh thể vi trọng lực", "Cacbon mây", "Khoáng biển ngầm" là tên đặt cho game; mọi tên người và tên trạm.
