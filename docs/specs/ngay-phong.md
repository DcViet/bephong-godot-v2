# Ngày phóng (NP)

Một lần phóng không còn là một nút bấm: nó là một chuỗi việc mặt đất, mỗi việc gắn với một công trình trên sân, và kết thúc bằng một quyết định phóng hay chờ.

- Trạng thái: **bản thử, làm ngày 2026-12-08 theo yêu cầu "thử học theo Spaceport Boss: Rocket Tycoon"**. Chưa duyệt từng luật; mọi con số là số khởi điểm, chưa chơi thử.
- Học từ game đó hai ý của thể loại: (1) lần phóng chia thành các bước của đội mặt đất, (2) thời tiết so với giới hạn của từng tàu rồi mới quyết định phóng. Không lấy tên, hình, màn chơi hay con số của game đó. Trò ghép tầng tên lửa bằng cẩu **không làm**: TVT mục 1 đã để "dựng tên lửa từ linh kiện" ngoài phạm vi.
- Bổ sung cho [tram-van-tai.md](tram-van-tai.md) (TVT). Chỗ nào khác TVT thì ghi ở [mục 6](#6-khác-với-tvt).

## 1. Phiếu phóng

Thẻ Bệ phóng có một **phiếu phóng** ba dòng. Đủ cả ba thì nút PHÓNG sáng.

| Dòng | Làm ở đâu | Đạt khi |
|---|---|---|
| Hàng | Kho hàng → Bệ phóng (TVT-R25, như cũ) | Có ít nhất một kiện trên tàu |
| Nhiên liệu | Kho nhiên liệu (`fuel`) | Đã nạp xong cho đúng tàu và đúng điểm đến đang chọn |
| Thời tiết | Trạm thông tin (`wx`) xem dự báo | Gió không vượt quá vùng "phóng liều" của tàu |

Thứ tự ba việc là tùy người chơi. Ngoài cảnh, dưới bong bóng của Bệ phóng có ba chấm nhỏ ứng với ba dòng: xanh là đạt.

## 2. Nhiên liệu

- **NP-R1.** Nhiên liệu không còn trừ lúc bấm PHÓNG. Người chơi lái xe tới Kho nhiên liệu và bấm **Nạp**; giá vẫn theo TVT-R34 (10% tiền công tối đa của một chuyến đầy, Trạm quỹ đạo miễn phí).
- **NP-R2.** Nạp mất 5 giây thực (không theo đồng hồ trạm, nên mở thẻ vẫn chạy). Trong lúc nạp và khi đã nạp xong, một ống dẫn nằm trên sân từ xe bồn tới bệ.
- **NP-R3.** Nhiên liệu nạp cho một tàu đi một điểm đến. Đổi tàu hoặc đổi điểm đến thì nhiên liệu được xả và **hoàn đủ tiền**: không có bẫy.
- **NP-R4.** Bấm PHÓNG là dùng hết nhiên liệu, kể cả khi phóng hỏng (như trước đây).

## 3. Thời tiết

Căn cứ nằm trên đất đỏ: thứ cản lần phóng là **gió bụi**.

- **NP-R5.** Sức gió là một số 0–100%, đổi dần theo đồng hồ trạm. Mỗi giữa ngày có một mốc; giữa hai mốc gió chuyển mượt. Mốc của một ngày chỉ phụ thuộc hạt giống của ván và số ngày, nên **dự báo luôn đúng**.
- **NP-R6.** Mốc mỗi ngày: 50% khả năng lặng (5–25%), 30% gió vừa (25–50%), 20% bão bụi (60–95%). Ba ngày đầu của ván luôn lặng (12%).
- **NP-R7.** Mỗi tàu có **giới hạn gió**: Chim Sẻ 45%, Chim Cắt 55%, Thần Ưng 65%, Đại Bàng 75%.
- **NP-R8.** Ba vùng theo sức gió so với giới hạn của tàu đang dùng:

| Vùng | Điều kiện | Hệ quả |
|---|---|---|
| Thuận | gió ≤ giới hạn | Phóng bình thường |
| Phóng liều | giới hạn < gió ≤ giới hạn + 30 | Vẫn phóng được. Gọi `k` = (gió − giới hạn) ÷ 30: vùng xanh hẹp đi 40% × `k` (không dưới 0,05), trôi nhanh thêm 60% × `k` |
| Đóng bãi | gió > giới hạn + 30 | Không phóng được |

- **NP-R9.** Quyết định của người chơi ở vùng "phóng liều": phóng ngay với trò giữ lực đẩy khó hơn (hỏng thì mất hàng và đền theo TVT-R28), hay chờ gió lặng trong lúc hạn giao vẫn trôi.
- **NP-R10.** Thẻ Trạm thông tin: sức gió hiện tại, giới hạn của tàu đang dùng, và dải dự báo 3 ngày tới (12 cột, mỗi cột một phần tư ngày, tô màu theo ba vùng), kèm một câu "gió lặng sau khoảng … ngày" hoặc "gió vượt giới hạn sau khoảng … ngày".
- **NP-R11.** Trên cảnh: gió từ 35% trở lên thì có lớp bụi mờ và các vệt gió, đậm dần theo sức gió. Bong bóng Trạm thông tin có số gió màu cam hoặc đỏ khi gió vượt giới hạn.

## 4. Nhắc việc

Ô "việc kế tiếp" đi theo phiếu phóng: tàu đã có hàng mà chưa nạp thì nhắc ra Kho nhiên liệu; đã nạp mà bãi đang đóng thì nhắc chờ gió lặng (chạm vào thì xe ra Trạm thông tin); còn lại nhắc ra Bệ phóng.

## 5. Dữ liệu và mã

- `scripts/data.gd`: `SHIPS[*].wind`, `FUEL_SECONDS`, `WIND_*`.
- `scripts/game.gd`, mục "Ngày phóng": `fuel_state`, `fuel_block`, `buy_fuel`, `pump`, `wind_at`, `wind_now`, `wind_limit`, `wind_band`, `wind_over`, `wind_outlook`. Trạng thái lưu thêm `fuel` (tàu, điểm đến, tiền đã trả, số giây còn phải nạp) và `wx_seed`; ván cũ thiếu hai khoá này vẫn nạp được.
- `scripts/world_view.gd`: Kho nhiên liệu và Trạm thông tin thành trạm có cửa và bong bóng; ống dẫn nhiên liệu, lớp bụi, ba chấm phiếu phóng.
- `scripts/ui/panels.gd`: thẻ `fuel`, thẻ `weather`, phiếu phóng trong thẻ `launch`.
- Kiểm thử: `tools/smoke_test.gd`, mục "Ngày phóng".

## 6. Khác với TVT

| Chỗ | TVT | Bản thử này |
|---|---|---|
| Kho nhiên liệu | "Làm cảnh ở bản đầu" (mục 7) | Nơi nạp nhiên liệu |
| Trạm thông tin | Sẽ là nhà ga hành khách (mục 7, giai đoạn 3) | Trạm khí tượng. Khi làm hành khách cần chọn: dùng chung công trình này, hoặc đặt nhà ga riêng (bộ hình có sẵn `passenger_terminal`) |
| Tiền nhiên liệu | Trừ lúc phóng (TVT-R34) | Trừ lúc nạp, cùng công thức |

## 8. Các pha bay

Thêm ngày 2026-12-09 theo yêu cầu "mô phỏng lại thực tế nhất quá trình tên lửa được phóng". Trò giữ lực đẩy (TVT mục 8.1) giữ nguyên cách điều khiển (giữ để tăng ga, thả để giảm), nhưng vùng xanh không còn trôi ngẫu nhiên: nó đi theo **biểu đồ ga của một chuyến bay thật** của tên lửa hai tầng lên quỹ đạo thấp.

- **NP-R12.** Chuyến bay chia sáu pha theo tiến độ. Ở mỗi pha, tâm vùng xanh bám mức ga của pha, dao động ± 0,1 quanh đó (gió vượt giới hạn thì dao động rộng hơn, tới gấp đôi). Vừa sang pha, vùng xanh chuyển nhanh gấp ba trong 0,8 giây. Pha chỉ đi tới, không lùi.

| Pha | Tiến độ | Mức ga | Ngoài đời | Mốc cuối pha (T+, độ cao, tốc độ) |
|---|---|---|---|---|
| Cất cánh | 0–14% | 0,86 | Động cơ nổ, kẹp giữ nhả, tàu rời tháp với ga tối đa | 0:45 · 5 km · 900 km/h |
| Max-Q | 14–30% | 0,48 | Áp lực khí động lớn nhất: giảm ga để thân tàu khỏi quá tải | 1:20 · 14 km · 1.900 km/h |
| Tăng ga lại | 30–50% | 0,86 | Qua Max-Q, không khí loãng dần, đẩy hết ga | 2:30 · 68 km · 8.000 km/h |
| Tắt máy tầng 1, tách tầng | 50–58% | 0,06 | MECO: tắt động cơ chính, tàu trôi theo đà, tầng 1 tách ra | 2:45 · 85 km · 7.900 km/h |
| Tầng 2 khai hỏa | 58–86% | 0,74 | Động cơ tầng 2 đẩy tàu lên tốc độ quỹ đạo | 7:00 · 190 km · 21.000 km/h |
| Giảm ga, vào quỹ đạo | 86–100% | 0,32 | Tàu đã nhẹ: giảm ga để gia tốc không vượt sức chịu, rồi tắt máy (SECO) | 8:40 · 200 km · 27.400 km/h |

- **NP-R13.** Ở pha Max-Q, ga cao hơn vùng xanh thì thân vỏ hỏng nhanh **gấp đôi**. Các trường hợp lệch khác vẫn như TVT mục 8.1.
- **NP-R14.** Sang pha tầng 2 thì tầng 1 tách ra, rơi lại phía sau. Ở pha tắt máy, lửa tắt theo tay ga.
- **NP-R15.** Ở 66% tiến độ (đã ra khỏi tầng khí quyển đặc), tàu bỏ chụp mũi: hai nửa văng ra hai bên. Chỉ là hình, chưa đổi luật.
- **NP-R16.** Tàu ngả dần theo quỹ đạo (rẽ trọng lực): gần thẳng đứng lúc rời bệ, ngả khoảng 50° lúc vào quỹ đạo.
- **Bảng lúc bay:** thanh tiến độ có vạch mốc từng pha và chấm bỏ chụp mũi; dưới thanh là bảng đo xa (đồng hồ T+, độ cao, tốc độ, nội suy giữa các mốc trong bảng trên); tên pha hiện giữa màn hình và nháy khi đổi pha; dòng dưới cùng nói việc phải làm ở pha đó.

- **NP-R17.** Cảnh không gian (thêm ngày 2026-12-09): khi trời đã tối thì hiện Mặt Trời (góc trái trên) và Mặt Trăng (góc phải trên, to hơn ở chuyến đi Mặt Trăng). Từ 30% tiến độ, đường cong Trái Đất nhô dần lên từ đáy màn hình, cao nhất khoảng 30% màn hình lúc vào quỹ đạo; lục địa và mây trôi lùi theo quãng tàu đã bay. Chỉ là hình, không đổi luật.
- **NP-R18.** Bản đồ quỹ đạo ở mép trái lúc bay: Trái Đất, quỹ đạo đích 200 km (nét đứt, vẽ phóng đại cho dễ thấy), đường bay ngả dần tới khi tiếp tuyến với quỹ đạo (đoạn đã bay màu cam, đoạn sắp bay mờ), chấm tàu và độ cao hiện tại.

Giới hạn: các mốc T+, độ cao, tốc độ là của một chuyến lên quỹ đạo thấp điển hình và dùng chung cho mọi điểm đến; chưa có pha đốt chuyển quỹ đạo riêng cho Mặt Trăng. Thời gian chơi thật là số giây của TVT mục 8.1 nhân 2,4 (khoảng 16 giây trong vùng xanh cho Trạm quỹ đạo, 19 giây cho Mặt Trăng) để mỗi pha kịp chơi; đây là thay đổi cân bằng so với TVT, chưa chơi thử.

## 9. Tuyến bay tới các hành tinh

Thêm ngày 2026-12-09 theo yêu cầu "mô phỏng quỹ đạo cho các hành tinh khác, làm các đường cho tuyến đi tới hành tinh khác". Mã: `scripts/ui/route_map.gd` (lớp `RouteMap`). Chỉ là hình và phép tính quỹ đạo, **không đổi luật**: cửa sổ phóng và thời gian bay vẫn là việc của TVT giai đoạn 2.

- **NP-R19.** Mỗi điểm đến có một bản đồ tuyến, hiện trong thẻ Bệ phóng ngay dưới tên hành tinh (kể cả tuyến chưa mở), lặp lại liên tục.
- **NP-R20.** Ba kiểu bản đồ:

| Điểm đến | Tâm bản đồ | Đường bay |
|---|---|---|
| Trạm quỹ đạo | Trái Đất | Lên quỹ đạo thấp, rồi đuổi kịp trạm đang bay phía trước |
| Mặt Trăng | Trái Đất | Từ quỹ đạo chờ, nửa elip tới quỹ đạo Mặt Trăng; Mặt Trăng quét khoảng 40° trong lúc tàu bay |
| Sao Hỏa, sao Kim, sao Mộc (Europa), sao Thủy | Mặt Trời | Nửa elip chuyển Hohmann giữa quỹ đạo Trái Đất và quỹ đạo hành tinh đích |

- Bán kính quỹ đạo lấy số thật (đơn vị thiên văn): sao Thủy 0,387, sao Kim 0,723, Trái Đất 1, sao Hỏa 1,524, sao Mộc 5,203. Hai hành tinh chạy đúng tỉ lệ chu kỳ thật (chu kỳ = bán kính mũ 1,5), nên lúc phóng hành tinh đích đứng lệch Trái Đất đúng góc của cửa sổ phóng (sao Hỏa đi trước khoảng 44°).
- Vị trí tàu trên elip tính bằng phương trình Kepler: nhanh ở gần Mặt Trời, chậm ở xa.
- Thời gian chuyển tính ra (nửa chu kỳ của elip) khớp số thật: sao Hỏa 259 ngày, sao Kim 146, sao Thủy 105, sao Mộc 997. Bản đồ ghi số thật này để đối chiếu; trong game tuyến vẫn tính bằng ngày trạm của TVT mục 4.
- **NP-R21.** (Thay ngày 2026-12-09 bằng mục 11.) Bản đồ tuyến không còn phủ kín màn hình sau khi lên quỹ đạo: nó nằm ở một góc của cảnh quỹ đạo.
- **NP-R22.** Bản đồ quỹ đạo nhỏ lúc đang lên (NP-R18) giữ nguyên cho mọi điểm đến: chặng lên quỹ đạo chờ là như nhau.

Giới hạn: quỹ đạo vẽ tròn và đồng phẳng; Trái Đất và Mặt Trăng trên bản đồ vẽ to hơn tỉ lệ; chưa có đường về, chưa có vòng quỹ đạo quanh hành tinh đích trước khi hạ cánh.

## 10. Thuê lái tự động

Thêm ngày 2026-12-09 theo yêu cầu "bỏ tiền ra để lái tự động".

- **NP-R23.** Ở thẻ Bệ phóng có dòng **Lái tự động**: trả xu để máy tính bay tự giữ ga qua cả sáu pha của **lần phóng tới**. Giá = 15% tiền công tối đa của một chuyến đầy trên tuyến đang chọn, ít nhất 15 xu (Chim Sẻ lên Trạm quỹ đạo: 18 xu; tới Mặt Trăng: 29 xu). Thuê một lần dùng một lần phóng, kể cả khi phóng hỏng.
- Khi đã thuê, tay người chơi không còn tác dụng lúc bay; dòng dưới cùng ghi "LÁI TỰ ĐỘNG". Máy tính bay đoán trước đà của tay ga nên bám vùng xanh êm hơn chế độ tự lái dùng để thử (phím F8).
- Lái tự động **không bảo đảm** thành công: ở vùng "phóng liều" vùng xanh hẹp và dao động rộng, máy vẫn có thể lệch lâu tới hỏng thân vỏ.
- Chỉ áp cho pha phóng. Hạ cánh đã có nút "Tự hạ cánh" miễn phí (TVT-R30); giao hàng vẫn lái tay.
- Chưa có: hoàn tiền khi đổi điểm đến sau khi thuê (giá theo tuyến lúc thuê, đổi sang tuyến đắt hơn vẫn dùng được).

## 11. Cảnh quỹ đạo và giao hàng cho trạm ISS

Thêm ngày 2026-12-09 theo yêu cầu: vào quỹ đạo vẫn phải thấy tàu đang bay, bản đồ chỉ ở một góc; ở Trạm quỹ đạo tàu không đáp mà thả hàng ra không trung, hàng bay theo quỹ đạo tới trạm ISS. Mã: `scripts/orbit_view.gd` (lớp `OrbitView`).

- **NP-R24.** Lên tới quỹ đạo thì cảnh căn cứ nhường chỗ cho **cảnh quỹ đạo**: tàu nằm ngang đang bay, sao trôi lùi, Mặt Trời, đường cong Trái Đất ở đáy với mặt đất trượt về sau. Bản đồ tuyến (mục 9) nằm ở góc trái trên, chấm tàu trên bản đồ chạy theo thời gian thật của cảnh.
- **NP-R25.** Tuyến có hạ cánh (Mặt Trăng và các hành tinh): chặng bay 5 giây, Trái Đất lùi dần khỏi màn hình, điểm đến lớn dần ở góc phải. Hết chặng (hoặc chạm để bỏ qua) thì sang pha hạ cánh như cũ (TVT mục 8.4).
- **NP-R26.** Trạm quỹ đạo là trạm ISS trên quỹ đạo 400 km: **không có pha hạ cánh, không có xe robot**. Tàu bay sau trạm trên cùng quỹ đạo; trong 3 giây đầu trạm tiến vào màn hình từ phía trước.
- **NP-R27.** Thả hàng: chạm màn hình (hoặc phím cách) để thả kiện kế tiếp. Kiện trôi thẳng dọc quỹ đạo 1,5 giây tới cổng ghép nối ở đuôi trạm. Trạm dao động lên xuống so với tầm của tàu (1,5 rad/giây); lúc kiện tới, cổng lệch không quá 42% biên độ thì cánh tay robot bắt được kiện và đơn tính là đã giao. Lệch hơn thì kiện trượt, tàu thu về, đơn theo tàu về Kho hàng (không phạt, hạn giao vẫn chạy). Mỗi lúc chỉ một kiện trôi.
- Máy tính dẫn đường báo trước: vạch vàng ở khung cổng là chỗ cổng sẽ ở khi kiện thả bây giờ tới nơi; khung chuyển xanh khi thả lúc này sẽ trúng.
- **NP-R28.** Hết kiện thì tàu về căn cứ và chốt sổ như TVT: tiền công các đơn trạm đã nhận, thưởng đầy tàu nếu giao hết; **không có thưởng hạ cánh êm** (không hạ cánh). Khoang hồi về mang mẫu vật vẫn như cũ.
- **NP-R29.** Trạm ISS vẽ theo bố cục thật: dãy khoang điều áp dọc chiều bay (Zvezda ở đuôi, Zarya, Unity, Destiny, Harmony ở mũi), Columbus và Kibo hai bên Harmony, giàn chính vuông góc với dãy khoang, tám cánh pin mặt trời lớn chia bốn cặp ở hai đầu giàn, các tấm tản nhiệt trắng, cánh pin nhỏ của khoang Nga, cánh tay Canadarm2, cổng ghép nối đuôi Zvezda là nơi tàu hàng cập trạm.

Chỗ chưa đúng thực tế, cần biết: ngoài đời tàu hàng **ghép nối** với trạm chứ không thả kiện trôi tự do, và hai vật trên cùng quỹ đạo không dao động lên xuống đều như vậy; đây là cách chơi theo yêu cầu. Trạm vẽ bằng mã, giản lược (không có các tàu đang đậu, không có khoang Nauka, Cupola).

Khác TVT: TVT-R29…R31 và mục 8.4 (hạ cánh, xe robot, pin) không còn áp cho Trạm quỹ đạo. Dữ liệu bề mặt của Trạm quỹ đạo vẫn còn trong mã để kiểm thử (`Game.dock_in_orbit = false`).

## 12. Tính toán quỹ đạo và chuyển Hohmann lên trạm

Thêm ngày 2026-12-09 theo yêu cầu "mô phỏng sát hơn, theo tính toán, quỹ đạo Hohmann". Mã: `scripts/orbit_math.gd` (lớp `OrbitMath`), `scripts/orbit_view.gd`.

- **NP-R30.** Mọi con số quỹ đạo hiện trong trò chơi tính từ công thức, không gõ tay: vận tốc tròn v = √(μ/r), vis-viva v² = μ(2/r − 1/a), chu kỳ T = 2π√(a³/μ). Hằng số: μ Trái Đất 398.600,44 km³/s², bán kính Trái Đất 6.378,137 km, μ Mặt Trời 1,327 × 10¹¹ km³/s², 1 đơn vị thiên văn = 149.597.870,7 km. Mô hình hai vật, quỹ đạo tròn đồng phẳng, đốt tức thời.
- Thẻ Bệ phóng có ba dòng tính toán cho tuyến đang chọn. Kết quả (test đối chiếu với số sách):

| Tuyến | Tính ra |
|---|---|
| Quỹ đạo chờ 200 km | 7,78 km/s, một vòng 88,5 phút |
| Lên trạm ISS 400 km | Hohmann: đốt 58 m/s rồi 58 m/s, bay 45,3 phút; lúc đốt trạm phải đi trước tàu 4,0° |
| Mặt Trăng | Đốt rời quỹ đạo chờ 3,13 km/s, Hohmann 5,0 ngày |
| Sao Hỏa | Vận tốc dư 2,95 km/s, đốt rời quỹ đạo chờ 3,61 km/s, 259 ngày, hành tinh đi trước 44° |
| Sao Kim | 2,50 / 3,50 km/s, 146 ngày |
| Sao Mộc | 8,79 / 6,30 km/s, 997 ngày |
| Sao Thủy | 7,53 / 5,56 km/s, 105 ngày |

- **NP-R31.** Lần phóng đưa tàu lên **quỹ đạo chờ 200 km** (bảng đo xa kết thúc ở 200 km, 28.000 km/h), chưa phải quỹ đạo của trạm. Ở Trạm quỹ đạo, trước khi thả hàng người chơi phải làm một chuyến chuyển Hohmann lên 400 km bằng **hai lần đốt**.
- **NP-R32.** Lần đốt một (canh góc pha): tàu ở quỹ đạo thấp hơn nên đuổi dần trạm; lúc vào cảnh trạm đi trước 10°, giảm 1,5° mỗi giây (ngoài đời 0,17° mỗi phút, ở đây tua nhanh). Chạm để đốt khi trạm đi trước đúng góc pha tính ra (4,0°); lệch trong ± 0,7° là chính xác. Để tàu vượt quá trạm 2° mà chưa đốt thì lỡ cửa sổ, góc pha quay lại 10° (chờ thêm một vòng đuổi).
- **NP-R33.** Lần đốt hai (làm tròn quỹ đạo): tàu trôi theo nửa elip chuyển 4 giây (ngoài đời 45 phút), độ cao trên bảng tăng từ 200 lên 400 km theo đúng elip. Chạm để đốt ở viễn điểm; lệch trong ± 7% nửa elip là chính xác; quá 115% thì máy tự đốt muộn. Chưa tới 80% thì chưa đốt được.
- **NP-R34.** Hai lần đốt chính xác thì tàu vào đúng quỹ đạo trạm. Lệch thì bảng báo lượng đốt hiệu chỉnh thêm (m/s). Bản này **chưa phạt** gì cho việc lệch: tàu vẫn tới trạm. Thuê lái tự động (NP-R23) thì máy tự canh cả hai lần đốt.
- **NP-R35.** Bản đồ góc trái trên trong lúc này là bản đồ chuyển Hohmann: Trái Đất, vòng 200 km, vòng 400 km, tàu, trạm, vạch "điểm hẹn" (chỗ trạm phải đứng lúc đốt), rồi nửa elip chuyển với đoạn đã bay. Khoảng cách hai vòng và góc pha vẽ phóng đại (góc × 5) cho dễ thấy. Thước canh lúc đốt nằm dưới bảng trên cùng.

Giới hạn: bỏ qua sức cản khí quyển, độ dẹt Trái Đất, sức hút Mặt Trăng lúc tới gần, và lần đốt hãm ở hành tinh đích. Pha lên quỹ đạo chờ (mục 8) vẫn là biểu đồ ga theo từng pha, chưa phải tích phân chuyển động.

## 13. Chuỗi liên tục từ phóng tới quỹ đạo

Thêm ngày 2026-12-09 theo phản hồi: lúc tới nơi bị ngắt quãng (chữ "TỚI NƠI!" rồi đổi cảnh).

- **NP-R36.** Khi tên lửa đạt quỹ đạo, không còn chữ "TỚI NƠI!" và không có lúc khung hình trống. Trong 2,4 giây (HANDOVER_SECS) tên lửa vẫn ở cảnh phóng: nghiêng dần về nằm ngang và trượt tới đúng chỗ tàu nằm trong cảnh quỹ đạo (OrbitView.ship_screen). Máy ảnh giữ bám tên lửa như lúc bay.
- Cảnh quỹ đạo nối tiếp bằng cùng nền: cùng màu trời của điểm đến, cùng sao (cùng hạt giống), cùng Mặt Trời (OrbitView.sun_at), cùng Mặt Trăng (moon_at), cùng đường cong Trái Đất ở cùng vị trí, và cùng đồng hồ (OrbitView.sync_clock), nên mây và sao không nhảy lúc chuyển.
- Chỗ chưa nối: bảng trên cùng và thước lực đẩy của cảnh phóng biến mất ngay khi bảng quỹ đạo hiện ra (chưa mờ dần). Trạm ISS chỉ trượt vào khi sang hai lần đốt Hohmann, nên lúc chờ đốt lần một trạm chưa xuất hiện trong cảnh (chỉ có trên bản đồ góc).

## 7. Chưa làm, để cân nhắc sau khi chơi thử

- **Đội mặt đất tự làm việc** (thuê người nạp nhiên liệu, chất hàng khi người chơi bận việc khác): ý thứ ba đáng học, nhưng cần hệ thống nhân sự riêng.
- **Nhiên liệu bay hơi** nếu nạp xong mà để quá lâu: tạo lý do xem dự báo trước khi nạp, nhưng thêm một cách bị phạt.
- **Hủy phóng phút chót** khi gió đổi trong lúc đếm ngược.
- Xe bồn tự chạy sang bệ thay cho ống dẫn; số gió trên ô ngày của HUD.
