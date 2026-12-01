extends SceneTree
## Dựng gói bản đồ đô thị res://maps/urban_hq/ (map.json + map.bin) — đóng vai "trình soạn bản đồ":
##   godot --headless --path . -s res://tools/gen_map.gd
## Bố cục (theo bộ ô Kenney "Isometric City": đường rộng 1 ô, vỉa hè nằm sẵn trong ô đường):
## 3×3 khu phố bê tông 16×16 ô, cách nhau bằng đường 1 ô → 50×50 ô. Khu giữa (gốc O, O) là khu đất của căn cứ:
## ô cỏ hoang chia 3 giai đoạn giải tỏa (zone 0, 1, 2 lồng nhau). Tám khu còn lại là khung cảnh.
## Mọi vị trí công trình, cây, đèn, xe, rào và nhà phố ghi vào file bản đồ dưới dạng actor; mã trò chơi chỉ đọc file.
## Chạy lại sẽ ghi đè gói bản đồ (dùng hạt giống cố định nên kết quả luôn như nhau).

const MAP_ID := "urban_hq"
const BLOCK := 16
const ROAD := 1
const PITCH := 17        # BLOCK + ROAD
const W := 50
const H := 50
const O := 17            # ô gốc của khu phố căn cứ (khu giữa)
const SEED := 20261201

# Số mẫu ô trong tileset URBAN (xem tilesets/urban.json).
const T_ROAD_X := 0
const T_ROAD_Y := 1
const T_CROSS := 2
const T_ZEBRA_X := 3
const T_ZEBRA_Y := 4
const T_CONCRETE := 5
const T_CONCRETE_B := 6
const T_GRASS := 7

var _m: GameMap
var _n := 0
var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_rng.seed = SEED
	_m = GameMap.blank(MAP_ID, W, H, "URBAN")
	_m.title = "Khu phố cũ"
	_m.author = "Bệ Phóng"
	_m.bounds = Rect2i(O - 6, O - 6, BLOCK + 12, BLOCK + 12)
	_terrain()
	_zones()
	_slots()
	_props()
	var ok := _m.save("res://maps/%s/" % MAP_ID)
	var errs := _m.validate()
	print("Đã ghi bản đồ %s: %d×%d ô, %d actor%s" % [MAP_ID, W, H, _m.actors.size(), "" if ok else " (LỖI GHI FILE)"])
	for e in errs:
		print("  cảnh báo: ", e)
	quit()


func _terrain() -> void:
	# Nền bê tông xen kẽ hai biến thể cho đỡ đều.
	for y in H:
		for x in W:
			_m.set_cell(Vector2i(x, y), T_CONCRETE if (x * 7 + y * 13) % 2 == 0 else T_CONCRETE_B, 0)
	# Đường: hai đường dọc theo y (x = 16, 33) cắt hai đường dọc theo x (y = 16, 33), giao nhau là ngã tư.
	var roads := [O - ROAD, O + BLOCK]
	for r in roads:
		for k in range(0, H):
			_m.set_cell(Vector2i(r, k), T_ROAD_Y, 0)
		for k in range(0, W):
			_m.set_cell(Vector2i(k, r), T_ROAD_X, 0)
	for rx in roads:
		for ry in roads:
			_m.set_cell(Vector2i(rx, ry), T_CROSS, 0)
	# Vạch qua đường ở hai đầu mỗi đường chạy sát khu căn cứ.
	for r in roads:
		for e in [O, O + BLOCK - 1]:
			_m.set_cell(Vector2i(r, e), T_ZEBRA_Y, 0)
			_m.set_cell(Vector2i(e, r), T_ZEBRA_X, 0)
	# Bãi hoang của khu căn cứ: cỏ.
	for y in range(O + 1, O + BLOCK - 1):
		for x in range(O + 1, O + BLOCK - 1):
			_m.set_cell(Vector2i(x, y), T_GRASS, 0)


func _zones() -> void:
	for y in range(O + 1, O + BLOCK - 1):
		for x in range(O + 1, O + BLOCK - 1):
			_m.set_zone(Vector2i(x, y), 2)
	for y in range(O + 2, O + BLOCK - 2):
		for x in range(O + 2, O + BLOCK - 2):
			_m.set_zone(Vector2i(x, y), 1)
	for y in range(O + 5, O + 11):
		for x in range(O + 5, O + 11):
			_m.set_zone(Vector2i(x, y), 0)


func _actor(type: String, loc: Vector2, extra: Dictionary = {}) -> Dictionary:
	var a := {"Id": "Actor%d" % _n, "Type": type, "Location": loc, "Owner": "Neutral", "Facing": 0}
	a.merge(extra, true)
	_n += 1
	_m.actors.append(a)
	return a


## Chỗ đặt công trình của trò chơi (toạ độ tương đối khu căn cứ; Building = id trong danh mục công trình).
func _slots() -> void:
	var table := [
		["ctrl", "control_tower", Vector2i(5, 5), Vector2i(2, 2)],
		["pad1", "launch_pad", Vector2i(8, 8), Vector2i(3, 3)],
		["pad2", "launch_pad", Vector2i(8, 3), Vector2i(3, 3)],
		["pad3", "launch_pad", Vector2i(3, 8), Vector2i(3, 3)],
		["shop", "workshop", Vector2i(3, 3), Vector2i(3, 2)],
		["asm", "hangar", Vector2i(11, 6), Vector2i(3, 3)],
		["wx", "communications_center", Vector2i(11, 3), Vector2i(2, 2)],
		["fuel", "fuel_depot", Vector2i(7, 11), Vector2i(3, 2)],
	]
	for s in table:
		var p: Vector2i = s[2]
		var sz: Vector2i = s[3]
		_actor("slot", Vector2(p + Vector2i(O, O)), {"Key": s[0], "Building": s[1], "Size": Vector2(sz), "Owner": "Player"})


func _props() -> void:
	var base := Vector2(O, O)
	# Cây dọc mép khu phố của căn cứ (ô ngoài cùng, ngoài khu đất giải tỏa được).
	for i in 7:
		var t := 1.5 + float(i) * 2.0
		for g in [Vector2(0.5, t), Vector2(BLOCK - 0.5, t), Vector2(t, 0.5), Vector2(t, BLOCK - 0.5)]:
			_actor("tree", base + g, {"Scale": snappedf(0.9 + _rng.randf() * 0.25, 0.01)})
	# Đèn đường ở các góc và giữa cạnh (Variant 0 = tay đèn ngả sang phải, 1 = sang trái).
	for g in [Vector2(0.35, 0.35), Vector2(15.65, 0.35), Vector2(0.35, 15.65), Vector2(15.65, 15.65), Vector2(8.0, 0.35), Vector2(8.0, 15.65), Vector2(0.35, 8.0), Vector2(15.65, 8.0)]:
		_actor("lamp", base + g, {"Variant": 0 if g.x < 8.0 else 1})
	# Ô tô đỗ trên các đường quanh khu căn cứ (Facing 0 = chạy dọc theo x, 256 = dọc theo y).
	var paints := ["e0584a", "4a86d8", "ecc84a", "f1f1ee", "4aae77"]
	var cars := [[Vector2(-0.7, 3.0), 256], [Vector2(-0.7, 9.5), 256], [Vector2(-0.7, 13.0), 256], [Vector2(16.2, 4.5), 256],
		[Vector2(16.2, 11.0), 256], [Vector2(4.0, -0.7), 0], [Vector2(11.0, -0.7), 0], [Vector2(6.0, 16.2), 0], [Vector2(12.5, 16.2), 0]]
	for c in cars:
		_actor("car", base + (c[0] as Vector2), {"Facing": c[1], "Color": paints[_rng.randi() % paints.size()]})
	_debris(base)
	_city()


## Đồ trong bãi hoang (Debris: chỉ hiện ở phần đất chưa giải tỏa): cây dại, rào bê tông, xác xe, nhà hoang; tránh các chỗ đặt công trình.
func _debris(base: Vector2) -> void:
	var avoid: Array[Rect2] = []
	for a in _m.actors:
		if a.Type == "slot":
			avoid.append(Rect2(a.Location as Vector2, a.Size as Vector2).grow(0.8))
	var rust := ["a8694a", "8a8f96", "9a8a62"]
	var concrete := ["b9b4a4", "a6adb4", "c2b79e"]
	var placed: Array[Vector2] = []
	var tries := 0
	while placed.size() < 40 and tries < 4000:
		tries += 1
		var g := Vector2(1.2 + _rng.randf() * 11.4, 1.2 + _rng.randf() * 11.4)
		var bad := false
		for r in avoid:
			if r.has_point(base + g):
				bad = true
				break
		if not bad:
			for o in placed:
				if o.distance_to(g) < 1.6:
					bad = true
					break
		if bad:
			continue
		placed.append(g)
		var roll := _rng.randf()
		if roll < 0.40:
			_actor("tree", base + g, {"Debris": true, "Scale": snappedf(0.85 + _rng.randf() * 0.3, 0.01)})
		elif roll < 0.65:
			_actor("barrier", base + g, {"Debris": true, "Variant": _rng.randi() % 4})
		elif roll < 0.85:
			_actor("wreck", base + g, {"Debris": true, "Facing": 256 if _rng.randf() < 0.5 else 0, "Color": rust[_rng.randi() % rust.size()]})
		else:
			_actor("shed", base + g, {"Debris": true, "Size": Vector2(2, 2), "Height": snappedf(34.0 + _rng.randf() * 40.0, 1.0), "Color": concrete[_rng.randi() % concrete.size()]})


## Nhà phố của tám khu láng giềng: mỗi khu bốn nhà; khu nằm phía trước camera (bi hoặc bj dương) thấp hơn cho khỏi che căn cứ.
func _city() -> void:
	var walls := ["e3d9c2", "b9c8d8", "d9a58a", "a9b6c4", "ecdcae", "a9cde0"]
	for bi in range(-1, 2):
		for bj in range(-1, 2):
			if bi == 0 and bj == 0:
				continue
			var front: bool = bi > 0 or bj > 0
			for ix in 2:
				for iy in 2:
					var w := 4.4 + _rng.randf() * 1.6
					var d := 4.4 + _rng.randf() * 1.6
					var lot := Vector2(float(O + bi * PITCH) + 1.5 + float(ix) * 7.0, float(O + bj * PITCH) + 1.5 + float(iy) * 7.0)
					var h := 56.0 + _rng.randf() * 150.0
					if front:
						h *= 0.5
					_actor("cbuilding", lot + Vector2((6.0 - w) * 0.5, (6.0 - d) * 0.5), {"Size": Vector2(snappedf(w, 0.01), snappedf(d, 0.01)), "Height": snappedf(h, 1.0), "Color": walls[_rng.randi() % walls.size()]})
