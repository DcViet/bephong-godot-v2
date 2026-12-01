extends SceneTree
## Kiểm tra gói bản đồ và bộ ô địa hình, không giao diện:
##   godot --headless --path . -s res://tools/map_test.gd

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


func _run() -> void:
	print("Tileset")
	var ts := MapTileset.load_tileset("URBAN")
	_check(ts != null and ts.id == "URBAN", "nạp được tileset URBAN")
	_check(ts.terrain.has("Road") and ts.terrain.has("Grass") and ts.terrain.has("Slab"), "có các loại địa hình Road, Grass, Slab")
	var images_ok := true
	for k in ts.templates:
		var img: String = String((ts.templates[k] as Dictionary).image)
		if img != "" and ts.texture_of(int(k)) == null:
			images_ok = false
	_check(images_ok, "mọi mẫu ô có ảnh thì nạp được ảnh (%d mẫu; cỏ hoang vẽ phẳng)" % ts.templates.size())
	var props_ok := true
	for k in ["tree", "lamp", "barrier", "wall_x", "wall_y"]:
		if ts.prop_texture(k, 0) == null or ts.prop_scale(k) <= 0.0:
			props_ok = false
	_check(props_ok, "các prop cây, đèn, rào, tường có ảnh và tỉ lệ")
	_check(ts.cleared.size() > 0 and ts.terrain_of(ts.cleared[0]) == "Concrete", "ô đã giải tỏa dùng mẫu bê tông")
	_check(is_equal_approx(ts.face_size.x / ts.face_size.y, 131.0 / 64.0), "mặt hình thoi của ảnh ô gần 2:1 (131×64)")

	print("Gói bản đồ ", GameData.MAP_ID)
	var m := GameMap.load_map(GameData.MAP_ID)
	_check(m != null, "nạp được gói bản đồ")
	if m == null:
		quit(1)
		return
	_check(m.size == Vector2i(50, 50) and m.bounds.size == Vector2i(28, 28), "MapSize 50×50, Bounds 28×28")
	var errs := m.validate(_footprint)
	for e in errs:
		print("       ! ", e)
	_check(errs.is_empty(), "validate(): hợp lệ (mẫu ô, vùng, actor, slot khớp nền công trình, không chồng nhau)")
	var bin := FileAccess.get_file_as_bytes("res://maps/%s/map.bin" % GameData.MAP_ID)
	_check(bin.size() == GameMap.HEADER_SIZE + 4 * 50 * 50, "map.bin đúng kích thước (tiêu đề + 3 byte ô + 1 byte vùng mỗi ô)")

	print("Địa hình và vùng giải tỏa")
	_check(m.terrain_at(Vector2i(0, 0)) == "Concrete" and m.zone_at(Vector2i(0, 0)) == GameMap.NO_ZONE, "góc bản đồ là nền bê tông khu láng giềng, ngoài khu đất căn cứ")
	_check(m.terrain_at(Vector2i(16, 5)) == "Road" and m.template_at(Vector2i(16, 5)) == 1, "đường dọc theo y (mẫu road_y) ở cột 16")
	_check(m.template_at(Vector2i(16, 16)) == 2 and m.template_at(Vector2i(5, 33)) == 0, "ngã tư ở (16,16); đường dọc theo x (road_x) ở hàng 33")
	_check(m.template_at(Vector2i(16, 17)) == 4 and m.template_at(Vector2i(17, 16)) == 3, "vạch qua đường ở hai đầu các đường sát khu căn cứ")
	_check(m.terrain_at(Vector2i(25, 25)) == "Grass" and m.zone_at(Vector2i(25, 25)) == 0, "giữa khu căn cứ là cỏ hoang thuộc vùng giải tỏa 0")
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
	var draw_map: Dictionary = (load("res://scripts/launch_view.gd") as GDScript).get_script_constant_map()["ACTOR_DRAW"]
	var types_ok := true
	var debris_ok := true
	var counts := {}
	for a in m.actors:
		var t := String(a.Type)
		counts[t] = int(counts.get(t, 0)) + 1
		if t != "slot" and not draw_map.has(t):
			types_ok = false
		if bool(a.get("Debris", false)) and not m.stage_rect(2).has_point(a.Location as Vector2):
			debris_ok = false
	_check(types_ok, "mọi kiểu actor đều có hàm vẽ (%s)" % str(counts))
	_check(debris_ok, "đồ đổ nát (Debris) chỉ nằm trong khu đất giải tỏa được")

	print("")
	print("KẾT QUẢ: %s" % ("ĐẠT" if _fail == 0 else "%d LỖI" % _fail))
	quit(1 if _fail > 0 else 0)
