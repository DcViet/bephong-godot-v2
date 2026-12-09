extends SceneTree
## Dựng gói bản đồ đất đỏ res://maps/red_base/ (map.json + map.bin) cho bộ hình "Bệ Phóng · MARS 2060":
##   godot --headless --path . -s res://tools/gen_map_mars.gd
## 50 × 50 ô, khu đất căn cứ 16 × 16 ô ở giữa (gốc O, O) với ba vùng giải tỏa lồng nhau, đường dịch vụ rộng 1 ô bao quanh.
## Nền là đất và đá đỏ, sân căn cứ lát tấm. Quanh căn cứ là các công trình cũ làm cảnh (actor "building") và bốn khu bãi phế liệu.
##
## Sân căn cứ quy hoạch theo cách bố trí của sân bay vũ trụ thật (Kennedy LC-39, Kourou):
##   - Khu phóng tách riêng ở phía sau: bệ phóng, hai cột thu lôi hai bên bệ (actor "mast"), kho nhiên liệu ở rìa khu phóng.
##   - Đường vận chuyển (crawlerway) chạy thẳng từ phố chính lên bệ, như đường nối nhà lắp ráp với bệ phóng.
##   - Phố chính cắt ngang sân, hai đầu nối ra đường dịch vụ. Dãy nhà hỗ trợ đứng một hàng dọc phố, cửa quay ra phố:
##     Kho hàng (nơi tập kết hàng trước khi lên tàu), Đài chỉ huy đứng cạnh đường vận chuyển để nhìn thẳng lên bệ, rồi Xưởng.
##   - Trạm thông tin (ăng-ten) ở góc trước, xa bệ phóng nhất. Bãi đỗ xe và bãi kiện hàng xếp thành hàng.
##   - Ngoài sân: tàu con thoi đỗ ở đầu một đường băng trong Khu đường băng.
## Mỗi trạm ghi rõ ô cửa (khoá "Door") nằm trên đường, để xe luôn đỗ ở mặt trước công trình.
## Chạy lại sẽ ghi đè gói bản đồ (hạt giống cố định nên kết quả luôn như nhau).

const MAP_ID := "red_base"
const BLOCK := 16
const ROAD := 1
const W := 50
const H := 50
const O := 17            # ô gốc của khu căn cứ
const SEED := 20261206

# Số mẫu ô trong tileset MARS (xem tilesets/mars.json).
const T_ROAD_X := 0
const T_ROAD_Y := 1
const T_CROSS := 2
const T_ZEBRA_X := 3
const T_ZEBRA_Y := 4
const T_PANEL := 5
const T_REGOLITH := 6
const T_ROCKY := 7

var _m: GameMap
var _n := 0
var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_rng.seed = SEED
	_m = GameMap.blank(MAP_ID, W, H, "MARS")
	_m.title = "Bãi đất đỏ"
	_m.author = "Bệ Phóng"
	_m.bounds = Rect2i(O - 6, O - 6, BLOCK + 12, BLOCK + 12)
	_terrain()
	_roads()
	_zones()
	_slots()
	_scenery()
	var ok := _m.save("res://maps/%s/" % MAP_ID)
	var errs := _m.validate()
	print("Đã ghi bản đồ %s: %d×%d ô, %d actor%s" % [MAP_ID, W, H, _m.actors.size(), "" if ok else " (LỖI GHI FILE)"])
	for e in errs:
		print("  cảnh báo: ", e)
	quit()


func _terrain() -> void:
	# Đất đỏ, rải các mảng đá theo từng cụm (lưới nhiễu thô 5 × 5 ô, nội suy rồi lấy ngưỡng).
	var coarse: Dictionary = {}
	for cy in range(0, H / 5 + 2):
		for cx in range(0, W / 5 + 2):
			coarse[Vector2i(cx, cy)] = _rng.randf()
	for y in H:
		for x in W:
			var fx := float(x) / 5.0
			var fy := float(y) / 5.0
			var c0 := Vector2i(floori(fx), floori(fy))
			var tx := fx - float(c0.x)
			var ty := fy - float(c0.y)
			var top := lerpf(float(coarse[c0]), float(coarse[c0 + Vector2i(1, 0)]), tx)
			var bot := lerpf(float(coarse[c0 + Vector2i(0, 1)]), float(coarse[c0 + Vector2i(1, 1)]), tx)
			var v := lerpf(top, bot, ty) + (_rng.randf() - 0.5) * 0.2
			_m.set_cell(Vector2i(x, y), T_ROCKY if v > 0.66 else T_REGOLITH, 0)
	# Đường dịch vụ: hai đường dọc theo y (x = 16, 33) cắt hai đường dọc theo x (y = 16, 33).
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
	# Vành đất trơn quanh sân căn cứ, rồi sân lát tấm.
	for y in range(O, O + BLOCK):
		for x in range(O, O + BLOCK):
			_m.set_cell(Vector2i(x, y), T_REGOLITH, 0)
	for y in range(O + 1, O + BLOCK - 1):
		for x in range(O + 1, O + BLOCK - 1):
			_m.set_cell(Vector2i(x, y), T_PANEL, 0)


## Đường trong sân và đường băng (toạ độ tương đối khu căn cứ).
const AVENUE_Y := 9          # phố chính chạy dọc theo x
const CRAWLER_X := 6         # đường vận chuyển chạy dọc theo y, từ phố chính lên bệ phóng
const CRAWLER_TOP := 5       # ô đầu đường vận chuyển (ngay trước bệ)
const RUNWAY_X := 19         # tim đường băng (dọc theo y); đường băng rộng ba làn
const RUNWAY_FROM := 8       # ngay sau chỗ tàu con thoi đỗ
const RUNWAY_TO := 15        # dừng trước đường dịch vụ

func _roads() -> void:
	# Phố chính: từ đường dịch vụ bên này sang bên kia, cắt qua cả vành đất quanh sân. Hai đầu vào sân có vạch qua đường.
	for x in range(0, BLOCK):
		_m.set_cell(Vector2i(O + x, O + AVENUE_Y), T_ROAD_X, 0)
	_m.set_cell(Vector2i(O, O + AVENUE_Y), T_ZEBRA_X, 0)
	_m.set_cell(Vector2i(O + BLOCK - 1, O + AVENUE_Y), T_ZEBRA_X, 0)
	_m.set_cell(Vector2i(O - ROAD, O + AVENUE_Y), T_CROSS, 0)
	_m.set_cell(Vector2i(O + BLOCK, O + AVENUE_Y), T_CROSS, 0)
	# Đường vận chuyển lên bệ phóng.
	for y in range(CRAWLER_TOP, AVENUE_Y):
		_m.set_cell(Vector2i(O + CRAWLER_X, O + y), T_ROAD_Y, 0)
	_m.set_cell(Vector2i(O + CRAWLER_X, O + AVENUE_Y), T_CROSS, 0)
	# Đường băng của tàu con thoi trong Khu đường băng: ba làn mặt đường liền nhau, rộng bằng thân tàu.
	for y in range(RUNWAY_FROM, RUNWAY_TO + 1):
		for dx in [-1, 0, 1]:
			_m.set_cell(Vector2i(O + RUNWAY_X + int(dx), O + y), T_ROAD_Y, 0)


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


## Chỗ đặt công trình của trò chơi (toạ độ tương đối khu căn cứ): khoá, công trình, góc sau, cỡ nền, ô cửa (null = không có cửa).
## Khu phóng ở hàng sau (bệ phóng giữa, kho nhiên liệu ở rìa); dãy nhà hỗ trợ đứng một hàng, mặt trước thẳng theo phố chính.
## pad2 và pad3 là chỗ dành sẵn, hiện chưa vẽ. tools/map_test.gd kiểm tra ảnh các công trình đang vẽ không đè lên nhau.
func _slots() -> void:
	var table := [
		["pad1", "launch_pad", Vector2i(5, 2), Vector2i(3, 3), Vector2i(CRAWLER_X, CRAWLER_TOP)],
		["fuel", "fuel_depot", Vector2i(9, 2), Vector2i(3, 2), Vector2i(11, 4)],
		["asm", "hangar", Vector2i(2, 6), Vector2i(3, 3), Vector2i(3, AVENUE_Y)],
		["ctrl", "control_tower", Vector2i(8, 7), Vector2i(2, 2), Vector2i(9, AVENUE_Y)],
		["shop", "workshop", Vector2i(11, 7), Vector2i(3, 2), Vector2i(12, AVENUE_Y)],
		["wx", "communications_center", Vector2i(12, 12), Vector2i(2, 2), null],
		["pad2", "launch_pad", Vector2i(8, 10), Vector2i(3, 3), null],
		["pad3", "launch_pad", Vector2i(2, 2), Vector2i(3, 3), null],
	]
	for s in table:
		var p: Vector2i = s[2]
		var sz: Vector2i = s[3]
		var extra := {"Key": s[0], "Building": s[1], "Size": Vector2(sz), "Owner": "Player"}
		if s[4] != null:
			extra["Door"] = Vector2((s[4] as Vector2i) + Vector2i(O, O))
		_actor("slot", Vector2(p + Vector2i(O, O)), extra)
	# Hai cột thu lôi hai bên bệ phóng, cách tâm bệ hai ô theo mỗi chiều (Kourou dựng bốn cột quanh bệ, LC-39B ba cột).
	# Chỉ đặt ở hai góc nằm ngang hàng với bệ trên màn hình: hai góc còn lại sẽ đứng ngay trước và ngay sau tên lửa.
	for d in [Vector2i(-2, 2), Vector2i(2, -2)]:
		_actor("mast", Vector2(Vector2i(O + 6, O + 3) + (d as Vector2i)), {"Size": Vector2(1, 1)})


func _scenery() -> void:
	var base := Vector2(O, O)
	# Công trình làm cảnh quanh căn cứ (toạ độ tương đối khu căn cứ; bên kia đường dịch vụ).
	# Phía sau (x hoặc y âm) đặt công trình cao; phía trước (x hoặc y ≥ 17) chỉ đặt thứ thấp để khỏi che sân.
	var around := [
		["power_plant", Vector2i(-6, 1), Vector2i(3, 3)],
		["storage_hangar", Vector2i(-6, 6), Vector2i(3, 3)],
		["cargo_hub", Vector2i(-6, 11), Vector2i(3, 2)],
		["research_lab", Vector2i(1, -6), Vector2i(3, 3)],
		["operations_center", Vector2i(6, -5), Vector2i(3, 2)],
		["defense_turret", Vector2i(11, -5), Vector2i(2, 2)],
		["space_shuttle", Vector2i(18, 5), Vector2i(3, 2)],
		["communications_satellite", Vector2i(5, 18), Vector2i(2, 2)],
	]
	for b in around:
		var p: Vector2i = b[1]
		var sz: Vector2i = b[2]
		var extra := {"Building": b[0], "Size": Vector2(sz)}
		# Kho chứa bên kia đường là Trạm ép (BPL-R14): xe tới cửa của nó để ép phế liệu thành khối.
		if String(b[0]) == "storage_hangar":
			extra["Key"] = "press"
		_actor("building", base + Vector2(p), extra)
		# Nền dưới công trình làm cảnh là đất trơn (ảnh công trình đã có tấm nền riêng).
		for y in range(p.y - 1, p.y + sz.y + 1):
			for x in range(p.x - 1, p.x + sz.x + 1):
				var c := Vector2i(O + x, O + y)
				if _m.in_map(c) and _m.terrain_at(c) != "Road":
					_m.set_cell(c, T_REGOLITH, 0)
	# Bốn khu bãi phế liệu (BPL-R8): mỗi khu là một cạnh của dải đất rộng 5 ô quanh căn cứ, xếp kiểu chong chóng để không chồng nhau.
	# Location và Size là khung ô (toạ độ bản đồ); Level là cấp người chơi mở khu; Heaps là số đống lúc dựng ván.
	var lo := O - 6          # mép khung nhìn phía thấp
	var hi := O + BLOCK + 1  # ô đầu tiên bên kia đường phía cao
	var zones := [
		["z1", "Khu kho bãi", Vector2i(lo, lo), Vector2i(5, 22), 1, 18],
		["z2", "Khu nghiên cứu", Vector2i(O, lo), Vector2i(22, 5), 2, 18],
		["z3", "Khu đường băng", Vector2i(hi, O), Vector2i(5, 22), 3, 20],
		["z4", "Khu ăng-ten", Vector2i(lo, hi), Vector2i(22, 5), 4, 20],
	]
	for z in zones:
		_actor("salvage_zone", Vector2(z[2] as Vector2i), {"Key": z[0], "Name": z[1], "Size": Vector2(z[3] as Vector2i), "Level": z[4], "Heaps": z[5]})
	# Trong sân (ô nguyên, xe không đi vào được; tránh ô cửa của các trạm và mặt đường).
	# Bãi kiện: ba kiện xếp một hàng sát hông Kho hàng, phía đường vận chuyển.
	_actor("sprite", base + Vector2(5, 6), {"Sprite": "crates/freight_container", "Size": Vector2(1, 1), "Scale": 0.44})
	_actor("sprite", base + Vector2(5, 7), {"Sprite": "crates/standard_crate", "Size": Vector2(1, 1), "Scale": 0.36})
	_actor("sprite", base + Vector2(5, 8), {"Sprite": "crates/thermal_crate", "Size": Vector2(1, 1), "Scale": 0.36})
	# Bãi đỗ xe: một hàng bên kia phố chính, đối diện Kho hàng, cách nhau một ô.
	_actor("sprite", base + Vector2(2, 11), {"Sprite": "mining_rover_se", "Size": Vector2(1, 1), "Scale": 1.3})
	_actor("sprite", base + Vector2(4, 11), {"Sprite": "crew_rover_se", "Size": Vector2(1, 1), "Scale": 1.3})
	_actor("sprite", base + Vector2(6, 11), {"Sprite": "forklift", "Size": Vector2(1, 1), "Scale": 1.2})
	# Xe bồn đỗ trước kho nhiên liệu.
	_actor("sprite", base + Vector2(9, 4), {"Sprite": "tanker_rover_se", "Size": Vector2(1, 1), "Scale": 1.3})
