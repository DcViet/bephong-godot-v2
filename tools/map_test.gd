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
