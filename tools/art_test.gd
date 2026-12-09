extends SceneTree
## Kiểm tra bộ hình "Bệ Phóng · MARS 2060" đã nhập vào res://assets/mars2060/ và các chỗ game trỏ tới nó, không giao diện:
##   godot --headless --path . -s res://tools/art_test.gd
## Chỉ kiểm tra được ảnh có đủ, đúng cỡ, điểm neo hợp lý; ảnh có đẹp và đặt có khớp mắt nhìn hay không thì phải xem trong game.

var _fail := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok   ", msg)
	else:
		_fail += 1
		print("  FAIL ", msg)


func _initialize() -> void:
	_run.call_deferred()


func _inside(p: Vector2, tex: Texture2D) -> bool:
	return tex != null and p.x >= 0.0 and p.y >= 0.0 and p.x <= float(tex.get_width()) and p.y <= float(tex.get_height())


func _run() -> void:
	print("Dữ liệu điểm neo")
	var meta := Art.meta()
	_check(meta.has("buildings") and meta.has("objects") and String(meta.get("schema", "")) == "bephong.art.v1", "đọc được sprite_meta.json (bephong.art.v1)")
	var tile: Array = meta.get("tile_px", [0, 0])
	_check(is_equal_approx(float(tile[0]) * Art.SCALE, IsoGrid.TILE_W) and is_equal_approx(float(tile[1]) * Art.SCALE, IsoGrid.TILE_H), "ô %s px của bộ hình × tỉ lệ %s = ô %d × %d của game" % [str(tile), str(Art.SCALE), int(IsoGrid.TILE_W), int(IsoGrid.TILE_H)])

	print("Công trình")
	var defs := BuildingCatalog.all()
	var from_pack := true
	var scale_ok := true
	var anchor_ok := true
	var mip_ok := true
	for d in defs:
		var art: BuildingArt = d.art
		if art == null or art.texture == null or not art.texture.resource_path.begins_with(Art.DIR):
			from_pack = false
			print("       ! ", d.id, ": ảnh không nằm trong ", Art.DIR)
			continue
		if not is_equal_approx(art.art_scale, Art.SCALE):
			scale_ok = false
		if not _inside(art.anchor, art.texture):
			anchor_ok = false
		if not art.texture.get_image().has_mipmaps():
			mip_ok = false
	_check(defs.size() == 23 and from_pack, "cả %d công trình trong danh mục dùng ảnh của bộ hình" % defs.size())
	_check(scale_ok and anchor_ok, "tỉ lệ vẽ bằng Art.SCALE, mốc đặt nằm trong ảnh")
	_check(mip_ok, "ảnh công trình nhập có mipmap (vẽ thu nhỏ không bị răng cưa)")
	# Tấm nền trong ảnh phải đúng cỡ nền của công trình trong game: rộng (x + y) ô, tâm trùng mốc đặt.
	var plates_ok := true
	var bmeta: Dictionary = meta.buildings
	for id in bmeta:
		var key := "launch_pad" if String(id) == "launch_pad_empty" else String(id)
		var d := BuildingCatalog.get_def(StringName(key))
		if d == null:
			plates_ok = false
			print("       ! bộ hình có công trình ", id, " nhưng danh mục không có")
			continue
		var cn: Dictionary = bmeta[id].plate_top_corners_px
		var l := Art._vec(cn.left)
		var r := Art._vec(cn.right)
		var want := float(d.footprint.x + d.footprint.y) * float(tile[0]) * 0.5
		if absf((r.x - l.x) - want) > 1.0 or ((l + r) * 0.5).distance_to(Art.building_anchor(String(id))) > 1.0 or Art.building_footprint(String(id)) != d.footprint:
			plates_ok = false
			print("       ! ", id, ": tấm nền trong ảnh không khớp nền ", d.footprint)
	_check(plates_ok, "mốc nền của %d công trình trong sprite_meta khớp cỡ nền và mốc đặt trong danh mục" % bmeta.size())
	# Tấm nền đất đỏ đã được gỡ khỏi ảnh (tools/import_art.gd): sát ba góc trái, phải, trước của nền không còn điểm ảnh đặc,
	# còn thân công trình thì vẫn đủ (phần đặc chiếm ít nhất 8% khung ảnh).
	var stripped := true
	for id in bmeta:
		var bimg := Art.tex(String(id)).get_image()
		if bimg.is_compressed():
			bimg.decompress()
		var bc: Dictionary = bmeta[id].plate_top_corners_px
		var mid := (Art._vec(bc.left) + Art._vec(bc.right)) * 0.5
		for corner in [bc.left, bc.right, bc.front]:
			var q := Art._vec(corner).lerp(mid, 0.08)
			if bimg.get_pixel(int(q.x), int(q.y)).a > 0.05:
				stripped = false
				print("       ! ", id, ": còn tấm nền ở ", q)
		var body := 0
		var total := 0
		for by in range(0, bimg.get_height(), 6):
			for bx in range(0, bimg.get_width(), 6):
				total += 1
				if bimg.get_pixel(bx, by).a > 0.9:
					body += 1
		if float(body) / float(total) < 0.08:
			stripped = false
			print("       ! ", id, ": thân công trình bị gỡ mất (còn %d%%)" % roundi(100.0 * float(body) / float(total)))
	_check(stripped, "ảnh %d công trình không còn tấm nền dưới chân, thân công trình còn nguyên" % bmeta.size())

	print("Bệ phóng và tàu")
	var pad := Art.tex("launch_pad_empty")
	var both := Art.tex("launch_pad")
	_check(pad != null and both != null and pad.get_size() == both.get_size(), "ảnh bệ trống và ảnh bệ ghép sẵn tàu cùng khung")
	_check(_inside(Art.rocket_foot(), pad) and Art.rocket_foot().y < Art.building_anchor("launch_pad_empty").y + 1.0, "điểm đặt chân tàu nằm trên bệ, không thấp hơn tâm nền")
	var ships_ok := true
	var fit_ok := true
	var last_h := 0.0
	var grow_ok := true
	for sh in GameData.SHIPS:
		var id := String(sh.id)
		var t := Art.ship(id)
		if t == null or not _inside(Art.ship_foot(id), t) or Art.ship_foot(id).y < t.get_height() * 0.9:
			ships_ok = false
			continue
		# Đặt chân tàu vào bệ thì mũi tàu không được vượt quá mép trên của ảnh bệ quá xa (tàu to nhất cao gần bằng giàn phóng).
		if Art.rocket_foot().y - Art.ship_foot(id).y < -40.0:
			fit_ok = false
		if float(t.get_height()) <= last_h:
			grow_ok = false
		last_h = float(t.get_height())
	_check(ships_ok, "bốn tàu %s đều có ảnh, chân tàu ở sát đáy ảnh" % str(GameData.SHIPS.map(func(s: Dictionary) -> String: return String(s.id))))
	_check(fit_ok and grow_ok, "tàu đắt hơn thì cao hơn, và tàu to nhất vẫn đứng vừa trên bệ")

	print("Xe, khoang hồi về, kiện hàng")
	var objs_ok := true
	for key in ["rover_se", "rover_ne", "forklift", "capsule", "capsule_chute"]:
		var t := Art.tex(key)
		if t == null or not _inside(Art.foot(key), t) or not _inside(Art.ground_centre(key), t):
			objs_ok = false
			print("       ! thiếu hoặc sai điểm chạm đất: ", key)
	_check(objs_ok, "xe hai hướng, xe nâng, khoang hồi về và khoang treo dù có ảnh và điểm chạm đất")
	var crates_ok := true
	for type in GameData.CARGO_TYPES:
		if not Art.CRATES.has(type) or Art.crate(String(type)) == null:
			crates_ok = false
	_check(crates_ok, "mỗi loại hàng (%d loại) có ảnh kiện riêng" % GameData.CARGO_TYPES.size())

	print("Giao diện")
	var icons_ok := true
	var square_ok := true
	for kind in Art.ICONS:
		var t := Art.icon(String(kind))
		if t == null:
			icons_ok = false
			print("       ! thiếu biểu tượng: ", kind)
		elif t.get_width() != t.get_height() or not t.get_image().has_mipmaps():
			square_ok = false
	_check(icons_ok, "%d biểu tượng giao diện có ảnh" % Art.ICONS.size())
	_check(square_ok, "ảnh biểu tượng vuông (đã cắt sát) và có mipmap")
	_check(Art.icon("check") == null and Art.icon("close") == null, "dấu tích, dấu đóng, mũi tên vẫn vẽ bằng mã")
	var planets_ok := true
	for p in GameData.PLANETS:
		if Art.planet(String(p.id)) == null:
			planets_ok = false
			print("       ! thiếu ảnh điểm đến: ", p.id)
	_check(planets_ok, "cả %d điểm đến có ảnh" % GameData.PLANETS.size())
	_check(String(ProjectSettings.get_setting("application/config/icon", "")) == Art.DIR + "app_icon.png" and Art.has("app_icon"), "biểu tượng ứng dụng lấy từ bộ hình")

	print("Mẫu vật")
	var art_ok := true
	var missing: Array = []
	for p in GameData.PLANETS:
		for raw in p.items:
			var it := GameData.item(String(raw[0]))
			if String(it.art) == "":
				missing.append(String(it.id))
			elif Art.tex(String(it.art)) == null:
				art_ok = false
				print("       ! mẫu vật ", it.id, " trỏ tới ảnh không có: ", it.art)
	var keys_ok := true
	for id in GameData.ITEM_ART:
		if GameData.item(String(id)).is_empty():
			keys_ok = false
	_check(art_ok and keys_ok, "%d mẫu vật có ảnh trong bộ hình, ảnh nào cũng nạp được" % GameData.ITEM_ART.size())
	var used := {}
	for id in GameData.ITEM_ART:
		used[String(GameData.ITEM_ART[id])] = true
	_check(used.size() == GameData.ITEM_ART.size(), "mỗi mẫu vật một ảnh riêng, không món nào dùng chung ảnh")
	_check(missing.is_empty() and GameData.ITEM_ART.size() == GameData.item_count(), "không còn mẫu vật nào phải vẽ bằng mã (%s)" % ("đủ ảnh" if missing.is_empty() else ", ".join(missing)))
	var renamed_ok := true
	for old_id in GameData.ITEM_RENAMED:
		if not GameData.item(String(old_id)).is_empty() or GameData.item(String(GameData.ITEM_RENAMED[old_id])).is_empty():
			renamed_ok = false
	_check(renamed_ok, "năm id cũ đã bỏ, năm id mới có trong dữ liệu")

	print("Điểm giao của màn giao hàng")
	var sites_ok := true
	var site_count := 0
	for p in GameData.PLANETS:
		var names: Array = p.surface.sites
		var arts: Array = p.surface.get("site_art", [])
		if arts.size() != names.size():
			sites_ok = false
		for key in arts:
			site_count += 1
			var st := Art.site_tex(String(key))
			var full := Art.tex(String(key))
			if st == null or full == null or absi(st.get_width() * 2 - full.get_width()) > 1 or not _inside(Art.site_anchor(String(key)), st) or Art.site_key(String(key), 0) != String(key):
				sites_ok = false
				print("       ! điểm giao thiếu ảnh hoặc sai mốc: ", key)
	_check(sites_ok and site_count == 24, "cả %d điểm giao của sáu điểm đến có ảnh riêng (nửa cỡ, mốc đặt nằm trong ảnh)" % site_count)
	_check(is_equal_approx(Art.site_scale("control_tower", 192.0), 1.0) and is_equal_approx(Art.site_scale("research_lab", 144.0), 0.5), "tỉ lệ vẽ điểm giao tính theo cỡ nền: nền to thì thu nhỏ hơn để tấm nền rộng như nhau")
	# Ảnh điểm giao lấy từ ảnh đã gỡ tấm nền: điểm ngay dưới mốc đặt một chút (trước kia là mặt nền) nay trong suốt hoặc chỉ là bóng mờ.
	var img := Art.site_tex("control_tower").get_image()
	if img.is_compressed():
		img.decompress()
	var a := Art.site_anchor("control_tower")
	var c := img.get_pixel(int(a.x) - 60, int(a.y) + 4)
	_check(c.a < 0.6, "ảnh điểm giao cũng không còn tấm nền (alpha %.2f)" % c.a)

	print("Phần mở rộng: xe và chuyển động")
	var veh_ok := true
	for key in ["crew_rover_se", "mining_rover_se", "tanker_rover_se", "scout_drone"]:
		if Art.tex(key) == null or not _inside(Art.foot(key), Art.tex(key)):
			veh_ok = false
	_check(veh_ok, "bốn phương tiện mới có ảnh và điểm chạm đất")
	var anims: Dictionary = Art.meta().get("animations", {})
	var sheets_ok := true
	for an in anims:
		var sheet := Art.anim_tex(String(an))
		var info: Dictionary = anims[an]
		var box := Art.anim_bbox(String(an))
		if sheet == null or int(info.frame_count) != 12:
			sheets_ok = false
			continue
		var want := Vector2(float(info.frame_px[0]) * float(info.grid[0]), float(info.frame_px[1]) * float(info.grid[1]))
		if Vector2(sheet.get_size()) != want or box.size.x <= 1.0 or not Rect2(Vector2.ZERO, Art.anim_region(String(an), 0).size).encloses(box):
			sheets_ok = false
			print("       ! tấm chuyển động sai cỡ hoặc thiếu khung bao: ", an)
	_check(anims.size() == 12 and sheets_ok, "12 tấm chuyển động: mỗi tấm 12 khung, cỡ ảnh khớp lưới khung, có khung bao phần đặc")
	_check(Art.anim_region("wheel_dust", 5) == Rect2(304, 160, 304, 160) and Art.anim_frame("wheel_dust", 1.0) == 0 and Art.anim_frame("liftoff_dust", 9.0, false) == 11, "đọc khung theo hàng, lặp theo tốc độ của tấm, tấm phát một lần thì dừng ở khung cuối")
	var over_ok := true
	for b in ["communications_center", "power_plant", "hangar"]:
		var ov := Art.overlay_for(b)
		if ov.is_empty() or Art.tex(b) == null:
			over_ok = false
			continue
		var fsz := Art.anim_region(String(ov.anim), 0).size * float(ov.scale)
		if not Rect2(Vector2.ZERO, Vector2(Art.tex(b).get_size()) + Vector2(2, 2)).encloses(Rect2(ov.offset as Vector2, fsz)):
			over_ok = false
	_check(over_ok and Art.overlay_for("workshop").is_empty(), "ăng-ten, dãy pin và cửa kho có chỗ đặt trên đúng công trình của chúng, nằm gọn trong ảnh công trình")
	_check(Art.has("promo/loading"), "có tranh màn hình tải")

	print("")
	print("KẾT QUẢ: %s" % ("ĐẠT" if _fail == 0 else "%d LỖI" % _fail))
	quit(1 if _fail > 0 else 0)
