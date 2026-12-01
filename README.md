# Bệ Phóng (Godot 4.7, GDScript)

Game quản lý bãi phóng tên lửa giao hàng ra không gian. Bản port từ prototype HTML sang Godot.

## Chạy
Mở thư mục này bằng Godot 4.7 (bản chuẩn, không cần C#) rồi bấm F5.
Dòng lệnh: `godot --path . ` — kiểm tra không giao diện: `godot --headless --path . -s res://tools/smoke_test.gd`.

## Cấu trúc
| File | Vai trò |
|---|---|
| `scripts/data.gd` | Dữ liệu tĩnh: tàu, quỹ đạo, công trình, thời tiết (chỉnh cân bằng ở đây) |
| `scripts/game.gd` | Autoload `Game`: trạng thái, luật, lưu/tải. Không có mã giao diện |
| `scripts/launch_view.gd` | Bản đồ đô thị nhìn iso nghiêng toàn màn hình (canvas 2D, kiểu bản đồ thành phố của Red Alert 2): ô và prop Kenney "Isometric City" (CC0) đọc từ gói bản đồ: đường 1 ô có vạch qua đường, nền bê tông, tường gạch quanh vùng giải tỏa, nhà phố khối phẳng, xe, đèn đường, cây; công trình và tên lửa là sprite (`assets/spaceport/`, lấy ảnh/tỉ lệ/mốc đặt từ `BuildingArt` của hệ thống xây dựng); chạm bệ/công trình/ô trống, hoạt ảnh đếm ngược/bay |
| `scripts/ui/*.gd` | Theme dựng bằng mã (bảng màu lấy từ sprite: trắng xanh, navy, xanh dương, cam) và các bảng: header (ngày/đất/thời tiết bên trái, tiền/nợ/uy tín bên phải), hợp đồng, kế hoạch phóng, cột phải; `world_menu.gd` là menu nổi cạnh công trình |
| `scripts/ui/build_sidebar.gd`, `build_cameo.gd`, `build_minimap.gd` | Thanh xây dựng bên phải kiểu Red Alert 2 (xem mục dưới) |
| `scripts/main.gd` | Bố cục: cảnh toàn màn hình; HUD hai góc trên, menu dưới trái, PHÓNG / Qua ngày dưới phải (ngang ở màn dọc); chạm công trình hiện menu nổi, chi tiết mở bảng trượt (phải ở landscape, dưới ở portrait); hệ số UI theo màn hình/devicePixelRatio |
| `tools/smoke_test.gd` | Chạy thử headless |
| `scripts/building/`, `scenes/buildings/`, `data/`, `assets/spaceport/` | Hệ thống xây dựng bằng sprite (xem mục dưới) |
| `tools/building_test.gd`, `tools/gen_buildings.gd` | Test hệ thống xây dựng; công cụ sinh dữ liệu và scene công trình |
| `tools/render_buildings.gd` | Dựng 16 sprite công trình từ mô hình 3D Kenney Space Kit (CC0, `assets/kenney/space_kit/`) + khối nguyên thuỷ, chụp bằng camera trực giao 2:1 (cần cửa sổ, không dùng `--headless`); ghi `assets/spaceport/*.png` và `render_meta.json` (tỉ lệ + mốc đặt chính xác) |
| `scripts/map/`, `maps/`, `tilesets/` | Hệ thống bản đồ theo gói bản đồ của OpenRA/RA2 (xem mục Bản đồ) |
| `tools/gen_map.gd`, `tools/map_test.gd` | Dựng gói bản đồ `maps/urban_hq/` (đóng vai trình soạn bản đồ); test gói bản đồ và tileset |
| `tools/clean_sprites.gd`, `tools/split_pad.gd` | **Không còn dùng** (dành cho bộ sprite tranh vẽ cũ trong `assets/spaceport_original/`); chạy sẽ ghi đè sprite mới, đừng chạy |

## Đất: phá dỡ khu phố cũ, mở rộng khu đất
Game mở đầu trong một khu phố cũ bỏ hoang giữa thành phố, chỉ có một khu đất bê tông 6×6 ô đã rào (Lô I): đủ chỗ cho tháp điều khiển và một bệ phóng. Mỗi lô cải tạo (phá dỡ nhà cũ, dọn đổ nát, đổ bê tông) tốn tiền và vài ngày thi công (bão làm công trường nghỉ):
- Lô II (quảng trường 12×12): $450k, 3 ngày. Mở ô xây công trình, bệ thứ 2–3, nâng cấp lên cấp 2.
- Lô III (toàn bộ khu phố 14×14 ô): $1,1M, 5 ngày, cần uy tín 8 (giấy phép). Mở cấp 3 cho bệ và công trình.
Dữ liệu ở `GameData.LAND`; luật ở `Game.start_reclaim`, `land_block`, `reclaim_blocked`. Hình dạng ba vùng giải tỏa (6×6 → 12×12 → 14×14) và mọi vị trí đều nằm trong gói bản đồ (mục Bản đồ bên dưới), không nằm trong mã. Khi cải tạo, máy ủi làm việc, nền bê tông nở dần ra và khung nhìn tự thu nhỏ để bản đồ to ra. File lưu cũ không có `land` được coi là đã cải tạo hết.

Công trình trong cảnh là sprite, đặt theo nền của chúng: tháp điều khiển 2×2, bệ phóng 3×3 (tối đa 3 bệ), nhà lắp ráp 3×3, xưởng sửa chữa 3×2, trạm thông tin (thời tiết) 2×2, kho nhiên liệu 3×2 (cấp hiện bằng chấm vàng dưới công trình). Chỗ đặt của từng công trình là các actor kiểu `slot` trong bản đồ (`Key`, `Size`, `Building`); `tools/map_test.gd` kiểm tra kích thước nền khớp sprite, không chồng nhau và nằm trong quảng trường. Ba loại tàu dùng chung một sprite tên lửa, khác nhau ở kích thước (`ROCKET_SCALE`).

**Thanh xây dựng kiểu Red Alert 2** (`BuildSidebar`): ở màn ngang đủ rộng (≥ 640 px) nằm cố định bên phải với radar nhỏ (`BuildMinimap`), bộ đếm tiền / nợ / uy tín (chuyển từ thanh trên vào đây), ba tab (Công trình, Bệ phóng, Tàu) và lưới ô cameo (`BuildCameo`) lấy ảnh từ sprite. Bấm ô để xây / nâng cấp / mua ngay tại vị trí cố định của cảnh (gọi `Game.upgrade_facility`, `upgrade_pad`, `build_pad`, `buy_rocket`, `start_reclaim`); ô bị khoá (thiếu đất, tiền, uy tín) hiện lý do khi bấm. Ở màn dọc thanh này là trang "Xây dựng" trong bảng trượt (nút ở hàng dưới), tiền / nợ / uy tín vẫn ở thanh trên. Chưa có: đặt công trình tự do lên lưới (vị trí hiện cố định trong `launch_view.gd`), hàng đợi xây có thanh tiến độ, hệ thống điện, bán kính xây.

**Chế độ debug** (bản chạy từ editor và bản export-debug): tiền luôn được nạp lại $99M, bỏ chặn đất và uy tín khi xây / nâng cấp / mua tàu, cải tạo đất xong ngay. Công tắc ở cột phải (chỉ hiện ở bản debug); `tools/smoke_test.gd` tắt chế độ này để kiểm tra các luật thường.

Luồng: giao diện gọi hàm hành động của `Game` → `Game` đổi `s` và phát `changed` → `main.gd` dựng lại các bảng.
Kết quả chuyến phóng được quyết định lúc bấm Phóng nhưng chỉ áp vào trạng thái khi hoạt ảnh xong (`finish_launch`).

File lưu: `user://bephong.save` (nút "Chơi lại từ đầu" ở cột phải xóa ván hiện tại).

## Hệ thống xây dựng bằng sprite (module độc lập)
Chưa nối vào game chính. Thử bằng phím **F9** ở màn chính (hoặc mở `scenes/building_sandbox.tscn`): bảng chọn 16 công trình, đặt lên lưới iso 16×16, chọn, xoay (R), nâng cấp (U), phá bỏ (Del), tua nhanh.

Mỗi công trình là một scene riêng trong `scenes/buildings/<id>.tscn`, kế thừa `building_base.tscn`:
```
Building  (BuildingBase)   logic: ô, hướng, cấp, vòng đời xây/nâng cấp, chọn — KHÔNG đụng sprite
├─ Ground (BuildingOverlay)  hình thoi nền: xanh/đỏ khi đặt, nét đứt khi xây, viền sáng khi chọn
├─ Visual (BuildingVisual)   Sprite2D: ảnh, lật theo hướng, hiện dần khi xây, chọn theo điểm ảnh
└─ Hud    (BuildingOverlay)  thanh tiến độ và chấm cấp
```
- **Gameplay tách khỏi hình ảnh:** `BuildingDef` (`data/buildings/*.tres`: nền, chi phí, thời gian, cấp, chỉ số) và `BuildingArt` (`data/building_art/*.tres`: ảnh, tỉ lệ, mốc đặt `anchor`). `BuildingBase` chỉ phát tín hiệu; Visual/Overlay tự nghe và vẽ. Đổi ảnh chỉ cần đổi một file `.tres` hoặc ảnh PNG.
- **Vị trí iso nhất quán:** `IsoGrid` dùng đúng phép chiếu 2:1 của `launch_view.gd` (ô 96×48). Gốc node công trình luôn là TÂM hình thoi nền; sprite đặt theo `art.anchor`; chiều sâu theo `z_index = gx + gy` của đỉnh nền gần camera.
- **Đặt trên lưới:** `BuildGrid` giữ ô bị chặn / bị chiếm và vùng được phép xây (`set_buildable`, để sau này khớp vùng đất đã dọn). `BuildController` làm ghost bám chuột, kiểm tra chỗ, đặt, chọn, xoay, nâng cấp, phá bỏ, `serialize()` / `restore()`. Tiền nằm ngoài: gán `payment` / `refund` (Callable).
- **Xoay:** nền đổi chỗ x–y ở hướng lẻ. Mỗi sprite chỉ có một góc nhìn nên hướng lẻ lật ngang ảnh; khi có ảnh riêng cho 4 hướng, điền `BuildingArt.rotation_textures`.
- **Thêm công trình:** bỏ PNG vào `assets/spaceport/`, thêm một dòng vào `ROWS` trong `tools/gen_buildings.gd`, chạy `godot --headless --path . -s res://tools/gen_buildings.gd`. Giá, thời gian trong bảng là số mẫu (trừ các khoá `game_link` khớp bảng giá của game).
- **Sprite:** dựng bằng `tools/render_buildings.gd` (godot --path . -s res://tools/render_buildings.gd, cần cửa sổ): mỗi công trình là một công thức ghép mô hình Kenney Space Kit và khối trụ / hộp / vòm trong file đó (1 ô = 10 đơn vị), chụp theo đúng phép chiếu 2:1 của lưới nên hình thoi nền khớp tuyệt đối; tỉ lệ vẽ 0,5. Bệ phóng xuất ba ảnh cùng khung (`launch_pad`, `launch_pad_empty`, `launch_pad_rocket`) và điểm `pivot` chân tên lửa (đã ghi vào `ROCKET_PIVOT` ở `launch_view.gd`). Sau khi dựng lại, chạy `tools/gen_buildings.gd` để cập nhật `data/building_art`. Mô hình: Kenney (CC0, https://opengameart.org/content/space-kit).
- Test: `godot --headless --path . -s res://tools/building_test.gd`.

## Bản đồ (học theo gói bản đồ của OpenRA / Red Alert 2, ảnh ô Kenney)
Địa hình, chỗ đặt công trình, vùng giải tỏa và cảnh vật **không nằm trong mã**: `launch_view.gd` chỉ biết cách vẽ từng loại ô và từng loại actor, mọi dữ liệu đọc từ gói bản đồ `res://maps/<GameData.MAP_ID>/`. Cấu trúc lấy ý từ OpenRA/RA2 (`map.yaml` + `map.bin` + tileset), viết lại hoàn toàn bằng GDScript, không sao chép mã (OpenRA là GPL-3.0).
- `maps/urban_hq/map.json` — như `map.yaml` của OpenRA: `MapFormat`, `Title`, `Author`, `Tileset`, `MapSize`, `Bounds` (vùng nhìn thấy, cũng là vùng cắt của radar) và `Actors`. Actor có `Id`, `Type`, `Location` (ô, có thể lẻ), `Owner`, `Facing` (0 = dọc theo x, 256 = dọc theo y như vòng 1024 bước của OpenRA) và các khoá riêng theo kiểu. Kiểu `slot` là chỗ đặt công trình (`Key`, `Size`, `Building` = id trong danh mục công trình); `tree`, `lamp`, `barrier` là prop lấy ảnh từ tileset; `car`, `wreck`, `shed`, `cbuilding` vẽ bằng mã (khối phẳng). `Debris: true` = chỉ hiện ở phần đất chưa giải tỏa.
- `maps/urban_hq/map.bin` — như `map.bin` của OpenRA: tiêu đề (byte định dạng, rộng, cao, offset các lớp) rồi lớp ô (mỗi ô một số mẫu u16 + chỉ số biến thể u8) và lớp vùng (mỗi ô một byte: giai đoạn giải tỏa 0 / 1 / 2, hoặc 255 = ngoài khu đất). Khác OpenRA: xếp theo hàng, chưa có lớp tài nguyên và độ cao.
- `tilesets/urban.json` — như `urban.yaml`: **loại địa hình** (`Road`, `Concrete`, `Grass`, `Slab`: màu cho radar), **mẫu ô** đánh số (mỗi mẫu trỏ tới một loại địa hình và một ảnh ô; mẫu không có ảnh được vẽ phẳng) và **prop** (cây, đèn, rào, tường: ảnh, điểm neo, tỉ lệ). Mô tả hình học ảnh ô (`TileSize`, `TopVertex`, `FaceSize`) để vẽ khớp lưới 96×48.
- `assets/kenney/isometric_city/` — ảnh ô và prop của **Kenney "Isometric City"** (CC0, kèm `License.txt` và `SOURCE.txt`): chỉ chép các ảnh đang dùng. Đường rộng 1 ô (vỉa hè nằm sẵn trong ô đường, đường lõm xuống giữa), nền bê tông, cây khối vuông, đèn đường, tường gạch đỏ quanh vùng giải tỏa. Bộ này không có ô cỏ phẳng nên bãi hoang là hình thoi xanh vẽ bằng mã.
- `scripts/map/`: `MapTileset` (nạp tileset, ảnh ô, prop), `GameMap` (nạp / ghi / kiểm tra gói bản đồ, vùng giải tỏa, chỗ đặt, các đoạn nền gộp theo loại địa hình cho radar).
- Sửa bản đồ: chỉnh `tools/gen_map.gd` (dựng 50×50 ô: 3×3 khu phố 16×16, đường 1 ô, khu giữa là căn cứ) rồi chạy `godot --headless --path . -s res://tools/gen_map.gd`; kiểm tra bằng `tools/map_test.gd`. File `.json` / `.bin` không phải tài nguyên Godot nên `export_presets.cfg` phải có `include_filter="maps/*, tilesets/*"` mới được đóng gói.

## Bản debug trên GitHub
Mỗi lần push vào `main`, workflow `Debug build (Windows)` chạy smoke test rồi export bản debug Windows và đăng lên Release `debug-latest` (prerelease, ghi đè mỗi lần). Tải `BePhong-windows-debug.zip`, giải nén rồi chạy `BePhong.exe` (kèm `BePhong.console.exe` để xem log).
Chạy tay: tab Actions → Debug build (Windows) → Run workflow.

## Chơi trên trình duyệt / điện thoại
https://dcviet.github.io/bephong-godot/ — bản web (Godot Web, không dùng thread) do cùng workflow đăng lên nhánh `gh-pages`. Lần đầu tải ~38 MB. Lưu ván nằm trong bộ nhớ trình duyệt (IndexedDB), không đồng bộ giữa các thiết bị.
