# Bệ Phóng (Godot 4.7, GDScript)

Lái một chiếc xe tự hành trong căn cứ, phóng tên lửa bằng tay, nhặt khoang hàng rơi về và sưu tầm các khám phá từ không gian.
Vòng chơi và giao diện học theo game câu cá "Creatures of the Deep" (chỉ học cách tổ chức, không dùng mã hay hình của game đó).

## Chạy
Mở thư mục này bằng Godot 4.7 (bản chuẩn, không cần C#) rồi bấm F5.
Dòng lệnh: `godot --path . ` — kiểm tra không giao diện: `godot --headless --path . -s res://tools/smoke_test.gd`.

## Cách chơi
1. **Lái xe:** chạm vào mặt đất, xe tự tìm đường tới đó; camera bám theo xe. Chạm vào một công trình thì xe chạy tới cửa của nó.
2. **Phóng:** tới Bệ phóng, chọn điểm đến, bấm PHÓNG. Giữ chuột / ngón tay (hoặc phím cách) để tăng lực đẩy, thả để giảm; giữ điểm trắng trong vùng xanh đang trôi. Ở trong vùng xanh thì tên lửa lên dần; lệch ra ngoài thì thân vỏ hao dần, hết là mất tín hiệu.
3. **Nhặt:** tới nơi thì một khoang hàng thả dù xuống căn cứ. Lái xe tới, khoang mở ra một **khám phá** (có độ hiếm, khối lượng, giá trị) và ghi vào bộ sưu tập.
4. **Bán:** thùng xe chỉ chở được vài món. Mang về Kho hàng bán lấy xu.
5. **Nâng cấp:** ở Xưởng, dùng xu nâng Động cơ, Thân vỏ, Dẫn đường, Thùng xe.
6. **Lên cấp:** mỗi khám phá cho kinh nghiệm; lên cấp mở điểm đến xa hơn (Rìa khí quyển → Quỹ đạo thấp → Địa tĩnh → Mặt Trăng → Sao Hỏa), mỗi nơi có 8 khám phá riêng.
7. **Nhiệm vụ:** ở Đài chỉ huy, xong thì nhận ngọc. Ngọc mua chip dẫn đường (lần phóng tới chắc chắn gặp hạng Hiếm trở lên).

Giao diện gần như trống: góc trái trên là ảnh đại diện, cấp, thanh kinh nghiệm và nút nhiệm vụ; góc phải trên là ô ngọc và ô xu; góc phải dưới là hai nút tròn (thùng xe, điện thoại); giữa dưới là nút hành động, chỉ hiện khi xe đứng cạnh một trạm. Mọi bảng chi tiết là thẻ nổi giữa màn hình.

## Cấu trúc
| File | Vai trò |
|---|---|
| `scripts/data.gd` | Dữ liệu tĩnh: 5 điểm đến, 40 khám phá, độ hiếm, nâng cấp (chỉnh cân bằng ở đây) |
| `scripts/game.gd` | Autoload `Game`: trạng thái, luật (phóng, nhặt, bán, nâng cấp, kinh nghiệm, nhiệm vụ), lưu/tải. Không có mã giao diện |
| `scripts/world_view.gd` | Cảnh chính toàn màn hình (canvas 2D): bản đồ iso, xe tự hành và tìm đường (AStarGrid2D), khoang hàng, lần phóng và trò giữ lực đẩy. Chỉ phát tín hiệu, không đổi trạng thái |
| `scripts/main.gd` | HUD tối giản, thẻ nổi, thông báo; nối tín hiệu giữa cảnh và `Game` |
| `scripts/ui/ui_kit.gd`, `icons.gd`, `icon_view.gd`, `round_button.gd` | Theme dựng bằng mã (ô kính mờ, nút dày, thẻ màu kem), biểu tượng và hình khám phá vẽ bằng mã, nút tròn |
| `scripts/ui/panels.gd`, `catch_card.gd` | Nội dung các thẻ (Bệ phóng, Kho hàng, Xưởng, Nhiệm vụ, Bộ sưu tập, Điện thoại) và thẻ khám phá |
| `tools/smoke_test.gd` | Chạy thử headless: lái xe, phóng thật (tự giữ lực đẩy), nhặt, bán, luật |
| `scripts/building/`, `scenes/buildings/`, `data/`, `assets/spaceport/` | Hệ thống xây dựng bằng sprite (xem mục dưới) |
| `tools/building_test.gd`, `tools/gen_buildings.gd` | Test hệ thống xây dựng; công cụ sinh dữ liệu và scene công trình |
| `tools/render_buildings.gd` | Dựng 16 sprite công trình từ mô hình 3D Kenney Space Kit (CC0, `assets/kenney/space_kit/`) + khối nguyên thuỷ, chụp bằng camera trực giao 2:1 (cần cửa sổ, không dùng `--headless`); ghi `assets/spaceport/*.png` và `render_meta.json` (tỉ lệ + mốc đặt chính xác) |
| `scripts/map/`, `maps/`, `tilesets/` | Hệ thống bản đồ theo gói bản đồ của OpenRA/RA2 (xem mục Bản đồ) |
| `tools/gen_map.gd`, `tools/map_test.gd` | Dựng gói bản đồ `maps/urban_hq/` (đóng vai trình soạn bản đồ); test gói bản đồ và tileset |
| `tools/clean_sprites.gd`, `tools/split_pad.gd` | **Không còn dùng** (dành cho bộ sprite tranh vẽ cũ trong `assets/spaceport_original/`); chạy sẽ ghi đè sprite mới, đừng chạy |

Các trạm trong căn cứ lấy chỗ đặt từ bản đồ (`WorldView.STATIONS`): Bệ phóng = `pad1`, Đài chỉ huy = `ctrl`, Xưởng = `shop`, Kho hàng = `asm`; `wx` và `fuel` chỉ làm cảnh. Cả khu đất 14×14 ô đã đổ bê tông từ đầu (không còn cải tạo đất theo lô).

Luồng: giao diện gọi hàm hành động của `Game` → `Game` đổi `s` và phát `changed` → `main.gd` cập nhật HUD và thẻ đang mở.
Độ hiếm và món mang về được chọn lúc bấm Phóng (`start_launch`); thành hay bại do người chơi giữ lực đẩy (`WorldView`), xong mới gọi `finish_launch`.
Độ khó của trò giữ lực đẩy ở `Game.launch_params`: điểm đến xa và khám phá hiếm thì vùng xanh hẹp hơn, trôi nhanh hơn; nâng cấp làm dễ lại.

**Chế độ thử** (chỉ có trong bản debug, mặc định tắt): bật trong Điện thoại để xu, ngọc không cạn và mở mọi điểm đến. Phím **F8** bật / tắt tự giữ lực đẩy.

File lưu: `user://bephong_v2.save` (ván của bản quản lý theo ngày trước đây không dùng lại được; "Chơi ván mới" trong Điện thoại xoá ván hiện tại).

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
- **Thêm công trình:** bỏ PNG vào `assets/spaceport/`, thêm một dòng vào `ROWS` trong `tools/gen_buildings.gd`, chạy `godot --headless --path . -s res://tools/gen_buildings.gd`. Giá, thời gian trong bảng là số mẫu (trừ các khoá `game_link` khớp bảng giá của game).
- **Sprite:** dựng bằng `tools/render_buildings.gd` (godot --path . -s res://tools/render_buildings.gd, cần cửa sổ): mỗi công trình là một công thức ghép mô hình Kenney Space Kit và khối trụ / hộp / vòm trong file đó (1 ô = 10 đơn vị), chụp theo đúng phép chiếu 2:1 của lưới nên hình thoi nền khớp tuyệt đối; tỉ lệ vẽ 0,5. Bệ phóng xuất ba ảnh cùng khung (`launch_pad`, `launch_pad_empty`, `launch_pad_rocket`) và điểm `pivot` chân tên lửa (đã ghi vào `ROCKET_PIVOT` ở `world_view.gd`). Sau khi dựng lại, chạy `tools/gen_buildings.gd` để cập nhật `data/building_art`. Mô hình: Kenney (CC0, https://opengameart.org/content/space-kit).
- Test: `godot --headless --path . -s res://tools/building_test.gd`.

## Bản đồ (học theo gói bản đồ của OpenRA / Red Alert 2, ảnh ô Kenney)
Địa hình, chỗ đặt công trình, vùng giải tỏa và cảnh vật **không nằm trong mã**: `world_view.gd` chỉ biết cách vẽ từng loại ô và từng loại actor, mọi dữ liệu đọc từ gói bản đồ `res://maps/<GameData.MAP_ID>/`. Cấu trúc lấy ý từ OpenRA/RA2 (`map.yaml` + `map.bin` + tileset), viết lại hoàn toàn bằng GDScript, không sao chép mã (OpenRA là GPL-3.0).
- `maps/urban_hq/map.json` — như `map.yaml` của OpenRA: `MapFormat`, `Title`, `Author`, `Tileset`, `MapSize`, `Bounds` (vùng nhìn thấy) và `Actors`. Actor có `Id`, `Type`, `Location` (ô, có thể lẻ), `Owner`, `Facing` (0 = dọc theo x, 256 = dọc theo y như vòng 1024 bước của OpenRA) và các khoá riêng theo kiểu. Kiểu `slot` là chỗ đặt công trình (`Key`, `Size`, `Building` = id trong danh mục công trình); `tree`, `lamp`, `barrier` là prop lấy ảnh từ tileset; `car`, `wreck`, `shed`, `cbuilding` vẽ bằng mã (khối phẳng). `Debris: true` = chỉ hiện ở phần đất chưa giải tỏa.
- `maps/urban_hq/map.bin` — như `map.bin` của OpenRA: tiêu đề (byte định dạng, rộng, cao, offset các lớp) rồi lớp ô (mỗi ô một số mẫu u16 + chỉ số biến thể u8) và lớp vùng (mỗi ô một byte: giai đoạn giải tỏa 0 / 1 / 2, hoặc 255 = ngoài khu đất). Khác OpenRA: xếp theo hàng, chưa có lớp tài nguyên và độ cao.
- `tilesets/urban.json` — như `urban.yaml`: **loại địa hình** (`Road`, `Concrete`, `Grass`, `Slab`: màu nền khi mẫu ô không có ảnh), **mẫu ô** đánh số (mỗi mẫu trỏ tới một loại địa hình và một ảnh ô; mẫu không có ảnh được vẽ phẳng) và **prop** (cây, đèn, rào, tường: ảnh, điểm neo, tỉ lệ). Mô tả hình học ảnh ô (`TileSize`, `TopVertex`, `FaceSize`) để vẽ khớp lưới 96×48.
- `assets/kenney/isometric_city/` — ảnh ô và prop của **Kenney "Isometric City"** (CC0, kèm `License.txt` và `SOURCE.txt`): chỉ chép các ảnh đang dùng. Đường rộng 1 ô (vỉa hè nằm sẵn trong ô đường, đường lõm xuống giữa), nền bê tông, cây khối vuông, đèn đường, tường gạch đỏ quanh vùng giải tỏa. Bộ này không có ô cỏ phẳng nên bãi hoang là hình thoi xanh vẽ bằng mã.
- `scripts/map/`: `MapTileset` (nạp tileset, ảnh ô, prop), `GameMap` (nạp / ghi / kiểm tra gói bản đồ, vùng giải tỏa, chỗ đặt, các đoạn nền gộp theo loại địa hình).
- Sửa bản đồ: chỉnh `tools/gen_map.gd` (dựng 50×50 ô: 3×3 khu phố 16×16, đường 1 ô, khu giữa là căn cứ) rồi chạy `godot --headless --path . -s res://tools/gen_map.gd`; kiểm tra bằng `tools/map_test.gd`. File `.json` / `.bin` không phải tài nguyên Godot nên `export_presets.cfg` phải có `include_filter="maps/*, tilesets/*"` mới được đóng gói.

## Bản debug trên GitHub
Mỗi lần push vào `main`, workflow `Debug build (Windows)` chạy smoke test rồi export bản debug Windows và đăng lên Release `debug-latest` (prerelease, ghi đè mỗi lần). Tải `BePhong-windows-debug.zip`, giải nén rồi chạy `BePhong.exe` (kèm `BePhong.console.exe` để xem log).
Chạy tay: tab Actions → Debug build (Windows) → Run workflow.

## Chơi trên trình duyệt / điện thoại
https://dcviet.github.io/bephong-godot-v2/ — bản web (Godot Web, không dùng thread) do cùng workflow đăng lên nhánh `gh-pages`. Lần đầu tải ~38 MB. Lưu ván nằm trong bộ nhớ trình duyệt (IndexedDB), không đồng bộ giữa các thiết bị.
