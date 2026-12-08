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


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.autosave = false    # không đụng tới file lưu thật của người chơi
	game.rng.seed = SEED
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
	game.start_launch()
	_check(game.launching and view.running and main._open == "", "đang phóng, thẻ đóng lại")
	var day_launch: float = game.s.day
	view.time_scale = 6.0
	await _until(func() -> bool: return game.in_mission() or not game.launching)
	_check(game.in_mission() and surface.visible and not view.visible, "lên tới nơi: cảnh căn cứ nhường chỗ cho màn giao hàng")
	_check(int(game.s.coins) == coins0 and game.on_ship().size() == n_loaded, "chưa giao thì chưa có tiền, kiện vẫn trên tàu")
	_check(not main._hud.visible, "HUD căn cứ ẩn trong màn giao hàng")
	main.open_panel("phone")
	_check(main._open == "", "đang ở hành tinh thì không mở được thẻ của căn cứ")
	await _until(func() -> bool: return not game.in_mission() or String(game.mission.landing) != "")
	_check(game.in_mission() and String(game.mission.landing) == "soft", "tự lái hãm đúng lúc: hạ cánh êm")
	await _until(func() -> bool: return not game.launching, 120.0)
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
	game.start_launch()
	view.time_scale = 6.0
	await _until(func() -> bool: return not game.launching or (game.in_mission() and game.mission_count(-1, "truck") > 0))
	_check(game.in_mission() and surface.stage() == "drive" and game.mission_count(-1, "truck") == 3, "tàu đáp xong thì xe robot lăn bánh, lấy 3 kiện ở cửa tàu")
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
	_check(String(st.station) == "pad" and String(st.text).begins_with("Tàu đã có 1 kiện"), "kiện đã lên tàu: nhắc ra Bệ phóng để phóng")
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

	print("")
	if _fail == 0:
		print("TẤT CẢ ĐẠT")
	else:
		print("CÓ %d LỖI" % _fail)
	quit(1 if _fail > 0 else 0)
