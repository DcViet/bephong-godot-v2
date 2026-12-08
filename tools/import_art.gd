extends SceneTree
## Nhập bộ hình "Bệ Phóng · MARS 2060" trọn bộ (thư mục Be_Phong_Mars_2060_Tron_Bo/ ở gốc dự án) vào res://assets/mars2060/:
##   godot --headless --path . -s res://tools/import_art.gd
## Chạy xong thì: godot --headless --path . --import, rồi tools/gen_buildings.gd (cập nhật data/building_art).
##
## Thư mục nguồn có file .gdignore nên Godot không tự nhập ảnh trong đó; chỉ những gì công cụ này ghi ra mới vào game:
##   <tên>.png                  công trình, xe, tàu, khoang hồi về của bộ gốc và của phần mở rộng (expansion/runtime): chép nguyên
##   tiles/                     ô nền: chép nguyên
##   crates/ items_*/ ui_icons/ planets/   ảnh trong ô 256 × 256: cắt sát phần đặc rồi đệm thành hình vuông,
##                              để mã vẽ chỉ cần đặt ảnh vào đúng ô vuông của biểu tượng
##   motion/<tên>.png           12 tấm chuyển động của phần mở rộng (mỗi tấm 12 khung): chép nguyên
##   launch_pad.png             bệ phóng + tàu Chim Sẻ ghép sẵn (ảnh của công trình "launch_pad" ở sân thử F9)
##   sites/<id>.png             công trình thu nửa cỡ, tấm nền đổi sang màu thép: điểm giao ở màn giao hàng
##                              (nền đất đỏ chỉ hợp với sao Hỏa; thép thì đặt ở đâu cũng được)
##   promo/loading.png          tranh màn hình tải, thu về 1280 × 720 (Godot chỉ nhận PNG làm màn hình khởi động)
##   app_icon.png               biểu tượng ứng dụng 512 × 512
##   sprite_meta.json           điểm neo của bộ gốc GỘP với phần mở rộng (công trình mới, xe mới thành "objects", "animations"),
##                              cộng các số công cụ này tự đo cho từng tấm chuyển động:
##                                bbox_px  khung bao phần đặc của mọi khung hình, tính trong một khung [x, y, rộng, cao]
##                                attach   với tấm phủ lên một công trình (ATTACH): {sprite, offset_px, scale} = góc trên trái của khung hình
##                                         trong ảnh công trình và tỉ lệ phóng khung hình, tìm bằng cách so khớp khung đầu với ảnh công trình
## Không sửa ảnh trong res://assets/mars2060/ bằng tay: sửa nguồn rồi chạy lại.

const SRC := "res://Be_Phong_Mars_2060_Tron_Bo/"
const EXP := "res://Be_Phong_Mars_2060_Tron_Bo/expansion/"
const DST := "res://assets/mars2060/"
const SQUARE_DIRS: Array = ["crates", "items_leo", "items_moon", "items_mars", "ui_icons", "planets"]
## Công trình có bản "điểm giao" (GameData.PLANETS[].surface.site_art trỏ tới các tên này).
const SITE_BUILDINGS: Array = ["control_tower", "communications_center", "defense_turret", "communications_satellite",
	"research_lab", "cargo_hub", "operations_center", "power_plant", "storage_hangar",
	"greenhouse", "water_extractor", "oxygen_fuel_plant", "fission_station", "residential_habitat", "construction_factory", "passenger_terminal"]
## Tấm chuyển động vẽ đè lên thân một công trình: tên tấm → [ảnh công trình, tỉ lệ của khung hình so với ảnh công trình].
## Hai tấm sau được vẽ nhỏ hơn ảnh công trình; tỉ lệ tìm bằng cách dò nhiều tỉ lệ một lần (ngày 2026-12-08), ghi cứng ở đây cho nhanh.
const ATTACH := {"antenna_tracking": ["communications_center", 1.0], "solar_glass_reflection": ["power_plant", 1.44], "hangar_door": ["hangar", 1.17]}
## Sai khác trung bình mỗi điểm ảnh (tổng ba kênh màu, 0…3) lớn hơn mức này thì coi như không khớp, không ghi "attach".
const MATCH_MAX := 0.2
## Màu thép của tấm nền điểm giao (ứng với độ sáng trung bình của nền đất đỏ gốc).
const PLATE_STEEL := Color(0.62, 0.65, 0.69)
const PLATE_LUM := 0.5
const ALPHA_MIN := 16    # điểm ảnh mờ hơn mức này (0…255) coi như trong suốt khi tìm khung bao

var _meta: Dictionary = {}
var _count := 0
var _fail := 0


func _initialize() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SRC + "sprite_meta.json"))
	var extra: Variant = JSON.parse_string(FileAccess.get_file_as_string(EXP + "expansion_meta.json"))
	if not (parsed is Dictionary) or not (extra is Dictionary):
		push_error("Không đọc được sprite_meta.json hoặc expansion_meta.json trong " + SRC)
		quit(1)
		return
	_meta = parsed
	for d in ["", "tiles", "sites", "motion", "promo"] + SQUARE_DIRS:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DST + String(d)))

	for f in _pngs(SRC + "runtime/"):
		_copy(SRC + "runtime/" + f, DST + f)
	for f in _pngs(EXP + "runtime/"):
		_copy(EXP + "runtime/" + f, DST + f)
	for f in _pngs(SRC + "runtime/tiles/"):
		_copy(SRC + "runtime/tiles/" + f, DST + "tiles/" + f)
	for f in _pngs(EXP + "motion/"):
		_copy(EXP + "motion/" + f, DST + "motion/" + f)
	for d in SQUARE_DIRS:
		for f in _pngs(SRC + "runtime/%s/" % d):
			var img := _load(SRC + "runtime/%s/%s" % [d, f])
			if img != null:
				_save(_square(img), DST + "%s/%s" % [d, f])

	# Gộp phần mở rộng vào một file điểm neo duy nhất.
	var ex: Dictionary = extra
	for id in ex.get("buildings", {}):
		_meta.buildings[id] = ex.buildings[id]
	for id in ex.get("vehicles", {}):
		_meta.objects[id] = {"size_px": ex.vehicles[id].size_px, "foot_px": ex.vehicles[id].bottom_center_px}
	_meta["animations"] = ex.get("animations", {})
	for anim_name in _meta.animations:
		_measure_animation(String(anim_name))

	_compose_pad()
	for id in SITE_BUILDINGS:
		_site(String(id))
	var icon := _load(SRC + "source/I/app_icon.png")
	if icon != null:
		icon.resize(512, 512, Image.INTERPOLATE_LANCZOS)
		_save(icon, DST + "app_icon.png")
	var splash := Image.load_from_file(ProjectSettings.globalize_path(EXP + "promo/loading_16x9.jpg"))
	if splash != null:
		splash.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
		if splash.save_png(ProjectSettings.globalize_path(DST + "promo/loading.png")) == OK:
			_count += 1
		else:
			_fail += 1

	var mf := FileAccess.open(DST + "sprite_meta.json", FileAccess.WRITE)
	if mf != null:
		mf.store_string(JSON.stringify(_meta, "  "))
		mf.close()
		_count += 1
	else:
		_fail += 1
	var note := FileAccess.open(DST + "README.txt", FileAccess.WRITE)
	if note != null:
		note.store_string("Bo hinh \"Be Phong - MARS 2060\" tron bo (ORIZIRO Studio).\nSinh bang tools/import_art.gd tu thu muc Be_Phong_Mars_2060_Tron_Bo/ o goc du an. Khong sua bang tay: sua nguon roi chay lai cong cu.\nDiem neo, luoi o va thong so chuyen dong: sprite_meta.json. Ma game doc qua scripts/art.gd.\n")
		note.close()
	print("Đã nhập %d file vào %s%s" % [_count, DST, "" if _fail == 0 else " (%d LỖI)" % _fail])
	quit(1 if _fail > 0 else 0)


func _pngs(dir: String) -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(ProjectSettings.globalize_path(dir)):
		if String(f).ends_with(".png"):
			out.append(String(f))
	out.sort()
	return out


func _copy(from: String, to: String) -> void:
	var err := DirAccess.copy_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))
	if err != OK:
		_fail += 1
		push_error("Không chép được %s (lỗi %d)" % [from, err])
	else:
		_count += 1


func _load(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null:
		_fail += 1
		push_error("Không đọc được ảnh " + path)
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


func _save(img: Image, path: String) -> void:
	var err := img.save_png(ProjectSettings.globalize_path(path))
	if err != OK:
		_fail += 1
		push_error("Không ghi được %s (lỗi %d)" % [path, err])
	else:
		_count += 1


## Khung bao của phần đặc (alpha ≥ ALPHA_MIN) trong vùng `area` của ảnh; rỗng thì trả khung cỡ 0.
func _solid_rect_in(img: Image, area: Rect2i) -> Rect2i:
	var w := img.get_width()
	var data := img.get_data()
	var x0 := area.end.x
	var y0 := area.end.y
	var x1 := -1
	var y1 := -1
	for y in range(area.position.y, area.end.y):
		var row := y * w * 4
		for x in range(area.position.x, area.end.x):
			if data[row + x * 4 + 3] >= ALPHA_MIN:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
				y0 = mini(y0, y)
				y1 = maxi(y1, y)
	if x1 < 0:
		return Rect2i(area.position, Vector2i.ZERO)
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)


## Cắt sát phần đặc rồi đệm trong suốt cho thành hình vuông, hình nằm giữa.
func _square(img: Image) -> Image:
	var r := _solid_rect_in(img, Rect2i(Vector2i.ZERO, img.get_size()))
	if r.size == Vector2i.ZERO:
		return img
	var side := maxi(r.size.x, r.size.y)
	var out := Image.create(side, side, false, Image.FORMAT_RGBA8)
	out.blit_rect(img, r, Vector2i((side - r.size.x) / 2, (side - r.size.y) / 2))
	return out


func _vec(v: Variant) -> Vector2:
	var a: Array = v
	return Vector2(float(a[0]), float(a[1]))


## Đo một tấm chuyển động: khung bao chung của mọi khung hình, và chỗ đặt trên công trình nếu tấm này phủ lên công trình.
func _measure_animation(anim_name: String) -> void:
	var a: Dictionary = _meta.animations[anim_name]
	var sheet := _load(EXP + "motion/%s.png" % anim_name)
	if sheet == null:
		return
	var fs := Vector2i(_vec(a.frame_px))
	var cols := int(a.grid[0])
	var box := Rect2i()
	for i in int(a.frame_count):
		var cell := Rect2i(Vector2i((i % cols) * fs.x, (i / cols) * fs.y), fs)
		var r := _solid_rect_in(sheet, cell)
		if r.size == Vector2i.ZERO:
			continue
		r.position -= cell.position
		box = r if box.size == Vector2i.ZERO else box.merge(r)
	a["bbox_px"] = [box.position.x, box.position.y, box.size.x, box.size.y]
	if ATTACH.has(anim_name):
		var on := String(ATTACH[anim_name][0])
		var scale := float(ATTACH[anim_name][1])
		var base := _load(SRC + "runtime/%s.png" % on)
		if base == null:
			return
		var frame0 := sheet.get_region(Rect2i(Vector2i.ZERO, fs))
		var m := _match(frame0, base, scale)
		print("  %s trên %s: tỉ lệ %.2f, lệch %d, %d · sai khác %.3f%s" % [anim_name, on, scale, int(m.x), int(m.y), m.z, "" if m.z <= MATCH_MAX else " (KHÔNG KHỚP, bỏ qua)"])
		if m.z <= MATCH_MAX:
			a["attach"] = {"sprite": on, "offset_px": [int(m.x), int(m.y)], "scale": scale}


## Tìm chỗ đặt `frame` (phóng `scale` lần) trong `base` sao cho các điểm đặc của khung giống ảnh nền nhất.
## Trả (x, y, sai khác trung bình mỗi điểm mẫu). Dò thô bước 3 px rồi dò kỹ quanh điểm tốt nhất.
func _match(frame: Image, base: Image, scale: float = 1.0) -> Vector3:
	var pts: Array = []
	for y in range(0, frame.get_height(), 5):
		for x in range(0, frame.get_width(), 5):
			var c := frame.get_pixel(x, y)
			if c.a > 0.9:
				pts.append([int(float(x) * scale), int(float(y) * scale), c])
	var span := base.get_size() - Vector2i(Vector2(frame.get_size()) * scale) - Vector2i.ONE
	if pts.is_empty() or span.x < 0 or span.y < 0:
		return Vector3(0, 0, 9.0)
	var best := Vector3(0, 0, 1.0e9)
	for oy in range(0, span.y + 1, 3):
		for ox in range(0, span.x + 1, 3):
			var e := _match_error(pts, base, ox, oy, best.z)
			if e < best.z:
				best = Vector3(ox, oy, e)
	var around := best
	for oy in range(maxi(0, int(around.y) - 3), mini(span.y, int(around.y) + 3) + 1):
		for ox in range(maxi(0, int(around.x) - 3), mini(span.x, int(around.x) + 3) + 1):
			var e := _match_error(pts, base, ox, oy, best.z)
			if e < best.z:
				best = Vector3(ox, oy, e)
	best.z /= float(pts.size())
	return best


func _match_error(pts: Array, base: Image, ox: int, oy: int, stop_at: float) -> float:
	var total := 0.0
	for p in pts:
		var b := base.get_pixel(ox + int(p[0]), oy + int(p[1]))
		var c: Color = p[2]
		total += (absf(b.r - c.r) + absf(b.g - c.g) + absf(b.b - c.b)) if b.a > 0.5 else 1.5
		if total >= stop_at:
			return total
	return total


## Bệ phóng có sẵn tàu Chim Sẻ: đặt chân tàu trùng điểm rocket_foot_px của bệ (vẽ bệ trước, tàu sau).
func _compose_pad() -> void:
	var pad := _load(SRC + "runtime/launch_pad_empty.png")
	var ship := _load(SRC + "runtime/ship_se.png")
	if pad == null or ship == null:
		return
	var at := _vec(_meta.buildings.launch_pad_empty.rocket_foot_px) - _vec(_meta.objects.ship_se.foot_px)
	pad.blend_rect(ship, Rect2i(Vector2i.ZERO, ship.get_size()), Vector2i(at.round()))
	_save(pad, DST + "launch_pad.png")


## Đất đỏ: đỏ trội hơn lục, lục trội hơn lam, sắc độ nằm trong dải cam nâu.
func _is_red_ground(c: Color) -> bool:
	return c.r > c.g * 1.1 and c.g > c.b * 1.05 and c.s > 0.2 and c.h < 0.12


## Điểm giao: đổi tấm nền (mặt trên và hai mặt bên phía trước) từ đất đỏ sang thép, giữ nguyên độ sáng tối; rồi thu nửa cỡ.
## Chỉ đổi màu từ mép sau của tấm nền trở xuống, nên chi tiết màu cam ở phần trên của công trình không bị ảnh hưởng.
func _site(id: String) -> void:
	var img := _load(DST + "%s.png" % id)    # ảnh đã chép vào DST ở bước trên (bộ gốc hoặc phần mở rộng)
	if img == null or not (_meta.buildings as Dictionary).has(id):
		return
	var cn: Dictionary = _meta.buildings[id].plate_top_corners_px
	var l := _vec(cn.left)
	var r := _vec(cn.right)
	var b := _vec(cn.back)
	for x in img.get_width():
		var fx := float(x)
		var y_back := b.y
		if fx <= b.x:
			y_back = lerpf(l.y, b.y, clampf(inverse_lerp(l.x, b.x, fx), 0.0, 1.0))
		else:
			y_back = lerpf(b.y, r.y, clampf(inverse_lerp(b.x, r.x, fx), 0.0, 1.0))
		for y in range(maxi(0, floori(y_back) - 3), img.get_height()):
			var c := img.get_pixel(x, y)
			if c.a < 0.02 or not _is_red_ground(c):
				continue
			var k := c.get_luminance() / PLATE_LUM
			img.set_pixel(x, y, Color(clampf(PLATE_STEEL.r * k, 0.0, 1.0), clampf(PLATE_STEEL.g * k, 0.0, 1.0), clampf(PLATE_STEEL.b * k, 0.0, 1.0), c.a))
	img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
	_save(img, DST + "sites/%s.png" % id)
