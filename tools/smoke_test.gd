extends SceneTree
## Chạy thử không giao diện:
##   godot --headless --path . -s res://tools/smoke_test.gd
## Dựng màn hình chính, phóng thật (có hoạt ảnh tua nhanh), qua ngày, mua sắm, rồi mô phỏng nhiều chuyến để xem tỉ lệ.

const SEED := 20261127
var _fail := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok   ", msg)
	else:
		_fail += 1
		print("  FAIL ", msg)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game: Node = root.get_node("Game")
	# Cố định seed để test lặp lại được: chuyến phóng đầu ngẫu nhiên có thể mất tàu và kết thúc ván.
	game.rng.seed = SEED
	game.cheat = false    # chế độ debug (mặc định bật ở bản debug) làm mất các luật chặn đang được kiểm tra
	game.new_game()
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_check(game.s.day == 1, "ván mới bắt đầu ở ngày 1")
	_check(game.pending_result.get("intro", false), "ván mới hiện thẻ giới thiệu dự án")
	_check(game.s.land.stage == 0, "bắt đầu ở Lô I (khu đất 6×6 giữa khu phố cũ)")
	game.dismiss_result()
	_check(game.eval_plan().valid, "kế hoạch phóng đầu tiên hợp lệ")

	# 1) Phóng thật qua hoạt ảnh.
	game.start_launch()
	_check(game.launching, "đang phóng sau khi bấm")
	main.view.time_scale = 40.0
	var frames := 0
	while game.pending_result.is_empty() and frames < 2000:
		await process_frame
		frames += 1
	_check(not game.pending_result.is_empty(), "hoạt ảnh kết thúc và có kết quả (%d khung)" % frames)
	print("  kết quả: ", game.pending_result.title, " | tiền ", game.s.money)
	game.dismiss_result()
	await process_frame
	await process_frame
	_check(game.pending_result.is_empty(), "đóng bảng kết quả")

	# 2) Qua ngày, mở rộng, sửa tàu, mua tàu.
	for i in 12:
		game.next_day()
	await process_frame
	_check(game.s.day == 13, "qua 12 ngày")
	# Cải tạo đất: chưa có Lô II thì chưa xây được; cải tạo xong mới xây.
	game.s.money = 20000
	game.s.rep = 50
	game.build_pad()
	game.upgrade_facility("shop")
	_check(game.s.pads.size() == 1 and game.s.fac.shop == 0, "chưa cải tạo Lô II thì chưa xây được")
	game.start_reclaim()
	_check(game.s.land.left == 3 and game.s.land.target == 1, "khởi công cải tạo Lô II (3 ngày)")
	game.start_reclaim()
	_check(game.s.land.left == 3, "đang thi công thì không khởi công thêm")
	var guard := 0
	while game.s.land.stage < 1 and guard < 40:
		game.s.money = 20000
		game.next_day()
		guard += 1
	_check(game.s.land.stage == 1, "xong Lô II sau %d ngày (bão làm chậm)" % guard)
	game.start_reclaim()
	guard = 0
	while game.s.land.stage < 2 and guard < 60:
		game.s.money = 20000
		game.next_day()
		guard += 1
	_check(game.s.land.stage == 2, "xong Lô III sau %d ngày" % guard)
	game.s.money = 20000
	game.upgrade_pad(1)
	game.build_pad()
	for k in ["shop", "wx", "fuel", "asm"]:
		game.upgrade_facility(k)
	var fleet_before: int = game.s.rockets.size()
	game.buy_rocket("kestrel")
	game.repair(game.s.rockets[0].id, "full")
	game.upgrade_engine(game.s.rockets[0].id)
	game.borrow()
	game.repay(0)
	for t in ["fleet", "grow", "log"]:
		game.set_tab(t)
		await process_frame
		await process_frame
	_check(game.s.rockets.size() == fleet_before + 1, "mua thêm một tàu (%d → %d)" % [fleet_before, game.s.rockets.size()])
	_check(game.s.pads.size() == 2 and game.s.pads[0].lvl == 2, "bệ thứ hai và nâng cấp bệ")
	_check(game.s.fac.shop == 1 and game.s.fac.asm == 1, "nâng công trình")

	# 3) Mô phỏng nhiều chuyến không qua hoạt ảnh để xem tỉ lệ thành công.
	var ok := 0
	var total := 400
	for i in total:
		game.new_game()
		game.s.sel.c = game.s.contracts[0].id
		var pl: Dictionary = game.eval_plan()
		var out := {"success": game.rng.randf() > pl.fail, "insured": false, "fuel": pl.fuel, "ins_cost": 0,
			"fail": pl.fail, "fail_at": 0.5, "cause": "Động cơ trục trặc", "loss": false, "pad_dmg": false}
		if out.success:
			ok += 1
		game.launching = true
		game.finish_launch({"c": pl.c, "r": pl.r, "p": pl.p, "out": out, "pad_index": 0})
	print("  tỉ lệ thành công ván đầu: %d/%d" % [ok, total])

	# 4) Lưu / tải.
	game.new_game()
	game.s.money = 1234
	game.save_game()
	game.s.money = 1
	_check(game.load_game() and game.s.money == 1234, "lưu và tải giữ nguyên kiểu số")

	# 5) Chế độ debug: tiền vô hạn, bỏ chặn đất và uy tín, cải tạo đất xong ngay.
	game.new_game()
	var condor: Dictionary = GameData.ROCKETS.condor
	_check(game.land_block(3) != "" and game.rocket_locked(condor), "chế độ thường: Lô III và tàu Condor bị khoá")
	game.set_cheat(true)
	_check(game.s.money == game.CHEAT_MONEY, "debug: tiền được nạp đầy")
	_check(game.land_block(3) == "" and not game.rocket_locked(condor), "debug: hết khoá đất và uy tín")
	game.start_reclaim()
	_check(game.s.land.stage == 1 and game.s.land.left == 0, "debug: cải tạo Lô II xong ngay")
	game.start_reclaim()
	_check(game.s.land.stage == 2 and game.s.rep == 0, "debug: cải tạo Lô III xong ngay dù chưa đủ uy tín")
	game.build_pad()
	game.build_pad()
	for k in ["shop", "wx", "fuel", "asm"]:
		for i in 3:
			game.upgrade_facility(k)
	game.upgrade_pad(game.s.pads[0].id)
	game.upgrade_pad(game.s.pads[0].id)
	game.buy_rocket("condor")
	_check(game.s.pads.size() == 3 and game.s.pads[0].lvl == 3, "debug: xây đủ 3 bệ và nâng cấp 3")
	_check(game.s.fac.shop == 3 and game.s.fac.wx == 3 and game.s.fac.fuel == 3 and game.s.fac.asm == 3, "debug: mọi công trình cấp 3")
	_check(game.s.money == game.CHEAT_MONEY, "debug: tiêu xong tiền vẫn được nạp lại")
	game.set_cheat(false)
	_check(game.rocket_locked(condor), "tắt debug: luật chặn trở lại")

	# 6) Thanh xây dựng bên phải (kiểu Red Alert 2) với các ô cameo.
	game.new_game()
	game.dismiss_result()
	root.size = Vector2i(1280, 720)    # cửa sổ headless mặc định nhỏ: ép về cỡ màn ngang thật
	await process_frame
	await process_frame
	await process_frame
	_check(main.sidebar.visible and not main.header.show_resources, "màn ngang (%dx%d): thanh xây dựng hiện bên phải, tiền / nợ / uy tín chuyển vào đó" % [main.size.x, main.size.y])
	_check(main.sidebar.cameos().size() == 5, "tab Công trình: 4 công trình + ô mở rộng đất (%d ô)" % main.sidebar.cameos().size())
	main.sidebar.set_tab(1)    # 0 Công trình, 1 Bệ phóng, 2 Tàu (không nhắc tên lớp: autoload Game chưa có lúc biên dịch test)
	_check(main.sidebar.cameos().size() == 3, "tab Bệ phóng: 3 ô")
	main.sidebar.set_tab(2)
	_check(main.sidebar.cameos().size() == 3, "tab Tàu: 3 loại tàu")
	main.sidebar.set_tab(0)
	var shop_before: int = game.s.fac.shop
	main.sidebar.cameos()[0].pressed.emit()
	_check(game.s.fac.shop == shop_before, "ô bị khoá (chưa cải tạo đất): bấm không xây")
	game.set_cheat(true)
	await process_frame
	await process_frame
	main.sidebar.cameos()[0].pressed.emit()
	_check(game.s.fac.shop == shop_before + 1, "bấm ô cameo thì xây công trình")
	main.sidebar.cameos()[4].pressed.emit()
	_check(game.s.land.stage == 1, "bấm ô mở rộng đất thì cải tạo (debug: xong ngay)")
	game.set_cheat(false)
	game.new_game()

	print("KẾT THÚC: %d lỗi" % _fail)
	quit(1 if _fail > 0 else 0)
