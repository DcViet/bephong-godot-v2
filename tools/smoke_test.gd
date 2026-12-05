extends SceneTree
## Chạy thử không giao diện:
##   godot --headless --path . -s res://tools/smoke_test.gd
## Dựng màn hình chính, lái xe tới bệ, phóng thật (trò giữ lực đẩy tự lái, tua nhanh), nhặt khoang hàng, bán, nâng cấp, nhận nhiệm vụ.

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

	print("Ván mới")
	_check(int(game.s.level) == 1 and String(game.s.dest) == "karman", "bắt đầu ở cấp 1, điểm đến Rìa khí quyển")
	_check((game.s.quests as Array).size() == GameData.QUEST_SLOTS, "có %d nhiệm vụ" % GameData.QUEST_SLOTS)
	_check(game.launch_block() == "", "phóng được ngay (nhiên liệu chặng đầu miễn phí)")
	_check(not game.dest_unlocked(GameData.dest("mars")), "Sao Hỏa còn khoá")
	_check(GameData.item_count() == 40, "có 40 khám phá ở 5 điểm đến")
	for d in GameData.DEST:
		var per: Array = [0, 0, 0, 0, 0]
		for it in d.items:
			per[int(it[2])] += 1
		if per.min() < 1:
			_check(false, "%s thiếu một hạng độ hiếm" % d.name)

	print("Lái xe")
	_check(view.near_station() == "pad", "xe xuất phát ở cửa bệ phóng")
	view.go_station("shop")
	var frames := 0
	while view.near_station() != "shop" and frames < 900:
		await process_frame
		frames += 1
	_check(view.near_station() == "shop", "lái tới Xưởng (%d khung)" % frames)
	while view.is_moving() and frames < 1800:
		await process_frame
		frames += 1
	await _wait(3)
	_check(main._open == "shop", "tới nơi thì mở thẻ Xưởng")
	main.close_panel()
	view.go_station("pad")
	frames = 0
	while (view.near_station() != "pad" or view.is_moving()) and frames < 1800:
		await process_frame
		frames += 1
	await _wait(3)
	_check(main._open == "launch", "quay lại bệ thì mở thẻ Bệ phóng")

	print("Phóng")
	view.auto_pilot = true
	game.start_launch()
	_check(game.launching and view.running, "đang phóng sau khi bấm")
	_check(main._open == "", "thẻ đóng lại khi phóng")
	view.time_scale = 6.0
	frames = 0
	while game.launching and frames < 6000:
		await process_frame
		frames += 1
	_check(not game.launching, "lần phóng kết thúc (%d khung)" % frames)
	_check((game.s.drops as Array).size() == 1, "tự lái giữ được vùng xanh: một khoang hàng rơi về")
	if (game.s.drops as Array).is_empty():
		quit(1)
		return
	var drop: Dictionary = game.s.drops[0]
	_check(view._free(Vector2i(int(drop.x), int(drop.y))), "khoang hàng rơi vào ô xe tới được")

	print("Nhặt và bán")
	view._drop_age[int(drop.id)] = 99.0
	view.go_drop(int(drop.id))
	frames = 0
	while (game.s.cargo as Array).is_empty() and frames < 1200:
		await process_frame
		frames += 1
	_check((game.s.cargo as Array).size() == 1 and (game.s.drops as Array).is_empty(), "lái xe tới thì nhặt được (%d khung)" % frames)
	_check(game.found_total() == 1 and bool(game.s.cargo[0].new), "khám phá đầu tiên ghi vào bộ sưu tập là mới")
	await _wait(3)
	_check(main._catch_open, "hiện thẻ khám phá")
	var coins0: int = game.s.coins
	var worth: int = game.cargo_value()
	game.sell_all()
	_check(int(game.s.coins) == coins0 + worth and (game.s.cargo as Array).is_empty(), "bán hết: +%d xu" % worth)

	print("Thất bại")
	view.auto_pilot = false
	game.start_launch()
	view.time_scale = 6.0
	frames = 0
	while game.launching and frames < 6000:
		await process_frame
		frames += 1
	_check((game.s.drops as Array).is_empty() and int(game.s.launches) == 2, "không giữ lực đẩy thì mất tín hiệu, không có khoang hàng")

	print("Luật")
	game.s.coins = 100
	game.upgrade("cargo")
	_check(game.up("cargo") == 1 and int(game.s.coins) == 20 and game.cargo_cap() == GameData.CARGO_BASE + 1, "nâng Thùng xe: −80 xu, chở thêm 1")
	game.upgrade("engine")
	_check(game.up("engine") == 0, "thiếu xu thì không nâng được")
	var easy: Dictionary = game.launch_params(0, 0)
	var hard: Dictionary = game.launch_params(4, 4)
	_check(float(hard.hw) < float(easy.hw) and float(hard.zspeed) > float(easy.zspeed), "điểm xa và khám phá hiếm thì vùng xanh hẹp hơn, trôi nhanh hơn")
	# Thùng xe đầy thì không nhặt thêm.
	for i in game.cargo_cap() + 1:
		game.launching = true
		game.finish_launch({"item": "k_dust", "dest": "karman"}, true, Vector2i(20 + i, 30))
	_check((game.s.drops as Array).size() == game.cargo_cap() + 1, "khoang hàng nằm chờ ngoài bãi")
	var picked := 0
	for d in (game.s.drops as Array).duplicate():
		if game.pickup(int(d.id)):
			picked += 1
	_check(picked == game.cargo_cap() and (game.s.drops as Array).size() == 1, "thùng xe đầy (%d) thì khoang cuối nằm lại" % picked)
	_check(not bool(game.s.cargo[1].new), "món đã có trong bộ sưu tập không còn là mới")
	# Quá nhiều khoang chờ thì chưa phóng tiếp.
	while (game.s.drops as Array).size() < GameData.MAX_DROPS:
		game.finish_launch({"item": "k_air", "dest": "karman"}, true, Vector2i(22, 31))
	_check(game.launch_block() != "", "còn %d khoang chưa nhặt thì chưa phóng tiếp" % GameData.MAX_DROPS)
	(game.s.drops as Array).clear()
	# Nhiệm vụ.
	game.s.quests[0] = {"kind": "sell", "have": 0, "need": 10, "arg": "", "gems": 2, "coins": 20, "xp": 15, "text": "thử"}
	var gems0: int = game.s.gems
	game.claim_quest(0)
	_check(int(game.s.gems) == gems0, "nhiệm vụ chưa xong thì chưa nhận thưởng")
	game.sell_all()
	_check(game.quest_done(game.s.quests[0]), "bán hàng làm xong nhiệm vụ bán")
	game.claim_quest(0)
	_check(int(game.s.gems) == gems0 + 2 and (game.s.quests as Array).size() == GameData.QUEST_SLOTS, "nhận thưởng +2 ngọc, có nhiệm vụ mới thay vào")
	# Lên cấp mở điểm đến.
	game.s.level = 1
	game.s.xp = 0
	game._add_xp(GameData.xp_need(1) + GameData.xp_need(2))
	_check(int(game.s.level) == 3 and game.dest_unlocked(GameData.dest("leo")), "đủ kinh nghiệm lên cấp 3, mở Quỹ đạo thấp")
	game.set_dest("mars")
	_check(String(game.s.dest) != "mars", "chưa đủ cấp thì không chọn được Sao Hỏa")
	# Chip dẫn đường.
	game.s.gems = 3
	game.buy_boost()
	_check(bool(game.s.boost) and int(game.s.gems) == 0, "mua chip dẫn đường bằng 3 ngọc")
	var lowest := 9
	for i in 200:
		lowest = mini(lowest, game._roll_rarity())
	_check(lowest >= 1, "có chip thì không bao giờ ra hạng Thường")

	print("Giao diện")
	for id in ["launch", "sell", "cargo_view", "shop", "quests", "quests_view", "album", "phone"]:
		main.open_panel(id)
		await _wait(2)
	main.set_album_tab("moon")
	await _wait(2)
	main.close_panel()
	_check(main._open == "", "mở và đóng được mọi thẻ")

	print("Lưu / tải")
	game.autosave = true
	var real: String = game.SAVE_PATH
	var had := FileAccess.file_exists(real)
	var backup := FileAccess.get_file_as_bytes(real) if had else PackedByteArray()
	game.s.coins = 1234
	game.save_game()
	game.s.coins = 1
	_check(game.load_game() and int(game.s.coins) == 1234, "lưu và tải giữ nguyên số xu")
	if had:
		var f := FileAccess.open(real, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(real))
	game.autosave = false

	print("Chế độ thử")
	game.new_game()
	game.set_cheat(true)
	_check(int(game.s.coins) == game.CHEAT_COINS and game.dest_unlocked(GameData.dest("mars")), "xu đầy, mở mọi điểm đến")
	game.set_cheat(false)

	print("")
	if _fail == 0:
		print("TẤT CẢ ĐẠT")
	else:
		print("CÓ %d LỖI" % _fail)
	quit(1 if _fail > 0 else 0)
