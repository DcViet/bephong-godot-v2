# Trạm vận tải vũ trụ (TVT)

Bản thiết kế cho bước kế tiếp của Bệ Phóng: căn cứ trở thành một trạm nhận chở **hàng hóa và hành khách** tới các hành tinh, mỗi hành tinh khó tiếp cận theo một kiểu riêng.

- Trạng thái: **đã duyệt ngày 2026-12-05** theo cả sáu đề xuất ở mục 13. **Giai đoạn 1 đã có mã** (xem [mục 12.1](#121-giai-đoạn-1-đã-làm-gì)); giai đoạn 2–5 chưa làm.
- Bổ sung ngày 2026-12-06 theo yêu cầu của người dùng: **màn giao hàng** ([mục 8.4](#84-màn-giao-hàng)): tàu đáp xuống hành tinh, thả xe robot đi giao tới từng điểm. Đã có mã (xem [mục 12.2](#122-màn-giao-hàng-đã-làm-gì)). Các con số của mục 8.4 do mình chọn, chưa được duyệt riêng.
- Bổ sung ngày 2026-12-06 theo [bai-phe-lieu.md](bai-phe-lieu.md) (BPL, đã duyệt cùng ngày): xe đi được cả khung nhìn 28 × 28 ô và gom phế liệu quanh căn cứ (mục 7), tải phế liệu dùng chung thùng xe với kiện (TVT-R25), lời nhờ thay nhiệm vụ đếm số và ngọc có thêm chỗ tiêu (mục 9).
- Ngày viết: 2026-12-05.
- Mọi con số cân bằng trong bản này là số khởi điểm, tính trên giấy, **chưa chơi thử**.
- Sáu quyết định ở [mục 13](#13-quyết-định-cần-chốt) đã chốt theo cột "Đề xuất".

## 1. Mục tiêu

1. Người chơi điều hành một trạm: nhận đơn, xếp chuyến, phóng, và giữ lời hứa giao đúng hạn.
2. Mỗi hành tinh khó theo một tổ hợp riêng của năm trục (năng lượng, cửa sổ phóng, thời gian bay, hạ cánh, môi trường), không phải một con số "cấp".
3. Chở người khác chở hàng một cách thấy được: tốn chỗ hơn, lời hơn, hỏng thì trả giá nặng hơn.
4. Giữ những gì bản v2 đã làm được: cảnh toàn màn hình, lái xe trong căn cứ, phóng bằng tay, giao diện tối giản.

Ngoài phạm vi: nhiều người chơi, mua bán bằng tiền thật, xây thêm công trình tự do, dựng tên lửa từ linh kiện.

## 2. Vòng chơi

```
Bảng đơn ở Đài chỉ huy ──▶ chọn tàu + điểm đến ──▶ nhận đơn vừa sức chở
        ▲                                                │
        │                                                ▼
   tiền, uy tín tuyến                        xe chở kiện hàng từ Kho ra bệ
        ▲                                                │
        │                                                ▼
 tàu về, bảo dưỡng ◀── xe robot đi giao ◀── hạ cánh ◀── bay N ngày ◀── phóng (giữ lực đẩy)
```

Quyết định chính của người chơi, theo thứ tự quan trọng:

1. **Gom đơn nào cho cửa sổ nào.** Cửa sổ sao Hỏa 20 ngày mới mở một lần; lỡ là mất đơn.
2. **Gửi tàu nào đi đâu.** Tàu đi sao Mộc vắng mặt ít nhất 28 ngày; trong lúc đó nó không chạy được tuyến ngắn.
3. **Chở người hay chở hàng.** Người lời gấp ba mỗi ô nhưng kéo theo khoang sự sống, vật tư và lớp chắn.

## 3. Thời gian

- **TVT-R1.** Trạm có lịch tính bằng **ngày trạm**. Một ngày trạm dài 30 giây thực.
- **TVT-R2.** Đồng hồ chỉ chạy khi người chơi đang ở cảnh căn cứ. Nó dừng khi mở thẻ, khi đang phóng hoặc hạ cánh, và khi thoát game (bản đầu không tính thời gian vắng mặt).
- **TVT-R3.** HUD có một ô nhỏ ở giữa trên: ngày hiện tại và cửa sổ sắp mở gần nhất ("Sao Hỏa mở sau 4 ngày").

Lý do chọn thời gian thực thay vì bấm "Qua ngày": bản quản lý theo lượt trước đây đã bị bỏ, và lái xe trong lúc đồng hồ chạy tạo sức ép tự nhiên khi cửa sổ sắp đóng.

## 4. Hồ sơ hành tinh

Mỗi điểm đến có năm chỉ số. Ba chỉ số chấm theo bậc 1–5, hai chỉ số còn lại tính bằng ngày trạm.

| Điểm đến | Mở ở cấp | Năng lượng | Cửa sổ (chu kỳ / mở) | Bay một chiều | Hạ cánh | Môi trường |
|---|---|---|---|---|---|---|
| Trạm quỹ đạo | 1 | 1 | luôn mở | 1 ngày | 1 | 1 |
| Mặt Trăng | 3 | 2 | luôn mở | 2 ngày | 3 | 2 |
| Sao Hỏa | 5 | 3 | 20 / 3 ngày | 7 ngày | 4 | 3 |
| Sao Kim (trạm mây) | 7 | 3 | 15 / 3 ngày | 5 ngày | 2 | 4 |
| Sao Mộc (Europa) | 9 | 4 | 10 / 2 ngày | 14 ngày | 3 | 5 |
| Sao Thủy | 11 | 5 | 3 / 1 ngày | 4 ngày | 4 | 4 |

Các trục cố ý không đi cùng nhau: sao Thủy cửa sổ dày nhưng tốn năng lượng nhất; sao Hỏa năng lượng vừa phải nhưng cửa sổ thưa nhất; sao Mộc không quá tốn năng lượng nhưng giữ tàu lâu nhất.

Cơ sở thực tế (đã rút gọn cho vừa một buổi chơi):

- Chu kỳ cửa sổ giữ đúng thứ tự ngoài đời: sao Thủy 116 ngày, sao Mộc 399, sao Kim 584, sao Hỏa 780.
- Thời gian bay giữ đúng thứ tự: Mặt Trăng vài ngày, sao Thủy khoảng 3,5 tháng, sao Kim khoảng 5 tháng, sao Hỏa khoảng 8,5 tháng, sao Mộc khoảng 2,7 năm.
- Sao Kim là trạm lơ lửng trên mây vì bề mặt quá nóng; nhờ khí quyển dày nên hãm dễ (hạ cánh bậc 2).

### 4.1. Năng lượng → sức chở

- **TVT-R4.** Sức chở tới đích = sức chở cơ sở của tàu × hệ số năng lượng, làm tròn xuống.

| Bậc năng lượng | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Hệ số tải | 100% | 60% | 35% | 20% | 10% |

Hệ số giảm nhanh dần, phỏng theo việc mỗi km/s thêm làm tải hữu ích giảm theo cấp số nhân.

### 4.2. Cửa sổ phóng

- **TVT-R5.** Điểm đến có cửa sổ chỉ phóng được trong những ngày cửa sổ mở. Cửa sổ lặp lại theo chu kỳ cố định, lệch pha nhau giữa các hành tinh.
- **TVT-R6.** Đơn tới một hành tinh có cửa sổ xuất hiện trên bảng sớm nhất 5 ngày trước khi cửa sổ mở, và hết hạn khi cửa sổ đóng.

### 4.3. Thời gian bay → tàu vắng mặt

- **TVT-R7.** Tàu vắng mặt = 2 × thời gian bay + thời gian bảo dưỡng của tàu. Trong lúc đó bệ phóng vẫn dùng được cho tàu khác.
- **TVT-R8.** Thời gian bay cũng quyết định lượng vật tư cho hành khách ([mục 6.2](#62-hành-khách)).

### 4.4. Hạ cánh

- **TVT-R9.** Khi tàu tới nơi, người chơi được gọi vào pha hạ cánh ([mục 8.2](#82-hạ-cánh)). Bậc hạ cánh quyết định độ hẹp của vùng an toàn; loại bề mặt quyết định kiểu khó:
  - Không khí quyển (Mặt Trăng, sao Thủy, Europa): êm nhưng nhiên liệu hãm có hạn.
  - Khí quyển mỏng (sao Hỏa): có gió giật, vùng an toàn nhảy đột ngột.
  - Khí quyển dày (sao Kim): rơi chậm, vùng an toàn rộng.
  - Ghép nối (Trạm quỹ đạo): chỉ canh thẳng hàng, rất dễ.

### 4.5. Môi trường

- **TVT-R10.** Môi trường từ bậc 4 trở lên: chuyến có người bắt buộc mang **lớp chắn** (2 ô). Hàng loại "nhạy" cũng cần lớp chắn.
- **TVT-R11.** Môi trường bậc 3 (sao Hỏa): không bắt buộc lớp chắn, nhưng hành khách không có lớp chắn thì độ hài lòng tối đa chỉ còn 80%.

## 5. Tàu

Sức chở đo bằng **ô**. Một kiện hàng chiếm 1–4 ô.

| Tàu | Sức chở cơ sở | Bảo dưỡng | Trạm quỹ đạo | Mặt Trăng | Sao Hỏa, sao Kim | Sao Mộc | Sao Thủy |
|---|---|---|---|---|---|---|---|
| Chim Sẻ | 6 ô | 1 ngày | 6 | 3 | 2 | 1 | không tới được |
| Chim Cắt | 12 ô | 2 ngày | 12 | 7 | 4 | 2 | 1 |
| Thần Ưng | 24 ô | 3 ngày | 24 | 14 | 8 | 4 | 2 |
| Đại Bàng | 48 ô | 3 ngày | 48 | 28 | 16 | 9 | 4 |

- **TVT-R12.** Người chơi bắt đầu với một chiếc Chim Sẻ. Tàu mua thêm ở Xưởng; số tàu tối đa bằng số bệ phóng đã mở cộng 2.
- **TVT-R13.** Một tàu chở được cả hàng lẫn người trong cùng chuyến; khác nhau ở các khoang lắp vào.
- **TVT-R14.** Nâng cấp ở Xưởng áp cho cả đội tàu, giữ bốn hạng hiện có và đổi ý nghĩa:
  - Động cơ: +5% hệ số tải mỗi cấp, và lên tới nơi nhanh hơn trong pha phóng.
  - Thân vỏ: chịu lệch khỏi vùng xanh lâu hơn.
  - Dẫn đường: vùng xanh rộng hơn ở cả pha phóng và pha hạ cánh.
  - Thùng xe: xe tự hành chở thêm một kiện mỗi chuyến.

## 6. Đơn hàng

### 6.1. Hàng hóa

Mỗi đơn hàng có: điểm đến, số ô, loại, tiền công, hạn giao.

| Loại hàng | Đặc điểm | Hệ số tiền công |
|---|---|---|
| Thường | không ràng buộc | ×1,0 |
| Dễ hỏng | chỉ nhận cho chuyến bay tối đa 5 ngày | ×1,3 |
| Nhạy | cần lớp chắn khi môi trường từ bậc 4 | ×1,4 |
| Cồng kềnh | 4 ô một kiện, không chia nhỏ | ×1,2 |

- **TVT-R15.** Tiền công mỗi ô theo tuyến (xu): Trạm quỹ đạo 20, Mặt Trăng 65, sao Kim 270, sao Hỏa 370, sao Thủy 900, sao Mộc 1.350.
- **TVT-R16.** Chất đầy tàu bằng các đơn cùng một điểm đến (từ 90% sức chở trở lên): thưởng 25% tiền công cả chuyến.

Cách ra các con số ở TVT-R15: tiền mỗi ô = 20 × ((2 × ngày bay + 1) ÷ 3) ÷ hệ số tải × thưởng tuyến (1,0 tới 1,5), rồi làm tròn. Mục đích là tuyến xa lời hơn tính theo mỗi ngày tàu vắng mặt, để bù cho cửa sổ thưa và rủi ro. Thu mỗi ngày của một chuyến hàng đầy (xu, đã tính thời gian bảo dưỡng của từng tàu):

| Tàu | Trạm quỹ đạo | Mặt Trăng | Sao Kim | Sao Hỏa | Sao Mộc | Sao Thủy |
|---|---|---|---|---|---|---|
| Chim Sẻ | 40 | 39 | 49 | 49 | 47 | không tới được |
| Chim Cắt | 60 | 76 | 90 | 93 | 90 | 90 |
| Thần Ưng | 96 | 130 | 166 | 174 | 174 | 164 |
| Đại Bàng | 192 | 260 | 332 | 348 | 392 | 327 |

Điểm cần xem lại khi chơi thử: với Chim Sẻ, Mặt Trăng không lời hơn Trạm quỹ đạo, nên động lực đi Mặt Trăng ở đầu game chỉ là kinh nghiệm và uy tín tuyến.

### 6.2. Hành khách

Mỗi đơn khách có: điểm đến, số người (1–4), loại khách, hạn giao.

- **TVT-R17.** Mỗi hành khách chiếm 1 ô ghế.
- **TVT-R18.** Cứ tối đa 4 khách cần một **khoang sự sống** (2 ô).
- **TVT-R19.** Cứ tối đa 4 khách cần 1 ô **vật tư** cho mỗi 5 ngày bay (làm tròn lên).
- **TVT-R20.** Tiền vé mỗi khách = 3 × tiền công mỗi ô của tuyến.
- **TVT-R21.** Khách có **độ hài lòng** (0–100%), bằng phần trăm thời gian tên lửa nằm trong vùng xanh ở pha phóng và pha hạ cánh. Trên 90% thì được thưởng thêm 20% tiền vé.

Ví dụ kiểm tra:

| Chuyến | Phép tính | Kết quả |
|---|---|---|
| 2 khách lên Trạm quỹ đạo, Chim Sẻ (6 ô) | 2 ghế + 2 sự sống + 1 vật tư = 5 ô | chở được, dư 1 ô |
| 4 khách tới sao Hỏa, Thần Ưng (8 ô) | 4 ghế + 2 sự sống + 2 vật tư = 8 ô | vừa khít; thu 4.440 xu so với 2.960 xu nếu chở hàng |
| 2 khách tới sao Mộc, Đại Bàng (9 ô) | 2 ghế + 2 sự sống + 3 vật tư + 2 lớp chắn = 9 ô | vừa khít; Thần Ưng (4 ô) không chở nổi |
| 1 khách tới sao Thủy, Đại Bàng (4 ô) | 1 ghế + 2 sự sống + 1 vật tư + 2 lớp chắn = 6 ô | không chở được |

Hệ quả có chủ ý: sao Thủy là tuyến chỉ có hàng (trạm khai khoáng tự động), sao Mộc chỉ đón khách khi đã có tàu lớn nhất.

### 6.3. Bảng đơn

- **TVT-R22.** Bảng đơn ở Đài chỉ huy có tối đa 8 đơn. Mỗi ngày trạm bổ sung 1–2 đơn mới; đơn quá hạn tự biến mất.
- **TVT-R23.** Tỉ lệ đơn theo tuyến phụ thuộc uy tín của tuyến đó ([mục 9](#9-tiền-uy-tín-tiến-trình)): uy tín cao thì đơn to hơn và có đơn khách.
- **TVT-R24.** Nhận đơn là cam kết: bỏ đơn đã nhận thì mất tiền cọc bằng 20% tiền công.

## 7. Căn cứ và xe tự hành

| Công trình (chỗ đặt trên bản đồ) | Vai trò mới |
|---|---|
| Đài chỉ huy (`ctrl`) | Bảng đơn, lịch cửa sổ, theo dõi các tàu đang bay |
| Kho hàng (`asm`) | Kiện hàng của đơn đã nhận nằm chờ ở đây |
| Bệ phóng (`pad1`; `pad2`, `pad3` mở dần) | Chất hàng lên tàu, phóng |
| Xưởng (`shop`) | Mua tàu, nâng cấp, bảo dưỡng |
| Trạm thông tin (`wx`) | Nhà ga hành khách: khách chờ ở đây |
| Kho nhiên liệu (`fuel`) | Làm cảnh ở bản đầu |

- **TVT-R25.** Sau khi nhận đơn, kiện hàng xuất hiện ở Kho hàng. Người chơi lái xe chở kiện ra bệ; xe chở được 3 kiện mỗi chuyến (4–8 khi nâng Thùng xe). Mỗi đơn là một kiện, bất kể số ô. Tải phế liệu (BPL-R11) chiếm chỗ trên thùng xe như một kiện.
- **TVT-R26.** Hành khách tự đi từ Nhà ga ra bệ khi tàu sẵn sàng; người chơi không phải chở.
- **TVT-R27.** Khi tàu về, một khoang hồi về thả dù xuống căn cứ như hiện nay. Lái xe ra nhặt thì nhận một **mẫu vật** của hành tinh đó vào bộ sưu tập (giữ nguyên thẻ khám phá và độ hiếm của bản v2, đổi danh sách món theo sáu điểm đến mới).

## 8. Hai pha chơi bằng tay

### 8.1. Phóng

Giữ nguyên trò giữ lực đẩy của bản v2. Thông số lấy từ chuyến bay thay cho độ hiếm:

- Nửa bề rộng vùng xanh = 0,18 − 0,015 × (năng lượng − 1) + 0,012 × cấp Dẫn đường; trừ thêm 0,02 khi tàu chất từ 90% trở lên. Kẹp trong khoảng 0,07–0,24.
- Số giây phải giữ = (5 + 1,5 × năng lượng) ÷ (1 + 0,12 × cấp Động cơ).
- Số giây chịu lệch = 2,4 × (1 + 0,25 × cấp Thân vỏ).

**TVT-R28.** Thất bại ở pha phóng: tàu hủy phóng và hỏng (bảo dưỡng gấp đôi thời gian), mất toàn bộ hàng, đền 50% tiền công các đơn trên tàu.

### 8.2. Hạ cánh

- **TVT-R29.** Khi tàu tới nơi, HUD hiện nút "Hạ cánh" trong 1 ngày trạm. Bấm vào thì chơi pha hạ cánh dài 4–6 giây: giữ để hãm, giữ tốc độ rơi trong vùng an toàn.
- **TVT-R30.** Không bấm kịp thì tàu tự hạ cánh, xác suất thành công = 95% − 12% × (bậc hạ cánh − 1) + 5% × cấp Dẫn đường (tối đa 98%).
- **TVT-R31.** Hạ cánh hỏng: đơn hàng trên tàu tính là không giao được (đền như TVT-R28), tàu vẫn về nhưng bảo dưỡng gấp đôi.

### 8.3. Chuyến có người

- **TVT-R32.** Không có hành khách nào chết. Mọi tàu chở người có khoang thoát hiểm: phóng hỏng hay hạ cánh hỏng thì khách được cứu, trạm hoàn 100% tiền vé và mất uy tín nặng ([mục 9](#9-tiền-uy-tín-tiến-trình)).

### 8.4. Màn giao hàng

Lên tới nơi chưa phải là giao xong. Cảnh căn cứ nhường chỗ cho cảnh hành tinh: tàu hạ cánh, thả một **xe robot** (xe sáu bánh thùng hở, không người lái), và người chơi lái xe đó chở từng kiện tới đúng nơi nhận.

```
phóng tới nơi ──▶ hạ cánh ──▶ xe robot lấy kiện ở tàu ──▶ chở tới điểm giao ──▶ tàu rời đi ──▶ thẻ kết quả ở căn cứ
                   │ vỡ tàu              ▲        │ còn kiện trên tàu          │ hết pin / gọi xe về
                   ▼                     └────────┘                            ▼
              mất hàng, đền                                         kiện chưa giao theo tàu về Kho
```

**Hạ cánh**

- **TVT-R35.** Pha hạ cánh diễn ra ngay khi tàu tới nơi (thay cho nút "Hạ cánh" của TVT-R29 cho tới khi có thời gian bay). Giữ để hãm; kết quả tính theo tốc độ rơi lúc chạm đất:

| Kết quả | Điều kiện | Hệ quả |
|---|---|---|
| Êm | tự tay hãm, tốc độ chạm đất trong vùng xanh | thưởng 10% tiền công các đơn giao được; xe robot đủ pin |
| Tàu tự đáp | bấm "Tự hạ cánh" và trúng xác suất của TVT-R30 | không thưởng; xe robot đủ pin |
| Chạm mạnh | tốc độ trong vùng vàng, hoặc tự hạ cánh trượt xác suất | xe robot chỉ còn 70% pin |
| Vỡ tàu | tốc độ trong vùng đỏ (chỉ xảy ra khi tự tay) | như TVT-R31: mất hàng, đền 50% tiền công |

  Thông số (thang độ cao 1 → 0, tốc độ tính bằng độ cao/giây), với L = bậc hạ cánh:
  - Vùng xanh: tốc độ chạm đất tối đa = 0,11 − 0,008 × (L − 1) + 0,012 × cấp Dẫn đường; chip dẫn đường nhân 1,5. Vùng đỏ bắt đầu ở vùng xanh + 0,16.
  - Gia tốc rơi = 0,16 + 0,02 × L; hãm mạnh gấp 2,3 lần gia tốc rơi; nhiên liệu hãm đủ cho 5,2 − 0,5 × (L − 1) giây.
  - Theo kiểu bề mặt của TVT-R9: ghép nối (rơi 0,12, nhiên liệu 30 giây), khí quyển mỏng (gió giật 0,03 × L, thêm 1 giây nhiên liệu), khí quyển dày (rơi 0,10, nhiên liệu 8 giây, vùng xanh rộng thêm 0,04).
  - Trên thước tốc độ có một vạch trắng: tốc độ lớn nhất ở độ cao hiện tại mà hãm hết cỡ vẫn kịp đáp êm.

**Bản đồ và điểm giao**

- **TVT-R36.** Mỗi chuyến sinh một bản đồ 14 × 14 ô: bãi đáp 2 × 2 ô ở giữa, số điểm giao bằng số đơn trên tàu nhưng không quá 4, vật cản rải ngẫu nhiên (tỉ lệ theo hành tinh). Các đơn chia lần lượt cho các điểm giao. Điểm giao cách bãi đáp và cách nhau ít nhất 4 ô, không nằm khuất sau thân tàu, và luôn có đường tới.
- Tên điểm giao theo hành tinh (4 tên mỗi nơi), ví dụ Trạm quỹ đạo: Mô-đun nhà ở, Phòng thí nghiệm, Kho trạm, Vườn thủy canh; Mặt Trăng: Trạm Hằng Nga, Mỏ băng cực nam, Đài quan sát, Nhà kính.

**Xe robot**

- **TVT-R37.** Xe chở mỗi lượt số kiện bằng thùng xe tự hành ở căn cứ (3, tăng theo nâng cấp Thùng xe). Tới cửa tàu thì tự lấy kiện cho tới khi đầy, kiện của điểm giao gần tàu trước. Tới cửa một điểm giao thì tự giao các kiện của điểm đó. Mỗi điểm giao có một màu; kiện trên xe mang màu của nơi nó phải tới.
- **TVT-R38.** Xe chạy bằng pin, mỗi ô đi được tốn một ô pin. Dung lượng = quãng đường của một kế hoạch giao thông thường × (1,7 − 0,1 × bậc môi trường) + 3 ô. Kế hoạch thông thường: mỗi lượt lấy kiện như TVT-R37 rồi giao cho điểm gần nhất trước. Môi trường càng khắc nghiệt thì pin dư càng ít.
- **TVT-R39.** Chuyến kết thúc khi giao hết, khi hết pin, hoặc khi người chơi bấm "Về trạm" (bấm hai lần). Đơn đã giao nhận tiền công. Đơn chưa giao theo tàu về Kho hàng, không bị phạt, hạn giao vẫn chạy. Thưởng đầy tàu (TVT-R16) chỉ tính khi giao hết. Có giao được ít nhất một đơn thì tàu mới gửi khoang mẫu vật về (TVT-R27).
- Đồng hồ trạm dừng trong cả màn giao hàng (TVT-R2).

## 9. Tiền, uy tín, tiến trình

- **Xu:** thu từ tiền công và tiền vé; chi cho nhiên liệu, tàu, nâng cấp, tiền đền.
- **Ngọc:** từ lời nhờ, dọn sạch khu bãi, nhiệm vụ chương và lên cấp; mua chip dẫn đường (pha phóng và hạ cánh kế tiếp có vùng xanh rộng gấp rưỡi) và bốn chỗ tiêu khác ở BPL mục 7.
- **Cấp người chơi:** kinh nghiệm từ mỗi đơn giao xong; mở hành tinh theo cột "Mở ở cấp" ở mục 4.
- **TVT-R33. Uy tín theo tuyến**, 0–5 sao, mỗi hành tinh một thanh riêng:
  - Giao đúng hạn: +1 điểm mỗi đơn. Đủ 5, 12, 22, 35, 50 điểm thì lên sao.
  - Trễ hạn hoặc mất hàng: −2 điểm. Chuyến có người hỏng: −6 điểm.
  - 2 sao: có đơn Cồng kềnh và Nhạy. 3 sao: có đơn hành khách. 5 sao: tiền công tuyến +15%.
- **TVT-R34.** Nhiên liệu mỗi lần phóng = 10% tiền công tối đa của một chuyến đầy trên tuyến đó; Trạm quỹ đạo miễn phí để người chơi không bao giờ kẹt.

## 10. Giao diện

Giữ nguyên tắc của bản v2: cảnh chiếm trọn màn hình, bảng chi tiết là thẻ nổi.

| Chỗ | Thay đổi |
|---|---|
| HUD giữa trên | Ô ngày trạm + cửa sổ sắp mở (TVT-R3) |
| HUD trái, dưới ảnh đại diện | Mỗi tàu đang bay là một chấm tròn có vòng tiến độ; chạm để xem chuyến |
| Thẻ Đài chỉ huy | Ba tab: Bảng đơn, Lịch cửa sổ (dải ngang 30 ngày tới, mỗi hành tinh một hàng), Đội tàu |
| Thẻ Bệ phóng | Chọn tàu và điểm đến, thanh sức chở (ô đã dùng / ô tối đa), danh sách đơn đã chất, khoang bắt buộc tự thêm và hiện rõ lý do, nút PHÓNG |
| Thẻ Kho hàng | Kiện đang chờ, kiện nào đi chuyến nào |
| Thẻ kết quả chuyến | Thay thẻ khám phá khi giao xong: tiền công, thưởng đầy tàu, độ hài lòng của khách, uy tín tuyến |

## 11. Dữ liệu và mã

- `scripts/data.gd`: thay `DEST` bằng `PLANETS` (năm chỉ số, cửa sổ, tiền công mỗi ô, danh sách mẫu vật); thêm `SHIPS`, `CARGO_TYPES`, `ENERGY_FACTOR`.
- `scripts/game.gd`: trạng thái lưu bản 3, thêm `day` (số thực), `fleet` (tàu: loại, trạng thái, ngày về), `orders` (bảng đơn), `accepted`, `flights` (chuyến đang bay), `rep` (điểm uy tín mỗi tuyến). Hàm mới: `window_open(planet, day)`, `next_window(planet, day)`, `capacity(ship, planet)`, `manifest_slots(orders, planet)`, `accept_order`, `load_order`, `start_launch(ship, planet)`, `arrive(flight)`, `finish_landing(flight, ok)`.
- `scripts/world_view.gd`: kiện hàng trên xe và ở bệ, hành khách đi bộ, pha hạ cánh (dùng lại phần vẽ và thước của pha phóng).
- `scripts/ui/panels.gd`: các thẻ ở mục 10.
- Ván lưu bản 2 không chuyển sang được; bắt đầu ván mới.

Kiểm thử (`tools/smoke_test.gd`): bảng sức chở ở mục 5 khớp `capacity()`; bốn ví dụ ở mục 6.2 khớp `manifest_slots()`; cửa sổ mở và đóng đúng chu kỳ; tàu vắng mặt đúng số ngày; thưởng đầy tàu; uy tín lên xuống đúng TVT-R33; chuyến có người hỏng thì hoàn vé và không ai mất.

## 12. Lộ trình

| Giai đoạn | Nội dung | Chơi được gì sau giai đoạn |
|---|---|---|
| 1 | Đồng hồ ngày, hồ sơ hành tinh, bảng đơn hàng hóa, sức chở theo năng lượng, xe chở kiện | Nhận đơn, chất hàng, phóng tới Trạm quỹ đạo và Mặt Trăng |
| 2 | Đội tàu, thời gian bay, cửa sổ phóng, lịch | Xếp lịch nhiều tàu, sao Hỏa và sao Kim |
| 3 | Hành khách, khoang sự sống, vật tư, lớp chắn, độ hài lòng | Chuyến chở người |
| 4 | Pha hạ cánh bằng tay, bốn kiểu bề mặt | Hạ cánh khác nhau theo hành tinh |
| 5 | Uy tín theo tuyến, sao Mộc, sao Thủy, mẫu vật mới, cân bằng lại sau khi chơi thử | Bản đầy đủ |

Mỗi giai đoạn kết thúc bằng test tự động đạt và một lần chơi thử trên bản web.

### 12.1. Giai đoạn 1 đã làm gì

Đã có mã và test (`tools/smoke_test.gd`, 57 mục):

- TVT-R1, R2, R3: đồng hồ ngày trạm, dừng khi mở thẻ hoặc đang phóng; ô ngày trên HUD (chưa có dòng "cửa sổ sắp mở").
- TVT-R4: sức chở theo năng lượng; bảng ở mục 5 khớp `Game.capacity()`.
- TVT-R14: bốn hạng nâng cấp với ý nghĩa mới (Dẫn đường chưa áp cho hạ cánh vì chưa có pha hạ cánh).
- TVT-R15, R16: tiền công mỗi ô, thưởng đầy tàu.
- TVT-R22, R24, R25: bảng đơn tối đa 8, mỗi ngày thêm 1–2 đơn, tiền cọc khi bỏ đơn hoặc để quá hạn, xe chở kiện từ Kho ra bệ.
- TVT-R27: khoang hồi về mang mẫu vật.
- TVT-R28: phóng hỏng thì mất hàng và đền 50% tiền công (tàu chưa bị hỏng, vì chưa có bảo dưỡng).
- TVT-R34: nhiên liệu.
- Thẻ Đài chỉ huy (Bảng đơn, Nhiệm vụ), Kho hàng, Bệ phóng có thanh sức chở, thẻ kết quả chuyến.

Tạm thời khác bản thiết kế, sẽ đổi ở giai đoạn sau:

| Chỗ | Giai đoạn 1 | Về sau |
|---|---|---|
| Giao hàng | Phóng tới nơi là giao xong ngay, nhận tiền ngay | Giai đoạn 2: tàu bay N ngày rồi mới giao (TVT-R7) |
| Tàu | Có thể mua cả bốn tàu, nhưng mỗi lúc chỉ dùng một chiếc, phóng xong dùng lại ngay | Giai đoạn 2: đội tàu, tàu vắng mặt, bảo dưỡng (TVT-R12) |
| Điểm đến | Chỉ Trạm quỹ đạo và Mặt Trăng; bốn hành tinh còn lại hiện trong thẻ Bệ phóng nhưng báo "Tuyến này chưa mở" | Giai đoạn 2 (sao Hỏa, sao Kim), giai đoạn 5 (sao Mộc, sao Thủy) |
| Loại hàng | Thường, Dễ hỏng, Cồng kềnh; có ngay từ đầu | Giai đoạn 3: thêm Nhạy. Giai đoạn 5: mở theo uy tín tuyến (TVT-R23) |
| Mẫu vật | Trạm quỹ đạo, Mặt Trăng, sao Hỏa dùng lại 24 món của bản v2; đã bỏ 16 món của Rìa khí quyển và Quỹ đạo địa tĩnh | Giai đoạn 5: danh sách mới cho cả sáu điểm đến |
| Hạn giao | Kiểm tra lúc đồng hồ chạy: quá hạn là mất đơn và mất cọc | Giai đoạn 2: tính theo ngày tàu tới nơi |

### 12.2. Màn giao hàng đã làm gì

Làm ngày 2026-12-06, ngoài lộ trình năm giai đoạn (kéo pha hạ cánh của giai đoạn 4 lên trước). Mã: `scripts/surface_map.gd` (bản đồ, tìm đường), `scripts/surface_view.gd` (cảnh), `Game.mission_*` trong `scripts/game.gd` (luật). Test: `tools/smoke_test.gd`, 93 mục.

- TVT-R35…R39 đủ như mục 8.4, cho cả sáu hành tinh (bốn hành tinh chưa mở đã có dữ liệu bề mặt nhưng chưa ai tới được).
- TVT-R30 (tàu tự hạ cánh theo xác suất) nay là một nút trong pha hạ cánh. Khác bản gốc: trượt xác suất thì chạm mạnh (mất 30% pin) chứ không mất hàng.
- TVT-R14: Dẫn đường nay áp cho cả pha hạ cánh.

Chưa làm, hoặc khác ý ban đầu:

| Chỗ | Hiện nay | Về sau |
|---|---|---|
| Hình | Từ 2026-12-06 dùng bộ hình MARS 2060: thân tàu là ảnh của tàu đang dùng, xe robot tạm dùng ảnh xe tự hành, điểm giao tạm dùng bốn công trình nền 2 × 2 thu nhỏ trên tấm nền thép, thùng thiết bị trên sàn trạm dùng ảnh kiện lớn. Nền, đá và bãi đáp vẫn vẽ bằng mã | Vẽ riêng nhóm J trong `docs/asset-prompts.md` (xe tải robot, bãi đáp, điểm giao, đá) và nền cho từng điểm đến |
| Kiểu bề mặt | Chỉ khác nhau ở thông số hạ cánh và màu nền; gió giật (sao Hỏa) chưa ai chơi thử | Chướng ngại riêng theo môi trường: bão bụi, vùng bức xạ |
| Mẫu vật | Vẫn theo khoang hồi về rơi ở căn cứ | Có thể cho xe robot nhặt ngay trên bề mặt |
| Pin | Không có nâng cấp nào tăng pin | Cân nhắc một hạng nâng cấp riêng cho xe robot |
| Thoát giữa chừng | Chuyến không được lưu: mở lại game thì hàng vẫn trên tàu ở bệ, nhiên liệu đã mất | Lưu trạng thái chuyến |

## 13. Quyết định cần chốt

| # | Câu hỏi | Đề xuất | Phương án khác |
|---|---|---|---|
| 1 | Thời gian chạy thế nào? | Thời gian thực, 30 giây một ngày, dừng khi mở thẻ | Theo lượt: mỗi lần phóng hoặc bấm nút là qua một ngày |
| 2 | Người chơi có phải lái xe chở kiện ra bệ không? | Có, mỗi đơn một kiện | Hàng tự ra bệ; xe chỉ đi nhặt khoang hồi về |
| 3 | Có giữ bộ sưu tập không? | Giữ, thành mẫu vật do tàu mang về | Bỏ hẳn, chỉ còn vận tải |
| 4 | Danh sách điểm đến | Sáu điểm ở mục 4 | Thêm Titan, vành đai tiểu hành tinh; hoặc bớt sao Thủy |
| 5 | Chuyến có người hỏng thì sao? | Khách luôn được cứu, hoàn vé, mất uy tín nặng | Có thể mất người, không khí nghiêm túc hơn |
| 6 | Hạ cánh có bắt buộc chơi tay không? | Không; không bấm kịp thì tàu tự hạ cánh theo xác suất | Bắt buộc chơi tay mọi chuyến |

Còn mở sau khi thêm màn giao hàng (mình đã chọn tạm theo cột "Đang dùng"):

| # | Câu hỏi | Đang dùng | Phương án khác |
|---|---|---|---|
| 7 | Tới cửa thì xe tự lấy / tự giao, hay phải bấm? | Tự động | Mở thẻ chọn từng kiện như ở căn cứ |
| 8 | Xe hết pin thì sao? | Tàu thu xe, kiện chưa giao về Kho, không phạt | Mất kiện đang trên xe, hoặc trả phí cứu hộ |
| 9 | Giao hết rồi có phải lái xe về tàu không? | Không, tàu tự thu xe | Phải về tàu trước khi hết pin |
| 10 | Mẫu vật lấy ở đâu? | Khoang hồi về ở căn cứ, như cũ | Xe robot nhặt trên bề mặt |

## 14. Nguồn tham khảo

Số liệu thực tế và cách các game cùng đề tài xử lý, chỉ dùng làm ý tưởng:

- Ngân sách delta-v: https://en.wikipedia.org/wiki/Delta-v_budget
- Chuyển quỹ đạo liên hành tinh: https://svonstrauss.github.io/rocket-basics/src/Module_02_Orbital_Mechanics/Learn/01_Interplanetary_Travel.html
- Chở người so với chở hàng tới sao Hỏa (MIT, IAC 2024): https://iafastro.directory/iac/paper/id/90910/abstract-pdf/IAC-24,B3,7,10,x90910.brief.pdf
- Sức khỏe phi hành đoàn và thời gian bay (NASA): https://ntrs.nasa.gov/api/citations/20230015521/downloads/Human%20Health%20and%20Performance.pdf
- Surviving Mars, tên lửa tiếp tế: https://twinfinite.net/guides/surviving-mars-refuel-launch-rockets-how/
- Pocket Planes, bảng việc và thưởng đầy chuyến: https://thonky.com/pocket-planes/jobs
- Mars Horizon: https://www.space.com/mars-horizon-space-game-review
