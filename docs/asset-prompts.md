# Bộ prompt tạo lại asset cho Bệ Phóng (dùng với ChatGPT tạo ảnh)

Viết ngày 2026-12-06. Prompt để bằng tiếng Anh vì mô hình tạo ảnh bám chỉ dẫn tiếng Anh chắc hơn; phần giải thích bằng tiếng Việt.

> **Tình trạng (2026-12-06):** đã có bộ hình "Bệ Phóng · MARS 2060" cho các nhóm A–I và đã đưa vào game bằng `tools/import_art.gd` (xem README, mục "Bộ hình MARS 2060"). Bộ hình đi theo hướng vật liệu thật trên nền đất đỏ, khác bảng màu trong prompt gốc dưới đây; nếu vẽ thêm thì đính kèm `style_master_pbr.png` của bộ đó làm mẫu thay cho bảng phong cách.
> Nhóm E: bộ hình thay năm món hư cấu (Kẻ quá giang quỹ đạo, Lá cờ bạc màu, Thỏ ngọc, Hóa thạch vi khuẩn, Sâu cát đỏ) bằng năm mẫu địa chất, và game đã đổi theo; các dòng prompt nhóm E dưới đây còn ghi tên cũ.
> Ngày 2026-12-08 có thêm phần mở rộng (7 công trình, 4 phương tiện, 12 tấm chuyển động, tranh màn hình tải), đã đưa vào game. Phần mở rộng không có khung giao diện.
> Còn thiếu: **nhóm J** (xe tải robot, bãi đáp, điểm giao, đá) chưa vẽ, game đang tạm dùng ảnh khác thay; **ô nền** chỉ có đất đỏ, chưa có nền cho Mặt Trăng và các điểm đến khác.

## Cách dùng

1. Mở **một cuộc trò chuyện mới** trong ChatGPT, dán nguyên [Prompt gốc](#1-prompt-gốc-dán-một-lần). Nó sẽ tạo một **bảng phong cách** trước.
2. Xem bảng phong cách. Chưa ưng thì sửa ngay ở bước này (màu, độ bo, mức chi tiết), vì mọi ảnh sau đều bám theo nó. Ưng rồi thì lưu ảnh đó lại.
3. Gửi lần lượt từng dòng ở [mục 2](#2-danh-sách-asset), **mỗi tin nhắn một asset**. Làm hết trong cùng cuộc trò chuyện để giữ phong cách.
4. Thấy phong cách bắt đầu lệch (thường sau 10–15 ảnh) thì đính kèm lại ảnh bảng phong cách và gửi câu ở [mục 3](#3-câu-sửa-lỗi-hay-dùng).
5. Lưu ảnh đúng tên file ghi ở mỗi dòng, bỏ hết vào một thư mục (ví dụ `assets/gpt_raw/`). Xem [mục 5](#5-sau-khi-có-ảnh) về bước đưa vào game.

Thứ tự nên làm: nhóm A (đang hiện trong game) → C → D → E → F. Nhóm B, G, H, I để sau hoặc bỏ.

## 1. Prompt gốc (dán một lần)

```text
You are the art director and sole illustrator for "Bệ Phóng", a cozy mobile management game about running a small spaceport inside a city. I will ask for game assets one at a time. Every asset must look like it came from the same hand-made asset pack. Follow these rules for every image in this conversation, even when I do not repeat them.

STYLE
- Clean low-poly 3D render look, like a polished Kenney asset pack: simple chunky geometric shapes, slightly toy-like proportions, flat colour per face.
- No outlines. No textures, no noise, no grunge, no gradients except the natural difference in brightness between faces.
- No text, letters, numbers, logos or flags with writing anywhere.
- Friendly and bright, not gritty and not photorealistic.

PALETTE (use these, plus lighter and darker shades of them)
- White panels #F2F4F7, light grey metal #9DADBA, dark grey #4A5560
- Orange-red accent #E26645 (roofs, rocket noses, stripes, trims)
- Blue #2F6FC0 and navy #23407A (secondary accents, domes, bands)
- Yellow #F2B632 (small warning details only), glass #5A7FA8, concrete #C9C3AE
- Foliage green #8DB23F only when I ask for plants.

CAMERA (isometric sprites: buildings, vehicles, world objects)
- Orthographic, no perspective at all. Classic 2:1 isometric game projection: the camera looks down at 30 degrees and is rotated 45 degrees, so every ground-plane edge runs at exactly 2 pixels across for 1 pixel down.
- The object's front corner points to the bottom of the image. Visible faces: top, front-left, front-right.
- Ground axes: "X" runs down and to the right, "Y" runs down and to the left. When I give a footprint "3 x 2", it is 3 tiles along X and 2 tiles along Y, so the longer edges run diagonally down to the right.

LIGHT
- One soft sun from the upper left. Top faces are brightest, front-left faces are mid-tone, front-right faces are darkest.
- No cast shadows on the ground, no drop shadow, no ambient occlusion smudge under the object. The game draws its own shadows.

BASE PLATE (buildings only)
- Every building stands on a thin flat base plate that covers exactly its footprint, drawn as a 2:1 diamond or parallelogram. The plate is made of square white metal tiles with a thin orange-red rim around each tile, one tile per grid cell (a 3 x 2 footprint shows a 3 by 2 grid of tiles).
- The left, right and bottom corners of the base plate must be fully visible and not covered by anything. Nothing may overhang beyond the base plate.

OUTPUT
- Exactly one asset per image unless I ask for a grid sheet.
- Fully transparent background (real alpha, not a checkerboard, not white, not a gradient).
- The whole asset is inside the frame with about 8 percent empty margin on every side. Never crop it.
- Centred horizontally.
- Square 1024 x 1024 unless I say "tall" (then 1024 x 1536).

ICON STYLE (when I say "icon")
- Same shapes, palette and flat shading, but drawn as a simple front three-quarter view object, not on a base plate, not strictly isometric. Bold, readable at 64 pixels.

FIRST TASK
Before any asset, make one STYLE SHEET image on a plain light grey background so we can agree on the look. It shows, in the isometric camera above: a small 2 x 2 building on its tiled base plate, a small rocket standing upright, a little six-wheeled rover, one cargo crate, and a row of colour swatches for the palette. After I approve it, treat that sheet as the reference for everything that follows.
```

## 2. Danh sách asset

Mỗi dòng là một tin nhắn. Phần trong ngoặc vuông ở đầu là tên file để lưu, không cần gửi.

### A. Công trình đang dùng trong game

| Công trình | Nền (X x Y) | Vai trò trong game |
|---|---|---|
| Bệ phóng | 3 x 3 | Chất hàng, phóng |
| Đài chỉ huy | 2 x 2 | Bảng đơn, nhiệm vụ |
| Xưởng | 3 x 2 | Nâng cấp, mua tàu |
| Kho hàng | 3 x 3 | Kiện hàng chờ |
| Trạm thông tin | 2 x 2 | Làm cảnh; giai đoạn 3 thành Nhà ga hành khách |
| Kho nhiên liệu | 3 x 2 | Làm cảnh |

```text
[launch_pad_empty.png] Tall image. Isometric building, footprint 3 x 3. A launch pad WITHOUT a rocket: a steel lattice launch tower with an orange-red cap standing at the back corner of the plate, a short swing arm reaching toward the centre, a round blast-marked launch mount in the centre of the plate, a small control console and two fuel barrels near the front edge. The centre of the plate must be empty so a rocket can be drawn there later.
```

```text
[control_tower.png] Tall image. Isometric building, footprint 2 x 2. A spaceport control tower: a slim white shaft on a small blocky base, topped by a wide octagonal control room with a continuous band of blue glass windows, an orange-red roof and one small radar dish on top.
```

```text
[workshop.png] Isometric building, footprint 3 x 2. A rocket repair workshop: a low wide shed with a curved orange-red roof, one large open roller door on the front-left face showing a dark interior, a small crane arm on the roof, and a rocket engine nozzle on a stand beside the door.
```

```text
[hangar.png] Isometric building, footprint 3 x 3. A cargo warehouse hangar: two parallel barrel-vault roofs in orange-red with white ribs, white end walls, one wide loading door on the front-left face, and a few stacked crates on the plate by the door.
```

```text
[communications_center.png] Isometric building, footprint 2 x 2. A communications station: a compact blue and white block building with a large white satellite dish on the roof pointing up and to the right, and a thin antenna mast with an orange-red tip beside it.
```

```text
[fuel_depot.png] Isometric building, footprint 3 x 2. A fuel depot: two large white cylindrical fuel tanks with orange-red domed caps, joined by grey pipes with one big red valve wheel, and a small blue pump house at the front corner.
```

### B. Công trình trong danh mục (hiện chỉ có ở sân thử F9)

```text
[research_lab.png] Isometric building, footprint 3 x 3. A research lab: a white rectangular block with a glass dome on one half of the roof, blue window bands, and a small telescope on the other half.
```

```text
[cargo_hub.png] Isometric building, footprint 3 x 2. A cargo sorting hub: a long low white building with an orange-red flat roof, three loading bays on the front-left face, and a short conveyor belt carrying two crates out of the first bay.
```

```text
[power_plant.png] Isometric building, footprint 3 x 3. A small power plant: a blocky grey reactor hall with a blue roof, two short white cooling stacks, and a rack of three solar panels on the plate at the front corner.
```

```text
[operations_center.png] Isometric building, footprint 3 x 2. An operations office: a two-storey white office block with long blue glass window bands, an orange-red roof edge, and a cluster of small antennas on the roof.
```

```text
[storage_hangar.png] Isometric building, footprint 3 x 3. A storage hangar: one large barrel-vault roof in light grey with orange-red end caps, a closed white sliding door on the front-left face, and pallets of boxes on the plate.
```

```text
[defense_turret.png] Isometric building, footprint 2 x 2. A friendly-looking defence tower: a short octagonal white base, a rotating navy turret head with one stubby barrel and a small radar panel, orange-red trim.
```

```text
[space_shuttle.png] Isometric object on a base plate, footprint 3 x 2. A small winged space shuttle parked on its landing gear, nose pointing down and to the right: white body, dark heat-shield belly, orange-red nose and wing tips, blue cockpit window.
```

```text
[communications_satellite.png] Isometric object on a base plate, footprint 2 x 2. A display model of a satellite on a short stand: a gold-foil box body, two blue solar panel wings, one small dish.
```

### C. Xe và vật thể trên bản đồ

Không có tấm nền. Game tự lật ngang ảnh để có hướng còn lại.

```text
[rover_se.png] Isometric vehicle, no base plate. A small six-wheeled utility rover seen driving toward the lower right: orange-red chassis, a flat open cargo bed at the back, a small blue cab block at the front, chunky dark grey wheels, one thin antenna.
```

```text
[rover_ne.png] Isometric vehicle, no base plate. The same rover as before, identical design and size, now seen driving toward the upper right, so we look at its back and right side.
```

```text
[forklift.png] Isometric vehicle, no base plate. A tiny yellow forklift with dark grey wheels and a raised fork carrying one brown crate, facing the lower right.
```

```text
[capsule.png] Isometric object, no base plate. A small cone-shaped return capsule resting on the ground: off-white body, orange-red heat shield ring at the bottom, one round dark window.
```

```text
[capsule_chute.png] Tall image. The same return capsule hanging under one open round parachute with alternating orange-red and white panels, four thin white lines from canopy to capsule.
```

```text
[crates.png] Grid sheet: three cargo crates in one row with wide gaps, isometric, no base plate, all the same size except the last. Left: a plain brown wooden crate with a lighter lid band. Middle: a green insulated cooler crate with a white lid. Right: a blue metal container that is twice as long as the others.
```

### D. Tên lửa

Bốn tàu vẽ đứng thẳng, chân đế ngang, không có bệ. Game đặt chúng lên bệ phóng và cho bay lên.

```text
[ship_se.png] Tall image. A rocket standing upright, no base plate, no launch tower, no flame. The smallest rocket in the fleet: a single slim white stage with an orange-red nose cone, one blue band, three small fins. Seen with the same isometric camera, so the round body shows a slightly darker right side.
```

```text
[ship_cat.png] Tall image. A rocket standing upright, same rules as before. A medium rocket: one white core stage, noticeably wider and taller than the first rocket, orange-red nose cone, two blue bands, four fins, one round window.
```

```text
[ship_ung.png] Tall image. A rocket standing upright, same rules as before. A large rocket: a thick white core stage with two white side boosters with orange-red tips, orange-red nose cone, blue bands, grey engine bells visible at the bottom.
```

```text
[ship_bang.png] Tall image. A rocket standing upright, same rules as before. The biggest rocket: a very thick two-part white core with a wide cargo fairing, four side boosters, navy and orange-red bands, clearly the heavyweight of the fleet.
```

### E. Mẫu vật (bộ sưu tập)

Ba tấm, mỗi tấm 8 món xếp lưới 4 cột x 2 hàng, thứ tự từ trái sang phải, trên xuống dưới. Mình cắt lưới sau.

```text
[items_leo.png] Grid sheet of 8 icons, 4 columns by 2 rows, equal cells, wide gaps, nothing touching a cell edge. Space junk and finds from low Earth orbit, in this order: a steel bolt; a broken piece of blue solar panel; a few flakes of white paint; a white astronaut glove; a tiny yellow cube satellite; an orange tool bag; an old gold-coloured 1960s satellite with long antennas; a cute green one-eyed alien hitchhiker blob with three small tentacles.
```

```text
[items_moon.png] Grid sheet of 8 icons, 4 columns by 2 rows, equal cells, wide gaps. Finds from the Moon, in this order: a grey basalt rock; a glass jar of pale grey dust; a shard of orange volcanic glass; a pale blue chunk of ice; a small yellow gas canister; a faded white flag on a short pole stuck in a grey rock; an old boxy lunar rover with wire wheels; a small white rabbit with pale green ears.
```

```text
[items_mars.png] Grid sheet of 8 icons, 4 columns by 2 rows, equal cells, wide gaps. Finds from Mars, in this order: a glass jar of red soil; a layered red-brown sedimentary rock; a handful of small dark grey round pebbles; a white block of dry ice with a little vapour; a cluster of pale pink salt crystals; a tan rock with a spiral fossil pattern; a dusty white three-legged lander; a friendly orange-red segmented sand worm.
```

### F. Biểu tượng giao diện

```text
[ui_icons.png] Grid sheet of 16 icons, 4 columns by 4 rows, equal cells, wide gaps. In this order: a gold coin; a pink faceted gem; a white cargo box; a smartphone; a small rocket pointing up; a wrench; a triangular flag on a pole; an open book; a padlock; a five-pointed star; an orange flame; a blue shield; a green computer chip; an astronaut helmet with a dark visor; a return capsule; a calendar page with a sun on it.
```

### G. Tranh hành tinh (chưa dùng trong game, cần thêm mã mới hiện được)

```text
[planets.png] Grid sheet of 6 round icons, 3 columns by 2 rows, equal cells, wide gaps. Six destinations drawn as simple stylised globes in the same flat low-poly look, in this order: a small ring-shaped space station above a slice of blue Earth; the grey cratered Moon; red Mars with one white polar cap; pale yellow Venus wrapped in cloud bands with a tiny floating platform; white-blue cracked Europa in front of a slice of striped orange Jupiter; small dark grey cratered Mercury with a bright orange glow on one side.
```

### H. Ô địa hình (không khuyến nghị)

Ô địa hình phải khớp nhau tới từng pixel ở mép (ảnh 132 x 101 px, mặt hình thoi 131 x 64 px). Ảnh do AI tạo gần như không đạt được điều này, ghép lại sẽ hở mép. Nên **giữ bộ ô Kenney "Isometric City"** đang dùng (CC0) và chỉ làm lại công trình cho hợp với nó. Nếu vẫn muốn thử:

```text
[tiles.png] Grid sheet of 8 isometric ground tiles, 4 columns by 2 rows, equal cells, wide gaps. Each tile is one thick square slab seen in the 2:1 isometric camera, all exactly the same size and thickness. In this order: plain pale concrete; pale concrete with a faint panel seam; flat grass; straight dark asphalt road running down-right with a pavement strip on both sides; the same road running down-left; a four-way road intersection; the down-right road with a zebra crossing; the down-left road with a zebra crossing.
```

### I. Ảnh ứng dụng (không bắt buộc)

```text
[app_icon.png] App icon, square, opaque background this time: a rounded-square sky-blue tile with the white and orange-red rocket lifting off from a tiny launch tower, small puff of white smoke, same flat low-poly look, no text.
```

### J. Màn giao hàng trên hành tinh

Hiện mọi thứ ở màn này vẽ bằng mã (`scripts/surface_view.gd`), trừ thân tàu. Làm nhóm này sau nhóm A, C, D.
Xe robot là thiết kế riêng của game: đừng đưa tên hãng hay tên mẫu xe có thật vào prompt, và loại ảnh nào trông giống một mẫu xe ngoài đời.

| File | Prompt |
|---|---|
| `truck_se.png` | `Asset: autonomous delivery robot truck, facing bottom-right (south-east). Low, wedge-shaped body made of flat unpainted steel panels (#C5CCD4) with sharp folded edges, one roof ridge slightly ahead of the middle, a narrow dark glass band (#1D2A38) under the ridge, a thin white light bar across the nose, four chunky dark wheels, a flat cargo bed at the back. No driver, no cabin interior, no logo, no text, original design. Footprint 1x1 tile, no base plate. Output 512x512, transparent background.` |
| `truck_ne.png` | `Same robot truck as the previous image, same size and colours, now facing top-right (north-east): we see its back and right side, with a thin red light bar across the tail. Output 512x512, transparent background.` |
| `lander_pad.png` | `Asset: landing pad for a rocket. A dark grey (#4A5560) octagonal metal plate on a 2x2 tile footprint, a yellow (#F2B632) ring painted on it, a smaller white ring in the centre, four small corner lights. Nothing standing on it. Base plate rule applies: the plate itself is the base. Output 768x512, transparent background.` |
| `site_habitat.png` | `Asset: small delivery outpost, footprint 1x1 tile. A white (#F2F4F7) box module with a pale blue glass dome on top, a short antenna mast with a small round beacon, one dark door on the bottom-right face, and one horizontal stripe around the walls painted flat magenta (#FF00FF) so the game can recolour it. Output 512x512, transparent background.` |
| `site_lab.png`, `site_store.png`, `site_farm.png` | `Same outpost family as site_habitat, same footprint, same magenta stripe and door position, different roof: (lab) a small dish antenna and two roof boxes; (store) a rounded tank and stacked crates beside the wall; (farm) a long glass greenhouse roof with green inside. One asset per image. Output 512x512, transparent background.` |
| `rock_moon.png`, `rock_mars.png`, `rock_ice.png` | `Asset: natural obstacle for one tile, three variations in one row. (moon) grey angular boulders (#6B6E78); (mars) rust-red layered rocks (#7D3F2E); (ice) pale blue ice blocks (#7FA3BA). Each fits inside one tile, no base plate, no shadow. Output 1536x512, transparent background.` |
| `deck_crate.png` | `Asset: equipment crate strapped to a space station deck, footprint 1 tile, orange (#E0A03C) box with a dark strap band and corner latches, three variations in one row. No base plate. Output 1536x512, transparent background.` |
| `ground_moon.png`, `ground_mars.png`, `ground_deck.png` | Xem nhóm H: ô nền phải khớp mép tới từng pixel, ảnh AI gần như không đạt. Nên để mã vẽ nền (hai màu xen kẽ) như hiện nay. |

## 3. Câu sửa lỗi hay dùng

| Lỗi | Gửi câu này |
|---|---|
| Nền không trong suốt | `Same image, but the background must be fully transparent alpha. Remove the backdrop completely.` |
| Sai góc nhìn, có phối cảnh | `Redo with a true orthographic 2:1 isometric camera: parallel edges stay parallel, ground edges run 2 pixels across for 1 pixel down. Keep the design.` |
| Tấm nền bị che hoặc bị cắt | `Redo so the left, right and bottom corners of the base plate are fully visible, nothing overhangs the plate, and nothing is cropped.` |
| Sai số ô của nền | `The base plate must be exactly 3 tiles along the down-right edge and 2 tiles along the down-left edge. Count the tiles and redo.` |
| Có bóng đổ dưới đất | `Remove every shadow on the ground. Keep only the shading on the object's own faces.` |
| Có chữ, logo | `Remove all text, numbers and logos. Use plain stripes or blank panels instead.` |
| Phong cách lệch | Đính kèm ảnh bảng phong cách, gửi: `Match this style sheet exactly: same flat shading, same palette, same level of detail. Redo the last asset.` |
| Lưới icon lệch ô | `Redo the sheet with a strict grid: every icon centred in its own equal cell, same size, clear gaps between cells.` |

## 4. Tiêu chí nhận một ảnh

- Nền trong suốt thật (mở bằng trình xem ảnh thấy ô caro của trình xem, không phải caro vẽ vào ảnh).
- Không bị cắt mép; còn lề quanh vật thể.
- Công trình: đếm đúng số ô trên tấm nền; thấy rõ ba góc trái, phải, dưới của tấm nền.
- Mặt trái sáng hơn mặt phải; không có bóng đổ dưới đất.
- Không chữ, không logo.
- Đặt cạnh bảng phong cách thấy cùng một bộ.

## 5. Sau khi có ảnh

Ảnh AI không khớp lưới của game ngay được. Mỗi ảnh công trình cần ba việc, làm bằng công cụ chứ không sửa tay:

1. Cắt sát vật thể và thu về tỉ lệ của game (một ô lưới rộng 192 px ở ảnh gốc, game vẽ ở tỉ lệ 0,5).
2. Tìm ba góc của tấm nền để tính **điểm neo** (tâm hình thoi nền), ghi vào `assets/spaceport/render_meta.json`.
3. Chạy lại `tools/gen_buildings.gd` để cập nhật `data/building_art/`.

Công cụ cho ba việc này **chưa có**; sẽ viết khi có lô ảnh đầu tiên, vì cần ảnh thật để chỉnh cách dò góc tấm nền.

Những chỗ mã game phải đổi theo bộ ảnh mới:

- Bệ phóng hiện dùng ba ảnh cùng khung (`launch_pad`, `launch_pad_empty`, `launch_pad_rocket`) và một điểm chân tên lửa cố định (`ROCKET_PIVOT`). Bộ mới tách bệ và bốn tàu riêng, nên phải ghép lại bằng mã và tính lại điểm chân cho từng tàu.
- Xe tự hành hiện chỉ có một ảnh; bộ mới có hai hướng.
- Mẫu vật và biểu tượng giao diện hiện **vẽ bằng mã** (`scripts/ui/icons.gd`); dùng ảnh thì phải đổi `IconView` sang vẽ từ tấm lưới.
- Kiện hàng trên xe, khoang hồi về và dù hiện cũng vẽ bằng mã trong `scripts/world_view.gd`.

Giấy phép: ảnh bạn tạo bằng ChatGPT thì theo điều khoản của OpenAI tại thời điểm tạo; nên kiểm tra lại trước khi phát hành thương mại. Bộ ô Kenney đang dùng là CC0.
