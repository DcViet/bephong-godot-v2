# Bệ Phóng (Godot 4.7, GDScript)

Điều hành một trạm vận tải vũ trụ: nhận đơn chở hàng tới các hành tinh, lái xe chở kiện ra bệ, phóng tên lửa bằng tay, hạ cánh rồi thả xe robot đi giao từng kiện.
Bản thiết kế đầy đủ: [docs/specs/tram-van-tai.md](docs/specs/tram-van-tai.md); cốt truyện và chế tạo: [docs/specs/cot-truyen.md](docs/specs/cot-truyen.md) (đã duyệt, chưa có mã); bãi phế liệu và lời nhờ: [docs/specs/bai-phe-lieu.md](docs/specs/bai-phe-lieu.md) (đã duyệt, bước 1a và 1b đã có mã). **Đang ở giai đoạn 1 trên 5** (hàng hóa, Trạm quỹ đạo và Mặt Trăng) cộng màn giao hàng (hạ cánh, xe robot); chưa có thời gian bay, cửa sổ phóng, hành khách.
Giao diện học theo game câu cá "Creatures of the Deep" (chỉ học cách tổ chức, không dùng mã hay hình của game đó).

## Chạy
Mở thư mục này bằng Godot 4.7 (bản chuẩn, không cần C#) rồi bấm F5.
Dòng lệnh: `godot --path . ` — kiểm tra không giao diện: `godot --headless --path . -s res://tools/smoke_test.gd`.

## Cách chơi (giai đoạn 1)
1. **Lái xe:** có hai cách, dùng lẫn nhau được. Giữ và kéo **cần lái** ở góc trái dưới (máy có bàn phím thì dùng phím mũi tên hoặc W A S D): xe đi theo đúng hướng đẩy trên màn hình và trượt dọc theo vật cản. Hoặc chạm vào mặt đất, xe tự tìm đường tới đó; chạm vào một công trình thì xe chạy tới cửa của nó. Camera bám theo xe.
2. **Nhận đơn:** ở Đài chỉ huy. Mỗi đơn có điểm đến, số ô, loại hàng, tiền công và hạn giao. Bỏ đơn đã nhận hoặc để quá hạn thì mất 20% tiền công.
3. **Chở kiện:** kiện của đơn đã nhận nằm ở Kho hàng. Xe chở được 3 kiện mỗi chuyến; lái ra Bệ phóng để chất lên tàu.
4. **Sức chở:** mỗi tàu có số ô cơ sở, nhân với hệ số năng lượng của hành tinh (Chim Sẻ 6 ô lên Trạm quỹ đạo, chỉ 3 ô tới Mặt Trăng). Chất từ 90% trở lên được thưởng 25% tiền công.
5. **Phiếu phóng:** thẻ Bệ phóng có ba dòng phải đạt trước khi phóng: **hàng** đã lên tàu, **nhiên liệu** đã nạp (lái xe tới Kho nhiên liệu bấm Nạp, mất 5 giây; đổi tàu hoặc điểm đến thì được hoàn tiền), và **thời tiết** (xem dự báo gió 3 ngày ở Trạm thông tin). Mỗi tàu có giới hạn gió riêng: gió vượt giới hạn chưa quá 30 điểm thì vẫn phóng được nhưng vùng xanh hẹp và trôi nhanh hơn; quá nữa thì bãi phóng đóng, phải chờ gió lặng. Ba chấm dưới bong bóng Bệ phóng ngoài cảnh là ba dòng này. Bản thử, xem [docs/specs/ngay-phong.md](docs/specs/ngay-phong.md).
6. **Phóng:** bấm PHÓNG, giữ chuột / ngón tay (hoặc phím cách) để tăng ga, thả để giảm; giữ điểm trắng trong vùng xanh. Vùng xanh đi theo sáu pha của một chuyến bay thật: cất cánh hết ga, **Max-Q** phải giảm ga (ga cao lúc này hỏng thân vỏ gấp đôi), tăng ga lại, **tắt máy tầng 1 và tách tầng** (thả tay), tầng 2 khai hỏa (giữa chừng bỏ chụp mũi), rồi giảm ga dần để vào quỹ đạo. Bảng trên cùng có vạch mốc từng pha, đồng hồ T+, độ cao và tốc độ; lên cao thì thấy Mặt Trời, Mặt Trăng, đường cong Trái Đất nhô lên từ đáy màn hình, và một bản đồ quỹ đạo ở mép trái vẽ đường tàu đang bay. Thẻ Bệ phóng có bản đồ tuyến tới điểm đến đang chọn (quanh Trái Đất cho Trạm quỹ đạo và Mặt Trăng, quỹ đạo chuyển Hohmann quanh Mặt Trời cho các hành tinh); lên tới quỹ đạo thì một màn chuyển cảnh vẽ tàu đi hết tuyến rồi mới hạ cánh. Lệch quá lâu thì mất hàng và đền một nửa tiền công. Không muốn tự giữ ga thì thuê **Lái tự động** ở thẻ Bệ phóng (15% tiền công tối đa của chuyến, dùng cho một lần phóng).
7. **Trên quỹ đạo:** lên tới quỹ đạo thì thấy tàu đang bay quanh Trái Đất, bản đồ tuyến nằm ở góc trái trên. **Trạm quỹ đạo (ISS)** không có hạ cánh: lần phóng chỉ đưa tàu lên quỹ đạo chờ 200 km, nên trước hết phải chuyển Hohmann lên 400 km bằng hai lần đốt (lần một canh lúc trạm đi trước tàu đúng 4°, lần hai ở viễn điểm; số đốt và thời gian tính từ công thức thật, xem thẻ Bệ phóng). Sau đó tàu bay sau trạm, chạm màn hình để thả từng kiện ra không trung; kiện trôi dọc quỹ đạo tới cổng ghép nối, thả lúc vạch vàng nằm trong khung cổng thì trạm bắt được, trượt thì kiện theo tàu về Kho. Các điểm đến khác bay một chặng rồi mới hạ cánh.
8. **Hạ cánh (Mặt Trăng và các hành tinh):** tới nơi thì cảnh chuyển sang hành tinh. Giữ để hãm; lúc chạm đất tốc độ rơi phải nằm trong vùng xanh (vạch trắng trên thước là giới hạn còn kịp hãm). Êm thì thưởng 10% tiền công, chạm mạnh thì xe robot còn 70% pin, vào vùng đỏ là vỡ tàu. Không muốn tự tay thì bấm "Tự hạ cánh" (có xác suất chạm mạnh).
9. **Giao hàng:** tàu thả xe robot. Lái bằng cần lái, hoặc chạm vào tàu để xe quay về lấy kiện, chạm vào điểm giao để xe chạy tới; tới cửa là tự lấy, tự giao. Kiện trên xe mang màu của điểm giao nó phải tới. Mỗi ô đi được tốn pin; hết pin hoặc bấm "Về trạm" thì kiện chưa giao theo tàu về Kho hàng.
10. **Mẫu vật:** sau mỗi chuyến có giao được hàng, tàu gửi về một khoang thả dù xuống căn cứ. Lái xe ra nhặt để ghi vào bộ sưu tập.
11. **Bãi phế liệu:** bên kia đường dịch vụ là bốn khu bãi, mở dần theo cấp. Chạm vào một đống thì xe ra gom (lái bằng cần lái thì đỗ sát đống rồi nhả cần), mỗi tải chiếm một chỗ trên thùng xe (chung với kiện hàng). Chở tới Trạm ép (nhà vòm đỏ ngoài bãi) thì mỗi tải thành một khối ép. Khối ép dùng để khôi phục bảy công trình cũ quanh căn cứ ở thẻ Trạm ép, mỗi cái cho một lợi ích vĩnh viễn.
12. **Xưởng:** nâng Động cơ, Thân vỏ, Dẫn đường, Thùng xe; mua tàu lớn hơn. Lên cấp 3 thì mở Mặt Trăng.
13. **Đồng hồ trạm:** một ngày trạm dài 30 giây thực, chỉ chạy khi bạn đang ở cảnh căn cứ (dừng khi mở thẻ, đang phóng, hoặc đang ở hành tinh).

Giao diện gần như trống: góc trái trên là ảnh đại diện, cấp, thanh kinh nghiệm và nút nhiệm vụ; giữa trên là ô ngày trạm; góc phải trên là ô ngọc và ô xu; góc phải dưới là hai nút tròn (thùng xe, điện thoại); giữa dưới là nút hành động, chỉ hiện khi xe đứng cạnh một trạm; góc trái dưới là **cần lái**, cạnh nó (màn hẹp thì ngay phía trên) là ô **việc kế tiếp** (chạm vào thì xe chạy tới đúng trạm, chuyển màu đỏ khi có đơn còn chưa tới một ngày). Các ô ở hàng trên tự xếp lại theo bề rộng màn hình để không ô nào đè ô nào: màn hẹp thì ô khối ép và ô ngày xuống hàng dưới, thanh kinh nghiệm thu ngắn. Mọi bảng chi tiết là thẻ nổi giữa màn hình; nút chính của thẻ (PHÓNG, Xong) ghim ở đáy thẻ, ngoài vùng cuộn.

### Quy hoạch sân căn cứ
Sân bố trí theo cách của sân bay vũ trụ thật (Kennedy LC-39, Kourou), không xếp ngẫu nhiên:
- **Khu phóng** tách riêng ở phía sau: bệ phóng, vành an toàn sơn vàng quanh bệ, hai cột thu lôi hai bên, kho nhiên liệu và xe bồn ở rìa khu phóng.
- **Đường vận chuyển** chạy thẳng từ phố chính lên giữa mặt trước bệ, như đường nối nhà lắp ráp với bệ phóng ở Kennedy. Cửa bệ nằm ở đầu đường.
- **Phố chính** cắt ngang sân, hai đầu nối ra đường dịch vụ. Kho hàng, Đài chỉ huy, Xưởng đứng một hàng dọc phố, mặt trước thẳng hàng, cửa mở ra mặt đường. Đài chỉ huy đứng cạnh đường vận chuyển để nhìn thẳng lên bệ.
- **Trạm thông tin** (ăng-ten) ở bên kia phố, xa bệ phóng nhất. Kiện hàng xếp một hàng sát hông Kho hàng; xe đỗ một hàng đối diện Kho.
- **Ngoài sân:** tàu con thoi đỗ ở đầu một đường băng ba làn trong Khu đường băng.

Ảnh công trình không còn tấm nền riêng dưới chân (`tools/import_art.gd` gỡ lúc nhập, giữ lại bóng đổ), nên công trình đứng thẳng trên mặt sân chung. `tools/map_test.gd` kiểm tra quy hoạch trên (đường, hàng nhà, ô cửa, cột thu lôi, đường băng) và kiểm tra tới từng điểm ảnh rằng ảnh các công trình không đè lên nhau; đổi bố cục thì sửa bảng trong `tools/gen_map_mars.gd` rồi chạy lại nó. Mỗi chỗ đặt trong bản đồ có thể ghi ô cửa bằng khoá `Door`.

## Cấu trúc
| File | Vai trò |
|---|---|
| `scripts/surface_map.gd` | Bản đồ bề mặt của một chuyến giao: bãi đáp, điểm giao, vật cản, tìm đường, quãng đường kế hoạch (để định pin). Không vẽ, không biết tới `Game` |
| `scripts/surface_view.gd` | Màn giao hàng: pha hạ cánh, xe robot, điểm giao, bảng pin. Tàu, xe, điểm giao và thùng thiết bị dùng ảnh của bộ hình; nền, đá và các dấu chỉ dẫn vẽ bằng mã |
| `scripts/data.gd` | Dữ liệu tĩnh: hồ sơ 6 hành tinh (năm chỉ số), 4 tàu, loại hàng, mẫu vật, nâng cấp (chỉnh cân bằng ở đây) |
| `scripts/game.gd` | Autoload `Game`: trạng thái, luật (đồng hồ ngày, bảng đơn, sức chở, chất hàng, phóng, tiền công, mẫu vật, nhiệm vụ), lưu/tải. Không có mã giao diện |
| `scripts/world_view.gd` | Cảnh chính toàn màn hình (canvas 2D): bản đồ iso, xe tự hành và tìm đường (AStarGrid2D), khoang hàng, lần phóng và trò giữ lực đẩy. Chỉ phát tín hiệu, không đổi trạng thái |
| `scripts/main.gd` | HUD tối giản, thẻ nổi, thông báo; nối tín hiệu giữa cảnh và `Game` |
| `scripts/art.gd` | Lớp `Art`: chỗ duy nhất biết tên file và điểm neo của bộ hình MARS 2060 (`assets/mars2060/`); mã vẽ hỏi theo tên trong game (id tàu, loại hàng, tên biểu tượng) |
| `scripts/ui/ui_kit.gd`, `icons.gd`, `icon_view.gd`, `round_button.gd` | Theme dựng bằng mã (ô kính mờ, nút dày, thẻ màu kem); biểu tượng và hình mẫu vật lấy ảnh của bộ hình, cái nào chưa có ảnh thì vẽ bằng mã; nút tròn |
| `scripts/ui/panels.gd`, `catch_card.gd`, `level_banner.gd` | Nội dung các thẻ (Đài chỉ huy, Kho hàng, Bệ phóng, kết quả chuyến, Xưởng, Bộ sưu tập, Điện thoại), thẻ mẫu vật, băng lên cấp |
| `scripts/sfx.gd` | Âm thanh giao diện tổng hợp bằng mã (bấm nút, mở thẻ, tiền công, mẫu vật, lên cấp); bật / tắt trong Điện thoại, lưu ở `user://settings.cfg` |
| `tools/smoke_test.gd` | Chạy thử headless: bảng sức chở, đồng hồ, đơn hàng, lái xe, phóng thật rồi hạ cánh và giao hàng (tự lái, tua nhanh), tiền công, pin, mẫu vật |
| `scripts/building/`, `scenes/buildings/`, `data/`, `assets/mars2060/` | Hệ thống xây dựng bằng sprite (xem mục dưới) |
| `tools/building_test.gd`, `tools/gen_buildings.gd` | Test hệ thống xây dựng; công cụ sinh dữ liệu và scene công trình |
| `tools/import_art.gd`, `tools/art_test.gd` | Nhập bộ hình MARS 2060 từ `Be_Phong_Mars_2060_Assets/` vào `assets/mars2060/`; test bộ hình (đủ ảnh, đúng cỡ nền, điểm neo) |
| `tools/render_buildings.gd` | **Không còn dùng** từ khi có bộ hình MARS 2060: dựng sprite từ mô hình Kenney Space Kit vào `assets/spaceport/` |
| `scripts/map/`, `maps/`, `tilesets/` | Hệ thống bản đồ theo gói bản đồ của OpenRA/RA2 (xem mục Bản đồ) |
| `tools/gen_map_mars.gd`, `tools/gen_map.gd`, `tools/map_test.gd` | Dựng gói bản đồ đang dùng `maps/red_base/` (đất đỏ) và gói cũ `maps/urban_hq/` (khu phố); test gói bản đồ và tileset |
| `tools/clean_sprites.gd`, `tools/split_pad.gd` | **Không còn dùng** (dành cho bộ sprite tranh vẽ cũ trong `assets/spaceport_original/`); chạy sẽ ghi đè sprite mới, đừng chạy |

Các trạm trong căn cứ lấy chỗ đặt từ bản đồ (`WorldView.STATIONS`): Bệ phóng = `pad1`, Đài chỉ huy = `ctrl` (bảng đơn, nhiệm vụ), Xưởng = `shop`, Kho hàng = `asm` (kiện chờ); `wx` và `fuel` chỉ làm cảnh. Cả sân 14×14 ô đã lát tấm từ đầu (không còn cải tạo đất theo lô).

Luồng: giao diện gọi hàm hành động của `Game` → `Game` đổi `s` và phát `changed` → `main.gd` cập nhật HUD và thẻ đang mở.
Thành hay bại của lần phóng do người chơi giữ lực đẩy (`WorldView`). Hỏng thì gọi `finish_launch`; lên tới nơi thì `begin_mission` và `SurfaceView` tiếp quản, tàu rời hành tinh mới gọi `finish_mission`. Mẫu vật mang về được chọn lúc bấm Phóng.
Bản debug: F8 bật / tắt tự lái cho cả ba pha (phóng, hạ cánh, giao hàng); F7 xem thử băng lên cấp.
Độ khó của trò giữ lực đẩy ở `Game.launch_params`: hành tinh tốn năng lượng thì vùng xanh hẹp hơn, trôi nhanh hơn và phải giữ lâu hơn; tàu chất đầy cũng làm vùng xanh hẹp lại; nâng cấp làm dễ lại.

**Chế độ thử** (chỉ có trong bản debug, mặc định tắt): bật trong Điện thoại để xu, ngọc không cạn và bỏ khoá cấp của hành tinh. Phím **F8** bật / tắt tự giữ lực đẩy.

File lưu: `user://bephong_v3.save` (ván của các bản trước không dùng lại được; "Chơi ván mới" trong Điện thoại xoá ván hiện tại).

## Bộ giao diện (UI kit)
Mọi màu, phông và kiểu nút nằm ở `scripts/ui/ui_kit.gd`; không đặt màu rời trong các thẻ.
- **Bảng màu** lấy từ năm ô màu của bộ hình (`style_master_pbr.png`): trắng ngà, xám kim loại, than, xanh đậm, cam gỉ. Cam (`IGNITE`) chỉ dành cho việc chính của màn hình (PHÓNG, nút hành động); nút trong danh sách màu xanh đậm (`ACCENT`); xanh lá, đỏ, vàng chỉ để báo trạng thái.
- **Phông chữ** Exo 2 (giấy phép OFL, file và giấy phép ở `assets/fonts/`), phông biến thiên: chữ đậm 700, chữ thường 500. Ký tự Exo 2 không có (ví dụ mũi tên "→") lấy ở phông mặc định của Godot, nên vẫn tránh dùng mũi tên trong chữ giao diện.
- **Nút chính ghim đáy thẻ:** trong `panels.gd`, bọc ô bằng `_pin(...)` thì `main.gd` đưa nó xuống đáy thẻ, ngoài vùng cuộn.
- **Việc kế tiếp:** `Game.next_step()` quyết định lời nhắc (kiện trên xe, kiện ở Kho, tàu đã có hàng, thưởng nhiệm vụ, khoang hồi về, đơn mới); HUD chỉ hiện và gọi xe chạy tới.
- **Âm thanh** tổng hợp bằng mã trong `scripts/sfx.gd`, không có file âm thanh.

## Hệ thống xây dựng bằng sprite (module độc lập)
Sân thử riêng, mở bằng phím **F9** ở màn chính (hoặc mở `scenes/building_sandbox.tscn`): bảng chọn 16 công trình, đặt lên lưới iso 16×16, chọn, xoay (R), nâng cấp (U), phá bỏ (Del), tua nhanh.

Mỗi công trình là một scene riêng trong `scenes/buildings/<id>.tscn`, kế thừa `building_base.tscn`:
```
Building  (BuildingBase)   logic: ô, hướng, cấp, vòng đời xây/nâng cấp, chọn — KHÔNG đụng sprite
├─ Ground (BuildingOverlay)  hình thoi nền: xanh/đỏ khi đặt, nét đứt khi xây, viền sáng khi chọn
├─ Visual (BuildingVisual)   Sprite2D: ảnh, lật theo hướng, hiện dần khi xây, chọn theo điểm ảnh
└─ Hud    (BuildingOverlay)  thanh tiến độ và chấm cấp
```
- **Gameplay tách khỏi hình ảnh:** `BuildingDef` (`data/buildings/*.tres`: nền, chi phí, thời gian, cấp, chỉ số) và `BuildingArt` (`data/building_art/*.tres`: ảnh, tỉ lệ, mốc đặt `anchor`). `BuildingBase` chỉ phát tín hiệu; Visual/Overlay tự nghe và vẽ. Đổi ảnh chỉ cần đổi một file `.tres` hoặc ảnh PNG.
- **Vị trí iso nhất quán:** `IsoGrid` dùng đúng phép chiếu 2:1 của `world_view.gd` (ô 96×48). Gốc node công trình luôn là TÂM hình thoi nền; sprite đặt theo `art.anchor`; chiều sâu theo `z_index = gx + gy` của đỉnh nền gần camera.
- **Đặt trên lưới:** `BuildGrid` giữ ô bị chặn / bị chiếm và vùng được phép xây (`set_buildable`, để sau này khớp vùng đất đã dọn). `BuildController` làm ghost bám chuột, kiểm tra chỗ, đặt, chọn, xoay, nâng cấp, phá bỏ, `serialize()` / `restore()`. Tiền nằm ngoài: gán `payment` / `refund` (Callable).
- **Xoay:** nền đổi chỗ x–y ở hướng lẻ. Mỗi sprite chỉ có một góc nhìn nên hướng lẻ lật ngang ảnh; khi có ảnh riêng cho 4 hướng, điền `BuildingArt.rotation_textures`.
- **Thêm công trình:** thêm ảnh và điểm neo vào bộ hình nguồn (`sprite_meta.json`), chạy `tools/import_art.gd`, thêm một dòng vào `ROWS` trong `tools/gen_buildings.gd`, rồi chạy `godot --headless --path . -s res://tools/gen_buildings.gd`. Giá, thời gian trong bảng là số mẫu (trừ các khoá `game_link` khớp bảng giá của game).
- **Sprite:** lấy từ bộ hình MARS 2060 (xem mục dưới): tỉ lệ vẽ 0,5, mốc đặt là `anchor_px` trong `sprite_meta.json`, nên thân công trình nằm đúng trong hình thoi nền trên lưới (tấm nền đất đỏ vẽ sẵn trong ảnh gốc được gỡ lúc nhập). Bệ phóng có hai ảnh cùng khung (`launch_pad` ghép sẵn tàu Chim Sẻ cho sân thử, `launch_pad_empty` cho cảnh chính) và bốn ảnh tàu rời; chân tàu đặt vào điểm `rocket_foot_px` của bệ.
- Test: `godot --headless --path . -s res://tools/building_test.gd`.

## Bộ hình MARS 2060
Từ ngày 2026-12-06 toàn bộ hình trong game lấy từ bộ "Bệ Phóng · MARS 2060". Từ ngày 2026-12-08 nguồn là bản trọn bộ `Be_Phong_Mars_2060_Tron_Bo/` (bộ gốc A–I y như cũ, thêm thư mục `expansion/`); thư mục có `.gdignore` nên Godot không tự nhập. Thư mục `Be_Phong_Mars_2060_Assets/` cũ không còn được công cụ đọc.
- **Nhập:** `godot --headless --path . -s res://tools/import_art.gd` chép ảnh trong `runtime/` và `expansion/` sang `assets/mars2060/`, gộp hai file điểm neo thành một `sprite_meta.json`, cắt sát các ảnh trong ô 256 px (biểu tượng, mẫu vật, kiện hàng, hành tinh) thành hình vuông, gỡ tấm nền đất đỏ dưới chân mọi công trình (giữ lại bóng đổ), ghép bệ phóng với tàu, tạo ảnh điểm giao (nửa cỡ) và biểu tượng ứng dụng. Sau đó chạy `godot --headless --path . --import` rồi `tools/gen_buildings.gd`. Không sửa ảnh trong `assets/mars2060/` bằng tay.
- **Dùng ở đâu:** 14 công trình và bệ phóng (cảnh căn cứ, sân thử F9, tám công trình làm cảnh quanh căn cứ); bốn tàu theo loại tàu đang dùng (trên bệ, lúc phóng, lúc hạ cánh); xe tự hành bốn hướng từ hai ảnh và phép lật ngang (xe ở căn cứ và xe robot giao hàng); khoang hồi về và khoang treo dù; ba kiện hàng theo loại hàng (trên xe, trong các thẻ); cả 24 mẫu vật; 16 biểu tượng giao diện; 6 ảnh điểm đến (thẻ Bệ phóng); 8 ô nền (bản đồ `red_base`); biểu tượng ứng dụng.
- **Mẫu vật theo bộ hình:** năm món hư cấu (Kẻ quá giang quỹ đạo, Lá cờ bạc màu, Thỏ ngọc, Hóa thạch vi khuẩn, Sâu cát đỏ) đã đổi thành năm mẫu địa chất của bộ hình (Mảnh thiên thạch vi mô, Đá anorthosit vùng cao, Dăm kết va chạm, Đất sét lòng hồ cổ, Thiên thạch sắt); file lưu cũ tự chuyển khi nạp (`GameData.ITEM_RENAMED`).
- **Chưa có ảnh, vẫn vẽ bằng mã:** nền, đá và bãi đáp của màn giao hàng (bộ hình chỉ có nền đất đỏ); dấu tích, dấu đóng, mũi tên.
- **Tạm dùng thay:** nhóm J trong `docs/asset-prompts.md` (xe tải robot, bãi đáp, bốn điểm giao, đá) chưa được vẽ. Xe robot đang dùng ảnh xe tự hành; điểm giao dùng bốn công trình nền 2 × 2 thu nhỏ; thùng thiết bị trên sàn trạm dùng ảnh kiện lớn.
- **Phần mở rộng (2026-12-08):**
  - *Chuyển động* (12 tấm, mỗi tấm 12 khung, đọc qua `Art.anim_*`): bánh xe quay khi xe chạy (cả ở căn cứ và trên hành tinh), vệt bụi sau bánh xe, luồng phụt động cơ lúc phóng và lúc hãm, vòng bụi lúc cất cánh / hạ cánh, ăng-ten của Trạm thông tin quay, cửa Kho hàng mở khi xe đứng ở cửa, ánh sáng quét qua dãy pin của Nhà máy điện đã khôi phục, đèn báo trên công trình cũ đang đủ điều kiện khôi phục. Ba tấm phủ lên công trình (ăng-ten, dãy pin, cửa kho) được công cụ nhập tự dò chỗ đặt bằng cách so khớp với ảnh công trình; hai tấm sau vẽ ở tỉ lệ khác (1,44 và 1,17) nên tỉ lệ ghi cứng trong `tools/import_art.gd`. Chưa dùng: `dust_storm` (chờ phần bão bụi), `forklift_lift`.
  - *Bảy công trình mới* (nhà kính, trạm khai thác nước, xưởng oxy và nhiên liệu, trạm điện phân hạch, khu ở, xưởng in cấu kiện, nhà ga hành khách): có trong danh mục (sân thử F9, 23 công trình) và làm ảnh **điểm giao** ở màn giao hàng. Mỗi điểm giao có ảnh theo tên của nó (`surface.site_art` trong `data.gd`), thay cho bốn ảnh dùng xoay vòng trước đây.
  - *Bốn phương tiện mới* (chỉ có một hướng nhìn): ba xe đỗ ở vành đất quanh sân, drone khảo sát bay vòng trên sân. Chỉ để cảnh sống động, không có luật chơi.
  - *Tranh màn hình tải* dùng làm màn hình khởi động (`boot_splash`).
  - Bộ này **không có khung giao diện** (nền thẻ, nút, thanh): giao diện vẫn dựng bằng mã theo UI kit ở mục dưới.
- **Kiểm tra:** `godot --headless --path . -s res://tools/art_test.gd`.
- **Bộ hình cũ** (`assets/spaceport/`, `assets/spaceport_original/`, `assets/kenney/space_kit/` và các công cụ `render_buildings.gd`, `clean_sprites.gd`, `split_pad.gd`) không còn được game dùng và đã loại khỏi bản xuất (`exclude_filter`); file vẫn để nguyên trong kho.

## Bản đồ (học theo gói bản đồ của OpenRA / Red Alert 2)
Địa hình, chỗ đặt công trình, vùng giải tỏa và cảnh vật **không nằm trong mã**: `world_view.gd` chỉ biết cách vẽ từng loại ô và từng loại actor, mọi dữ liệu đọc từ gói bản đồ `res://maps/<GameData.MAP_ID>/`. Cấu trúc lấy ý từ OpenRA/RA2 (`map.yaml` + `map.bin` + tileset), viết lại hoàn toàn bằng GDScript, không sao chép mã (OpenRA là GPL-3.0).
- **Bản đồ đang dùng là `red_base`** (bộ ô `tilesets/mars.json`, ảnh ô của bộ hình MARS 2060): cùng khung 50×50 ô và cùng các chỗ đặt công trình với bản đồ khu phố, nhưng nền là đất và đá đỏ, sân căn cứ lát tấm, đường dịch vụ bao quanh; cảnh vật là tám công trình làm cảnh (actor `building`, ảnh lấy từ danh mục công trình) và vài ảnh lẻ trong sân (actor `sprite`: xe nâng, kiện hàng). Dựng lại bằng `tools/gen_map_mars.gd`. Bản đồ khu phố `urban_hq` mô tả dưới đây vẫn dùng được nếu đổi `GameData.MAP_ID`.
- `maps/urban_hq/map.json` — như `map.yaml` của OpenRA: `MapFormat`, `Title`, `Author`, `Tileset`, `MapSize`, `Bounds` (vùng nhìn thấy) và `Actors`. Actor có `Id`, `Type`, `Location` (ô, có thể lẻ), `Owner`, `Facing` (0 = dọc theo x, 256 = dọc theo y như vòng 1024 bước của OpenRA) và các khoá riêng theo kiểu. Kiểu `slot` là chỗ đặt công trình (`Key`, `Size`, `Building` = id trong danh mục công trình); `tree`, `lamp`, `barrier` là prop lấy ảnh từ tileset; `car`, `wreck`, `shed`, `cbuilding` vẽ bằng mã (khối phẳng). `Debris: true` = chỉ hiện ở phần đất chưa giải tỏa.
- `maps/urban_hq/map.bin` — như `map.bin` của OpenRA: tiêu đề (byte định dạng, rộng, cao, offset các lớp) rồi lớp ô (mỗi ô một số mẫu u16 + chỉ số biến thể u8) và lớp vùng (mỗi ô một byte: giai đoạn giải tỏa 0 / 1 / 2, hoặc 255 = ngoài khu đất). Khác OpenRA: xếp theo hàng, chưa có lớp tài nguyên và độ cao.
- `tilesets/urban.json` — như `urban.yaml`: **loại địa hình** (`Road`, `Concrete`, `Grass`, `Slab`: màu nền khi mẫu ô không có ảnh), **mẫu ô** đánh số (mỗi mẫu trỏ tới một loại địa hình và một ảnh ô; mẫu không có ảnh được vẽ phẳng) và **prop** (cây, đèn, rào, tường: ảnh, điểm neo, tỉ lệ). Mô tả hình học ảnh ô (`TileSize`, `TopVertex`, `FaceSize`) để vẽ khớp lưới 96×48.
- `assets/kenney/isometric_city/` — ảnh ô và prop của **Kenney "Isometric City"** (CC0, kèm `License.txt` và `SOURCE.txt`): chỉ chép các ảnh đang dùng. Đường rộng 1 ô (vỉa hè nằm sẵn trong ô đường, đường lõm xuống giữa), nền bê tông, cây khối vuông, đèn đường, tường gạch đỏ quanh vùng giải tỏa. Bộ này không có ô cỏ phẳng nên bãi hoang là hình thoi xanh vẽ bằng mã.
- `scripts/map/`: `MapTileset` (nạp tileset, ảnh ô, prop), `GameMap` (nạp / ghi / kiểm tra gói bản đồ, vùng giải tỏa, chỗ đặt, các đoạn nền gộp theo loại địa hình).
- Sửa bản đồ: chỉnh `tools/gen_map.gd` (dựng 50×50 ô: 3×3 khu phố 16×16, đường 1 ô, khu giữa là căn cứ) rồi chạy `godot --headless --path . -s res://tools/gen_map.gd`; kiểm tra bằng `tools/map_test.gd`. File `.json` / `.bin` không phải tài nguyên Godot nên `export_presets.cfg` phải có `include_filter="maps/*, tilesets/*, assets/mars2060/*.json"` mới được đóng gói (file cuối là điểm neo của bộ hình).

## Bản debug trên GitHub
Mỗi lần push vào `main`, workflow `Debug build (Windows)` chạy smoke test rồi export bản debug Windows và đăng lên Release `debug-latest` (prerelease, ghi đè mỗi lần). Tải `BePhong-windows-debug.zip`, giải nén rồi chạy `BePhong.exe` (kèm `BePhong.console.exe` để xem log).
Chạy tay: tab Actions → Debug build (Windows) → Run workflow.

## Chơi trên trình duyệt / điện thoại
https://dcviet.github.io/bephong-godot-v2/ — bản web (Godot Web, không dùng thread) do cùng workflow đăng lên nhánh `gh-pages`. Lần đầu tải ~38 MB. Lưu ván nằm trong bộ nhớ trình duyệt (IndexedDB), không đồng bộ giữa các thiết bị.
