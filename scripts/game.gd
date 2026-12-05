extends Node
## Trạng thái và luật chơi (autoload "Game"). Không vẽ gì: cảnh (WorldView) và giao diện (main.gd) nghe tín hiệu.
##
## Vòng chơi: chọn điểm đến → start_launch() → người chơi giữ lực đẩy trong vùng xanh (WorldView chạy phần này)
## → finish_launch(): thành công thì một khoang hàng rơi xuống căn cứ → lái xe tới, pickup() → khám phá vào thùng xe và bộ sưu tập
## → sell_all() ở Kho hàng lấy xu → upgrade() ở Xưởng → lên cấp mở điểm đến mới. Nhiệm vụ cho ngọc.

signal changed
signal toast(msg: String)
signal launch_started(desc: Dictionary)
signal caught(entry: Dictionary)
signal leveled(level: int)

const SAVE_PATH := "user://bephong_v2.save"
const SAVE_VERSION := 2
const CHEAT_COINS := 9999999

var s: Dictionary = {}
var rng := RandomNumberGenerator.new()
var launching: bool = false
## Chế độ thử (chỉ bật tay trong bản debug): xu và ngọc không bao giờ cạn, mở mọi điểm đến.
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
	if not (v is Dictionary) or int((v as Dictionary).get("v", 0)) != SAVE_VERSION:
		return false
	s = v
	launching = false
	return true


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
	s = {
		"v": SAVE_VERSION, "coins": 60, "gems": 5, "xp": 0, "level": 1, "dest": "karman",
		"up": {"engine": 0, "hull": 0, "nav": 0, "cargo": 0},
		"cargo": [], "drops": [], "album": {}, "quests": [],
		"boost": false, "launches": 0, "next_id": 1,
	}
	while (s.quests as Array).size() < GameData.QUEST_SLOTS:
		(s.quests as Array).append(_gen_quest())
	commit()


# ======================= Điểm đến =======================

func dest() -> Dictionary:
	return GameData.dest(String(s.dest))


func dest_unlocked(d: Dictionary) -> bool:
	return cheat or int(s.level) >= int(d.level)


func set_dest(id: String) -> void:
	var d := GameData.dest(id)
	if not dest_unlocked(d):
		toast.emit("%s mở ở cấp %d." % [d.name, int(d.level)])
		return
	s.dest = id
	commit()


## Chuyển sang điểm đến kế (step = 1) hoặc trước (−1), kể cả điểm chưa mở (để xem cần cấp mấy).
func cycle_dest(step: int) -> void:
	var n := GameData.DEST.size()
	s.dest = GameData.DEST[posmod(GameData.dest_index(String(s.dest)) + step, n)].id
	commit()


## Số khám phá đã ghi nhận ở một điểm đến.
func found_in(d: Dictionary) -> int:
	var n := 0
	for it in d.items:
		if (s.album as Dictionary).has(it[0]):
			n += 1
	return n


func found_total() -> int:
	return (s.album as Dictionary).size()


# ======================= Nâng cấp =======================

func up(key: String) -> int:
	return int((s.up as Dictionary).get(key, 0))


func cargo_cap() -> int:
	return GameData.CARGO_BASE + up("cargo")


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


# ======================= Phóng =======================

## Lý do chưa phóng được ("" = phóng được).
func launch_block() -> String:
	var d := dest()
	if launching:
		return "Đang phóng"
	if not dest_unlocked(d):
		return "Mở ở cấp %d" % int(d.level)
	if (s.drops as Array).size() >= GameData.MAX_DROPS:
		return "Còn %d khoang hàng chưa nhặt" % (s.drops as Array).size()
	if int(s.coins) < int(d.fuel):
		return "Thiếu xu mua nhiên liệu"
	return ""


func buy_boost() -> void:
	if bool(s.boost):
		return
	if int(s.gems) < GameData.BOOST_GEMS:
		toast.emit("Chưa đủ ngọc: cần %d." % GameData.BOOST_GEMS)
		return
	s.gems = int(s.gems) - GameData.BOOST_GEMS
	s.boost = true
	commit()


## Chọn độ hiếm cho lần phóng này. Dẫn đường tốt và chip dẫn đường đẩy trọng số về phía hiếm.
func _roll_rarity() -> int:
	var nav := up("nav")
	var w: Array = []
	var total := 0.0
	for r in GameData.RARITY.size():
		var x: float = float(GameData.RARITY[r].weight) * pow(1.0 + 0.18 * float(nav), float(r))
		if bool(s.boost):
			x = 0.0 if r == 0 else x * float(r + 1)
		w.append(x)
		total += x
	var roll := rng.randf() * total
	for r in w.size():
		roll -= float(w[r])
		if roll <= 0.0:
			return r
	return 0


func _roll_item(d: Dictionary, rarity: int) -> String:
	var pool: Array = []
	for it in d.items:
		if int(it[2]) == rarity:
			pool.append(it[0])
	if pool.is_empty():
		return String(d.items[0][0])
	return String(pool[rng.randi() % pool.size()])


## Thông số của trò giữ lực đẩy cho một lần phóng (điểm đến xa và khám phá hiếm thì khó hơn; nâng cấp làm dễ lại).
##   hw: nửa bề rộng vùng xanh (thang 0…1). zspeed: tốc độ vùng xanh trôi (thang/giây).
##   duration: số giây phải giữ trong vùng xanh để tới nơi. hull: số giây chịu được ngoài vùng xanh.
func launch_params(dest_idx: int, rarity: int) -> Dictionary:
	return {
		"hw": clampf(0.17 - 0.012 * float(dest_idx) - 0.012 * float(rarity) + 0.012 * float(up("nav")), 0.07, 0.24),
		"zspeed": 0.35 + 0.08 * float(dest_idx) + 0.07 * float(rarity),
		"duration": (6.0 + 1.2 * float(dest_idx)) / (1.0 + 0.12 * float(up("engine"))),
		"hull": maxf(1.2, 2.4 - 0.12 * float(dest_idx)) * (1.0 + 0.25 * float(up("hull"))),
	}


func start_launch() -> void:
	var why := launch_block()
	if why != "":
		toast.emit(why + ".")
		return
	var d := dest()
	var idx := GameData.dest_index(String(d.id))
	var rarity := _roll_rarity()
	var desc := launch_params(idx, rarity)
	desc["dest"] = String(d.id)
	desc["dest_idx"] = idx
	desc["rarity"] = rarity
	desc["item"] = _roll_item(d, rarity)
	desc["boost"] = bool(s.boost)
	s.coins = int(s.coins) - int(d.fuel)
	s.boost = false
	launching = true
	changed.emit()
	launch_started.emit(desc)


## Kết thúc lần phóng. Thành công: khoang hàng rơi xuống ô `cell` của bản đồ, chờ xe tới nhặt.
func finish_launch(desc: Dictionary, success: bool, cell: Vector2i) -> void:
	launching = false
	s.launches = int(s.launches) + 1
	if success:
		var it := GameData.item(String(desc.item))
		var d := GameData.dest(String(desc.dest))
		var f := rng.randf()
		var mass: float = lerpf(float(it.min), float(it.max), f * f)    # phần lớn nhỏ, thỉnh thoảng mới gặp món to
		var value := roundi(float(d.value) * float(GameData.RARITY[int(it.rarity)].value) * (0.8 + 0.6 * f))
		(s.drops as Array).append({"id": int(s.next_id), "item": String(it.id), "dest": String(d.id), "mass": mass, "value": value, "x": cell.x, "y": cell.y})
		s.next_id = int(s.next_id) + 1
		toast.emit("Khoang hàng đang rơi về căn cứ. Lái xe tới nhặt!")
	else:
		_add_xp(4)
		toast.emit("Mất tín hiệu. Giữ tên lửa trong vùng xanh lâu hơn nhé.")
	commit()


# ======================= Nhặt, bán =======================

func drop_by_id(id: int) -> Dictionary:
	for d in s.drops:
		if int(d.id) == id:
			return d
	return {}


## Xe tới chỗ khoang hàng: mở ra, ghi vào bộ sưu tập, chất lên thùng xe. Trả false khi thùng xe đầy.
func pickup(id: int) -> bool:
	var d := drop_by_id(id)
	if d.is_empty():
		return false
	if (s.cargo as Array).size() >= cargo_cap():
		toast.emit("Thùng xe đầy (%d/%d). Về Kho hàng bán bớt đã." % [(s.cargo as Array).size(), cargo_cap()])
		return false
	(s.drops as Array).erase(d)
	var it := GameData.item(String(d.item))
	var album: Dictionary = s.album
	var is_new := not album.has(it.id)
	var rec: Dictionary = album.get(it.id, {"n": 0, "best": 0.0})
	var is_record: bool = (not is_new) and float(d.mass) > float(rec.best)
	rec.n = int(rec.n) + 1
	rec.best = maxf(float(rec.best), float(d.mass))
	album[it.id] = rec
	var dd := GameData.dest(String(d.dest))
	var xp := roundi(float(dd.xp) * float(GameData.RARITY[int(it.rarity)].xp) * (2.0 if is_new else 1.0))
	var entry := {"item": String(it.id), "dest": String(d.dest), "mass": float(d.mass), "value": int(d.value), "new": is_new, "record": is_record, "xp": xp}
	(s.cargo as Array).append(entry)
	_quest_add("catch", 1, String(d.dest))
	if int(it.rarity) >= 1:
		_quest_add("rare", 1)
	if is_new:
		_quest_add("new", 1)
	_add_xp(xp)
	commit()
	caught.emit(entry)
	return true


func cargo_value() -> int:
	var t := 0
	for e in s.cargo:
		t += int(e.value)
	return t


func sell_all() -> void:
	var t := cargo_value()
	if t <= 0:
		return
	s.coins = int(s.coins) + t
	(s.cargo as Array).clear()
	_quest_add("sell", t)
	toast.emit("Bán hết, thu về %d xu." % t)
	commit()


func sell_one(index: int) -> void:
	var c: Array = s.cargo
	if index < 0 or index >= c.size():
		return
	var v := int(c[index].value)
	s.coins = int(s.coins) + v
	c.remove_at(index)
	_quest_add("sell", v)
	commit()


# ======================= Kinh nghiệm, cấp =======================

func _add_xp(n: int) -> void:
	s.xp = int(s.xp) + n
	while int(s.xp) >= GameData.xp_need(int(s.level)):
		s.xp = int(s.xp) - GameData.xp_need(int(s.level))
		s.level = int(s.level) + 1
		s.gems = int(s.gems) + 1
		leveled.emit(int(s.level))


## Điểm đến vừa mở ở cấp `level` ("" nếu không có).
func unlocked_at(level: int) -> String:
	for d in GameData.DEST:
		if int(d.level) == level:
			return String(d.name)
	return ""


# ======================= Nhiệm vụ =======================

func _gen_quest() -> Dictionary:
	var used: Array = []
	for q in s.get("quests", []):
		used.append(String(q.kind))
	var kinds: Array = []
	for k in ["catch", "sell", "rare", "new"]:
		if not used.has(k):
			kinds.append(k)
	if found_total() >= GameData.item_count() - 1:
		kinds.erase("new")
	if kinds.is_empty():
		kinds = ["catch"]
	var kind: String = kinds[rng.randi() % kinds.size()]
	var lv := int(s.level)
	var q := {"kind": kind, "have": 0, "need": 1, "arg": "", "gems": 2, "coins": 20 * lv, "xp": 15 * lv, "text": ""}
	match kind:
		"catch":
			var open: Array = []
			for d in GameData.DEST:
				if lv >= int(d.level):
					open.append(d)
			var d: Dictionary = open[rng.randi() % open.size()]
			q.arg = String(d.id)
			q.need = 3
			q.text = "Mang về 3 khám phá từ %s" % d.name
		"sell":
			q.need = roundi(float(dest().value) * 4.0)
			q.text = "Bán hàng thu về %d xu" % int(q.need)
		"rare":
			q.need = 2
			q.gems = 3
			q.text = "Tìm 2 khám phá hạng Hiếm trở lên"
		"new":
			q.need = 2
			q.gems = 3
			q.text = "Ghi 2 khám phá mới vào bộ sưu tập"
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
