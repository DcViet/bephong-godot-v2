extends SceneTree
## Kiểm tra gói bản đồ và bộ ô địa hình, không giao diện:
##   godot --headless --path . -s res://tools/map_test.gd
## Bản đồ đang dùng (GameData.MAP_ID) là "red_base" với bộ ô MARS; bản đồ khu phố cũ "urban_hq" (bộ ô URBAN) vẫn phải nạp được.

var _fail := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok   ", msg)
	else:
		_fail += 1
		print("  FAIL ", msg)


func _initialize() -> void:
	_run.call_deferred()


func _footprint(building_id: StringName) -> Vector2i:
	var d := BuildingCatalog.get_def(building_id)
	return d.footprint if d != null else Vector2i.ZERO


## Ảnh của một công trình đặt trên nền `r` (ô lưới): ảnh gốc, góc trên trái của ảnh và khung phần nhìn thấy, theo toạ độ thế giới.
func _sprite_at(d: BuildingDef, r: Rect2) -> Dictionary:
	var art := d.art
	var img := art.texture.get_image()
	if img.is_compressed():
		img.decompress()
	var c := r.get_center()
	var origin := Vector2((c.x - c.y) * 48.0, (c.x + c.y) * 24.0) - art.anchor * art.art_scale
	var used := img.get_used_rect()
	return {"img": img, "k": art.art_scale, "origin": origin, "box": Rect2(origin + Vector2(used.position) * art.art_scale, Vector2(used.size) * art.art_scale)}


func _alpha_at(s: Dictionary, w: Vector2) -> float:
	var img: Image = s.img
	var p := Vector2i(((w - (s.origin as Vector2)) / float(s.k)).floor())
	if p.x < 0 or p.y < 0 or p.x >= img.get_width() or p.y >= img.get_height():
		return 0.0
	return img.get_pixel(p.x, p.y).a


## Diện tích (px² thế giới) mà hai ảnh cùng có điểm ảnh đặc, lấy mẫu mỗi 4 px.
func _overlap_area(a: Dictionary, b: Dictionary) -> int:
	var r := (a.box as Rect2).intersection(b.box as Rect2)
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return 0
	var n := 0
	var y := r.position.y + 2.0
	while y < r.end.y:
		var x := r.position.x + 2.0
		while x < r.end.x:
			if _alpha_at(a, Vector2(x, y)) > 0.5 and _alpha_at(b, Vector2(x, y)) > 0.5:
				n += 1
			x += 4.0
		y += 4.0
	return n * 16


func _images_ok(ts: MapTileset, need_all: bool) -> bool:
	for k in ts.templates:
		var img: String = String((ts.templates[k] as Dictionary).image)
		if img == "" and need_all:
			return false
		if img != "" and ts.texture_of(int(k)) == null:
			return false
	return true


func _run() -> void:
	print("Tileset MARS (bộ hình MARS 2060)")
	var ts := MapTileset.load_tileset("MARS")
	_check(ts != null and ts.id == "MARS", "nạp được tileset MARS")
	_check(ts.terrain.has("Road") and ts.terrain.has("Panel") and ts.terrain.has("Regolith") and ts.terrain.has("Rock"), "có các loại địa hình Road, Panel, Regolith, Rock")
	_check(_images_ok(ts, true), "cả %d mẫu ô đều có ảnh và nạp được" % ts.templates.size())
	_check(ts.cleared.size() > 0 and ts.terrain_of(ts.cleared[0]) == "Panel", "sân căn cứ dùng mẫu tấm lát")
	_check(is_equal_approx(ts.face_size.x / ts.face_size.y, 131.0 / 64.0), "mặt hình thoi của ảnh ô gần 2:1 (131×64)")
	# Đỉnh trên của mặt ô trong ảnh phải đúng TopVertex, nếu không các ô sẽ lệch nhau khi ghép.
	var img := ts.texture_of(6).get_image()
	var top := -1
	for y in img.get_height():
		if img.get_pixel(65, y).a > 0.5:
			top = y
			break
	_check(top == int(ts.top_vertex.y) and Vector2(img.get_size()) == ts.tile_size, "ảnh ô %s, điểm đặc đầu tiên ở cột giữa nằm đúng TopVertex (y = %d)" % [str(img.get_size()), top])

	print("Tileset URBAN (bản đồ khu phố cũ, vẫn dùng được)")
	var urban := MapTileset.load_tileset("URBAN")
	_check(urban != null and urban.id == "URBAN", "nạp được tileset URBAN")
	_check(_images_ok(urban, false), "mọi mẫu ô có ảnh thì nạp được ảnh (%d mẫu; cỏ hoang vẽ phẳng)" % urban.templates.size())
	var props_ok := true
	for k in ["tree", "lamp", "barrier", "wall_x", "wall_y"]:
		if urban.prop_texture(k, 0) == null or urban.prop_scale(k) <= 0.0:
			props_ok = false
	_check(props_ok, "các prop cây, đèn, rào, tường có ảnh và tỉ lệ")
	var old := GameMap.load_map("urban_hq")
	_check(old != null and old.validate(_footprint).is_empty(), "gói bản đồ urban_hq vẫn hợp lệ")

	print("Gói bản đồ ", GameData.MAP_ID)
	var m := GameMap.load_map(GameData.MAP_ID)
	_check(m != null, "nạp được gói bản đồ")
	if m == null:
		quit(1)
		return
	_check(m.tileset.id == "MARS", "bản đồ đang dùng bộ ô MARS")
	_check(m.size == Vector2i(50, 50) and m.bounds.size == Vector2i(28, 28), "MapSize 50×50, Bounds 28×28")
	var errs := m.validate(_footprint)
	for e in errs:
		print("       ! ", e)
	_check(errs.is_empty(), "validate(): hợp lệ (mẫu ô, vùng, actor, slot khớp nền công trình, không chồng nhau)")
	var bin := FileAccess.get_file_as_bytes("res://maps/%s/map.bin" % GameData.MAP_ID)
	_check(bin.size() == GameMap.HEADER_SIZE + 4 * 50 * 50, "map.bin đúng kích thước (tiêu đề + 3 byte ô + 1 byte vùng mỗi ô)")

	print("Địa hình và vùng giải tỏa")
	_check(["Regolith", "Rock"].has(m.terrain_at(Vector2i(0, 0))) and m.zone_at(Vector2i(0, 0)) == GameMap.NO_ZONE, "góc bản đồ là đất đá, ngoài khu đất căn cứ")
	_check(m.terrain_at(Vector2i(16, 5)) == "Road" and m.template_at(Vector2i(16, 5)) == 1, "đường dọc theo y (mẫu road_y) ở cột 16")
	_check(m.template_at(Vector2i(16, 16)) == 2 and m.template_at(Vector2i(5, 33)) == 0, "ngã tư ở (16,16); đường dọc theo x (road_x) ở hàng 33")
	_check(m.template_at(Vector2i(16, 17)) == 4 and m.template_at(Vector2i(17, 16)) == 3, "vạch qua đường ở hai đầu các đường sát khu căn cứ")
	_check(m.terrain_at(Vector2i(25, 25)) == "Panel" and m.zone_at(Vector2i(25, 25)) == 0, "giữa khu căn cứ là sân lát tấm thuộc vùng giải tỏa 0")
	_check(m.terrain_at(Vector2i(17, 17)) == "Regolith" and m.zone_at(Vector2i(17, 17)) == GameMap.NO_ZONE, "vành ngoài của khu căn cứ là đất trơn, không thuộc sân")
	_check(m.stage_rect(0).size == Vector2(6, 6) and m.stage_rect(1).size == Vector2(12, 12) and m.stage_rect(2).size == Vector2(14, 14), "ba vùng giải tỏa 6×6, 12×12, 14×14 lồng nhau")
	var runs := 0
	for y in m.size.y:
		runs += m.row_runs(y).size()
	_check(runs < m.size.x * m.size.y / 4, "nền (cho radar) gộp thành %d đoạn thay vì %d ô" % [runs, m.size.x * m.size.y])

	print("Chỗ đặt công trình và actor")
	var keys := ["ctrl", "pad1", "pad2", "pad3", "shop", "wx", "fuel", "asm"]
	var all_slots := true
	for k in keys:
		if not m.has_slot(k) or BuildingCatalog.get_def(m.slot_building(k)) == null:
			all_slots = false
	_check(all_slots, "đủ 8 chỗ đặt, mỗi chỗ gán một công trình có trong danh mục")
	var draw_map: Dictionary = (load("res://scripts/world_view.gd") as GDScript).get_script_constant_map()["ACTOR_DRAW"]
	var types_ok := true
	var debris_ok := true
	var scenery_ok := true
	var sprites_ok := true
	var counts := {}
	var yard := m.stage_rect(2)
	for a in m.actors:
		var t := String(a.Type)
		counts[t] = int(counts.get(t, 0)) + 1
		if t != "slot" and t != "salvage_zone" and not draw_map.has(t):
			types_ok = false
		if bool(a.get("Debris", false)) and not yard.has_point(a.Location as Vector2):
			debris_ok = false
		if t == "building":
			var d := BuildingCatalog.get_def(StringName(String(a.get("Building", ""))))
			var r := Rect2(a.Location as Vector2, a.get("Size", Vector2.ZERO) as Vector2)
			if d == null or Vector2i(r.size) != d.footprint or r.intersects(yard) or m.terrain_at(Vector2i(r.position)) == "Road":
				scenery_ok = false
		if t == "sprite" and not Art.has(String(a.get("Sprite", ""))):
			sprites_ok = false
	_check(types_ok, "mọi kiểu actor đều có hàm vẽ (%s)" % str(counts))
	_check(debris_ok, "đồ đổ nát (Debris) chỉ nằm trong khu đất giải tỏa được")
	_check(scenery_ok and int(counts.get("building", 0)) == 8, "8 công trình làm cảnh có trong danh mục, đúng cỡ nền, nằm ngoài sân và không đè lên đường")
	_check(sprites_ok, "ảnh lẻ đặt trong sân (xe nâng, kiện hàng) đều có trong bộ hình")

	print("Ảnh công trình không đè nhau trên màn hình")
	# Sáu công trình đang vẽ trong sân (pad2, pad3 là chỗ dành sẵn, chưa vẽ) và tám công trình làm cảnh quanh căn cứ.
	var shown: Array = []
	for k in ["pad1", "ctrl", "shop", "asm", "wx", "fuel"]:
		var sp := _sprite_at(BuildingCatalog.get_def(m.slot_building(k)), m.slot(k))
		sp["name"] = k
		sp["yard"] = true
		shown.append(sp)
	for a in m.actors_of("building"):
		var sp2 := _sprite_at(BuildingCatalog.get_def(StringName(String(a.Building))), Rect2(a.Location as Vector2, a.Size as Vector2))
		sp2["name"] = String(a.Building)
		sp2["yard"] = false
		shown.append(sp2)
	var worst_yard := 0
	var worst_all := 0
	var worst_name := ""
	for i in shown.size():
		for j in i:
			var area := _overlap_area(shown[i], shown[j])
			if area > worst_all:
				worst_all = area
				worst_name = "%s × %s" % [String(shown[j].name), String(shown[i].name)]
			if bool(shown[i].yard) or bool(shown[j].yard):
				worst_yard = maxi(worst_yard, area)
	_check(worst_yard == 0, "không điểm ảnh nào của công trình trong sân đè lên công trình khác (đè nhiều nhất %d px²)" % worst_yard)
	_check(worst_all <= 400, "công trình làm cảnh cũng không che nhau (đè nhiều nhất %d px²%s)" % [worst_all, "" if worst_name == "" else ": " + worst_name])

	print("Quy hoạch sân theo sân bay vũ trụ")
	var o := 17    # ô gốc của khu căn cứ
	var avenue_ok := m.template_at(Vector2i(o - 1, o + 9)) == 2 and m.template_at(Vector2i(o + 16, o + 9)) == 2
	for ax in range(0, 16):
		if m.terrain_at(Vector2i(o + ax, o + 9)) != "Road":
			avenue_ok = false
	_check(avenue_ok, "phố chính cắt ngang sân, hai đầu nối vào đường dịch vụ bằng ngã tư")
	var pad_r := m.slot("pad1")
	var pad_door := m.slot_door("pad1")
	var crawler_ok := pad_door.y == int(pad_r.end.y) and absf(float(pad_door.x) + 0.5 - pad_r.get_center().x) < 0.01
	for cy in range(pad_door.y, o + 10):
		if m.terrain_at(Vector2i(pad_door.x, cy)) != "Road":
			crawler_ok = false
	_check(crawler_ok, "đường vận chuyển chạy thẳng từ phố chính lên giữa mặt trước bệ phóng, cửa bệ nằm ở đầu đường")
	var row_ok := true
	for k in ["asm", "ctrl", "shop"]:
		var sr := m.slot(k)
		var sd := m.slot_door(k)
		# Mặt trước sát phố chính, cửa là ô đường ngay trước mặt công trình.
		if int(sr.end.y) != o + 9 or sd.y != o + 9 or sd.x < int(sr.position.x) or sd.x >= int(sr.end.x) or m.terrain_at(sd) != "Road":
			row_ok = false
	_check(row_ok, "Kho hàng, Đài chỉ huy, Xưởng đứng một hàng dọc phố chính, cửa mở ra mặt đường")
	var fuel_r := m.slot("fuel")
	var wx_r := m.slot("wx")
	var gap := maxf(fuel_r.position.x - pad_r.end.x, pad_r.position.x - fuel_r.end.x)
	_check(gap >= 1.0 and gap <= 2.0 and fuel_r.end.y <= pad_r.end.y, "kho nhiên liệu nằm ở rìa khu phóng, cách bệ một hai ô")
	_check(wx_r.get_center().distance_to(pad_r.get_center()) > 10.0 and wx_r.position.y > float(o + 9), "trạm thông tin ở bên kia phố chính, xa bệ phóng hơn 10 ô")
	var masts := m.actors_of("mast")
	var masts_ok := masts.size() == 2
	for ma in masts:
		var mc: Vector2 = (ma.Location as Vector2) + Vector2(0.5, 0.5)
		# Ngang hàng với bệ trên màn hình (x + y bằng nhau), lệch hẳn sang hai bên (x − y khác nhau), không đứng trên mặt đường.
		if absf((mc.x + mc.y) - (pad_r.get_center().x + pad_r.get_center().y)) > 0.01 or absf((mc.x - mc.y) - (pad_r.get_center().x - pad_r.get_center().y)) < 3.0 or m.terrain_at(Vector2i(mc.floor())) == "Road":
			masts_ok = false
	_check(masts_ok, "hai cột thu lôi đứng hai bên bệ phóng, không che tên lửa")
	var shuttle: Dictionary = {}
	for sa in m.actors_of("building"):
		if String(sa.Building) == "space_shuttle":
			shuttle = sa
	var runway_ok := not shuttle.is_empty()
	if runway_ok:
		var sh := Rect2(shuttle.Location as Vector2, shuttle.Size as Vector2)
		var mid_x := int(sh.get_center().x)
		var len := 0
		var ry := int(sh.end.y) + 1
		while m.terrain_at(Vector2i(mid_x, ry)) == "Road" and m.terrain_at(Vector2i(mid_x - 1, ry)) == "Road" and m.terrain_at(Vector2i(mid_x + 1, ry)) == "Road":
			len += 1
			ry += 1
		runway_ok = len >= 6
	_check(runway_ok, "tàu con thoi đỗ ở đầu một đường băng rộng ba làn, dài ít nhất 6 ô")

	print("Khu bãi phế liệu (BPL-R8)")
	var zs := m.actors_of("salvage_zone")
	var zones_ok := zs.size() == 4
	var levels: Array = []
	var block := Rect2(yard).grow(1.0)    # sân cộng vành đất quanh sân: khu bãi nằm bên kia đường
	for i in zs.size():
		var r := Rect2(zs[i].Location as Vector2, zs[i].Size as Vector2)
		levels.append(int(zs[i].Level))
		if not Rect2(m.bounds).encloses(r) or r.intersects(block) or int(zs[i].Heaps) <= 0 or String(zs[i].get("Name", "")) == "":
			zones_ok = false
		for j in i:
			if r.intersects(Rect2(zs[j].Location as Vector2, zs[j].Size as Vector2)):
				zones_ok = false
	_check(zones_ok and levels == [1, 2, 3, 4], "bốn khu nằm trong khung nhìn, ngoài sân, không chồng nhau, mở ở cấp 1 tới 4")
	var press_count := 0
	for a in m.actors_of("building"):
		if String(a.get("Key", "")) == "press" and String(a.Building) == "storage_hangar":
			press_count += 1
	_check(press_count == 1, "Kho chứa ngoài bãi mang khoá \"press\": đó là Trạm ép")

	print("")
	print("KẾT QUẢ: %s" % ("ĐẠT" if _fail == 0 else "%d LỖI" % _fail))
	quit(1 if _fail > 0 else 0)
