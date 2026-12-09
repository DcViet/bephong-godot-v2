class_name GameMap
extends RefCounted
## Một bản đồ, tổ chức theo gói bản đồ của OpenRA/RA2 (viết lại bằng GDScript, không sao chép mã):
##   res://maps/<id>/map.json  siêu dữ liệu + danh sách actor (khoá giữ tên kiểu OpenRA):
##       MapFormat, Title, Author, Tileset, MapSize [w, h], Bounds [x, y, w, h], Actors [...]
##   res://maps/<id>/map.bin   các lớp theo từng ô (xếp theo hàng, little-endian):
##       tiêu đề = byte định dạng, u16 rộng, u16 cao, u32 offset lớp ô, u32 offset lớp vùng, u32 offset lớp độ cao (0 = không có);
##       lớp ô   = mỗi ô u16 số mẫu (template) + u8 chỉ số biến thể;
##       lớp vùng = mỗi ô u8 "giai đoạn giải tỏa" (0, 1, 2) hoặc NO_ZONE (255 = ngoài khu đất của căn cứ).
##   res://tilesets/<tileset>.json  loại địa hình và mẫu ô (xem MapTileset).
## Actor: {"Id", "Type", "Location": [x, y] (ô, có thể lẻ), "Owner", "Facing", + các khoá riêng theo kiểu}.
## Kiểu "slot" là chỗ đặt công trình của trò chơi (Key, Size, Building); các kiểu còn lại là đồ trang trí.
## Mã trò chơi và mã vẽ không giữ dữ liệu bản đồ nào: mọi vị trí, địa hình, cảnh vật đều đọc từ gói này.

const FORMAT := 1
const NO_ZONE := 255
const STAGES := 3
const DIR := "res://maps/"
const HEADER_SIZE := 17

static var _cache: Dictionary = {}

var id := ""
var title := ""
var author := ""
var tileset: MapTileset
var size := Vector2i.ZERO
var bounds := Rect2i()                       # vùng nhìn thấy / chơi được (cắt như Bounds của OpenRA)
var template_ids := PackedInt32Array()       # số mẫu của từng ô (w·h, xếp theo hàng)
var template_idx := PackedByteArray()        # chỉ số biến thể của từng ô
var zones := PackedByteArray()               # giai đoạn giải tỏa của từng ô
var actors: Array[Dictionary] = []

var _stage_rects: Array[Rect2] = []
var _slots: Dictionary = {}                  # Key → actor
var _rows: Array = []                        # mỗi hàng: các đoạn liền nhau cùng mẫu, Vector3i(x0, x1 (không gồm), mẫu)
var _decals: Array[Vector4i] = []            # (x, y, mẫu, biến thể) của các ô có decal
var _curbs: Array[Vector4] = []              # đoạn gờ lề đường (x0, y0, x1, y1) theo toạ độ lưới


## Gói bản đồ rỗng (toàn mẫu 0, không có vùng) — dùng cho công cụ dựng bản đồ.
static func blank(map_id: String, w: int, h: int, tileset_id: String) -> GameMap:
	var m := GameMap.new()
	m.id = map_id
	m.size = Vector2i(w, h)
	m.bounds = Rect2i(0, 0, w, h)
	m.tileset = MapTileset.load_tileset(tileset_id)
	m.template_ids.resize(w * h)
	m.template_idx.resize(w * h)
	m.zones.resize(w * h)
	m.zones.fill(NO_ZONE)
	return m


static func load_map(map_id: String) -> GameMap:
	if _cache.has(map_id):
		return _cache[map_id]
	var dir := "%s%s/" % [DIR, map_id]
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + "map.json"))
	if not (data is Dictionary):
		push_error("Không đọc được " + dir + "map.json")
		return null
	var src: Dictionary = data
	var ms: Array = src.get("MapSize", [0, 0])
	var m := GameMap.new()
	m.id = map_id
	m.title = String(src.get("Title", map_id))
	m.author = String(src.get("Author", ""))
	m.size = Vector2i(int(ms[0]), int(ms[1]))
	var b: Array = src.get("Bounds", [0, 0, m.size.x, m.size.y])
	m.bounds = Rect2i(int(b[0]), int(b[1]), int(b[2]), int(b[3]))
	m.tileset = MapTileset.load_tileset(String(src.get("Tileset", "URBAN")))
	if m.tileset == null:
		return null
	for a in src.get("Actors", []):
		m.actors.append(_read_actor(a))
	if not m._read_bin(dir + "map.bin"):
		return null
	m._build_caches()
	_cache[map_id] = m
	return m


## Bỏ bản đã nạp (khi công cụ vừa ghi đè gói bản đồ).
static func forget(map_id: String) -> void:
	_cache.erase(map_id)


static func _read_actor(src: Dictionary) -> Dictionary:
	var a: Dictionary = src.duplicate()
	for k in ["Location", "Size", "Door"]:
		if a.has(k) and a[k] is Array:
			var arr: Array = a[k]
			a[k] = Vector2(float(arr[0]), float(arr[1]))
	if a.has("Color") and a["Color"] is String:
		a["Color"] = Color.html(String(a["Color"]))
	return a


static func _write_actor(src: Dictionary) -> Dictionary:
	var a: Dictionary = src.duplicate()
	for k in ["Location", "Size", "Door"]:
		if a.has(k) and a[k] is Vector2:
			var v: Vector2 = a[k]
			a[k] = [snappedf(v.x, 0.01), snappedf(v.y, 0.01)]
	if a.has("Color") and a["Color"] is Color:
		a["Color"] = (a["Color"] as Color).to_html(false)
	return a


func _read_bin(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Không mở được " + path)
		return false
	var format := f.get_8()
	var w := f.get_16()
	var h := f.get_16()
	if format != FORMAT or w != size.x or h != size.y:
		push_error("map.bin không khớp map.json (định dạng %d, %d×%d)" % [format, w, h])
		return false
	var tiles_off := f.get_32()
	var zones_off := f.get_32()
	var heights_off := f.get_32()    # chưa dùng (bản đồ phẳng); giữ chỗ như OpenRA
	var n := w * h
	template_ids.resize(n)
	template_idx.resize(n)
	f.seek(tiles_off)
	for i in n:
		template_ids[i] = f.get_16()
		template_idx[i] = f.get_8()
	zones.resize(n)
	zones.fill(NO_ZONE)
	if zones_off > 0:
		f.seek(zones_off)
		zones = f.get_buffer(n)
	return heights_off >= 0


func save(dir: String) -> bool:
	DirAccess.make_dir_recursive_absolute(dir)
	var out_actors: Array = []
	for a in actors:
		out_actors.append(_write_actor(a))
	var doc := {
		"MapFormat": FORMAT, "Title": title, "Author": author, "Tileset": tileset.id,
		"MapSize": [size.x, size.y], "Bounds": [bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y],
		"Actors": out_actors,
	}
	var jf := FileAccess.open(dir + "map.json", FileAccess.WRITE)
	if jf == null:
		return false
	jf.store_string(JSON.stringify(doc, "\t", true))
	jf.close()
	var f := FileAccess.open(dir + "map.bin", FileAccess.WRITE)
	if f == null:
		return false
	var n := size.x * size.y
	f.store_8(FORMAT)
	f.store_16(size.x)
	f.store_16(size.y)
	f.store_32(HEADER_SIZE)
	f.store_32(HEADER_SIZE + n * 3)
	f.store_32(0)
	for i in n:
		f.store_16(template_ids[i])
		f.store_8(template_idx[i])
	f.store_buffer(zones)
	f.close()
	forget(id)
	return true


# ---------- truy vấn ----------

func in_map(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y


func template_at(c: Vector2i) -> int:
	return template_ids[c.y * size.x + c.x] if in_map(c) else -1


func terrain_at(c: Vector2i) -> String:
	return tileset.terrain_of(template_at(c)) if in_map(c) else ""


func zone_at(c: Vector2i) -> int:
	return zones[c.y * size.x + c.x] if in_map(c) else NO_ZONE


func set_cell(c: Vector2i, template: int, index: int = 0) -> void:
	var i := c.y * size.x + c.x
	template_ids[i] = template
	template_idx[i] = index


func set_zone(c: Vector2i, zone: int) -> void:
	zones[c.y * size.x + c.x] = zone


## Khung bao của mọi ô đã giải tỏa tới giai đoạn `stage` (0 = bãi khởi điểm, 1 = quảng trường, 2 = toàn khu).
func stage_rect(stage: int) -> Rect2:
	return _stage_rects[clampi(stage, 0, STAGES - 1)]


func slot(key: String) -> Rect2:
	var a: Dictionary = _slots.get(key, {})
	if a.is_empty():
		return Rect2()
	return Rect2(a.Location as Vector2, a.Size as Vector2)


## Ô cửa mà bản đồ chỉ định cho chỗ đặt này (khoá "Door" của actor); (−1, −1) nếu bản đồ không chỉ định.
func slot_door(key: String) -> Vector2i:
	var a: Dictionary = _slots.get(key, {})
	if a.is_empty() or not (a.get("Door") is Vector2):
		return Vector2i(-1, -1)
	return Vector2i(a.Door as Vector2)


func has_slot(key: String) -> bool:
	return _slots.has(key)


## Id công trình trong danh mục (BuildingCatalog) mà chỗ đặt này dành cho.
func slot_building(key: String) -> StringName:
	return StringName(String((_slots.get(key, {}) as Dictionary).get("Building", "")))


func slot_keys() -> Array:
	return _slots.keys()


## Các actor thuộc một kiểu (ví dụ "salvage_zone", "building").
func actors_of(type: String) -> Array:
	var out: Array = []
	for a in actors:
		if String(a.get("Type", "")) == type:
			out.append(a)
	return out


func row_runs(y: int) -> Array:
	return _rows[y]


func decals() -> Array[Vector4i]:
	return _decals


func curbs() -> Array[Vector4]:
	return _curbs


## Kiểm tra gói bản đồ; trả danh sách lỗi (rỗng = hợp lệ). `slot_footprint(building_id)` trả kích thước nền để so khớp.
func validate(slot_footprint: Callable = Callable()) -> PackedStringArray:
	var errs := PackedStringArray()
	var n := size.x * size.y
	if template_ids.size() != n or template_idx.size() != n or zones.size() != n:
		errs.append("kích thước các lớp không khớp MapSize")
		return errs
	if _stage_rects.is_empty():
		_build_caches()    # bản đồ vừa dựng bằng công trình, chưa qua load_map
	for i in n:
		if not tileset.has_template(template_ids[i]):
			errs.append("ô %d,%d dùng mẫu %d không có trong tileset" % [i % size.x, i / size.x, template_ids[i]])
			break
	for i in n:
		var z := zones[i]
		if z != NO_ZONE and z >= STAGES:
			errs.append("ô %d,%d có giai đoạn %d không hợp lệ" % [i % size.x, i / size.x, z])
			break
	if not Rect2i(Vector2i.ZERO, size).encloses(bounds):
		errs.append("Bounds vượt ra ngoài bản đồ")
	for s in range(1, STAGES):
		if not _stage_rects[s].encloses(_stage_rects[s - 1]):
			errs.append("vùng giai đoạn %d không chứa vùng giai đoạn %d" % [s, s - 1])
	var ids := {}
	var rects: Array[Rect2] = []
	for a in actors:
		var aid := String(a.get("Id", ""))
		if aid == "" or ids.has(aid):
			errs.append("actor thiếu Id hoặc trùng Id: " + aid)
		ids[aid] = true
		var loc: Vector2 = a.get("Location", Vector2(-1, -1))
		if not in_map(Vector2i(loc)):
			errs.append("actor %s nằm ngoài bản đồ" % aid)
		if a.get("Type", "") == "slot":
			var key := String(a.get("Key", ""))
			var r := Rect2(loc, a.get("Size", Vector2.ZERO) as Vector2)
			if key == "" or r.size == Vector2.ZERO or String(a.get("Building", "")) == "":
				errs.append("slot %s thiếu Key / Size / Building" % aid)
			elif slot_footprint.is_valid() and Vector2i(r.size) != slot_footprint.call(StringName(String(a.Building))):
				errs.append("slot %s: kích thước %s không khớp nền công trình" % [key, str(r.size)])
			for o in rects:
				if o.intersects(r):
					errs.append("slot %s chồng lên slot khác" % key)
			rects.append(r)
			if not _stage_rects[1].encloses(r):
				errs.append("slot %s nằm ngoài quảng trường (giai đoạn 1)" % key)
	return errs


func _build_caches() -> void:
	# Vùng giải tỏa theo giai đoạn.
	_stage_rects.clear()
	for s in STAGES:
		var lo := Vector2i(size)
		var hi := Vector2i(-1, -1)
		for y in size.y:
			for x in size.x:
				var z := zones[y * size.x + x]
				if z != NO_ZONE and z <= s:
					lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
					hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
		_stage_rects.append(Rect2(Vector2(lo), Vector2(hi - lo + Vector2i.ONE)) if hi.x >= 0 else Rect2())
	# Chỗ đặt công trình.
	_slots.clear()
	for a in actors:
		if a.get("Type", "") == "slot":
			_slots[String(a.get("Key", ""))] = a
	# Các đoạn liền nhau cùng loại địa hình theo hàng (cho radar) và các ô có decal.
	_rows.clear()
	_decals.clear()
	for y in size.y:
		var runs: Array = []
		var x := 0
		while x < size.x:
			var t := template_ids[y * size.x + x]
			var x1 := x + 1
			var terrain_name := tileset.terrain_of(t)
			while x1 < size.x and tileset.terrain_of(template_ids[y * size.x + x1]) == terrain_name:
				x1 += 1
			runs.append(Vector3i(x, x1, t))    # gộp theo LOẠI địa hình (radar chỉ cần màu); t = mẫu của ô đầu đoạn
			x = x1
		_rows.append(runs)
		for xx in size.x:
			var tt := template_ids[y * size.x + xx]
			if tileset.decal_of(tt) != "":
				_decals.append(Vector4i(xx, y, tt, template_idx[y * size.x + xx]))
	# Gờ lề đường: ranh giới giữa ô nhô lên (vỉa hè, nền) và ô không nhô (lòng đường), gộp các đoạn thẳng hàng.
	_curbs.clear()
	for y in range(1, size.y):
		var x := 0
		while x < size.x:
			if _edge_h(x, y):
				var x1 := x + 1
				while x1 < size.x and _edge_h(x1, y):
					x1 += 1
				_curbs.append(Vector4(x, y, x1, y))
				x = x1
			else:
				x += 1
	for x in range(1, size.x):
		var y := 0
		while y < size.y:
			if _edge_v(x, y):
				var y1 := y + 1
				while y1 < size.y and _edge_v(x, y1):
					y1 += 1
				_curbs.append(Vector4(x, y, x, y1))
				y = y1
			else:
				y += 1


func _raised(x: int, y: int) -> bool:
	return tileset.is_raised(template_ids[y * size.x + x])


func _edge_h(x: int, y: int) -> bool:
	return _raised(x, y - 1) != _raised(x, y)


func _edge_v(x: int, y: int) -> bool:
	return _raised(x - 1, y) != _raised(x, y)
