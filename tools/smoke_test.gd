extends SceneTree
## Chạy thử không giao diện:
##   godot --headless --path . -s res://tools/smoke_test.gd
## Kiểm tra giai đoạn 1 của docs/specs/tram-van-tai.md (TVT): bảng sức chở, đồng hồ ngày, bảng đơn, xe chở kiện,
## chất hàng lên tàu, phóng thật (trò giữ lực đẩy tự lái, tua nhanh), tiền công, thưởng đầy tàu, tiền đền, mẫu vật;
## và màn giao hàng (TVT mục 8.4): bản đồ bề mặt, hạ cánh, xe robot lấy và giao kiện, pin, đơn chưa giao về Kho.

const SEED := 20261205
var _fail := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok   ", msg)
	else:
		_fail += 1
		print("  FAIL ", msg)


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


## Chờ tới khi `cond` đúng, tối đa `secs` giây thực. Trả về true nếu điều kiện đã đúng.
func _until(cond: Callable, secs: float = 60.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		if float(Time.get_ticks_msec() - t0) > secs * 1000.0:
			return false
		await process_frame
	return true


func _order(game: Node, dest: String, slots: int, type: String = "normal", pay: int = -1, days: float = 5.0) -> int:
	var p: Dictionary = GameData.planet(dest)
	var o := {"id": int(game.s.next_id), "dest": dest, "type": type, "slots": slots, "name": "Thử", "at": "board",
		"pay": pay if pay >= 0 else slots * int(p.pay), "due": float(game.s.day) + days}
	game.s.next_id = int(game.s.next_id) + 1
	(game.s.board as Array).append(o)
	return int(o.id)


## Nhận đơn và đưa thẳng lên tàu (qua kho và xe), trả về id.
func _stage(game: Node, dest: String, slots: int, type: String = "normal") -> int:
	var id := _order(game, dest, slots, type)
	game.accept_order(id)
	game.rover_load(id)
	game.ship_load(id)
	return id


## Nạp nhiên liệu cho tàu đang dùng và coi như đã nạp xong (NP-R1, R2).
func _fuel(game: Node) -> void:
	game.buy_fuel()
	game.pump(GameData.FUEL_SECONDS + 1.0)


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.autosave = false    # không đụng tới file lưu thật của người chơi
	game.rng.seed = SEED
	game.dock_in_orbit = false   # các mục cũ thử màn bề mặt bằng tuyến Trạm quỹ đạo; thả hàng trên quỹ đạo thử riêng ở mục "Trên quỹ đạo"
	game.booster_enabled = false   # luật tầng 1 tự về có mục kiểm thử riêng
	game.wind_fixed = 10.0   # gió lặng cố định; thời tiết thật thử riêng ở mục "Ngày phóng"
	game.cheat = false
	game.new_game()
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _wait(3)
	var view: Control = main.view    # không ghi kiểu WorldView: script -s biên dịch trước khi autoload Game có mặt
	var surface: Control = main.surface
	var results: Array = []
	game.flight_done.connect(func(r: Dictionary) -> void: results.append(r))

	print("Sức chở (TVT mục 5)")
	var table := {
		"se": {"leo": 6, "moon": 3, "mars": 2, "venus": 2, "jupiter": 1, "mercury": 0},
		"cat": {"leo": 12, "moon": 7, "mars": 4, "venus": 4, "jupiter": 2, "mercury": 1},
		"ung": {"leo": 24, "moon": 14, "mars": 8, "venus": 8, "jupiter": 4, "mercury": 2},
		"bang": {"leo": 48, "moon": 28, "mars": 16, "venus": 16, "jupiter": 9, "mercury": 4},
	}
	var cap_ok := true
	for sh in table:
		for pl in table[sh]:
			if game.capacity(sh, pl) != int(table[sh][pl]):
				cap_ok = false
				print("       ! %s → %s: %d, bản thiết kế ghi %d" % [sh, pl, game.capacity(sh, pl), int(table[sh][pl])])
	_check(cap_ok, "bảng sức chở 4 tàu × 6 hành tinh khớp bản thiết kế")
	game.s.up.engine = 2
	_check(game.capacity("se", "moon") == 3 and game.capacity("ung", "leo") == 26, "Động cơ cấp 2: +10% hệ số tải (Thần Ưng lên Trạm quỹ đạo 26 ô)")
	game.s.up.engine = 0

	print("Ván mới")
	_check(int(game.s.level) == 1 and String(game.s.dest) == "leo" and String(game.s.ship) == "se", "bắt đầu ở cấp 1, tàu Chim Sẻ, điểm đến Trạm quỹ đạo")
	_check((game.s.board as Array).size() == 4, "bảng có 4 đơn đầu")
	var only_leo := true
	for o in game.s.board:
		if String(o.dest) != "leo" or int(o.slots) > 6:
			only_leo = false
	_check(only_leo, "cấp 1 chỉ có đơn tới Trạm quỹ đạo, vừa sức chở của Chim Sẻ")
	_check(game.launch_block() != "", "chưa chất hàng thì chưa phóng được")
	_check(not game.planet_unlocked(GameData.planet("moon")), "Mặt Trăng còn khoá")

	print("Đồng hồ (TVT mục 3)")
	(game.s.board as Array).clear()
	var d0: float = game.s.day
	game.tick(GameData.DAY_SECONDS)
	_check(is_equal_approx(float(game.s.day), d0 + 1.0), "%d giây thực = 1 ngày trạm" % int(GameData.DAY_SECONDS))
	var spawned: int = (game.s.board as Array).size()
	_check(spawned >= 1 and spawned <= 2, "mỗi ngày bổ sung 1–2 đơn (có %d)" % spawned)
	(game.s.board as Array).clear()
	var soon := _order(game, "leo", 1, "normal", -1, 0.4)
	game.tick(0.1)
	_check(game._find(game.s.board, soon).is_empty(), "đơn trên bảng còn chưa tới nửa ngày thì bị gỡ")
	var late := _order(game, "leo", 2, "normal", 100, 1.0)
	game.accept_order(late)
	var c0: int = game.s.coins
	game.tick(GameData.DAY_SECONDS * 1.1)
	_check(game.order(late).is_empty() and int(game.s.coins) == c0 - 20, "đơn đã nhận để quá hạn: mất 20% tiền công làm tiền cọc")
	(game.s.board as Array).clear()

	print("Nhận đơn, xe chở kiện (TVT-R24, R25)")
	var a := _order(game, "leo", 2, "normal", -1, 5.0)
	var b := _order(game, "leo", 3, "normal", -1, 5.1)
	var c := _order(game, "leo", 1, "normal", -1, 5.2)
	var d := _order(game, "leo", 2, "normal", -1, 5.3)    # hạn xa nhất nên nằm lại kho
	for id in [a, b, c, d]:
		game.accept_order(id)
	_check(game.at_depot().size() == 4 and (game.s.board as Array).is_empty(), "nhận 4 đơn: 4 kiện về Kho hàng")
	game.rover_load_all()
	_check(game.on_rover().size() == GameData.CARGO_BASE and game.at_depot().size() == 1, "xe chở tối đa %d kiện mỗi chuyến" % GameData.CARGO_BASE)
	_check(not game.rover_load(int(game.at_depot()[0].id)), "xe đầy thì không lấy thêm được")
	game.ship_load_all()
	_check(game.on_ship().size() == 3 and game.on_rover().is_empty(), "chất cả 3 kiện lên tàu")
	game.rover_load_all()
	var last: Dictionary = game.on_rover()[0]
	var used: int = game.ship_used()
	_check(used + int(last.slots) > 6 and game.load_block(last) == "Hết chỗ", "tàu 6 ô đã có %d ô: kiện %d ô báo hết chỗ" % [used, int(last.slots)])
	game.set_dest("moon")
	_check(String(game.s.dest) == "leo", "tàu đang có hàng thì không đổi điểm đến")
	game.drop_order(int(last.id))
	_check(game.order(int(last.id)).is_empty(), "bỏ đơn đã nhận")

	print("Lái xe tới trạm")
	_check(view.near_station() == "pad", "xe xuất phát ở cửa bệ phóng")
	view.go_station("quest")
	var frames := 0
	while (view.near_station() != "quest" or view.is_moving()) and frames < 1800:
		await process_frame
		frames += 1
	await _wait(3)
	_check(main._open == "orders", "tới Đài chỉ huy thì mở bảng đơn (%d khung)" % frames)
	var day_open: float = game.s.day
	await _wait(20)
	_check(is_equal_approx(float(game.s.day), day_open), "mở thẻ thì đồng hồ trạm dừng")
	main.close_panel()
	await _wait(20)
	_check(float(game.s.day) > day_open, "đóng thẻ thì đồng hồ chạy tiếp")
	view.go_station("pad")
	frames = 0
	while (view.near_station() != "pad" or view.is_moving()) and frames < 1800:
		await process_frame
		frames += 1
	await _wait(3)
	_check(main._open == "launch", "quay lại bệ thì mở thẻ Bệ phóng")

	print("Phóng, hạ cánh, giao hàng (TVT mục 8.4)")
	var pay_sum := 0
	for o in game.on_ship():
		pay_sum += int(o.pay)
	var full: bool = float(game.ship_used()) / 6.0 >= GameData.FULL_RATIO
	var n_loaded: int = game.on_ship().size()
	var coins0: int = game.s.coins
	view.auto_pilot = true
	surface.auto_pilot = true
	surface.time_scale = 6.0
	_fuel(game)
	game.start_launch()
	_check(game.launching and view.running and main._open == "", "đang phóng, thẻ đóng lại")
	var day_launch: float = game.s.day
	view.time_scale = 6.0
	await _until(func() -> bool: return game.in_mission() or not game.launching, 240.0)   # có thêm chặng bay và đốt lên quỹ đạo nên lâu hơn
	_check(game.in_mission() and surface.visible and not view.visible, "lên tới nơi: cảnh căn cứ nhường chỗ cho màn giao hàng")
	_check(int(game.s.coins) == coins0 and game.on_ship().size() == n_loaded, "chưa giao thì chưa có tiền, kiện vẫn trên tàu")
	_check(not main._hud.visible, "HUD căn cứ ẩn trong màn giao hàng")
	main.open_panel("phone")
	_check(main._open == "", "đang ở hành tinh thì không mở được thẻ của căn cứ")
	await _until(func() -> bool: return not game.in_mission() or String(game.mission.landing) != "")
	_check(game.in_mission() and String(game.mission.landing) == "soft", "tự lái hãm đúng lúc: hạ cánh êm")
	await _until(func() -> bool: return not game.launching, 240.0)
	_check(not game.launching and not game.in_mission() and view.visible and not surface.visible, "giao xong: tàu rời hành tinh, về lại cảnh căn cứ")
	_check(is_equal_approx(float(game.s.day), day_launch), "đang phóng và đang giao hàng thì đồng hồ trạm dừng")
	var bonus := roundi(float(pay_sum) * GameData.FULL_BONUS) if full else 0
	var soft := roundi(float(pay_sum) * GameData.SOFT_BONUS)
	_check(int(game.s.coins) == coins0 + pay_sum + bonus + soft, "giao %d đơn: +%d xu tiền công, +%d xu thưởng đầy tàu, +%d xu thưởng hạ cánh êm" % [n_loaded, pay_sum, bonus, soft])
	_check(game.on_ship().is_empty() and int(game.s.delivered) == n_loaded, "tàu trống lại, đã giao %d đơn" % n_loaded)
	_check(not results.is_empty() and (results[-1].returned as Array).is_empty() and String(results[-1].landing) == "soft", "thẻ kết quả: không đơn nào phải về Kho")
	await _wait(3)
	_check(main._open == "result", "hiện thẻ kết quả chuyến")
	main.close_panel()
	_check((game.s.drops as Array).size() == 1, "tàu gửi về một khoang mẫu vật")

	print("Nhặt mẫu vật (TVT-R27)")
	var drop: Dictionary = game.s.drops[0]
	_check(view._free(Vector2i(int(drop.x), int(drop.y))), "khoang rơi vào ô xe tới được")
	view._drop_age[int(drop.id)] = 99.0
	coins0 = game.s.coins
	view.go_drop(int(drop.id))
	frames = 0
	while not (game.s.drops as Array).is_empty() and frames < 1500:
		await process_frame
		frames += 1
	_check((game.s.drops as Array).is_empty() and game.found_total() == 1, "lái xe tới thì nhặt được, ghi vào bộ sưu tập (%d khung)" % frames)
	_check(int(game.s.coins) == coins0 + int(drop.value), "mẫu vật thưởng %d xu" % int(drop.value))
	await _wait(3)
	_check(main._catch_open, "hiện thẻ mẫu vật")

	print("Phóng hỏng (TVT-R28)")
	(game.s.accepted as Array).clear()
	_stage(game, "leo", 2)
	_stage(game, "leo", 1)
	game.s.coins = 500
	view.auto_pilot = false
	_fuel(game)
	game.start_launch()
	view.time_scale = 6.0
	frames = 0
	while game.launching and frames < 6000:
		await process_frame
		frames += 1
	_check(int(game.s.coins) == 500 - 30 and (game.s.accepted as Array).is_empty(), "không giữ lực đẩy: mất hàng, đền 50% tiền công (30 xu)")
	_check((game.s.drops as Array).is_empty(), "phóng hỏng thì không có khoang mẫu vật")
	main.close_panel()

	print("Xe robot hết pin giữa chừng (TVT-R38)")
	(game.s.accepted as Array).clear()
	_stage(game, "leo", 1)
	_stage(game, "leo", 1)
	_stage(game, "leo", 1)
	game.s.coins = 0
	view.auto_pilot = true
	_fuel(game)
	game.start_launch()
	view.time_scale = 6.0
	await _until(func() -> bool: return not game.launching or (game.in_mission() and game.mission_count(-1, "truck") > 0))
	_check(game.in_mission() and surface.stage() == "drive" and game.mission_count(-1, "truck") == 3, "tàu đáp xong thì xe robot lăn bánh, lấy 3 kiện ở cửa tàu")
	# Lái tay xe robot bằng cần lái: đi đúng hướng đẩy, pin hao theo quãng đường thật.
	surface.auto_pilot = false
	surface._path.clear()
	await _wait(2)
	var sj_from: Vector2 = surface._truck
	var sj_map: SurfaceMap = game.mission.map
	var sj_g := Vector2.ZERO
	for sdir in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
		var s1: Vector2 = sj_from + (sdir as Vector2)
		var s2: Vector2 = sj_from + (sdir as Vector2) * 2.0
		if sj_g == Vector2.ZERO and sj_map.is_free(Vector2i(floori(s1.x), floori(s1.y))) and sj_map.is_free(Vector2i(floori(s2.x), floori(s2.y))):
			sj_g = sdir
	var sj_bat: float = game.mission.battery
	main._joy._held = true
	main._joy._aim(main._joy.size * 0.5 + Vector2((sj_g.x - sj_g.y) * 48.0, (sj_g.x + sj_g.y) * 24.0).normalized() * 90.0)
	await _until(func() -> bool: return (surface._truck - sj_from).length() > 0.8, 5.0)
	main._joy._release()
	await _wait(2)
	var sj_d: Vector2 = surface._truck - sj_from
	var sj_used: float = sj_bat - float(game.mission.battery)
	_check(main._joy.visible and sj_g != Vector2.ZERO and sj_d.normalized().dot(sj_g) > 0.99 and sj_d.length() > 0.8, "cần lái hiện lúc lái xe robot; đẩy cần thì xe đi đúng hướng đó")
	_check(absf(sj_used - sj_d.length()) < 0.02, "lái tay vẫn hao pin theo quãng đường (đi %.2f ô, hao %.2f ô pin)" % [sj_d.length(), sj_used])
	surface.auto_pilot = true
	game.mission.battery = 0.4
	await _until(func() -> bool: return not game.launching, 120.0)
	_check(not game.launching and game.at_depot().size() == 3 and int(game.s.coins) == 0, "hết pin: tàu thu xe, 3 kiện về Kho, không có tiền công")
	_check((results[-1].returned as Array).size() == 3 and bool(results[-1].ok) and int(results[-1].fee) == 0, "kiện về Kho không bị tính là mất, không phải đền")
	_check((game.s.drops as Array).is_empty(), "không giao được đơn nào thì không có khoang mẫu vật")
	await _wait(3)
	main.close_panel()
	view.auto_pilot = false

	print("Bản đồ bề mặt (TVT-R36)")
	var map_rng := RandomNumberGenerator.new()
	var map_ok := true
	for pl in GameData.PLANETS:
		for k in 40:
			map_rng.seed = 1000 + k
			var sm := SurfaceMap.generate(pl, GameData.SITE_MAX, map_rng)
			var doors: Array = [sm.door]
			if sm.sites.size() != GameData.SITE_MAX:
				map_ok = false
			for st in sm.sites:
				if not sm.is_free(st.door) or doors.has(st.door) or sm.path_len(sm.door, st.door) <= 0.0:
					map_ok = false
					print("       ! %s, hạt giống %d: điểm giao %s không tới được" % [pl.id, 1000 + k, st.name])
				doors.append(st.door)
	_check(map_ok, "240 bản đồ (6 hành tinh × 40): đủ 4 điểm giao, cửa nào xe cũng tới được từ tàu")

	print("Luật màn giao hàng (TVT-R35…R39)")
	(game.s.accepted as Array).clear()
	var g1 := _stage(game, "leo", 1)
	_stage(game, "leo", 2)
	_stage(game, "leo", 1)
	_stage(game, "leo", 1)
	game.s.coins = 0
	game.launching = true
	game.begin_mission({"dest": "leo", "full": false, "item": "", "fuel": 0})
	var mm: Dictionary = game.mission
	var smap: SurfaceMap = mm.map
	var counts: Array = [0, 0, 0, 0]
	for id in mm.site_of:
		counts[int(mm.site_of[id])] += 1
	_check(smap.sites.size() == 4 and counts == [1, 1, 1, 1], "4 đơn trên tàu: 4 điểm giao, mỗi điểm một kiện")
	var plan: float = smap.plan_length(counts, GameData.CARGO_BASE)
	_check(plan > 0.0 and float(mm.battery_max) >= plan * 1.5, "pin đủ cho kế hoạch giao thông thường, dư ít nhất 50%% ở môi trường bậc 1 (%d ô pin, kế hoạch %.1f ô)" % [int(mm.battery_max), plan])
	game.mission_landed("hard")
	_check(is_equal_approx(float(mm.battery), floorf(float(mm.battery_max) * GameData.HARD_BATTERY)), "hạ cánh mạnh: xe chỉ còn %d%% pin" % roundi(GameData.HARD_BATTERY * 100.0))
	game.mission_landed("soft")
	_check(String(mm.landing) == "hard", "kết quả hạ cánh chỉ ghi một lần")
	_check(game.mission_take() == GameData.CARGO_BASE and game.mission_count(-1, "ship") == 1, "xe robot lấy tối đa %d kiện mỗi lượt" % GameData.CARGO_BASE)
	_check(game.mission_take() == 0, "xe đầy thì không lấy thêm")
	var rest_site := -1
	for o in game.on_ship():
		if not (mm.truck as Array).has(int(o.id)):
			rest_site = int(mm.site_of[int(o.id)])
	_check(rest_site == smap.sites_by_distance()[3], "kiện nằm lại tàu là kiện của điểm giao xa tàu nhất")
	_check(game.mission_deliver(rest_site) == 0, "tới điểm giao mà xe không chở kiện của nó thì không giao gì")
	var first_id: int = mm.truck[0]
	var first_pay := int(game.order(first_id).pay)
	_check(game.mission_deliver(int(mm.site_of[first_id])) == 1 and game.mission_count(-1, "done") == 1 and not game.mission_complete(), "tới đúng điểm thì giao kiện của điểm đó")
	var b0: float = mm.battery
	_check(game.mission_drain(1.5) and is_equal_approx(float(mm.battery), b0 - 1.5), "đi 1,5 ô tốn 1,5 ô pin")
	_check(not game.mission_drain(999.0) and float(mm.battery) == 0.0, "hết pin")
	game.finish_mission(Vector2i(20, 30))
	_check(int(game.s.coins) == first_pay and game.at_depot().size() == 3 and (game.s.accepted as Array).size() == 3, "giao 1 trên 4 đơn: nhận tiền công 1 đơn, 3 kiện về Kho")
	_check(int(results[-1].soft) == 0 and int(results[-1].bonus) == 0 and String(results[-1].landing) == "hard", "hạ cánh mạnh thì không có thưởng hạ cánh êm")
	_check(game.order(g1).is_empty() == (first_id == g1), "đơn đã giao rời danh sách, đơn chưa giao còn nguyên")
	# Giao hết, đầy tàu, hạ cánh êm: tiền công + 25% + 10%.
	(game.s.accepted as Array).clear()
	_stage(game, "leo", 3)
	_stage(game, "leo", 3)
	game.s.coins = 0
	game.launching = true
	game.begin_mission({"dest": "leo", "full": true, "item": "l_bolt", "fuel": 0})
	game.mission_landed("soft")
	game.mission_take()
	for i in (game.mission.map as SurfaceMap).sites.size():
		game.mission_deliver(i)
	_check(game.mission_complete(), "giao đủ mọi kiện")
	game.finish_mission(Vector2i(20, 30))
	_check(int(game.s.coins) == 120 + 30 + 12, "giao hết, đầy tàu, hạ cánh êm: 120 xu + 25% + 10% = 162 xu")
	_check((game.s.drops as Array).size() == 1, "có giao được thì có khoang mẫu vật")
	(game.s.drops as Array).clear()
	# Thưởng đầy tàu chỉ tính khi giao hết.
	_stage(game, "leo", 3)
	_stage(game, "leo", 3)
	game.s.coins = 0
	game.launching = true
	game.begin_mission({"dest": "leo", "full": true, "item": "", "fuel": 0})
	game.mission_landed("auto")
	game.mission_take()
	game.mission_deliver(0)
	game.finish_mission(Vector2i(20, 30))
	_check(int(game.s.coins) == 60 and game.at_depot().size() == 1, "tàu đầy nhưng chỉ giao 1 trên 2: 60 xu, không thưởng đầy tàu")
	# Vỡ tàu lúc hạ cánh (TVT-R31).
	(game.s.accepted as Array).clear()
	_stage(game, "leo", 2)
	game.s.coins = 100
	game.launching = true
	game.begin_mission({"dest": "leo", "full": false, "item": "l_bolt", "fuel": 0})
	game.mission_landed("crash")
	game.finish_mission(Vector2i(20, 30))
	_check(int(game.s.coins) == 80 and (game.s.accepted as Array).is_empty() and not bool(results[-1].ok), "vỡ tàu: mất hàng, đền 50% tiền công (20 xu)")
	_check((game.s.drops as Array).is_empty(), "vỡ tàu thì không có khoang mẫu vật")
	# Thông số hạ cánh.
	var lp_leo: Dictionary = game.landing_params("leo")
	var lp_moon: Dictionary = game.landing_params("moon")
	_check(String(lp_leo.kind) == "dock" and String(lp_moon.kind) == "vacuum", "Trạm quỹ đạo là ghép nối, Mặt Trăng là hạ cánh không khí quyển")
	_check(float(lp_moon.v_soft) < float(lp_leo.v_soft) and float(lp_moon.fuel) < float(lp_leo.fuel) and float(lp_moon.g) > float(lp_leo.g), "Mặt Trăng (hạ cánh bậc 3): vùng êm hẹp hơn, rơi nhanh hơn, nhiên liệu hãm ít hơn")
	_check(is_equal_approx(float(game.landing_params("moon", true).v_soft), float(lp_moon.v_soft) * 1.5), "chip dẫn đường: vùng êm rộng gấp rưỡi")
	_check(is_equal_approx(game.auto_land_chance("leo"), 0.95) and is_equal_approx(game.auto_land_chance("moon"), 0.71), "tàu tự hạ cánh: 95% ở Trạm quỹ đạo, 71% ở Mặt Trăng (TVT-R30)")
	game.s.up.nav = 2
	_check(is_equal_approx(game.auto_land_chance("moon"), 0.81) and is_equal_approx(game.auto_land_chance("leo"), 0.98) and float(game.landing_params("moon").v_soft) > float(lp_moon.v_soft), "Dẫn đường cấp 2: +10% tự hạ cánh (tối đa 98%), vùng êm rộng hơn")
	game.s.up.nav = 0
	(game.s.accepted as Array).clear()

	print("Luật")
	# Thưởng đầy tàu: 5/6 ô chưa đủ 90%, 6/6 ô thì đủ.
	_stage(game, "leo", 3)
	_stage(game, "leo", 2)
	game.s.coins = 0
	game.launching = true
	game.finish_launch({"dest": "leo", "full": float(game.ship_used()) / 6.0 >= GameData.FULL_RATIO, "item": ""}, true, Vector2i(20, 30))
	_check(int(game.s.coins) == 100, "5/6 ô: tiền công 100 xu, không thưởng")
	_stage(game, "leo", 3)
	_stage(game, "leo", 3)
	game.s.coins = 0
	var easy: Dictionary = game.launch_params("leo", 0.5)
	var packed: Dictionary = game.launch_params("leo", 1.0)
	game.launching = true
	game.finish_launch({"dest": "leo", "full": true, "item": ""}, true, Vector2i(20, 30))
	_check(int(game.s.coins) == 150, "6/6 ô: tiền công 120 xu + thưởng đầy tàu 25% = 150 xu")
	_check(float(packed.hw) < float(easy.hw), "tàu chất đầy thì vùng xanh hẹp hơn")
	var far: Dictionary = game.launch_params("mercury", 0.5)
	_check(float(far.hw) < float(easy.hw) and float(far.zspeed) > float(easy.zspeed) and float(far.duration) > float(easy.duration), "hành tinh tốn năng lượng: vùng xanh hẹp hơn, trôi nhanh hơn, phải giữ lâu hơn")
	_check(is_equal_approx(float(game.launch_params("leo", 0.5, true).hw), float(easy.hw) * 1.5), "chip dẫn đường: vùng xanh rộng gấp rưỡi")
	# Lên cấp mở Mặt Trăng.
	game.s.level = 1
	game.s.xp = 0
	game._add_xp(GameData.xp_need(1) + GameData.xp_need(2))
	_check(int(game.s.level) == 3 and game.planet_unlocked(GameData.planet("moon")), "đủ kinh nghiệm lên cấp 3, mở Mặt Trăng")
	var moon_seen := false
	for i in 60:
		if String(game._gen_order().dest) == "moon":
			moon_seen = true
	_check(moon_seen, "từ cấp 3 bảng có đơn tới Mặt Trăng")
	game.set_dest("moon")
	_check(String(game.s.dest) == "moon" and game.cap_now() == 3 and game.fuel_cost() == 20, "Chim Sẻ tới Mặt Trăng: 3 ô, nhiên liệu 20 xu (10% của 3 × 65)")
	var big := _order(game, "moon", 4, "bulky")
	game.accept_order(big)
	game.rover_load(big)
	_check(game.load_block(game.order(big)) == "Hết chỗ", "kiện cồng kềnh 4 ô không lên được Chim Sẻ đi Mặt Trăng")
	var wrong := _order(game, "leo", 1)
	game.accept_order(wrong)
	game.rover_load(wrong)
	_check(String(game.load_block(game.order(wrong))).begins_with("Đi "), "kiện đi Trạm quỹ đạo không chất lên chuyến Mặt Trăng")
	game.set_dest("mars")
	_check(game.launch_block() == "Tuyến này chưa mở", "sao Hỏa (cần cửa sổ phóng) chưa mở ở giai đoạn 1")
	game.set_dest("moon")
	# Mua tàu.
	game.s.coins = 1000
	game.buy_ship("cat")
	_check(not game.owns_ship("cat"), "thiếu xu thì không mua được Chim Cắt")
	game.s.coins = 1500
	game.buy_ship("cat")
	_check(game.owns_ship("cat") and String(game.s.ship) == "cat" and game.cap_now() == 7, "mua Chim Cắt: tới Mặt Trăng 7 ô")
	_check(game.load_block(game.order(big)) == "", "giờ kiện cồng kềnh lên được tàu")
	(game.s.accepted as Array).clear()
	# Nâng cấp, nhiệm vụ.
	game.s.coins = 100
	game.upgrade("cargo")
	_check(game.up("cargo") == 1 and int(game.s.coins) == 20 and game.cargo_cap() == GameData.CARGO_BASE + 1, "nâng Thùng xe: −80 xu, chở thêm 1 kiện")
	game.s.quests[0] = {"kind": "deliver", "have": 0, "need": 1, "arg": "moon", "gems": 2, "coins": 20, "xp": 15, "text": "thử"}
	var gems0: int = game.s.gems
	game.claim_quest(0)
	_check(int(game.s.gems) == gems0, "nhiệm vụ chưa xong thì chưa nhận thưởng")
	_stage(game, "moon", 2)
	game.launching = true
	game.finish_launch({"dest": "moon", "full": false, "item": ""}, true, Vector2i(20, 30))
	_check(game.quest_done(game.s.quests[0]), "giao một đơn tới Mặt Trăng làm xong nhiệm vụ giao hàng")
	game.claim_quest(0)
	_check(int(game.s.gems) == gems0 + 2 and (game.s.quests as Array).size() == GameData.QUEST_SLOTS, "nhận thưởng +2 ngọc, có nhiệm vụ mới thay vào")

	print("Giao diện")
	main._catch_open = false
	for id in ["launch", "depot", "rover", "shop", "orders", "orders_view", "album", "phone", "result", "press"]:
		main.open_panel(id)
		await _wait(2)
	main.set_orders_tab("quests")
	main.set_album_tab("moon")
	await _wait(2)
	main.close_panel()
	_check(main._open == "", "mở và đóng được mọi thẻ")
	main.open_panel("launch")
	await _wait(3)
	var pinned: Array = main._footer.get_children()
	_check(main._footer.visible and pinned.size() == 2 and (pinned[0] is Button) and String(pinned[0].text) == "PHÓNG", "thẻ Bệ phóng: nút PHÓNG và dòng nhiên liệu nằm ở đáy thẻ, ngoài vùng cuộn")
	main.open_panel("phone")
	await _wait(3)
	_check(not main._footer.visible and main._footer.get_child_count() == 0, "thẻ không có nút chính thì đáy thẻ ẩn")
	main.close_panel()

	print("Lưu / tải")
	game.autosave = true
	var real: String = game.SAVE_PATH
	var had := FileAccess.file_exists(real)
	var backup := FileAccess.get_file_as_bytes(real) if had else PackedByteArray()
	game.s.coins = 1234
	game.save_game()
	game.s.coins = 1
	_check(game.load_game() and int(game.s.coins) == 1234 and float(game.s.day) > 1.0, "lưu và tải giữ nguyên số xu và ngày trạm")
	# File lưu phiên bản 3 (trước khi có bãi phế liệu): nạp lên phải giữ ván và có thêm bãi.
	var old_save: Dictionary = (game.s as Dictionary).duplicate(true)
	for k in ["heaps", "zone_total", "cubes", "load", "salvaged"]:
		old_save.erase(k)
	old_save.v = 3
	var fw := FileAccess.open(real, FileAccess.WRITE)
	fw.store_var(old_save)
	fw.close()
	_check(game.load_game() and int(game.s.v) == 4 and int(game.s.coins) == 1234 and (game.s.heaps as Array).size() == 76 and int(game.s.cubes) == 0,
		"file lưu phiên bản 3 nạp lên: giữ nguyên ván, thêm 76 đống phế liệu và kho khối ép rỗng")
	# File lưu cũ còn id của năm mẫu vật đã đổi: nạp lên phải chuyển sang id mới.
	var album_before: Dictionary = (game.s.album as Dictionary).duplicate(true)
	var drops_before: Array = (game.s.drops as Array).duplicate(true)
	game.s.album["l_hitch"] = {"n": 2, "best": 45.0}
	game.s.album["m_flag"] = {"n": 1, "best": 2.5}
	(game.s.drops as Array).append({"id": 9001, "item": "r_worm", "dest": "mars", "mass": 300.0, "value": 10, "x": 20, "y": 20})
	game.save_game()
	game.load_game()
	var al: Dictionary = game.s.album
	_check(not al.has("l_hitch") and al.has("l_meteoroid") and int(al["l_meteoroid"].n) == 2 and float(al["l_meteoroid"].best) <= 0.2, "file lưu cũ: Kẻ quá giang quỹ đạo thành Mảnh thiên thạch vi mô, giữ số lần, kỷ lục kẹp về khoảng mới")
	_check(not al.has("m_flag") and float(al["m_anorthosite"].best) == 2.5, "file lưu cũ: Lá cờ bạc màu thành Đá anorthosit, giữ kỷ lục")
	_check(String(game.drop_by_id(9001).item) == "r_meteorite", "khoang hồi về còn nằm ngoài bãi cũng đổi sang mẫu mới")
	var all_known := true
	for id in al:
		if GameData.item(String(id)).is_empty():
			all_known = false
	_check(all_known and GameData.item_count() == 24, "mọi mẫu trong bộ sưu tập đều có trong dữ liệu (24 mẫu vật)")
	game.s.album = album_before
	game.s.drops = drops_before
	if had:
		var f := FileAccess.open(real, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(real))
	game.autosave = false

	print("Việc kế tiếp trên HUD")
	game.new_game()
	var st: Dictionary = game.next_step()
	_check(String(st.station) == "quest" and not bool(st.urgent), "ván mới: nhắc tới Đài chỉ huy nhận đơn")
	var first: Dictionary = game.s.board[0]
	var oid := int(first.id)
	game.accept_order(oid)
	st = game.next_step()
	_check(String(st.station) == "sell" and String(st.icon) == "box", "đã nhận đơn: nhắc ra Kho hàng lấy kiện")
	game.rover_load(oid)
	st = game.next_step()
	_check(String(st.station) == "pad" and String(st.text).begins_with("Chở 1 kiện"), "kiện trên xe: nhắc chở ra Bệ phóng")
	game.s.dest = String(first.dest)
	game.ship_load(oid)
	st = game.next_step()
	_check(String(st.station) == "fuel" and String(st.icon) == "fuel", "kiện đã lên tàu, chưa có nhiên liệu: nhắc ra Kho nhiên liệu (NP mục 4)")
	_fuel(game)
	st = game.next_step()
	_check(String(st.station) == "pad" and String(st.text).begins_with("Tàu đã có 1 kiện"), "đã nạp nhiên liệu: nhắc ra Bệ phóng để phóng")
	for o in game.s.accepted:
		o.due = float(game.s.day) + 0.4
	st = game.next_step()
	_check(bool(st.urgent) and String(st.text).begins_with("Còn nửa ngày!"), "đơn còn chưa tới một ngày: ô nhắc việc chuyển sang báo gấp")
	game.s.accepted = []
	game.s.board = []
	st = game.next_step()
	_check(String(st.station) == "" and int(st.heap) >= 0 and String(st.text) == "Gom phế liệu ở Khu kho bãi", "hết việc vận tải: nhắc ra bãi gom phế liệu ở khu đã mở")
	game.s.load = 2
	st = game.next_step()
	_check(String(st.station) == "press" and String(st.text).begins_with("Chở 2 tải"), "phế liệu trên xe: nhắc chở ra Trạm ép")
	game.s.load = 0
	game.s.heaps = []
	st = game.next_step()
	_check(String(st.station) == "" and int(st.drop) == -1 and int(st.heap) == -1 and String(st.icon) == "calendar", "không còn việc gì, bãi cũng hết: nhắc chờ sang ngày")

	print("Bãi phế liệu (BPL bước 1a)")
	game.new_game()
	var zones: Array = game.salvage_zones()
	_check(zones.size() == 4 and int(zones[0].level) == 1 and int(zones[1].level) == 2 and int(zones[2].level) == 3 and int(zones[3].level) == 4, "bốn khu bãi, mở ở cấp 1 tới 4")
	var total_heaps := 0
	var total_loads := 0
	var counts_ok := true
	var inside := true
	for z in zones:
		var hs: Array = game.heaps_in(String(z.key))
		if hs.size() != int(z.heaps) or game.zone_progress(String(z.key)) != Vector2i(0, int(z.heaps)):
			counts_ok = false
		for h in hs:
			total_loads += int(h.left)
			if not (z.rect as Rect2i).has_point(Vector2i(int(h.x), int(h.y))) or int(h.left) < 1 or int(h.left) > 3:
				inside = false
		total_heaps += hs.size()
	_check(counts_ok and total_heaps == 76, "ván mới có đủ 76 đống (18, 18, 20, 20), tiến độ mỗi khu bắt đầu từ 0")
	_check(inside and total_loads >= 100 and total_loads <= 152, "đống nằm trong khu của nó, cỡ 1 tới 3; tổng %d tải (BPL-R18 kỳ vọng khoảng 125)" % total_loads)
	_check(view._doors.has("press") and view._free(view._doors["press"]) and view._heap_solid.size() == 76, "Trạm ép có cửa đi tới được; 76 ô có đống là vật cản của xe")
	game.s.level = 4
	var reach := true
	for h in game.s.heaps:
		if not view.go_heap(int(h.id)):
			reach = false
	_check(reach, "xe tìm được đường tới cạnh cả 76 đống (không đống nào bị vây kín)")
	game.s.level = 1
	view._path.clear()
	view._goal_heap = -1
	var locked: Dictionary = game.heaps_in("z2")[0]
	_check(not game.gather(int(locked.id)) and String(game.gather_block(int(locked.id))).contains("cấp 2") and not view.go_heap(int(locked.id)), "khu chưa mở thì không gom được, và nói rõ mở ở cấp mấy")
	var xp0 := int(game.s.xp)
	var got := 0
	for h in game.heaps_in("z1").duplicate():
		while game.gather(int(h.id)):
			got += 1
		if game.rover_used() >= game.cargo_cap():
			break
	var z1_left: Array = game.heaps_in("z1")
	_check(got == GameData.CARGO_BASE and int(game.s.load) == GameData.CARGO_BASE and String(game.gather_block(int(z1_left[0].id))).begins_with("Thùng xe đầy"), "gom đủ %d tải thì thùng xe đầy và dừng (BPL-R11)" % GameData.CARGO_BASE)
	_check(int(game.s.xp) - xp0 == got, "mỗi tải cho 1 kinh nghiệm (BPL-R12)")
	var prog: Vector2i = game.zone_progress("z1")
	_check(prog.y == 18 and prog.x == 18 - z1_left.size() and view._heap_solid.size() == (game.s.heaps as Array).size(), "đống gom hết tải thì biến mất, ô đó đi lại được, tiến độ khu tăng theo")
	main._on_near_changed("press")
	main._refresh()
	_check(int(game.s.cubes) == got and int(game.s.load) == 0 and main._cube_pill.visible, "xe tới Trạm ép: %d tải thành %d khối, ô khối ép hiện trên HUD (BPL-R14, R15)" % [got, got])
	var crate: Dictionary = game.s.board[0]
	game.accept_order(int(crate.id))
	game.rover_load(int(crate.id))
	var more := 0
	for h in game.heaps_in("z1").duplicate():
		while game.gather(int(h.id)):
			more += 1
		if game.rover_used() >= game.cargo_cap():
			break
	_check(more == GameData.CARGO_BASE - 1, "kiện hàng chiếm một chỗ trên thùng: chỉ gom thêm được %d tải" % (GameData.CARGO_BASE - 1))
	_check(game.compact() == more and game.on_rover().size() == 1 and int(game.s.cubes) == got + more, "ép phế liệu không đụng tới kiện hàng trên xe")
	game.s.accepted = []
	game.s.heaps = (game.s.heaps as Array).filter(func(h: Dictionary) -> bool: return String(h.zone) != "z1")
	game.tick(GameData.DAY_SECONDS * 1.01)
	var fresh: Array = game.heaps_in("z1")
	_check(fresh.size() == 1 and int(fresh[0].left) == 1 and not bool(fresh[0].first) and game.zone_progress("z1") == Vector2i(18, 18) and game.heaps_in("z2").size() == 18,
		"sang ngày: khu đã mở sinh thêm một đống cỡ 1, không tính vào tiến độ; khu chưa mở không sinh thêm (BPL-R13)")
	for i in 9:
		game.tick(GameData.DAY_SECONDS * 1.01)
	_check(game.heaps_in("z1").size() == GameData.HEAP_DAILY_CAP, "khu có đủ %d đống thì không sinh thêm" % GameData.HEAP_DAILY_CAP)

	print("Khôi phục công trình cũ (BPL bước 1b)")
	game.new_game()
	var sum_cubes := 0
	var table_ok := true
	var map_now := GameMap.load_map(GameData.MAP_ID)
	for entry in GameData.RESTORE:
		sum_cubes += int(entry.cubes)
		var zr: Rect2i = game.salvage_zone(String(entry.zone)).rect
		var placed := false
		for act in map_now.actors_of("building"):
			if String(act.Building) == String(entry.id) and zr.encloses(Rect2i(Vector2i(act.Location as Vector2), Vector2i(act.Size as Vector2))):
				placed = true
		if not placed or BuildingCatalog.get_def(StringName(String(entry.id))) == null:
			table_ok = false
	_check(GameData.RESTORE.size() == 7 and sum_cubes == 124 and table_ok, "bảy công trình, tổng 124 khối ép, mỗi cái nằm đúng khu của nó trên bản đồ (BPL-R18)")
	_check(String(game.restore_block("power_plant")) == "Thiếu 10 khối ép" and not game.restore("power_plant"), "chưa có khối ép thì không khôi phục được")
	game.s.cubes = 10
	_check(String(game.restore_block("power_plant")) == "Thiếu 40 xu", "đủ khối mà thiếu xu thì nói rõ thiếu bao nhiêu")
	game.s.coins = 500
	var nudge: Dictionary = game.next_step()
	_check(String(nudge.station) == "press" and String(nudge.text) == "Đủ khối ép: khôi phục Nhà máy điện", "đủ khối và xu: ô việc kế tiếp nhắc khôi phục")
	var speed0: float = game.rover_speed_mult()
	_check(game.restore("power_plant") and int(game.s.cubes) == 0 and int(game.s.coins) == 400 and game.restored("power_plant") and not game.restore("power_plant"),
		"khôi phục trừ đúng 10 khối và 100 xu; không khôi phục được lần hai (BPL-R17)")
	_check(is_equal_approx(speed0, 1.0) and is_equal_approx(game.rover_speed_mult(), 1.15), "Nhà máy điện: xe chạy nhanh hơn 15%")
	game.s.cubes = 200
	game.s.coins = 100000
	var cap0: int = game.cargo_cap()
	_check(game.restore("cargo_hub") and game.cargo_cap() == cap0 + 1, "Trung tâm hàng hóa: thùng xe thêm 1 chỗ")
	_check(String(game.restore_block("operations_center")).contains("cấp 2") and not game.restore("operations_center"), "công trình ở khu chưa mở thì chưa khôi phục được")
	game.s.level = 4
	var bm0: int = game.board_max()
	game.restore("operations_center")
	# Trần của bảng: dồn rất nhiều lượt sinh đơn vào một nhịp đồng hồ thì bảng dừng đúng ở trần mới.
	game.s.spawn_at = float(game.s.day) - 40.0
	game.tick(0.01)
	_check(game.board_max() == bm0 + 2 and (game.s.board as Array).size() == bm0 + 2, "Trung tâm vận hành: bảng đơn chứa tới %d đơn" % (bm0 + 2))
	# Nhịp về đơn: khoảng cách giữa hai đơn mới giờ là 0,4 tới 0,8 ngày (trước là 0,5 tới 1,0).
	var gap_max := 0.0
	var gap_min := 9.0
	for gap_i in 40:
		game.s.spawn_at = float(game.s.day)
		game.tick(0.01)
		var gap := float(game.s.spawn_at) - float(game.s.day)
		gap_max = maxf(gap_max, gap)
		gap_min = minf(gap_min, gap)
	_check(gap_max <= 0.801 and gap_min >= 0.399 and gap_min < 0.5, "Trung tâm vận hành: đơn mới về nhanh hơn 20%% (khoảng cách %.2f tới %.2f ngày)" % [gap_min, gap_max])
	var any_short := false
	for gen_i in 60:
		var ord: Dictionary = game._gen_order()
		if float(ord.due) - float(game.s.day) < float(GameData.CARGO_TYPES[String(ord.type)].days[0]) + 0.5:
			any_short = true
	game.restore("communications_satellite")
	var all_long := true
	for gen_i in 60:
		var ord: Dictionary = game._gen_order()
		if float(ord.due) - float(game.s.day) < float(GameData.CARGO_TYPES[String(ord.type)].days[0]) + 0.5 - 0.0001:
			all_long = false
	_check(any_short and all_long, "Vệ tinh thông tin: mọi đơn mới có hạn giao dài thêm nửa ngày")
	game.s.xp = 0
	(game.s.drops as Array).append({"id": 9101, "item": "l_bolt", "dest": "leo", "mass": 0.2, "value": 5, "x": 20, "y": 20})
	game.pickup(9101)
	var gain_plain := int(game.s.xp)
	game.restore("research_lab")
	game.s.xp = 0
	(game.s.drops as Array).append({"id": 9102, "item": "l_panel", "dest": "leo", "mass": 2.0, "value": 5, "x": 20, "y": 20})
	game.pickup(9102)
	_check(gain_plain == 24 and int(game.s.xp) == 36, "Phòng thí nghiệm: mẫu vật mới cho 36 kinh nghiệm thay vì 24")
	var hw0: float = game.launch_params("leo", 0.5).hw
	game.restore("defense_turret")
	_check(is_equal_approx(float(game.launch_params("leo", 0.5).hw) - hw0, 0.012), "Trạm quan trắc: vùng xanh rộng thêm bằng một cấp Dẫn đường")
	game.restore("space_shuttle")
	_check((game.s.restored as Array).size() == 7, "khôi phục đủ bảy công trình")
	var cards0: int = main._catch_queue.size()
	for day_i in 4:
		game.tick(GameData.DAY_SECONDS * 1.01)
	var pod: Dictionary = {}
	for dr in game.s.drops:
		if String(dr.get("kind", "")) == "cubes":
			pod = dr
	var cubes0 := int(game.s.cubes)
	_check(not pod.is_empty() and view._free(Vector2i(int(pod.x), int(pod.y))) and game.pickup(int(pod.id)) and int(game.s.cubes) == cubes0 + 3 and main._catch_queue.size() == cards0,
		"Tàu con thoi: sau 3 ngày thả một khoang xuống sân, nhặt được 3 khối ép, không mở thẻ mẫu vật")
	main._catch_open = false
	main.open_panel("press")
	await _wait(3)
	_check(main._body.get_child_count() >= 13, "thẻ Trạm ép liệt kê bốn khu và bảy công trình (%d dòng)" % main._body.get_child_count())
	main.close_panel()

	print("Dọn sạch một khu (BPL-R19, R20)")
	var gems_before := int(game.s.gems)
	game.s.xp = 0
	game.s.heaps = (game.s.heaps as Array).filter(func(hp: Dictionary) -> bool: return bool(hp.first))
	var loads := 0
	var guard := 0
	for hp in game.heaps_in("z1").duplicate():
		while int(hp.left) > 0 and guard < 400:
			guard += 1
			if game.gather(int(hp.id)):
				loads += 1
			else:
				game.compact()
	_check(game.zone_cleared("z1") and int(game.s.gems) == gems_before + 2 and game.zone_progress("z1") == Vector2i(18, 18) and not game.zone_cleared("z2"), "dọn hết 18 đống ban đầu của Khu kho bãi: ghi nhận dọn sạch, +2 ngọc")
	_check(int(game.s.xp) == loads + 30, "kinh nghiệm: %d tải cộng 30 điểm thưởng của khu thứ nhất" % loads)
	game.tick(GameData.DAY_SECONDS * 1.01)
	_check(game.zone_cleared("z1") and int(game.s.gems) == gems_before + 2, "đống sinh thêm hôm sau không làm khu mất trạng thái dọn sạch, không thưởng lại")

	print("Chế độ thử")
	game.new_game()
	game.set_cheat(true)
	_check(int(game.s.coins) == game.CHEAT_COINS and game.planet_unlocked(GameData.planet("mercury")), "xu đầy, bỏ khoá cấp")
	game.set_cheat(false)

	print("Lái tay bằng cần lái")
	main._catch_open = false
	main.close_panel()
	view._path.clear()
	# Tìm một chỗ trống 5 × 5 ô trong sân để thử chạy thẳng.
	var jy_cell := Vector2i(-1, -1)
	for jx in range(view._lot.position.x + 2, view._lot.end.x - 2):
		for jz in range(view._lot.position.y + 2, view._lot.end.y - 2):
			var jy_open := true
			for ax in range(-2, 3):
				for az in range(-2, 3):
					if not view._free(Vector2i(jx + ax, jz + az)):
						jy_open = false
			if jy_open and jy_cell.x < 0:
				jy_cell = Vector2i(jx, jz)
	view._rover = Vector2(jy_cell) + Vector2(0.5, 0.5)
	await _wait(3)
	_check(jy_cell.x >= 0 and main._joy.visible and view.stick == Vector2.ZERO and not view.is_moving(), "cần lái hiện ở cảnh căn cứ; chưa đẩy thì xe đứng yên")
	var jy_from: Vector2 = view._rover
	main._joy._held = true
	main._joy._aim(main._joy.size * 0.5 + Vector2(90.0, 0.0))
	await _until(func() -> bool: return (view._rover - jy_from).length() > 1.5, 5.0)
	var jy_d: Vector2 = view._rover - jy_from
	_check(view.is_moving() and jy_d.x - jy_d.y > 1.5 and absf(jy_d.x + jy_d.y) < 0.2, "đẩy cần sang phải: xe chạy thẳng sang phải màn hình (lưới %+.2f, %+.2f)" % [jy_d.x, jy_d.y])
	main._joy._release()
	await _wait(3)
	_check(not view.is_moving() and view.stick == Vector2.ZERO, "nhả cần thì xe dừng")

	# Từ cửa bệ phóng đẩy cần thẳng vào bệ: xe không được lấn vào nền công trình.
	var jy_pad: Rect2 = view._rects["pad1"]
	var jy_door: Vector2i = view._doors["pad"]
	view._rover = Vector2(jy_door) + Vector2(0.5, 0.5)
	var jy_g: Vector2 = (jy_pad.get_center() - view._rover).normalized()
	main._joy._held = true
	main._joy._aim(main._joy.size * 0.5 + Vector2((jy_g.x - jy_g.y) * 48.0, (jy_g.x + jy_g.y) * 24.0).normalized() * 90.0)
	await _until(func() -> bool: return false, 0.6)
	_check(view._free(view.rover_cell()) and not jy_pad.grow(0.29).has_point(view._rover), "đẩy cần vào công trình: xe bị chặn ở mép nền, không đi xuyên qua")
	main.open_panel("phone")
	await _wait(3)
	_check(not main._joy.visible and main._joy.vector == Vector2.ZERO and view.stick == Vector2.ZERO and not view.is_moving(), "mở thẻ lúc đang giữ cần: cần lái ẩn, xe dừng")
	main.close_panel()
	await _wait(2)

	# Đỗ xe cạnh một đống phế liệu rồi nhả cần: xe tự gom, như khi chạm vào đống.
	var jy_heap: Dictionary = game.heaps_in("z1")[0]
	var jy_hc := Vector2i(int(jy_heap.x), int(jy_heap.y))
	var jy_side := Vector2i(-1, -1)
	for jdir in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		if view._free(jy_hc + (jdir as Vector2i)):
			jy_side = jy_hc + (jdir as Vector2i)
	view._rover = Vector2(jy_side) + Vector2(0.5, 0.5)
	var jy_load := int(game.s.load)
	var jy_h: Vector2 = (Vector2(jy_hc) + Vector2(0.5, 0.5) - view._rover).normalized()
	main._joy._held = true
	main._joy._aim(main._joy.size * 0.5 + Vector2((jy_h.x - jy_h.y) * 48.0, (jy_h.x + jy_h.y) * 24.0).normalized() * 90.0)
	await _wait(4)
	_check(not view.is_gathering() and view.rover_cell() == jy_side, "đang đẩy cần vào đống phế liệu: xe bị chặn, chưa gom")
	main._joy._release()
	await _wait(3)
	var jy_started: bool = view.is_gathering()
	await _until(func() -> bool: return int(game.s.load) > jy_load, 5.0)
	_check(jy_side.x >= 0 and jy_started and int(game.s.load) == jy_load + 1, "nhả cần cạnh đống phế liệu: xe tự gom một tải")
	view._stop_gather()

	print("Các pha bay (NP mục 8)")
	var fp_keys: Array = []
	var fp_prev := 0.0
	var fp_ordered := true
	for fp in view.PHASES:
		fp_keys.append(String(fp.key))
		fp_ordered = fp_ordered and float(fp.to) > fp_prev
		fp_prev = float(fp.to)
	_check(fp_keys == ["liftoff", "maxq", "climb", "meco", "stage2", "seco"] and fp_ordered and is_equal_approx(fp_prev, 1.0), "sáu pha đúng trình tự thật: cất cánh, Max-Q, tăng ga, tắt máy tách tầng, tầng 2, vào quỹ đạo")
	_check(String(view.phase_at(0.2).key) == "maxq" and float(view.phase_at(0.2).z) < float(view.phase_at(0.05).z) and float(view.phase_at(0.54).z) < 0.1,
		"Max-Q cần ga thấp hơn lúc cất cánh; tắt máy tầng 1 thì ga gần bằng 0")
	_check(view._phases_seen == fp_keys and view._sep_t > 0.0 and view._fair_t > 0.0, "chuyến tự lái vừa rồi đi qua đủ sáu pha, đã tách tầng và bỏ chụp mũi")
	var fp_t0: Dictionary = view.telemetry(0.0)
	var fp_t1: Dictionary = view.telemetry(1.0)
	var fp_mono := true
	for fp_i in 100:
		fp_mono = fp_mono and float(view.telemetry(float(fp_i + 1) / 100.0).t) > float(view.telemetry(float(fp_i) / 100.0).t)
	_check(is_zero_approx(float(fp_t0.alt)) and is_equal_approx(float(fp_t1.alt), 200.0) and absf(float(fp_t1.v) - 28000.0) < 1.0 and fp_mono, "bảng đo xa: từ 0 km lên quỹ đạo chờ 200 km và 28.000 km/h, đồng hồ T+ chỉ tăng")
	# Max-Q: ga cao hơn vùng xanh thì thân vỏ hỏng nhanh gấp đôi so với ga thấp hơn vùng xanh (NP-R13).
	view.begin_launch({"dest": "leo", "hw": 0.1, "zspeed": 0.0, "duration": 1000.0, "hull": 10.0})
	view._le = view.COUNT + 0.1
	view._prog = 0.2
	view._phase_i = 1
	view._phase_key = "maxq"
	view._z = 0.48
	view._zt = 0.48
	view._zt_left = 999.0
	view._m = 0.9
	view._mv = 0.0
	view._hold = true
	view._hull = 1.0
	view._step(0.5)
	var fp_high: float = 1.0 - view._hull
	view._m = 0.05
	view._mv = 0.0
	view._hold = false
	view._hull = 1.0
	view._step(0.5)
	var fp_low: float = 1.0 - view._hull
	_check(is_equal_approx(fp_high, 0.1) and is_equal_approx(fp_low, 0.05), "Max-Q: quá ga mất %.2f thân vỏ, thiếu ga mất %.2f trong cùng nửa giây" % [fp_high, fp_low])
	view.running = false
	view._stage = "idle"
	view.desc = {}

	print("Thuê lái tự động (NP-R23)")
	game.new_game()
	game.s.coins = 10
	_check(game.auto_cost() == 18, "Chim Sẻ lên Trạm quỹ đạo: thuê lái tự động 18 xu (15% của 6 × 20)")
	game.buy_auto()
	_check(not bool(game.s.get("auto", false)) and int(game.s.coins) == 10, "thiếu xu thì không thuê được")
	game.s.coins = 100
	game.buy_auto()
	game.buy_auto()
	_check(bool(game.s.auto) and int(game.s.coins) == 82, "thuê một lần cho lần phóng tới: trừ 18 xu, bấm lại không trừ thêm")
	_stage(game, "leo", 2)
	_fuel(game)
	view.auto_pilot = false
	surface.auto_pilot = true
	var au_desc: Array = []
	var au_grab := func(d: Dictionary) -> void: au_desc.append(d)
	game.launch_started.connect(au_grab)
	game.start_launch()
	game.launch_started.disconnect(au_grab)
	view.time_scale = 6.0
	_check(bool(au_desc[0].auto) and not bool(game.s.auto), "bấm phóng: lần phóng này có lái tự động, lượt thuê đã dùng")
	var au_min := 1.0
	while view.running:
		au_min = minf(au_min, view._hull)
		await process_frame
	await _until(func() -> bool: return game.in_mission() or not game.launching, 30.0)
	_check(game.in_mission(), "không giữ tay mà tàu vẫn lên tới nơi: máy tính bay tự giữ ga qua sáu pha (thân vỏ thấp nhất %d%%)" % roundi(au_min * 100.0))
	await _until(func() -> bool: return not game.launching, 120.0)
	await _wait(3)
	main.close_panel()

	print("Trên quỹ đạo: thả hàng cho trạm ISS (NP mục 11)")
	var orbit: Control = main.orbit
	game.dock_in_orbit = true
	game.new_game()
	_check(game.docks("leo") and not game.docks("moon"), "Trạm quỹ đạo là trạm trên quỹ đạo: không đáp; Mặt Trăng thì vẫn hạ cánh")
	var ob_a := _stage(game, "leo", 1)
	var ob_b := _stage(game, "leo", 2)
	_fuel(game)
	var ob_coins: int = game.s.coins
	view.auto_pilot = true
	orbit.auto_pilot = false
	game.start_launch()
	view.time_scale = 6.0
	await _until(func() -> bool: return orbit.visible or not game.launching, 60.0)
	_check(orbit.visible and orbit.mode() == "dock" and game.in_mission() and not surface.visible and not view.visible and String(game.mission.landing) == "orbit",
		"lên tới quỹ đạo: sang cảnh quỹ đạo, không có pha hạ cánh")
	_check(orbit._route.dest == "leo" and orbit._route.size.x < 220.0 and not orbit._route.full, "bản đồ tuyến chỉ nằm ở một góc màn hình")
	# Chuyển Hohmann từ quỹ đạo chờ lên quỹ đạo trạm: hai lần đốt (NP-R31…R33).
	_check(orbit._pre == "phase" and not orbit.release() and is_equal_approx(orbit._lead, orbit.LEAD_START) or orbit._lead < orbit.LEAD_START, "vào quỹ đạo chờ 200 km: trạm còn ở phía trước, chưa thả hàng được")
	await _until(func() -> bool: return orbit._lead <= orbit.need_lead() + 0.2, 30.0)
	_check(orbit.burn() and orbit._pre == "transfer" and absf(orbit._err1) <= orbit.LEAD_OK, "đốt lần 1 đúng góc pha (lệch %.2f°): tàu vào nửa elip chuyển" % orbit._err1)
	_check(not orbit.burn(), "mới rời cận điểm thì chưa đốt lần 2 được")
	await _until(func() -> bool: return orbit._u >= 0.97, 30.0)
	_check(orbit.burn() and orbit._pre == "" and absf(orbit._err2) <= orbit.APO_OK, "đốt lần 2 ở viễn điểm: quỹ đạo tròn ở độ cao của trạm")
	_check(not orbit.release(), "tàu còn đang tiếp cận trạm thì chưa thả được")
	await _until(func() -> bool: return orbit._t >= orbit.APPROACH_SECS, 20.0)
	# Kiện thứ nhất: chờ đúng lúc cổng sẽ ngang tầm rồi thả. Kiện thứ hai: thả lúc cổng lệch xa nhất.
	await _until(func() -> bool: return absf(orbit._bob(orbit._t + orbit.CRATE_SECS)) < orbit._amp() * 0.1, 20.0)
	_check(orbit.release() and not orbit.release(), "thả một kiện; kiện đang trôi thì chưa thả kiện kế")
	await _until(func() -> bool: return orbit._crate.is_empty(), 20.0)
	_check(game.mission_count(-1, "done") == 1 and orbit._got == 1, "thả đúng lúc: kiện trôi dọc quỹ đạo tới cổng, trạm bắt được")
	await _until(func() -> bool: return absf(orbit._bob(orbit._t + orbit.CRATE_SECS)) > orbit._amp() * 0.9, 20.0)
	orbit.release()
	await _until(func() -> bool: return not orbit.visible, 30.0)
	_check(orbit._missed == 1 and not game.in_mission() and view.visible, "thả lệch: kiện trượt cổng; hết kiện thì tàu về căn cứ")
	_check(int(game.s.coins) == ob_coins + 20 and game.at_depot().size() == 1 and int(game.at_depot()[0].id) == ob_b and game.order(ob_a).is_empty(),
		"kiện trạm nhận được trả tiền công (20 xu), kiện trượt theo tàu về Kho hàng")
	_check(String(results[-1].landing) == "orbit" and int(results[-1].soft) == 0, "thẻ kết quả ghi giao trên quỹ đạo, không có thưởng hạ cánh")
	await _wait(3)
	main.close_panel()
	# Tự canh lúc thả (F8): giao hết.
	(game.s.accepted as Array).clear()
	_stage(game, "leo", 1)
	_stage(game, "leo", 1)
	_fuel(game)
	orbit.auto_pilot = true
	game.start_launch()
	view.time_scale = 6.0
	await _until(func() -> bool: return not game.launching, 90.0)
	_check(int(game.s.delivered) == 3 and game.on_ship().is_empty() and game.at_depot().is_empty(), "tự canh lúc thả: trạm nhận đủ cả hai kiện")
	await _wait(3)
	main.close_panel()
	# Tuyến có hạ cánh: chặng bay hiện tàu đang bay, hết chặng mới sang pha hạ cánh.
	orbit.begin_cruise("moon")
	orbit.time_scale = 6.0
	main._pending = {"dest": "moon", "full": false, "item": "", "fuel": 0}
	_check(orbit.visible and orbit.mode() == "cruise" and main._away(), "chặng bay tới Mặt Trăng: cảnh quỹ đạo, đồng hồ trạm dừng")
	await _until(func() -> bool: return surface.visible, 20.0)
	_check(not orbit.visible and surface.visible and game.in_mission(), "hết chặng bay thì sang pha hạ cánh xuống Mặt Trăng")
	surface.auto_pilot = true
	surface.time_scale = 6.0
	await _until(func() -> bool: return not game.in_mission(), 120.0)
	await _wait(3)
	main.close_panel()

	print("Tầng 1 tự về tháp và bảo trì (NP-R38)")
	game.booster_enabled = true
	game.new_game()
	game.booster_sent()
	_check(game.booster_state() == "away" and game.launch_block() == "Tầng 1 đang về tháp", "vừa phóng xong: tầng 1 đang về, chưa phóng lần tới được")
	game.booster_landed()
	_check(String(game.launch_block()).begins_with("Tầng 1 đang bảo trì"), "đáp về tháp: vào bảo trì, chưa phóng lần tới được")
	game.tick(GameData.DAY_SECONDS * 1.01)
	_check(game.booster_state() == "ready" and game.launch_block() != "Tầng 1 đang bảo trì", "sau một ngày trạm: tầng 1 sẵn sàng")
	game.booster_enabled = false

	print("Tính toán quỹ đạo (NP mục 12)")
	var om: GDScript = load("res://scripts/orbit_math.gd")
	var om_park: float = om.R_EARTH + om.PARK_ALT
	var om_iss: float = om.R_EARTH + om.ISS_ALT
	_check(absf(om.v_circ(om_park) - 7.784) < 0.005 and absf(om.v_circ(om_iss) - 7.669) < 0.005, "vận tốc tròn: 7,78 km/s ở 200 km, 7,67 km/s ở 400 km")
	_check(absf(om.period(om_park) / 60.0 - 88.5) < 0.2 and absf(om.period(om_iss) / 60.0 - 92.4) < 0.2, "chu kỳ: 88,5 phút ở 200 km, 92,4 phút ở 400 km (như trạm ISS)")
	var om_h: Dictionary = om.to_iss()
	_check(absf(float(om_h.dv1) * 1000.0 - 58.0) < 1.5 and absf(float(om_h.dv2) * 1000.0 - 57.6) < 1.5 and absf(float(om_h.time) / 60.0 - 45.2) < 0.3,
		"Hohmann 200 lên 400 km: đốt %.1f và %.1f m/s, bay %.1f phút" % [float(om_h.dv1) * 1000.0, float(om_h.dv2) * 1000.0, float(om_h.time) / 60.0])
	_check(absf(rad_to_deg(float(om_h.phase)) - 3.97) < 0.1, "góc pha lúc đốt: trạm đi trước tàu %.2f°" % rad_to_deg(float(om_h.phase)))
	var om_m: Dictionary = om.to_moon()
	_check(absf(float(om_m.dv1) - 3.13) < 0.02 and absf(float(om_m.time) / 86400.0 - 4.97) < 0.05, "tới Mặt Trăng: đốt rời quỹ đạo chờ %.2f km/s, Hohmann %.2f ngày" % [float(om_m.dv1), float(om_m.time) / 86400.0])
	var om_ref := {"mars": [2.94, 3.61], "venus": [2.50, 3.51], "jupiter": [8.79, 6.31], "mercury": [7.53, 5.56]}
	var om_ok := true
	var om_txt := ""
	for om_id in om_ref:
		var om_p: Dictionary = om.to_planet(om_id)
		om_ok = om_ok and absf(float(om_p.v_inf) - float(om_ref[om_id][0])) < 0.03 and absf(float(om_p.burn) - float(om_ref[om_id][1])) < 0.04
		om_txt += " %s %.2f/%.2f" % [om_id, float(om_p.v_inf), float(om_p.burn)]
	_check(om_ok, "vận tốc dư và lần đốt rời quỹ đạo chờ khớp số sách (km/s):" + om_txt)
	_check(om.summary("leo").size() == 3 and om.summary("mars").size() == 3 and String(om.summary("mars")[2]).find("44") >= 0, "thẻ Bệ phóng có ba dòng tính toán cho mỗi tuyến; sao Hỏa đi trước 44°")

	print("Tuyến bay tới các hành tinh (NP mục 9)")
	var rt: GDScript = load("res://scripts/ui/route_map.gd")
	var rt_days := {"mars": 259.0, "venus": 146.0, "mercury": 105.0, "jupiter": 997.0}
	var rt_ok := true
	for rt_id in rt_days:
		var rt_d: float = rt.hohmann_years(float(rt.AU[rt_id])) * 365.25
		rt_ok = rt_ok and absf(rt_d - float(rt_days[rt_id])) < 3.0
	_check(rt_ok, "thời gian chuyển Hohmann tính ra khớp số thật: sao Hỏa 259, sao Kim 146, sao Thủy 105, sao Mộc 997 ngày (lệch dưới 3 ngày)")
	_check(absf(rad_to_deg(rt.phase_angle(1.524)) - 44.3) < 1.0 and rad_to_deg(rt.phase_angle(0.723)) < 0.0, "cửa sổ phóng: sao Hỏa phải đi trước Trái Đất khoảng 44°, sao Kim phải ở phía sau")
	var rt_a: Array = rt.transfer_point(1.0, 1.524, 0.0)
	var rt_b: Array = rt.transfer_point(1.0, 1.524, 1.0)
	var rt_c: Array = rt.transfer_point(1.0, 0.387, 0.0)
	var rt_e: Array = rt.transfer_point(1.0, 0.387, 1.0)
	_check(is_equal_approx(float(rt_a[0]), 1.0) and is_zero_approx(float(rt_a[1])) and is_equal_approx(float(rt_b[0]), 1.524) and is_equal_approx(float(rt_b[1]), PI)
		and is_equal_approx(float(rt_c[0]), 1.0) and is_equal_approx(float(rt_e[0]), 0.387) and is_equal_approx(float(rt_e[1]), PI), "nửa elip chuyển: rời quỹ đạo Trái Đất, quét đúng 180° thì tới quỹ đạo đích (đi ra và đi vào)")
	_check(float(rt.transfer_point(1.0, 5.203, 0.5)[1]) > PI * 0.5 and float(rt.transfer_point(1.0, 0.387, 0.5)[1]) < PI * 0.5, "Kepler: nửa thời gian đầu tàu quét hơn 90° khi đi ra (gần Mặt Trời thì nhanh), chưa tới 90° khi đi vào")
	for rt_p in GameData.PLANETS:
		var rt_map: Control = rt.new()
		rt_map.dest = String(rt_p.id)
		rt_map.size = Vector2(380, 190)
		main.add_child(rt_map)
		rt_map.t = 0.6
	await _wait(3)
	_check(rt.REAL.size() == GameData.PLANETS.size(), "cả sáu điểm đến đều có bản đồ tuyến vẽ được")
	for rt_n in main.get_children():
		if rt_n.get_script() == rt:
			rt_n.queue_free()
	_check(not main.orbit.visible and not main._away(), "cảnh quỹ đạo của các chuyến trước đã đóng")

	print("Ngày phóng: nhiên liệu và thời tiết (NP)")
	game.new_game()
	game._add_xp(GameData.xp_need(1) + GameData.xp_need(2))
	game.set_dest("moon")
	game.s.coins = 100
	var np_id := _stage(game, "moon", 1)
	_check(game.fuel_state() == "none" and String(game.launch_block()).begins_with("Chưa nạp nhiên liệu"), "có hàng mà chưa nạp nhiên liệu thì chưa phóng được")
	_check(game.buy_fuel() and int(game.s.coins) == 80 and game.fuel_state() == "pumping", "nạp ở Kho nhiên liệu: trừ 20 xu ngay lúc nạp, tàu đang nạp (NP-R1)")
	_check(game.launch_block() == "Đang nạp nhiên liệu", "đang nạp thì chưa phóng được")
	game.pump(GameData.FUEL_SECONDS * 0.5)
	_check(game.fuel_state() == "pumping" and is_equal_approx(game.fuel_progress(), 0.5), "nạp theo giây thực: nửa thời gian thì được một nửa (NP-R2)")
	game.pump(GameData.FUEL_SECONDS)
	_check(game.fuel_state() == "ready" and game.launch_block() == "", "nạp xong: phiếu phóng đủ ba dòng, phóng được")
	_check(not game.buy_fuel() and int(game.s.coins) == 80, "đã nạp rồi thì không nạp, không trừ tiền lần nữa")
	game.ship_unload(np_id)
	game.set_dest("leo")
	_check(game.fuel_state() == "none" and int(game.s.coins) == 100, "đổi điểm đến: nhiên liệu được xả, hoàn đủ 20 xu (NP-R3)")
	game.set_dest("moon")
	game.ship_load(np_id)
	game.s.coins = 5
	_check(not game.buy_fuel() and game.fuel_block() == "Thiếu xu mua nhiên liệu" and game.fuel_state() == "none", "thiếu xu thì không nạp được")
	game.s.coins = 100
	_fuel(game)

	# Gió so với giới hạn của tàu (NP-R7, R8). Chim Sẻ chịu được 45%.
	game.wind_fixed = 45.0
	_check(game.wind_band() == 0 and is_zero_approx(game.wind_over()), "gió 45%, đúng bằng giới hạn của Chim Sẻ: vẫn thuận")
	game.wind_fixed = 76.0
	_check(game.wind_band() == 2 and String(game.launch_block()).begins_with("Bão bụi"), "gió 76% (quá giới hạn 30 điểm): bãi phóng đóng")
	_check(String(game.next_step().station) == "wx", "bãi đóng: nhắc việc chỉ sang Trạm thông tin")
	game.wind_fixed = 60.0
	_check(game.wind_band() == 1 and is_equal_approx(game.wind_over(), 0.5) and game.launch_block() == "", "gió 60%: vùng phóng liều, vẫn phóng được")
	var np_base: Dictionary = game.launch_params("moon", 1.0 / 3.0, false)
	var np_desc: Array = []
	var np_grab := func(d: Dictionary) -> void: np_desc.append(d)
	game.launch_started.connect(np_grab)
	view.auto_pilot = false
	var np_coins: int = game.s.coins
	game.start_launch()
	view.time_scale = 6.0
	game.launch_started.disconnect(np_grab)
	_check(np_desc.size() == 1 and is_equal_approx(float(np_desc[0].hw), float(np_base.hw) * 0.8) and is_equal_approx(float(np_desc[0].zspeed), float(np_base.zspeed) * 1.3),
		"phóng liều ở giữa vùng: vùng xanh hẹp đi 20%, trôi nhanh thêm 30% (NP-R8)")
	_check(game.fuel_state() == "none" and int(game.s.coins) == np_coins and int(np_desc[0].fuel) == 20, "bấm phóng là dùng hết nhiên liệu; tiền đã trả lúc nạp, không trừ thêm (NP-R4)")
	await _until(func() -> bool: return not game.launching, 30.0)
	_check(not game.launching and game.fuel_state() == "none", "phóng hỏng trong gió: nhiên liệu cũng mất, chuyến sau phải nạp lại")
	await _wait(3)
	main.close_panel()

	# Gió thật theo hạt giống của ván (NP-R5, R6).
	game.wind_fixed = -1.0
	game.s.wx_seed = 12345
	game._knots.clear()
	_check(is_equal_approx(game.wind_at(1.2), GameData.WIND_CALM) and is_equal_approx(game.wind_at(3.4), GameData.WIND_CALM), "ba ngày đầu của ván luôn lặng gió")
	var np_w: float = game.wind_at(17.3)
	game._knots.clear()
	_check(is_equal_approx(np_w, game.wind_at(17.3)), "cùng hạt giống, cùng thời điểm thì cùng sức gió: dự báo luôn đúng")
	var np_calm := 0
	var np_storm := 0
	var np_bad := 0
	var np_jump := 0.0
	for np_d in range(4, 404):
		var np_k: float = game._wind_knot(np_d)
		if np_k < 5.0 or np_k > 95.0:
			np_bad += 1
		if np_k <= 25.0:
			np_calm += 1
		if np_k >= 60.0:
			np_storm += 1
		np_jump = maxf(np_jump, absf(game.wind_at(float(np_d) + 0.37) - game.wind_at(float(np_d) + 0.38)))
	_check(np_bad == 0 and np_calm >= 160 and np_calm <= 240 and np_storm >= 50 and np_storm <= 110,
		"400 ngày: %d ngày lặng (mong đợi khoảng 200), %d ngày bão (khoảng 80), không mốc nào ngoài 5…95%%" % [np_calm, np_storm])
	_check(np_jump < 2.0, "gió đổi dần, không nhảy bậc (lệch nhiều nhất %.2f điểm trong 1%% ngày)" % np_jump)
	game.s.day = 9.0
	var np_out: Dictionary = game.wind_outlook()
	_check(bool(np_out.ok) == (game.wind_band() == 0) and (float(np_out.days) < 0.0 or (game.wind_band_of(game.wind_at(9.0 + float(np_out.days))) == 0) != bool(np_out.ok)),
		"dự báo: tới thời điểm báo thì gió đúng là đổi vùng so với giới hạn của tàu")
	game.wind_fixed = 10.0

	# Hai công trình trước đây chỉ làm cảnh nay là trạm: có cửa, lái tới thì mở thẻ.
	_check(view._doors.has("fuel") and view._doors.has("wx") and view._free(view._doors["fuel"]) and view._free(view._doors["wx"]), "Kho nhiên liệu và Trạm thông tin có cửa ở ô xe tới được")
	view.go_station("fuel")
	await _until(func() -> bool: return main._open == "fuel", 20.0)
	_check(main._open == "fuel" and view.near_station() == "fuel" and main._body.get_child_count() >= 2, "lái tới Kho nhiên liệu: mở thẻ nạp nhiên liệu")
	main.close_panel()
	view.go_station("wx")
	await _until(func() -> bool: return main._open == "weather", 20.0)
	_check(main._open == "weather" and main._body.get_child_count() >= 6, "lái tới Trạm thông tin: mở thẻ thời tiết có dải dự báo")
	main.close_panel()
	main.open_panel("launch")
	await _wait(3)
	_check(main._open == "launch" and main._footer.get_child_count() == 2, "thẻ Bệ phóng dựng được với phiếu phóng, nút PHÓNG nằm ở đáy thẻ")
	main.close_panel()

	print("")
	if _fail == 0:
		print("TẤT CẢ ĐẠT")
	else:
		print("CÓ %d LỖI" % _fail)
	quit(1 if _fail > 0 else 0)
