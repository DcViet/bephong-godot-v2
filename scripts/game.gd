extends Node
## Trạng thái và luật chơi (autoload "Game"). Không vẽ gì: cảnh (WorldView) và giao diện (main.gd) nghe tín hiệu.
## Thiết kế: docs/specs/tram-van-tai.md (TVT). Đã có: giai đoạn 1 (đồng hồ ngày, hồ sơ hành tinh, bảng đơn hàng hóa, sức chở theo năng lượng,
## xe chở kiện) và màn giao hàng (mục 8.4: hạ cánh, xe robot đi giao). Chưa có: thời gian bay và cửa sổ phóng (giai đoạn 2), hành khách (3), uy tín tuyến (5).
## Bản thử "ngày phóng" (docs/specs/ngay-phong.md, NP): trước khi phóng phải nạp nhiên liệu ở Kho nhiên liệu (buy_fuel, pump) và gió không quá sức tàu (wind_*).
##
## Vòng chơi: nhận đơn ở Đài chỉ huy (accept_order) → kiện nằm ở Kho → xe lấy kiện (rover_load) → chất lên tàu ở bệ (ship_load)
## → start_launch() → người chơi giữ lực đẩy (WorldView). Lên tới nơi thì begin_mission(): tàu hạ cánh (mission_landed), xe robot lấy kiện ở tàu
## (mission_take) và giao ở từng điểm (mission_deliver), mỗi ô đi được tốn pin (mission_drain) → finish_mission(): nhận tiền công các đơn đã giao,
## đơn chưa giao theo tàu về Kho; một khoang hồi về mang mẫu vật rơi xuống căn cứ → pickup(). Phóng hỏng thì finish_launch(desc, false, …).

signal changed
signal toast(msg: String)
signal launch_started(desc: Dictionary)
signal flight_done(result: Dictionary)
signal caught(entry: Dictionary)
signal leveled(level: int)
signal shuttle_ready                     # Tàu con thoi (đã khôi phục) tới kỳ thả khoang: main.gd chọn ô rơi rồi gọi shuttle_drop
signal building_restored(id: String)

const SAVE_PATH := "user://bephong_v3.save"
const SAVE_VERSION := 4    # 4: thêm bãi phế liệu (BPL). File phiên bản 3 được chuyển khi nạp, không xoá ván.
const CHEAT_COINS := 9999999

var s: Dictionary = {}
var rng := RandomNumberGenerator.new()
var launching: bool = false
## Chuyến giao đang diễn ra (TVT mục 8.4), rỗng khi không có. Không lưu vào file: thoát giữa chừng thì hàng vẫn nằm trên tàu ở bệ.
##   desc: mô tả lần phóng. map: SurfaceMap. site_of: id đơn → chỉ số điểm giao. truck, done: id các đơn đang trên xe / đã giao.
##   battery, battery_max: pin của xe robot, tính bằng ô đi được. landing: "" (chưa đáp) / soft / auto / hard / crash.
var mission: Dictionary = {}
## Chế độ thử (chỉ bật tay trong bản debug): xu và ngọc không bao giờ cạn, bỏ khoá cấp của hành tinh.
var cheat: bool = false
var autosave: bool = true


func _ready() -> void:
	rng.randomize()
	if not load_game():
		new_game()


func save_game() -> void:
	if not autosave:
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_var(s)


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var v: Variant = f.get_var()
	if not (v is Dictionary) or not [3, SAVE_VERSION].has(int((v as Dictionary).get("v", 0))):
		return false
	s = v
	_migrate_items()
	if int(s.v) == 3:
		# Ván cũ chưa có bãi phế liệu: thêm các khoá mới và rải đống cho cả bốn khu.
		s.cubes = 0
		s.load = 0
		s.salvaged = 0
		_gen_heaps()
		s.v = SAVE_VERSION
	launching = false
	mission = {}
	_knots.clear()
	return true


## Chuyển các mẫu vật đã đổi id (GameData.ITEM_RENAMED) trong bộ sưu tập và trong các khoang hồi về còn nằm ngoài bãi.
func _migrate_items() -> void:
	var album: Dictionary = s.get("album", {})
	for old_id in GameData.ITEM_RENAMED:
		var new_id := String(GameData.ITEM_RENAMED[old_id])
		var it := GameData.item(new_id)
		if album.has(old_id):
			var rec: Dictionary = album[old_id]
			album.erase(old_id)
			if album.has(new_id):
				rec.n = int(rec.n) + int(album[new_id].n)
				rec.best = maxf(float(rec.best), float(album[new_id].best))
			rec.best = clampf(float(rec.best), float(it.min), float(it.max))
			album[new_id] = rec
		for d in s.get("drops", []):
			if String(d.get("item", "")) == String(old_id):
				d.item = new_id
				d.mass = clampf(float(d.mass), float(it.min), float(it.max))


func commit() -> void:
	_top_up()
	save_game()
	changed.emit()


func _top_up() -> void:
	if cheat and not s.is_empty():
		s.coins = maxi(int(s.coins), CHEAT_COINS)
		s.gems = maxi(int(s.gems), 999)


func set_cheat(on: bool) -> void:
	cheat = on
	commit()


func new_game() -> void:
	launching = false
	mission = {}
	s = {
		"v": SAVE_VERSION, "coins": 60, "gems": 5, "xp": 0, "level": 1, "day": 1.0, "spawn_at": 1.5,
		"up": {"engine": 0, "hull": 0, "nav": 0, "cargo": 0},
		"ships": ["se"], "ship": "se", "dest": "leo",
		"board": [], "accepted": [], "drops": [], "album": {}, "quests": [],
		"boost": false, "launches": 0, "delivered": 0, "next_id": 1,
		"cubes": 0, "load": 0, "salvaged": 0, "heaps": [], "zone_total": {},
		"wx_seed": int(rng.randi()),
	}
	_knots.clear()
	_gen_heaps()
	for i in 4:
		(s.board as Array).append(_gen_order())
	while (s.quests as Array).size() < GameData.QUEST_SLOTS:
		(s.quests as Array).append(_gen_quest())
	commit()


func _spend(n: int) -> void:
	s.coins = maxi(0, int(s.coins) - n)


# ======================= Thời gian (TVT mục 3) =======================

## Đồng hồ trạm. main.gd gọi mỗi khung khi người chơi đang ở cảnh căn cứ (không mở thẻ, không đang phóng).
func tick(delta: float) -> void:
	if s.is_empty() or launching or delta <= 0.0:
		return
	var before := int(float(s.day))
	s.day = float(s.day) + delta / GameData.DAY_SECONDS
	var now := float(s.day)
	var dirty := int(now) != before
	if dirty:
		_spawn_daily_heaps()
	var board: Array = s.board
	# TVT-R22: mỗi ngày bổ sung 1–2 đơn.
	while now >= float(s.spawn_at):
		s.spawn_at = float(s.spawn_at) + rng.randf_range(0.5, 1.0) * (GameData.OPS_SPAWN_MULT if restored("operations_center") else 1.0)
		if board.size() < board_max():
			board.append(_gen_order())
			dirty = true
	# Tàu con thoi đã khôi phục: tới kỳ thì thả một khoang khối ép, miễn là bãi chưa quá nhiều khoang chờ nhặt.
	if restored("space_shuttle") and now >= float(s.get("shuttle_at", now + 1.0)):
		if (s.drops as Array).size() < GameData.MAX_DROPS - 1:
			s.shuttle_at = now + GameData.SHUTTLE_DAYS
			shuttle_ready.emit()
		else:
			s.shuttle_at = now + 1.0
		dirty = true
	# Đơn trên bảng còn chưa tới nửa ngày thì không ai kịp chở: gỡ đi.
	for o in board.duplicate():
		if float(o.due) - now < 0.5:
			board.erase(o)
			dirty = true
	# TVT-R24: đơn đã nhận mà để quá hạn thì mất tiền cọc.
	for o in (s.accepted as Array).duplicate():
		if float(o.due) < now:
			(s.accepted as Array).erase(o)
			var fee := roundi(float(o.pay) * GameData.DROP_FEE)
			_spend(fee)
			toast.emit("Đơn \"%s\" quá hạn: mất %d xu tiền cọc." % [o.name, fee])
			dirty = true
	if booster_enabled and String(s.get("booster", "ready")) == "maint":
		s.booster_days = float(s.get("booster_days", 0.0)) - delta / GameData.DAY_SECONDS
		if float(s.booster_days) <= 0.0:
			s.booster = "ready"
			toast.emit("Tầng 1 đã bảo trì xong, sẵn sàng cho lần phóng tới.")
			dirty = true
	if dirty:
		commit()


## NP-R38: tầng 1 (booster) tự quay về tháp sau mỗi lần phóng thành công.
## "ready" sẵn sàng; "away" đang về; "maint" đang bảo trì (booster_days ngày trạm còn lại). booster_enabled tắt thì luật này không áp.
var booster_enabled := true


func booster_state() -> String:
	return String(s.get("booster", "ready")) if booster_enabled else "ready"


func booster_sent() -> void:
	if booster_enabled:
		s.booster = "away"
		commit()


## Tầng 1 đã đáp về tháp: vào bảo trì.
func booster_landed() -> void:
	if booster_enabled:
		s.booster = "maint"
		s.booster_days = GameData.BOOSTER_MAINT_DAYS
		commit()


func day_number() -> int:
	return int(float(s.day))


# ======================= Hành tinh, tàu, sức chở (TVT mục 4, 5) =======================

func planet() -> Dictionary:
	return GameData.planet(String(s.dest))


func planet_unlocked(p: Dictionary) -> bool:
	return cheat or int(s.level) >= int(p.level)


func ship() -> Dictionary:
	return GameData.ship(String(s.ship))


## TVT-R4: sức chở tới đích = sức chở cơ sở × hệ số năng lượng (Động cơ: +5% mỗi cấp), làm tròn xuống.
func capacity(ship_id: String, planet_id: String) -> int:
	var sh := GameData.ship(ship_id)
	var p := GameData.planet(planet_id)
	var f: float = float(GameData.ENERGY_FACTOR[int(p.energy)]) * (1.0 + 0.05 * float(up("engine")))
	return floori(float(sh.slots) * f + 1.0e-6)


func cap_now() -> int:
	return capacity(String(s.ship), String(s.dest))


## Sức chở lớn nhất tới một hành tinh trong số tàu đang có.
func best_capacity(planet_id: String) -> int:
	var best := 0
	for id in s.ships:
		best = maxi(best, capacity(String(id), planet_id))
	return best


func set_dest(id: String) -> void:
	if id == String(s.dest):
		return
	if not on_ship().is_empty():
		toast.emit("Dỡ hàng khỏi tàu trước khi đổi điểm đến.")
		return
	_drain_fuel()
	s.dest = id
	commit()


## Chuyển sang điểm đến kế (step = 1) hoặc trước (−1), kể cả nơi chưa mở (để xem cần gì).
func cycle_dest(step: int) -> void:
	var n := GameData.PLANETS.size()
	set_dest(String(GameData.PLANETS[posmod(GameData.planet_index(String(s.dest)) + step, n)].id))


func cycle_ship(step: int) -> void:
	var owned: Array = s.ships
	if owned.size() < 2:
		return
	if not on_ship().is_empty():
		toast.emit("Dỡ hàng khỏi tàu trước khi đổi tàu.")
		return
	_drain_fuel()
	s.ship = owned[posmod(owned.find(s.ship) + step, owned.size())]
	commit()


func owns_ship(id: String) -> bool:
	return (s.ships as Array).has(id)


func buy_ship(id: String) -> void:
	var sh := GameData.ship(id)
	if owns_ship(id):
		return
	if int(s.coins) < int(sh.price):
		toast.emit("Chưa đủ xu: cần %d." % int(sh.price))
		return
	s.coins = int(s.coins) - int(sh.price)
	(s.ships as Array).append(id)
	if on_ship().is_empty():
		_drain_fuel()
		s.ship = id
	toast.emit("Đã mua tàu %s (%d ô)." % [sh.name, int(sh.slots)])
	commit()


# ======================= Nâng cấp =======================

func up(key: String) -> int:
	return int((s.up as Dictionary).get(key, 0))


## Số kiện xe tự hành chở được mỗi chuyến.
func cargo_cap() -> int:
	return GameData.CARGO_BASE + up("cargo") + (GameData.HUB_CARGO if restored("cargo_hub") else 0)


## TVT-R22: số đơn tối đa trên bảng (Trung tâm vận hành đã khôi phục thì thêm chỗ).
func board_max() -> int:
	return GameData.BOARD_MAX + (GameData.OPS_BOARD_EXTRA if restored("operations_center") else 0)


func up_cost(key: String) -> int:
	var lv := up(key)
	return -1 if lv >= GameData.UP_MAX else int(GameData.UP_COST[lv])


func upgrade(key: String) -> void:
	var cost := up_cost(key)
	if cost < 0:
		return
	if int(s.coins) < cost:
		toast.emit("Chưa đủ xu: cần %d." % cost)
		return
	s.coins = int(s.coins) - cost
	s.up[key] = up(key) + 1
	toast.emit("Đã nâng lên cấp %d." % up(key))
	commit()


# ======================= Đơn hàng (TVT mục 6) =======================

func _pick_weighted(keys: Array, weights: Array) -> int:
	var total := 0.0
	for w in weights:
		total += float(w)
	var roll := rng.randf() * total
	for i in keys.size():
		roll -= float(weights[i])
		if roll <= 0.0:
			return i
	return 0


## Sinh một đơn hàng tới một hành tinh đã mở, vừa với tàu lớn nhất đang có.
func _gen_order() -> Dictionary:
	var open: Array = []
	var pw: Array = []
	for pl in GameData.PLANETS:
		if bool(pl.ready) and int(s.level) >= int(pl.level) and best_capacity(String(pl.id)) >= 1:
			open.append(pl)
			pw.append(3.0 if open.size() == 1 else 2.0)
	var p: Dictionary = open[_pick_weighted(open, pw)] if not open.is_empty() else GameData.PLANETS[0]
	var cap := maxi(1, best_capacity(String(p.id)))
	var kinds: Array = []
	var kw: Array = []
	for k in GameData.CARGO_TYPES:
		var ct: Dictionary = GameData.CARGO_TYPES[k]
		if int(ct.slots[0]) > cap:
			continue
		if int(ct.max_flight) > 0 and int(p.flight) > int(ct.max_flight):
			continue
		kinds.append(k)
		kw.append(ct.weight)
	var kind: String = kinds[_pick_weighted(kinds, kw)]
	var t: Dictionary = GameData.CARGO_TYPES[kind]
	var slots := mini(cap, rng.randi_range(int(t.slots[0]), int(t.slots[1])))
	var names: Array = t.names
	var o := {
		"id": int(s.next_id), "dest": String(p.id), "type": kind, "slots": slots,
		"name": String(names[rng.randi() % names.size()]),
		"pay": roundi(float(slots) * float(p.pay) * float(t.mult)),
		"due": float(s.day) + rng.randf_range(float(t.days[0]), float(t.days[1])) + (GameData.SAT_DUE_BONUS if restored("communications_satellite") else 0.0),
		"at": "board",
	}
	s.next_id = int(s.next_id) + 1
	return o


func _find(list: Array, id: int) -> Dictionary:
	for o in list:
		if int(o.id) == id:
			return o
	return {}


func order(id: int) -> Dictionary:
	return _find(s.accepted, id)


## Các đơn đã nhận đang ở một chỗ: "depot" (Kho hàng), "rover" (trên xe), "ship" (trên tàu).
func orders_at(where: String) -> Array:
	var out: Array = []
	for o in s.accepted:
		if String(o.at) == where:
			out.append(o)
	return out


func at_depot() -> Array:
	return orders_at("depot")


func on_rover() -> Array:
	return orders_at("rover")


func on_ship() -> Array:
	return orders_at("ship")


func ship_used() -> int:
	var n := 0
	for o in on_ship():
		n += int(o.slots)
	return n


func days_left(o: Dictionary) -> float:
	return float(o.due) - float(s.day)


func accept_order(id: int) -> void:
	var o := _find(s.board, id)
	if o.is_empty():
		return
	if (s.accepted as Array).size() >= GameData.ACCEPT_MAX:
		toast.emit("Đang giữ tối đa %d đơn. Giao bớt đã." % GameData.ACCEPT_MAX)
		return
	(s.board as Array).erase(o)
	o.at = "depot"
	(s.accepted as Array).append(o)
	commit()


## TVT-R24: bỏ đơn đã nhận thì mất tiền cọc.
func drop_order(id: int) -> void:
	var o := order(id)
	if o.is_empty():
		return
	(s.accepted as Array).erase(o)
	var fee := roundi(float(o.pay) * GameData.DROP_FEE)
	_spend(fee)
	toast.emit("Đã bỏ đơn, mất %d xu tiền cọc." % fee)
	commit()


## TVT-R25: xe lấy một kiện ở Kho hàng.
func rover_load(id: int) -> bool:
	var o := order(id)
	if o.is_empty() or String(o.at) != "depot":
		return false
	if rover_used() >= cargo_cap():
		toast.emit("Thùng xe đã đầy (%d chỗ)." % cargo_cap())
		return false
	o.at = "rover"
	commit()
	return true


## Lấy các kiện gấp nhất trước, tới khi xe đầy.
func rover_load_all() -> void:
	var list := at_depot()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.due) < float(b.due))
	var room := cargo_cap() - rover_used()
	for o in list:
		if room <= 0:
			break
		o.at = "rover"
		room -= 1
	commit()


func rover_unload(id: int) -> void:
	var o := order(id)
	if o.is_empty() or String(o.at) != "rover":
		return
	o.at = "depot"
	commit()


## Lý do một kiện chưa chất được lên tàu ("" = chất được).
func load_block(o: Dictionary) -> String:
	var p := planet()
	if String(o.dest) != String(p.id):
		return "Đi %s" % GameData.planet(String(o.dest)).name
	var t: Dictionary = GameData.CARGO_TYPES[String(o.type)]
	if int(t.max_flight) > 0 and int(p.flight) > int(t.max_flight):
		return "Bay quá lâu"
	if ship_used() + int(o.slots) > cap_now():
		return "Hết chỗ"
	return ""


func ship_load(id: int) -> bool:
	var o := order(id)
	if o.is_empty() or String(o.at) != "rover":
		return false
	var why := load_block(o)
	if why != "":
		toast.emit(why + ".")
		return false
	o.at = "ship"
	commit()
	return true


## Chất mọi kiện trên xe mà tàu nhận được.
func ship_load_all() -> void:
	for o in on_rover():
		if load_block(o) == "":
			o.at = "ship"
	commit()


func ship_unload(id: int) -> void:
	var o := order(id)
	if o.is_empty() or String(o.at) != "ship":
		return
	if on_rover().size() >= cargo_cap():
		toast.emit("Xe đã đầy, không dỡ xuống được.")
		return
	o.at = "rover"
	commit()


# ======================= Phóng (TVT mục 8.1) =======================

## TVT-R34: nhiên liệu = 10% tiền công tối đa của một chuyến hàng đầy; Trạm quỹ đạo miễn phí.
func fuel_cost() -> int:
	var p := planet()
	if GameData.planet_index(String(p.id)) == 0:
		return 0
	return roundi(GameData.FUEL_RATE * float(cap_now()) * float(p.pay))


## Lý do chưa phóng được ("" = phóng được).
func launch_block() -> String:
	var p := planet()
	if launching:
		return "Đang phóng"
	if booster_state() != "ready":
		return "Tầng 1 đang về tháp" if booster_state() == "away" else "Tầng 1 đang bảo trì (còn %s)" % GameData.fmt_days(float(s.get("booster_days", 0.0)))
	if not bool(p.ready):
		return "Tuyến này chưa mở"
	if not planet_unlocked(p):
		return "Mở ở cấp %d" % int(p.level)
	if cap_now() < 1:
		return "Tàu %s không tới được đây" % ship().name
	if on_ship().is_empty():
		return "Chưa chất hàng lên tàu"
	if (s.drops as Array).size() >= GameData.MAX_DROPS:
		return "Còn %d khoang hồi về chưa nhặt" % (s.drops as Array).size()
	# Phiếu phóng (NP mục 1): nhiên liệu nạp ở Kho nhiên liệu, và gió không được quá vùng "phóng liều" của tàu.
	match fuel_state():
		"none":
			return "Chưa nạp nhiên liệu: ra Kho nhiên liệu"
		"pumping":
			return "Đang nạp nhiên liệu"
	if wind_band() == 2:
		return "Bão bụi %d%%: bãi phóng đóng" % roundi(wind_now())
	return ""


# ======================= Ngày phóng: nhiên liệu và thời tiết (docs/specs/ngay-phong.md, NP) =======================

## Kiểm thử đặt số này (0…100) để cố định sức gió; −1 = gió thật theo hạt giống của ván.
var wind_fixed := -1.0
var _knots: Dictionary = {}    # số ngày → mốc gió giữa ngày đó (nhớ lại để khỏi dựng bộ sinh số mỗi khung hình)


## Nhiên liệu của tàu đang dùng cho điểm đến đang chọn: "none" (chưa nạp), "pumping" (đang nạp), "ready" (đã nạp xong).
func fuel_state() -> String:
	var f: Dictionary = s.get("fuel", {})
	if f.is_empty() or String(f.dest) != String(s.dest) or String(f.ship) != String(s.ship):
		return "none"
	return "pumping" if float(f.left) > 0.0 else "ready"


## 0…1: đã nạp được bao nhiêu (1 khi đã xong, 0 khi chưa nạp).
func fuel_progress() -> float:
	match fuel_state():
		"ready":
			return 1.0
		"pumping":
			return clampf(1.0 - float(s.fuel.left) / GameData.FUEL_SECONDS, 0.0, 1.0)
	return 0.0


## Lý do chưa nạp được ("" = nạp được).
func fuel_block() -> String:
	var p := planet()
	if launching:
		return "Đang phóng"
	if fuel_state() != "none":
		return "Tàu đã có nhiên liệu"
	if not bool(p.ready):
		return "Tuyến này chưa mở"
	if not planet_unlocked(p):
		return "Mở ở cấp %d" % int(p.level)
	if cap_now() < 1:
		return "Tàu %s không tới được đây" % ship().name
	if int(s.coins) < fuel_cost():
		return "Thiếu xu mua nhiên liệu"
	return ""


## NP-R1: trả tiền và bắt đầu nạp nhiên liệu cho tàu đang dùng, đi điểm đến đang chọn.
func buy_fuel() -> bool:
	var why := fuel_block()
	if why != "":
		toast.emit(why + ".")
		return false
	var cost := fuel_cost()
	s.coins = int(s.coins) - cost
	s.fuel = {"dest": String(s.dest), "ship": String(s.ship), "paid": cost, "left": GameData.FUEL_SECONDS}
	commit()
	return true


## NP-R2: nạp theo giây thực. main.gd gọi mỗi khung khi người chơi đang ở căn cứ, kể cả lúc mở thẻ.
func pump(delta: float) -> void:
	if fuel_state() != "pumping" or delta <= 0.0:
		return
	s.fuel.left = maxf(0.0, float(s.fuel.left) - delta)
	if float(s.fuel.left) <= 0.0:
		toast.emit("Tàu %s đã nạp xong nhiên liệu." % ship().name)
		commit()


## NP-R3: xả nhiên liệu đã nạp và hoàn đủ tiền (gọi trước khi đổi tàu hoặc đổi điểm đến). Không tự commit.
func _drain_fuel() -> void:
	var f: Dictionary = s.get("fuel", {})
	if f.is_empty():
		return
	s.coins = int(s.coins) + int(f.paid)
	s.erase("fuel")
	if int(f.paid) > 0:
		toast.emit("Đã xả nhiên liệu, hoàn %d xu." % int(f.paid))


## NP-R6: mốc gió giữa ngày `d`. Chỉ phụ thuộc hạt giống của ván và số ngày, nên dự báo luôn đúng.
func _wind_knot(d: int) -> float:
	if d <= GameData.WIND_CALM_DAYS:
		return GameData.WIND_CALM
	if _knots.has(d):
		return float(_knots[d])
	var r := RandomNumberGenerator.new()
	r.seed = int(s.get("wx_seed", 1)) * 1000003 + d * 7919
	var roll := r.randf()
	var w := r.randf_range(5.0, 25.0)
	if roll >= 0.8:
		w = r.randf_range(60.0, 95.0)
	elif roll >= 0.5:
		w = r.randf_range(25.0, 50.0)
	_knots[d] = w
	return w


## NP-R5: sức gió (0…100%) vào thời điểm `day` của đồng hồ trạm; giữa hai mốc giữa ngày thì chuyển mượt.
func wind_at(day: float) -> float:
	if wind_fixed >= 0.0:
		return wind_fixed
	var t := day - 0.5
	var d := floori(t)
	var f := t - float(d)
	f = f * f * (3.0 - 2.0 * f)
	return lerpf(_wind_knot(d), _wind_knot(d + 1), f)


func wind_now() -> float:
	return wind_at(float(s.day))


## NP-R7: giới hạn gió của một tàu ("" = tàu đang dùng).
func wind_limit(ship_id: String = "") -> float:
	return float(GameData.ship(String(s.ship) if ship_id == "" else ship_id).wind)


## NP-R8: vùng của sức gió `w` so với giới hạn của tàu đang dùng: 0 thuận, 1 phóng liều, 2 đóng bãi.
func wind_band_of(w: float) -> int:
	var lim := wind_limit()
	if w <= lim:
		return 0
	return 1 if w <= lim + GameData.WIND_RISK_SPAN else 2


func wind_band() -> int:
	return wind_band_of(wind_now())


## NP-R8: 0…1, gió hiện tại đã lấn vào vùng phóng liều bao nhiêu (0 = còn trong giới hạn).
func wind_over() -> float:
	return clampf((wind_now() - wind_limit()) / GameData.WIND_RISK_SPAN, 0.0, 1.0)


## NP-R10: bao lâu nữa (ngày trạm) thì gió đổi giữa "trong giới hạn" và "vượt giới hạn" của tàu đang dùng.
##   ok: hiện gió có trong giới hạn không. days: số ngày tới lúc đổi, −1 nếu 5 ngày tới không đổi.
func wind_outlook() -> Dictionary:
	var now := float(s.day)
	var ok := wind_band() == 0
	var t := 0.05
	while t <= 5.0:
		if (wind_band_of(wind_at(now + t)) == 0) != ok:
			return {"ok": ok, "days": t}
		t += 0.05
	return {"ok": ok, "days": -1.0}


## NP-R23: giá thuê lái tự động cho lần phóng tới (xu): 15% tiền công tối đa của một chuyến đầy trên tuyến đang chọn, ít nhất 15 xu.
func auto_cost() -> int:
	return maxi(GameData.AUTO_MIN, roundi(GameData.AUTO_RATE * float(cap_now()) * float(planet().pay)))


## Thuê lái tự động cho lần phóng tới. Máy tính bay tự giữ ga theo từng pha; người chơi không phải giữ tay.
func buy_auto() -> void:
	if bool(s.get("auto", false)):
		return
	var cost := auto_cost()
	if int(s.coins) < cost:
		toast.emit("Chưa đủ xu: cần %d." % cost)
		return
	s.coins = int(s.coins) - cost
	s.auto = true
	commit()


func buy_boost() -> void:
	if bool(s.boost):
		return
	if int(s.gems) < GameData.BOOST_GEMS:
		toast.emit("Chưa đủ ngọc: cần %d." % GameData.BOOST_GEMS)
		return
	s.gems = int(s.gems) - GameData.BOOST_GEMS
	s.boost = true
	commit()


## Thông số trò giữ lực đẩy (TVT mục 8.1): hành tinh tốn năng lượng và tàu chất đầy thì khó hơn; nâng cấp làm dễ lại.
##   hw: nửa bề rộng vùng xanh (thang 0…1). zspeed: tốc độ vùng xanh trôi (thang/giây).
##   duration: số giây phải giữ trong vùng xanh để tới nơi. hull: số giây chịu được ngoài vùng xanh.
func launch_params(planet_id: String, load_ratio: float, boost: bool = false) -> Dictionary:
	var e := float(int(GameData.planet(planet_id).energy))
	var hw := 0.18 - 0.015 * (e - 1.0) + 0.012 * float(up("nav")) + (GameData.WATCH_ZONE if restored("defense_turret") else 0.0)
	if load_ratio >= GameData.FULL_RATIO:
		hw -= 0.02
	hw = clampf(hw, 0.07, 0.24)
	if boost:
		hw *= 1.5
	return {
		"hw": hw,
		"zspeed": 0.35 + 0.08 * (e - 1.0),
		"duration": (5.0 + 1.5 * e) / (1.0 + 0.12 * float(up("engine"))),
		"hull": 2.4 * (1.0 + 0.25 * float(up("hull"))),
	}


## Độ hiếm của mẫu vật tàu mang về. Dẫn đường tốt đẩy trọng số về phía hiếm.
func _roll_rarity() -> int:
	var nav := up("nav")
	var w: Array = []
	for r in GameData.RARITY.size():
		w.append(float(GameData.RARITY[r].weight) * pow(1.0 + 0.18 * float(nav), float(r)))
	return _pick_weighted(w, w)


func _roll_item(p: Dictionary, rarity: int) -> String:
	var pool: Array = []
	for it in p.items:
		if int(it[2]) == rarity:
			pool.append(it[0])
	if pool.is_empty():
		return "" if (p.items as Array).is_empty() else String(p.items[0][0])
	return String(pool[rng.randi() % pool.size()])


func start_launch() -> void:
	var why := launch_block()
	if why != "":
		toast.emit(why + ".")
		return
	var p := planet()
	var ratio := float(ship_used()) / float(maxi(1, cap_now()))
	var desc := launch_params(String(p.id), ratio, bool(s.boost))
	desc["dest"] = String(p.id)
	desc["boost"] = bool(s.boost)    # chip dẫn đường áp cho cả pha hạ cánh
	desc["fuel"] = int((s.fuel as Dictionary).paid)    # tiền đã trả lúc nạp (NP-R1), ghi lại cho thẻ kết quả
	desc["full"] = ratio >= GameData.FULL_RATIO
	desc["item"] = _roll_item(p, _roll_rarity())
	# NP-R8: phóng trong gió vượt giới hạn của tàu thì vùng xanh hẹp lại và trôi nhanh hơn.
	var over := wind_over()
	desc["wind"] = wind_now()
	desc["over"] = over
	# NP mục 8: sáu pha bay cần đủ thời gian để người chơi kịp đổi ga ở từng pha.
	desc.duration = float(desc.duration) * GameData.FLIGHT_STRETCH
	if over > 0.0:
		desc.hw = maxf(GameData.WIND_ZONE_MIN, float(desc.hw) * (1.0 - GameData.WIND_ZONE_CUT * over))
		desc.zspeed = float(desc.zspeed) * (1.0 + GameData.WIND_DRIFT * over)
	s.erase("fuel")                  # NP-R4: bấm phóng là dùng hết nhiên liệu
	desc["auto"] = bool(s.get("auto", false))    # NP-R23: lái tự động đã thuê thì dùng cho lần phóng này
	s.auto = false
	s.boost = false
	launching = true
	changed.emit()
	launch_started.emit(desc)


## Kết thúc lần phóng mà không qua màn giao hàng.
## Thất bại (TVT-R28): mất hàng, đền một nửa tiền công. Thành công: coi như giao hết, tàu tự hạ cánh (dùng cho kiểm thử luật tiền công).
func finish_launch(desc: Dictionary, success: bool, cell: Vector2i) -> void:
	mission = {}
	var loaded := on_ship()
	if success:
		_settle(desc, loaded, [], [], "auto", cell)
	else:
		_settle(desc, [], loaded, [], "", cell)


## Chốt sổ một chuyến: `delivered` nhận tiền công, `lost` mất và phải đền, `returned` theo tàu về Kho hàng.
## Thưởng đầy tàu (TVT-R16) chỉ tính khi giao hết. Thưởng hạ cánh êm (TVT-R35) khi `landing` = "soft".
## Có giao được ít nhất một đơn thì một khoang hồi về mang mẫu vật rơi xuống ô `cell` của căn cứ.
func _settle(desc: Dictionary, delivered: Array, lost: Array, returned: Array, landing: String, cell: Vector2i) -> void:
	launching = false
	s.launches = int(s.launches) + 1
	var p := GameData.planet(String(desc.dest))
	var pay := 0
	var slots := 0
	var lost_pay := 0
	for o in delivered:
		pay += int(o.pay)
		slots += int(o.slots)
		(s.accepted as Array).erase(o)
	for o in lost:
		lost_pay += int(o.pay)
		(s.accepted as Array).erase(o)
	for o in returned:
		o.at = "depot"
	var res := {"ok": lost.is_empty(), "dest": String(p.id), "orders": delivered, "lost": lost, "returned": returned, "landing": landing,
		"pay": pay, "bonus": 0, "soft": 0, "fee": 0, "xp": 0, "full": bool(desc.get("full", false)), "fuel": int(desc.get("fuel", 0))}
	if not delivered.is_empty():
		if bool(res.full) and lost.is_empty() and returned.is_empty():
			res.bonus = roundi(float(pay) * GameData.FULL_BONUS)
			_quest_add("full", 1)
		if landing == "soft":
			res.soft = roundi(float(pay) * GameData.SOFT_BONUS)
		res.xp = slots * int(p.xp)
		var total := pay + int(res.bonus) + int(res.soft)
		s.coins = int(s.coins) + total
		s.delivered = int(s.delivered) + delivered.size()
		_quest_add("deliver", delivered.size(), String(p.id))
		_quest_add("earn", total)
		var item_id := String(desc.get("item", ""))
		if item_id != "":
			var it := GameData.item(item_id)
			var f := rng.randf()
			var mass: float = lerpf(float(it.min), float(it.max), f * f)    # phần lớn nhỏ, thỉnh thoảng mới gặp món to
			var value := roundi(float(p.pay) * float(GameData.RARITY[int(it.rarity)].value) * (0.8 + 0.6 * f))
			(s.drops as Array).append({"id": int(s.next_id), "item": item_id, "dest": String(p.id), "mass": mass, "value": value, "x": cell.x, "y": cell.y})
			s.next_id = int(s.next_id) + 1
	else:
		res.xp = 4
	if not lost.is_empty():
		res.fee = roundi(float(lost_pay) * GameData.FAIL_FEE)
		_spend(int(res.fee))
	_add_xp(int(res.xp))
	commit()
	flight_done.emit(res)


# ======================= Màn giao hàng (TVT mục 8.4) =======================

## Thông số pha hạ cánh (TVT-R9, R35). Thang: độ cao 1 → 0; tốc độ rơi tính bằng độ cao/giây.
##   g: gia tốc rơi. thrust: gia tốc hãm khi giữ. fuel: số giây hãm được. gust: độ mạnh gió giật.
##   v_soft: tốc độ chạm đất tối đa để tính là êm. v_crash: từ tốc độ này trở lên là vỡ tàu. kind: kiểu bề mặt.
func landing_params(planet_id: String, boost: bool = false) -> Dictionary:
	var p := GameData.planet(planet_id)
	var lv := float(int(p.landing))
	var kind := String(p.surface.kind)
	var g := 0.16 + 0.02 * lv
	var fuel := 5.2 - 0.5 * (lv - 1.0)
	var gust := 0.0
	var v_soft := 0.11 - 0.008 * (lv - 1.0) + 0.012 * float(up("nav"))
	match kind:
		"dock":       # ghép nối: trôi chậm, nhiên liệu hãm dư dả
			g = 0.12
			fuel = 30.0
		"thin":       # khí quyển mỏng: gió giật đẩy tốc độ rơi lên xuống đột ngột
			gust = 0.03 * lv
			fuel += 1.0
		"thick":      # khí quyển dày: rơi chậm, vùng an toàn rộng
			g = 0.1
			fuel = 8.0
			v_soft += 0.04
	if boost:
		v_soft *= 1.5
	return {"kind": kind, "g": g, "thrust": 2.3 * g, "fuel": fuel, "gust": gust, "v_soft": v_soft, "v_crash": v_soft + GameData.LAND_CRASH_GAP}


## TVT-R30: xác suất tàu tự hạ cánh êm.
func auto_land_chance(planet_id: String) -> float:
	var lv := float(int(GameData.planet(planet_id).landing))
	return clampf(0.95 - 0.12 * (lv - 1.0) + 0.05 * float(up("nav")), 0.0, 0.98)


func in_mission() -> bool:
	return not mission.is_empty()


## Tàu vừa lên tới nơi: dựng bản đồ bề mặt, chia các đơn trên tàu về các điểm giao, định dung lượng pin cho xe robot.
func begin_mission(desc: Dictionary) -> void:
	var p := GameData.planet(String(desc.dest))
	var loaded := on_ship()
	var n_sites := clampi(loaded.size(), 1, GameData.SITE_MAX)
	var map := SurfaceMap.generate(p, n_sites, rng)
	var site_of := {}
	var counts: Array = []
	counts.resize(map.sites.size())
	counts.fill(0)
	for i in loaded.size():
		var k := i % map.sites.size()
		site_of[int(loaded[i].id)] = k
		counts[k] = int(counts[k]) + 1
	# TVT-R38: pin đủ cho một kế hoạch giao thông thường, dư ít dần khi môi trường khắc nghiệt hơn.
	var margin := 1.7 - 0.1 * float(int(p.env))
	var battery := ceilf(map.plan_length(counts, cargo_cap()) * margin) + 3.0
	mission = {"desc": desc, "map": map, "site_of": site_of, "truck": [], "done": [], "battery": battery, "battery_max": battery, "landing": ""}
	changed.emit()


## Kết quả pha hạ cánh: "soft" (tự tay, êm), "auto" (tàu tự đáp êm), "hard" (chạm mạnh: xe chỉ còn một phần pin), "crash" (vỡ tàu).
func mission_landed(kind: String) -> void:
	if mission.is_empty() or String(mission.landing) != "":
		return
	mission.landing = kind
	if kind == "hard":
		mission.battery = floorf(float(mission.battery_max) * GameData.HARD_BATTERY)
	changed.emit()


## Số kiện của điểm giao `site` đang nằm ở `where`: "ship" (còn trên tàu), "truck" (trên xe robot), "done" (đã giao).
func mission_count(site: int, where: String) -> int:
	var n := 0
	for o in on_ship():
		var id := int(o.id)
		if site >= 0 and int(mission.site_of.get(id, -1)) != site:
			continue
		var at := "ship"
		if (mission.done as Array).has(id):
			at = "done"
		elif (mission.truck as Array).has(id):
			at = "truck"
		if at == where:
			n += 1
	return n


## Xe robot đứng ở cửa tàu: lấy kiện cho tới khi đầy thùng, kiện của điểm giao gần tàu trước. Trả về số kiện vừa lấy.
func mission_take() -> int:
	if mission.is_empty():
		return 0
	var truck: Array = mission.truck
	var took := 0
	for site in (mission.map as SurfaceMap).sites_by_distance():
		for o in on_ship():
			var id := int(o.id)
			if truck.size() >= cargo_cap():
				break
			if int(mission.site_of[id]) == site and not truck.has(id) and not (mission.done as Array).has(id):
				truck.append(id)
				took += 1
	if took > 0:
		changed.emit()
	return took


## Xe robot đứng ở cửa điểm giao `site`: giao mọi kiện trên xe thuộc điểm đó. Trả về số kiện vừa giao.
func mission_deliver(site: int) -> int:
	if mission.is_empty():
		return 0
	var truck: Array = mission.truck
	var n := 0
	for id in truck.duplicate():
		if int(mission.site_of[id]) == site:
			truck.erase(id)
			(mission.done as Array).append(id)
			n += 1
	if n > 0:
		changed.emit()
	return n


## Xe robot vừa đi `dist` ô. Trả về false khi hết pin.
func mission_drain(dist: float) -> bool:
	if mission.is_empty():
		return false
	mission.battery = maxf(0.0, float(mission.battery) - dist)
	return float(mission.battery) > 0.0


## Kiểm thử đặt false để Trạm quỹ đạo vẫn chạy màn bề mặt (hạ cánh, xe robot) như các điểm đến khác.
var dock_in_orbit := true


## NP-R24: điểm đến là một trạm trên quỹ đạo thì tàu không đáp: hàng được thả ra không trung và trôi tới trạm.
func docks(dest: String) -> bool:
	return dock_in_orbit and String(GameData.planet(dest).surface.kind) == "dock"


## NP-R27: trạm vừa bắt được kiện của đơn `id` (tàu thả từ quỹ đạo). Trả về false nếu đơn không ở trên tàu hoặc đã giao rồi.
func mission_orbit_deliver(id: int) -> bool:
	if mission.is_empty() or (mission.done as Array).has(id):
		return false
	var o := order(id)
	if o.is_empty() or String(o.at) != "ship":
		return false
	(mission.done as Array).append(id)
	changed.emit()
	return true


## Mọi kiện đã tới nơi.
func mission_complete() -> bool:
	return not mission.is_empty() and (mission.done as Array).size() >= on_ship().size()


## Tàu rời hành tinh: chốt sổ. Vỡ tàu lúc hạ cánh (TVT-R31) thì mất hết hàng và đền như phóng hỏng.
## Đơn chưa giao (còn trên tàu hoặc trên xe) theo tàu về Kho hàng, hạn giao vẫn chạy.
func finish_mission(cell: Vector2i) -> void:
	if mission.is_empty():
		return
	var m := mission
	mission = {}
	var loaded := on_ship()
	if String(m.landing) == "crash":
		_settle(m.desc, [], loaded, [], "crash", cell)
		return
	var delivered: Array = []
	var returned: Array = []
	for o in loaded:
		if (m.done as Array).has(int(o.id)):
			delivered.append(o)
		else:
			returned.append(o)
	_settle(m.desc, delivered, [], returned, String(m.landing), cell)


# ======================= Bãi phế liệu (BPL mục 4) =======================
# Khu bãi và công trình quanh căn cứ đọc từ gói bản đồ; đống phế liệu là trạng thái của ván (s.heaps), mỗi đống:
#   {id, zone: khoá khu, x, y: ô, left: số tải còn lại, first: đống có từ lúc dựng ván (tính vào tiến độ dọn khu)}.
# s.load: số tải phế liệu đang nằm trên thùng xe (chung chỗ với kiện hàng). s.cubes: số khối ép trong kho.

var _zones: Array = []
var _heap_blocked: Dictionary = {}
var _salvage_ready := false


func _load_salvage_map() -> void:
	if _salvage_ready:
		return
	_salvage_ready = true
	var m := GameMap.load_map(GameData.MAP_ID)
	if m == null:
		return
	for a in m.actors_of("salvage_zone"):
		_zones.append({"key": String(a.Key), "name": String(a.Name), "level": int(a.Level), "heaps": int(a.Heaps),
			"rect": Rect2i(Vector2i(a.Location as Vector2), Vector2i(a.Size as Vector2))})
	# Ô không bao giờ có đống: nền công trình và vật cố định (quanh Trạm ép chừa thêm một ô cho cửa), và lòng đường.
	for type in ["building", "sprite", "slot"]:
		for a in m.actors_of(type):
			var r := Rect2i(Vector2i(a.Location as Vector2), Vector2i(a.get("Size", Vector2.ONE) as Vector2))
			if String(a.get("Key", "")) == "press":
				r = r.grow(1)
			for x in range(r.position.x, r.end.x):
				for y in range(r.position.y, r.end.y):
					_heap_blocked[Vector2i(x, y)] = true
	for z in _zones:
		var zr: Rect2i = z.rect
		for x in range(zr.position.x, zr.end.x):
			for y in range(zr.position.y, zr.end.y):
				if m.terrain_at(Vector2i(x, y)) == "Road":
					_heap_blocked[Vector2i(x, y)] = true


## Bốn khu bãi của bản đồ đang dùng: {key, name, level, heaps, rect}. Bản đồ không có khu bãi thì rỗng.
func salvage_zones() -> Array:
	_load_salvage_map()
	return _zones


func salvage_zone(key: String) -> Dictionary:
	for z in salvage_zones():
		if String(z.key) == key:
			return z
	return {}


## BPL-R8: khu mở theo cấp người chơi.
func zone_open(z: Dictionary) -> bool:
	return cheat or int(s.level) >= int(z.level)


func heap_by_id(id: int) -> Dictionary:
	for h in s.get("heaps", []):
		if int(h.id) == id:
			return h
	return {}


func heaps_in(zone_key: String) -> Array:
	var out: Array = []
	for h in s.get("heaps", []):
		if String(h.zone) == zone_key:
			out.append(h)
	return out


func _heap_cells() -> Dictionary:
	var cells: Dictionary = {}
	for h in s.get("heaps", []):
		cells[Vector2i(int(h.x), int(h.y))] = true
	return cells


## Đặt một đống vào ô `c` của khu có khung `zone_rect` được không: ô trống, và sau khi đặt thì mọi đống trong khung nhìn
## vẫn còn ít nhất một ô kề cạnh mà xe tới được (không đống nào bị các đống khác vây kín).
func _heap_ok(c: Vector2i, zone_rect: Rect2i, taken: Dictionary) -> bool:
	if not zone_rect.has_point(c) or _heap_blocked.has(c) or taken.has(c):
		return false
	# Tám ô quanh đều trống thì đống này đứng lẻ giữa đất trống, không chắn được đường của ai.
	var lonely := true
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var n := c + Vector2i(dx, dy)
			if (dx != 0 or dy != 0) and (_heap_blocked.has(n) or taken.has(n)):
				lonely = false
	if lonely:
		return true
	var m := GameMap.load_map(GameData.MAP_ID)
	var area: Rect2i = m.bounds
	var solid := taken.duplicate()
	solid[c] = true
	# Loang từ một ô lòng đường (đường dịch vụ luôn trống) theo bốn hướng.
	var start := Vector2i(-1, -1)
	for x in range(area.position.x, area.end.x):
		if m.terrain_at(Vector2i(x, area.position.y + 5)) == "Road":
			start = Vector2i(x, area.position.y + 5)
			break
	if start.x < 0:
		return false
	var seen: Dictionary = {start: true}
	var queue: Array = [start]
	while not queue.is_empty():
		var p: Vector2i = queue.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = p + (d as Vector2i)
			if area.has_point(q) and not seen.has(q) and not solid.has(q) and (not _heap_blocked.has(q) or m.terrain_at(q) == "Road"):
				seen[q] = true
				queue.append(q)
	for h in solid:
		var open := false
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if seen.has((h as Vector2i) + (d as Vector2i)):
				open = true
		if not open:
			return false
	return true


func _add_heap(zone_key: String, c: Vector2i, size: int, first: bool) -> void:
	(s.heaps as Array).append({"id": int(s.next_id), "zone": zone_key, "x": c.x, "y": c.y, "left": size, "first": first})
	s.next_id = int(s.next_id) + 1


## BPL-R10: rải đống cho mọi khu lúc dựng ván (và khi chuyển một file lưu cũ chưa có bãi).
func _gen_heaps() -> void:
	s.heaps = []
	s.zone_total = {}
	for z in salvage_zones():
		var taken := _heap_cells()
		var r: Rect2i = z.rect
		var placed := 0
		var tries := 0
		while placed < int(z.heaps) and tries < 3000:
			tries += 1
			var c := Vector2i(rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1))
			if _heap_ok(c, r, taken):
				_add_heap(String(z.key), c, 1 + _pick_weighted(GameData.HEAP_SIZE_WEIGHTS, GameData.HEAP_SIZE_WEIGHTS), true)
				taken[c] = true
				placed += 1
		s.zone_total[String(z.key)] = placed


## BPL-R13: sang ngày mới, mỗi khu đã mở đang có dưới HEAP_DAILY_CAP đống thì gió bới thêm một đống cỡ 1.
func _spawn_daily_heaps() -> void:
	for z in salvage_zones():
		if not zone_open(z) or heaps_in(String(z.key)).size() >= GameData.HEAP_DAILY_CAP:
			continue
		var taken := _heap_cells()
		var r: Rect2i = z.rect
		for attempt in 60:
			var c := Vector2i(rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1))
			if _heap_ok(c, r, taken):
				_add_heap(String(z.key), c, 1, false)
				break


## Số chỗ trên thùng xe đang dùng: kiện hàng cộng tải phế liệu (BPL-R11).
func rover_used() -> int:
	return on_rover().size() + int(s.get("load", 0))


## Vì sao chưa gom được đống này ("" = gom được).
func gather_block(id: int) -> String:
	var h := heap_by_id(id)
	if h.is_empty():
		return "Đống này đã dọn xong"
	var z := salvage_zone(String(h.zone))
	if not zone_open(z):
		return "%s mở ở cấp %d" % [String(z.name), int(z.level)]
	if rover_used() >= cargo_cap():
		return "Thùng xe đầy: chở ra Trạm ép" if int(s.get("load", 0)) > 0 else "Thùng xe đầy kiện hàng"
	return ""


## BPL-R11, R12: gom một tải từ đống `id` lên thùng xe. Hết tải thì đống biến mất.
func gather(id: int) -> bool:
	if gather_block(id) != "":
		return false
	var h := heap_by_id(id)
	h.left = int(h.left) - 1
	s.load = int(s.get("load", 0)) + 1
	s.salvaged = int(s.get("salvaged", 0)) + 1
	if int(h.left) <= 0:
		(s.heaps as Array).erase(h)
		if bool(h.first):
			_check_zone_cleared(String(h.zone))
	_add_xp(1)
	commit()
	return true


## BPL-R14: ở Trạm ép, mỗi tải phế liệu trên xe thành một khối ép. Trả số khối vừa ép; kiện hàng trên xe không bị đụng tới.
func compact() -> int:
	var n := int(s.get("load", 0))
	if n <= 0:
		return 0
	s.load = 0
	s.cubes = int(s.get("cubes", 0)) + n
	commit()
	return n


## BPL-R19: tiến độ dọn một khu: (số đống ban đầu đã dọn, tổng số đống ban đầu).
func zone_progress(zone_key: String) -> Vector2i:
	var total := int((s.get("zone_total", {}) as Dictionary).get(zone_key, 0))
	var left := 0
	for h in heaps_in(zone_key):
		if bool(h.first):
			left += 1
	return Vector2i(total - left, total)


## Khu đã dọn hết các đống ban đầu (BPL-R19). Nền của khu khi đó vẽ bằng ô đất trơn.
func zone_cleared(zone_key: String) -> bool:
	return (s.get("zone_done", []) as Array).has(zone_key)


## BPL-R20: vừa dọn xong đống ban đầu cuối cùng của một khu thì thưởng ngọc và kinh nghiệm, một lần duy nhất.
func _check_zone_cleared(zone_key: String) -> void:
	var p := zone_progress(zone_key)
	if zone_cleared(zone_key) or p.y <= 0 or p.x < p.y:
		return
	if not s.has("zone_done"):
		s.zone_done = []
	(s.zone_done as Array).append(zone_key)
	var index := 1
	var zones := salvage_zones()
	for i in zones.size():
		if String(zones[i].key) == zone_key:
			index = i + 1
	s.gems = int(s.gems) + GameData.ZONE_CLEAR_GEMS
	toast.emit("Đã dọn sạch %s: +%d ngọc." % [String(salvage_zone(zone_key).name), GameData.ZONE_CLEAR_GEMS])
	_add_xp(GameData.ZONE_CLEAR_XP * index)


# ----- Khôi phục công trình cũ (BPL mục 4.5) -----

func restore_entry(id: String) -> Dictionary:
	for e in GameData.RESTORE:
		if String(e.id) == id:
			return e
	return {}


func restored(id: String) -> bool:
	return (s.get("restored", []) as Array).has(id)


## Vì sao chưa khôi phục được công trình này ("" = khôi phục được).
func restore_block(id: String) -> String:
	var e := restore_entry(id)
	if e.is_empty():
		return "Không có công trình này"
	if restored(id):
		return "Đã khôi phục"
	var z := salvage_zone(String(e.zone))
	if not z.is_empty() and not zone_open(z):
		return "%s mở ở cấp %d" % [String(z.name), int(z.level)]
	var cubes := int(s.get("cubes", 0))
	if cubes < int(e.cubes):
		return "Thiếu %d khối ép" % (int(e.cubes) - cubes)
	if int(s.coins) < int(e.coins):
		return "Thiếu %d xu" % (int(e.coins) - int(s.coins))
	return ""


## BPL-R17: trả khối ép và xu, công trình có hiệu lực ngay.
func restore(id: String) -> bool:
	var why := restore_block(id)
	if why != "":
		toast.emit(why + ".")
		return false
	var e := restore_entry(id)
	s.cubes = int(s.cubes) - int(e.cubes)
	_spend(int(e.coins))
	if not s.has("restored"):
		s.restored = []
	(s.restored as Array).append(id)
	if id == "space_shuttle":
		s.shuttle_at = float(s.day) + GameData.SHUTTLE_DAYS
	toast.emit("Đã khôi phục %s. %s." % [String(e.name), String(e.fx)])
	commit()
	building_restored.emit(id)
	return true


## Công trình đầu tiên trong bảng mà lúc này khôi phục được ("" nếu chưa có cái nào).
func _restore_ready() -> String:
	for e in GameData.RESTORE:
		if restore_block(String(e.id)) == "":
			return String(e.id)
	return ""


## Nhà máy điện đã khôi phục thì xe chạy nhanh hơn ở căn cứ.
func rover_speed_mult() -> float:
	return GameData.POWER_SPEED if restored("power_plant") else 1.0


## Tàu con thoi thả một khoang khối ép xuống ô `cell` của sân (main.gd chọn ô khi nghe shuttle_ready).
func shuttle_drop(cell: Vector2i) -> void:
	(s.drops as Array).append({"id": int(s.next_id), "kind": "cubes", "cubes": GameData.SHUTTLE_CUBES, "x": cell.x, "y": cell.y})
	s.next_id = int(s.next_id) + 1
	toast.emit("Tàu con thoi vừa thả về một khoang.")
	commit()


# ======================= Khoang hồi về, mẫu vật (TVT-R27) =======================

func drop_by_id(id: int) -> Dictionary:
	for d in s.drops:
		if int(d.id) == id:
			return d
	return {}


## Xe tới chỗ khoang hồi về: mở ra, ghi mẫu vật vào bộ sưu tập, nhận tiền thưởng của mẫu vật.
func pickup(id: int) -> bool:
	var d := drop_by_id(id)
	if d.is_empty():
		return false
	(s.drops as Array).erase(d)
	# Khoang của tàu con thoi chỉ chứa khối ép, không có mẫu vật và không có thẻ khám phá.
	if String(d.get("kind", "")) == "cubes":
		s.cubes = int(s.get("cubes", 0)) + int(d.cubes)
		toast.emit("Khoang của tàu con thoi: +%d khối ép." % int(d.cubes))
		commit()
		return true
	var it := GameData.item(String(d.item))
	var album: Dictionary = s.album
	var is_new := not album.has(it.id)
	var rec: Dictionary = album.get(it.id, {"n": 0, "best": 0.0})
	var is_record: bool = (not is_new) and float(d.mass) > float(rec.best)
	rec.n = int(rec.n) + 1
	rec.best = maxf(float(rec.best), float(d.mass))
	album[it.id] = rec
	var p := GameData.planet(String(d.dest))
	var xp := roundi(2.0 * float(p.xp) * float(GameData.RARITY[int(it.rarity)].xp) * (2.0 if is_new else 1.0) * (GameData.LAB_XP if restored("research_lab") else 1.0))
	var entry := {"item": String(it.id), "dest": String(d.dest), "mass": float(d.mass), "value": int(d.value), "new": is_new, "record": is_record, "xp": xp}
	s.coins = int(s.coins) + int(d.value)
	if is_new:
		_quest_add("new", 1)
	_add_xp(xp)
	commit()
	caught.emit(entry)
	return true


## Số mẫu vật đã ghi nhận ở một hành tinh.
func found_in(p: Dictionary) -> int:
	var n := 0
	for it in p.items:
		if (s.album as Dictionary).has(it[0]):
			n += 1
	return n


func found_total() -> int:
	return (s.album as Dictionary).size()


## Việc nên làm kế tiếp ở căn cứ, để HUD nhắc người chơi: {text, icon, station, tab, drop, urgent}.
##   tab: thẻ con nên mở khi tới trạm ("quests" cho nhận thưởng nhiệm vụ; "" = mặc định).
##   station: trạm cần tới ("pad", "quest", "sell", "press"; "" nếu không gắn với trạm nào). drop: id khoang hồi về cần nhặt (−1 nếu không).
##   heap: id đống phế liệu nên gom (−1 nếu không).
##   urgent: có đơn đã nhận còn chưa tới một ngày; khi đó `text` mở đầu bằng thời gian còn lại.
## Thứ tự ưu tiên đi theo dòng chảy của một chuyến: kiện trên xe, kiện ở Kho, tàu đã có hàng, phế liệu trên xe, thưởng nhiệm vụ,
## khoang hồi về, đơn mới; hết việc vận tải thì nhắc ra bãi gom phế liệu.
func next_step() -> Dictionary:
	var step := {"text": "Chưa có đơn mới: chờ sang ngày", "icon": "calendar", "station": "", "tab": "", "drop": -1, "heap": -1, "urgent": false}
	var rover := on_rover().size()
	var depot := at_depot().size()
	var ship := on_ship().size()
	if rover > 0:
		step.text = "Chở %d kiện ra Bệ phóng" % rover
		step.icon = "rocket"
		step.station = "pad"
	elif depot > 0:
		step.text = "Lấy %d kiện ở Kho hàng" % depot
		step.icon = "box"
		step.station = "sell"
	elif ship > 0:
		# Phiếu phóng (NP mục 4): hàng đã lên tàu thì tới nhiên liệu, rồi tới thời tiết.
		if fuel_state() == "none":
			step.text = "Nạp nhiên liệu cho tàu ở Kho nhiên liệu"
			step.icon = "fuel"
			step.station = "fuel"
		elif fuel_state() == "ready" and wind_band() == 2:
			var out := wind_outlook()
			step.text = "Bão bụi: chờ gió lặng" + ("" if float(out.days) < 0.0 else " (khoảng %s)" % GameData.fmt_days(float(out.days)))
			step.icon = "wind"
			step.station = "wx"
		else:
			step.text = "Tàu đã có %d kiện: ra Bệ phóng" % ship
			step.icon = "rocket"
			step.station = "pad"
	elif int(s.get("load", 0)) > 0:
		step.text = "Chở %d tải phế liệu ra Trạm ép" % int(s.load)
		step.icon = "cube"
		step.station = "press"
	elif _restore_ready() != "":
		step.text = "Đủ khối ép: khôi phục %s" % String(restore_entry(_restore_ready()).name)
		step.icon = "cube"
		step.station = "press"
	elif quests_ready() > 0:
		step.text = "Nhận thưởng nhiệm vụ ở Đài chỉ huy"
		step.icon = "flag"
		step.station = "quest"
		step.tab = "quests"
	elif not (s.drops as Array).is_empty():
		step.text = "Nhặt khoang hồi về ngoài bãi"
		step.icon = "capsule"
		step.drop = int(s.drops[0].id)
	elif not (s.board as Array).is_empty():
		step.text = "Nhận đơn ở Đài chỉ huy"
		step.icon = "flag"
		step.station = "quest"
	else:
		# Không còn việc vận tải: nhắc ra bãi gom phế liệu, nếu có khu đã mở còn đống.
		for h in s.get("heaps", []):
			var z := salvage_zone(String(h.zone))
			if not z.is_empty() and zone_open(z):
				step.text = "Gom phế liệu ở %s" % String(z.name)
				step.icon = "cube"
				step.heap = int(h.id)
				break
	var least := 1.0
	for o in s.accepted:
		least = minf(least, days_left(o))
	if least < 1.0:
		step.urgent = true
		step.text = "Còn %s! %s" % [GameData.fmt_days(least), String(step.text)]
	return step


# ======================= Kinh nghiệm, cấp =======================

func _add_xp(n: int) -> void:
	s.xp = int(s.xp) + n
	while int(s.xp) >= GameData.xp_need(int(s.level)):
		s.xp = int(s.xp) - GameData.xp_need(int(s.level))
		s.level = int(s.level) + 1
		s.gems = int(s.gems) + 1
		leveled.emit(int(s.level))


## Hành tinh vừa mở ở cấp `level` ("" nếu không có, hoặc tuyến chưa chơi được).
func unlocked_at(level: int) -> String:
	for p in GameData.PLANETS:
		if int(p.level) == level and bool(p.ready):
			return String(p.name)
	return ""


# ======================= Nhiệm vụ =======================

func _gen_quest() -> Dictionary:
	var used: Array = []
	for q in s.get("quests", []):
		used.append(String(q.kind))
	var kinds: Array = []
	for k in ["deliver", "earn", "full", "new"]:
		if not used.has(k):
			kinds.append(k)
	if found_total() >= GameData.item_count() - 1:
		kinds.erase("new")
	if kinds.is_empty():
		kinds = ["deliver"]
	var kind: String = kinds[rng.randi() % kinds.size()]
	var lv := int(s.level)
	var open: Array = []
	for pl in GameData.PLANETS:
		if bool(pl.ready) and lv >= int(pl.level):
			open.append(pl)
	var p: Dictionary = open[rng.randi() % open.size()]
	var q := {"kind": kind, "have": 0, "need": 1, "arg": "", "gems": 2, "coins": 20 * lv, "xp": 15 * lv, "text": ""}
	match kind:
		"deliver":
			q.arg = String(p.id)
			q.need = 3
			q.text = "Giao 3 đơn tới %s" % p.name
		"earn":
			q.need = int(p.pay) * 12
			q.text = "Thu về %d xu tiền công" % int(q.need)
		"full":
			q.need = 2
			q.gems = 3
			q.text = "Phóng 2 chuyến đầy tàu"
		"new":
			q.need = 2
			q.gems = 3
			q.text = "Ghi 2 mẫu vật mới vào bộ sưu tập"
	return q


func _quest_add(kind: String, amount: int, arg: String = "") -> void:
	for q in s.quests:
		if String(q.kind) == kind and (String(q.arg) == "" or String(q.arg) == arg):
			q.have = mini(int(q.need), int(q.have) + amount)


func quest_done(q: Dictionary) -> bool:
	return int(q.have) >= int(q.need)


func quests_ready() -> int:
	var n := 0
	for q in s.quests:
		if quest_done(q):
			n += 1
	return n


func claim_quest(index: int) -> void:
	var qs: Array = s.quests
	if index < 0 or index >= qs.size() or not quest_done(qs[index]):
		return
	var q: Dictionary = qs[index]
	s.gems = int(s.gems) + int(q.gems)
	s.coins = int(s.coins) + int(q.coins)
	qs.remove_at(index)
	qs.insert(index, _gen_quest())
	toast.emit("Xong nhiệm vụ: +%d ngọc, +%d xu." % [int(q.gems), int(q.coins)])
	_add_xp(int(q.xp))
	commit()
