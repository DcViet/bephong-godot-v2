extends SceneTree
## Dựng gói bản đồ đất đỏ res://maps/red_base/ (map.json + map.bin) cho bộ hình "Bệ Phóng · MARS 2060":
##   godot --headless --path . -s res://tools/gen_map_mars.gd
## Cùng khung với bản đồ đô thị cũ (tools/gen_map.gd) để luật chơi và các chỗ đặt công trình không đổi:
## 50 × 50 ô, khu đất căn cứ 16 × 16 ô ở giữa (gốc O, O) với ba vùng giải tỏa lồng nhau, đường dịch vụ rộng 1 ô bao quanh.
## Khác ở phần nhìn: nền là đất và đá đỏ, sân căn cứ lát tấm, không có cây, đèn, nhà phố hay ô tô.
## Quanh căn cứ đặt các công trình còn lại của bộ hình làm cảnh (actor "building"), trong sân có xe nâng và vài kiện hàng (actor "sprite").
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


## Chỗ đặt công trình của trò chơi: giữ đúng bảng của bản đồ đô thị (toạ độ tương đối khu căn cứ).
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
	# Trong sân: xe nâng đỗ và mấy kiện hàng cạnh Kho (ô nguyên, xe không đi vào được; tránh ô cửa của các trạm).
	_actor("sprite", base + Vector2(12, 10), {"Sprite": "forklift", "Size": Vector2(1, 1), "Scale": 1.2})
	_actor("sprite", base + Vector2(13, 11), {"Sprite": "crates/freight_container", "Size": Vector2(1, 1), "Scale": 0.44})
	_actor("sprite", base + Vector2(14, 11), {"Sprite": "crates/standard_crate", "Size": Vector2(1, 1), "Scale": 0.36})
	_actor("sprite", base + Vector2(2, 12), {"Sprite": "crates/freight_container", "Size": Vector2(1, 1), "Scale": 0.44})
	_actor("sprite", base + Vector2(2, 13), {"Sprite": "crates/thermal_crate", "Size": Vector2(1, 1), "Scale": 0.36})
	# Ba xe của phần mở rộng đỗ ở vành đất quanh sân (ô ngoài cùng của khu căn cứ, không vướng cửa trạm nào).
	_actor("sprite", base + Vector2(15, 12), {"Sprite": "tanker_rover_se", "Size": Vector2(1, 1), "Scale": 1.3})
	_actor("sprite", base + Vector2(0, 5), {"Sprite": "crew_rover_se", "Size": Vector2(1, 1), "Scale": 1.3})
	_actor("sprite", base + Vector2(6, 15), {"Sprite": "mining_rover_se", "Size": Vector2(1, 1), "Scale": 1.3})
