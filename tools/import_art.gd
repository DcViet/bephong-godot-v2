extends SceneTree
## Nhập bộ hình "Bệ Phóng · MARS 2060" trọn bộ (thư mục Be_Phong_Mars_2060_Tron_Bo/ ở gốc dự án) vào res://assets/mars2060/:
##   godot --headless --path . -s res://tools/import_art.gd
## Chạy xong thì: godot --headless --path . --import, rồi tools/gen_buildings.gd (cập nhật data/building_art).
##
## Thư mục nguồn có file .gdignore nên Godot không tự nhập ảnh trong đó; chỉ những gì công cụ này ghi ra mới vào game:
##   <tên>.png                  xe, tàu, khoang hồi về của bộ gốc và của phần mở rộng (expansion/runtime): chép nguyên.
##                              Công trình: GỠ tấm nền đất đỏ vẽ sẵn dưới chân (_strip_plate), chỉ giữ thân công trình và bóng đổ của nó,
##                              để công trình đứng thẳng trên mặt sân của bản đồ thay vì mỗi cái mang một ô nền riêng
##   tiles/                     ô nền: chép nguyên
##   crates/ items_*/ ui_icons/ planets/   ảnh trong ô 256 × 256: cắt sát phần đặc rồi đệm thành hình vuông,
##                              để mã vẽ chỉ cần đặt ảnh vào đúng ô vuông của biểu tượng
##   motion/<tên>.png           12 tấm chuyển động của phần mở rộng (mỗi tấm 12 khung): chép nguyên
##   launch_pad.png             bệ phóng + tàu Chim Sẻ ghép sẵn (ảnh của công trình "launch_pad" ở sân thử F9)
##   sites/<id>.png             công trình (đã gỡ tấm nền) thu nửa cỡ: điểm giao ở màn giao hàng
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
## Bóng đổ giữ lại khi gỡ tấm nền: chỗ nền tối hơn SHADOW_FROM lần độ sáng nền thì thành bóng đen mờ, đậm dần tới SHADOW_MAX.
const SHADOW_FROM := 0.8
const SHADOW_SPAN := 0.35
const SHADOW_MAX := 0.5
## Gạch nền có sắc độ (hue) rất đều; vòm đất và ụ đất phủ trên vài công trình đỏ hơn một chút (hue thấp hơn chừng 0,006).
## Chỉ loang qua điểm có hue không thấp hơn hue của gạch quá mức này.
const PLATE_HUE_BELOW := 0.0035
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

	for id in _meta.buildings:
		_strip_plate(String(id))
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
	var pad := _load(DST + "launch_pad_empty.png")    # ảnh đã gỡ tấm nền ở bước trên
	var ship := _load(SRC + "runtime/ship_se.png")
	if pad == null or ship == null:
		return
	var at := _vec(_meta.buildings.launch_pad_empty.rocket_foot_px) - _vec(_meta.objects.ship_se.foot_px)
	pad.blend_rect(ship, Rect2i(Vector2i.ZERO, ship.get_size()), Vector2i(at.round()))
	_save(pad, DST + "launch_pad.png")


## Đất đỏ: đỏ trội hơn lục, lục trội hơn lam, sắc độ nằm trong dải cam nâu.
func _is_red_ground(c: Color) -> bool:
	return c.r > c.g * 1.1 and c.g > c.b * 1.05 and c.s > 0.2 and c.h < 0.12


## Điểm nằm trong vùng `poly` (đa giác lồi) hay không.
func _in_poly(p: Vector2, poly: PackedVector2Array) -> bool:
	return Geometry2D.is_point_in_polygon(p, poly)


## Gỡ tấm nền đất đỏ vẽ sẵn dưới chân công trình `id` (ảnh đã chép vào DST), ghi đè ảnh đó.
## Tấm nền gồm mặt trên (tứ giác plate_top_corners_px) và hai mặt bên phía trước (bề dày tấm).
##   1. Loang màu từ các điểm chắc chắn là nền (sát bốn góc, dọc các cạnh, ngay dưới hai cạnh trước) qua các điểm màu đất đỏ:
##      chi tiết màu cam trên thân công trình không dính liền với nền nên không bị đụng tới.
##   2. Trên mặt trên: chỗ nền sáng bình thường thành trong suốt; chỗ nền tối hẳn (bóng công trình đổ xuống) thành bóng đen mờ.
##   3. Mặt bên: trong suốt hẳn. Mảnh nền còn sót giữa các chân công trình (không dính liền) thì gỡ theo màu giống nền.
func _strip_plate(id: String) -> void:
	var img := _load(DST + "%s.png" % id)
	if img == null:
		return
	var cn: Dictionary = _meta.buildings[id].plate_top_corners_px
	var l := _vec(cn.left)
	var r := _vec(cn.right)
	var b := _vec(cn.back)
	var f := _vec(cn.front)
	var centre := (l + r) * 0.5
	var top := PackedVector2Array([l, b, r, f])
	var w := img.get_width()
	var h := img.get_height()

	var seeds: Array = []
	for c in [l, b, r, f]:
		seeds.append((c as Vector2).lerp(centre, 0.07))
	for e in [[l, b], [b, r], [r, f], [f, l]]:
		for t in [0.2, 0.35, 0.5, 0.65, 0.8]:
			seeds.append((e[0] as Vector2).lerp(e[1] as Vector2, float(t)).lerp(centre, 0.05))
	for e in [[l, f], [f, r]]:
		for t in [0.15, 0.3, 0.5, 0.7, 0.85]:
			seeds.append((e[0] as Vector2).lerp(e[1] as Vector2, float(t)) + Vector2(0, 6))

	# Sắc độ của gạch nền: trung vị hue ở các điểm mầm nằm trên mặt trên, sáng (không dính bóng).
	var seed_hues: Array = []
	for sd in seeds:
		var sp := Vector2i((sd as Vector2).round())
		if sp.x < 0 or sp.y < 0 or sp.x >= w or sp.y >= h:
			continue
		var sc := img.get_pixel(sp.x, sp.y)
		if sc.a > 0.9 and _is_red_ground(sc) and sc.get_luminance() > 0.5:
			seed_hues.append(sc.h)
	if seed_hues.size() < 4:
		push_error("Không tìm thấy tấm nền trong ảnh " + id)
		_fail += 1
		return
	seed_hues.sort()
	var hue_min: float = float(seed_hues[seed_hues.size() / 2]) - PLATE_HUE_BELOW

	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack := PackedInt32Array()
	for sd in seeds:
		var p := Vector2i((sd as Vector2).round())
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h or seen[p.y * w + p.x] == 1:
			continue
		var c0 := img.get_pixel(p.x, p.y)
		if c0.a > 0.02 and _is_red_ground(c0) and c0.h >= hue_min:
			seen[p.y * w + p.x] = 1
			stack.append(p.y * w + p.x)
	while not stack.is_empty():
		var i := stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		var x := i % w
		var y := i / w
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = Vector2i(x, y) + (d as Vector2i)
			if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
				continue
			var j := q.y * w + q.x
			if seen[j] == 1:
				continue
			var c1 := img.get_pixel(q.x, q.y)
			if c1.a > 0.02 and _is_red_ground(c1) and (c1.h >= hue_min or c1.a < 0.9):
				seen[j] = 1
				stack.append(j)

	# Độ sáng, sắc độ và độ đậm của mặt nền lúc không bị che bóng: lấy quanh mức 70% các điểm nền trên mặt trên.
	var lums: Array = []
	for y in range(0, h, 3):
		for x in range(0, w, 3):
			if seen[y * w + x] == 1 and _in_poly(Vector2(x, y), top):
				lums.append(img.get_pixel(x, y).get_luminance())
	if lums.size() < 20:
		push_error("Không tìm thấy tấm nền trong ảnh " + id)
		_fail += 1
		return
	lums.sort()
	var lum0: float = lums[int(float(lums.size()) * 0.7)]
	var hue := 0.0
	var sat := 0.0
	var cnt := 0
	for y in range(0, h, 3):
		for x in range(0, w, 3):
			if seen[y * w + x] == 1 and _in_poly(Vector2(x, y), top):
				var cs := img.get_pixel(x, y)
				if absf(cs.get_luminance() - lum0) < 0.04:
					hue += cs.h
					sat += cs.s
					cnt += 1
	hue /= float(maxi(1, cnt))
	sat /= float(maxi(1, cnt))

	# Lượt 1: mỗi điểm là thân công trình (solid), hay nền sẽ gỡ kèm mức bóng (shade), hay vốn trong suốt.
	var gone := 0
	var shade := PackedFloat32Array()
	shade.resize(w * h)
	var solid := PackedByteArray()
	solid.resize(w * h)
	var plate := PackedByteArray()
	plate.resize(w * h)
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var i := y * w + x
			var on_top := _in_poly(Vector2(x, y), top)
			if seen[i] == 1:
				plate[i] = 1
				if on_top:
					shade[i] = clampf((SHADOW_FROM - c.get_luminance() / lum0) / SHADOW_SPAN, 0.0, 1.0) * c.a
			elif on_top and _is_red_ground(c) and c.h >= hue_min and absf(c.h - hue) < 0.02 and absf(c.s - sat) < 0.12 and absf(c.get_luminance() / lum0 - 0.95) < 0.2:
				plate[i] = 1    # mảnh nền lọt giữa các chân công trình
			elif not on_top and c.r > c.g * 1.05 and c.g > c.b and _under_front_edge(Vector2(x, y), l, f, r):
				plate[i] = 1    # mặt bên của tấm nền (bề dày tấm), sẫm và đỏ hơn mặt trên nên bước loang không tới
			elif c.a > 0.5:
				solid[i] = 1
	# Nét mảnh màu đất còn sót trên mặt nền (đường kẻ giữa các viên gạch, viền tấm): điểm nào bị kẹp giữa hai phía đều là nền thì gỡ.
	var across := [Vector2i(3, 0), Vector2i(0, 3), Vector2i(2, 2), Vector2i(2, -2)]
	var thin := PackedInt32Array()
	for y in range(3, h - 3):
		for x in range(3, w - 3):
			var i := y * w + x
			if solid[i] == 0 or not _is_red_ground(img.get_pixel(x, y)):
				continue
			for d in across:
				var dv: Vector2i = d
				if plate[(y + dv.y) * w + x + dv.x] == 1 and plate[(y - dv.y) * w + x - dv.x] == 1:
					thin.append(i)
					break
	for i in thin:
		solid[i] = 0
		plate[i] = 1
	# Lượt 2: bóng chỉ giữ ở mảng tối rộng. Đường kẻ ô và viền tấm nền là nét mảnh: quanh nó là nền sáng nên mức bóng nhỏ nhất
	# trong vùng lân cận bằng 0 và nét đó biến mất. Thân công trình ở cạnh được tính là tối, để bóng sát chân công trình vẫn còn.
	var near := [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(-2, -2)]
	for y in h:
		for x in w:
			var i := y * w + x
			if plate[i] == 0:
				continue
			var keep := shade[i]
			if keep > 0.0:
				for d in near:
					var q: Vector2i = Vector2i(x, y) + (d as Vector2i)
					if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
						keep = 0.0
						break
					var j := q.y * w + q.x
					if solid[j] == 0:
						keep = minf(keep, shade[j])
					if keep <= 0.0:
						break
			img.set_pixel(x, y, Color(0, 0, 0, keep * SHADOW_MAX))
			gone += 1
	print("  %s: gỡ %d điểm ảnh nền (độ sáng nền %.2f)" % [id, gone, lum0])
	_save(img, DST + "%s.png" % id)


## Điểm `p` nằm trong dải ngay dưới hai cạnh trước của mặt nền (trái → trước → phải), tức là trên mặt bên của tấm nền.
func _under_front_edge(p: Vector2, l: Vector2, f: Vector2, r: Vector2) -> bool:
	if p.x < l.x - 2.0 or p.x > r.x + 2.0:
		return false
	var y_edge := lerpf(l.y, f.y, clampf(inverse_lerp(l.x, f.x, p.x), 0.0, 1.0)) if p.x <= f.x else lerpf(f.y, r.y, clampf(inverse_lerp(f.x, r.x, p.x), 0.0, 1.0))
	return p.y >= y_edge - 2.0 and p.y <= y_edge + 30.0


## Điểm giao: ảnh công trình (đã gỡ tấm nền) thu nửa cỡ.
func _site(id: String) -> void:
	var img := _load(DST + "%s.png" % id)
	if img == null or not (_meta.buildings as Dictionary).has(id):
		return
	img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
	_save(img, DST + "sites/%s.png" % id)
