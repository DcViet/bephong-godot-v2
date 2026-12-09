class_name WorldView
extends Control
## Cảnh chính, chiếm trọn màn hình (kiểu "Creatures of the Deep"): căn cứ nhìn iso, người chơi lái một chiếc xe tự hành,
## camera bám theo xe. Chạm mặt đất để lái tới; chạm công trình để lái tới cửa của nó; khoang hàng rơi về thì lái ra nhặt.
## Lần phóng cũng diễn ra ở đây: giữ chuột / ngón tay để tăng lực đẩy, giữ điểm đánh dấu trong vùng xanh.
##
## Không đổi trạng thái trò chơi: chỉ phát tín hiệu, main.gd gọi Game.
## Địa hình và chỗ đặt công trình đọc từ gói bản đồ res://maps/<GameData.MAP_ID>/ (xem GameMap).

signal near_changed(key: String)                        # trạm đang đứng cạnh ("" = không cạnh trạm nào)
signal arrived(key: String)                             # xe vừa tới cửa trạm sau khi người chơi chạm vào trạm đó
signal drop_reached(id: int)                            # xe vừa tới chỗ một khoang hàng
signal launch_finished(desc: Dictionary, success: bool)
signal gather_tick(id: int)                             # xe vừa gom xong một tải ở đống `id` (main.gd gọi Game.gather)
signal booster_done                          # tầng 1 đã đáp về tháp xong
signal blocked(msg: String)                             # người chơi chạm vào thứ chưa làm được (khu chưa mở, thùng đầy)

const TW := 96.0
const TH := 48.0
const COUNT := 2.4                 # giây đếm ngược
const ROVER_SPEED := 5.5           # ô / giây
const ROVER_R := 0.3               # nửa bề ngang xe khi lái tay (ô): xe không lấn vào ô có vật cản
const STICK_DEAD := 0.18           # cần lái đẩy nhẹ hơn mức này thì coi như chưa đẩy
const PARK_REACH := 1.35           # đỗ xe cách tâm đống phế liệu trong tầm này thì gom luôn
const DROP_FALL := 1.6             # giây khoang hàng rơi dù
const ROVER_K := 1.55              # xe vẽ to hơn tỉ lệ công trình một chút cho dễ thấy
const DROP_K := 1.6                # khoang hồi về cũng vậy
const DERELICT_TINT := Color(0.52, 0.44, 0.38)    # màu nhân lên ảnh công trình bỏ hoang

## Trạm (công trình có chức năng) → khoá chỗ đặt trong bản đồ.
## "press" (Trạm ép, BPL-R14) không phải chỗ đặt trong sân mà là một công trình làm cảnh có khoá "press" ở ngoài bãi;
## bản đồ không có công trình đó thì trạm này không tồn tại.
## "fuel" (Kho nhiên liệu) và "wx" (Trạm thông tin) thành trạm từ bản "ngày phóng" (docs/specs/ngay-phong.md, NP): nạp nhiên liệu và xem gió.
const STATIONS := {"pad": "pad1", "quest": "ctrl", "shop": "shop", "sell": "asm", "press": "press", "fuel": "fuel", "wx": "wx"}
const STATION_ICON := {"pad": "rocket", "quest": "flag", "shop": "wrench", "sell": "box", "press": "cube", "fuel": "fuel", "wx": "wind"}
const STATION_NAME := {"pad": "Bệ phóng", "quest": "Đài chỉ huy", "shop": "Xưởng", "sell": "Kho hàng", "press": "Trạm ép",
	"fuel": "Kho nhiên liệu", "wx": "Trạm thông tin"}
## Công trình chỉ để làm cảnh (hiện không còn cái nào ở chỗ đặt: cả hai đã thành trạm).
const DECOR: Array = []
const HAZE_COLOR := Color(0.86, 0.62, 0.42)       # màu lớp bụi khi gió mạnh (NP-R11)

## Các pha bay, theo trình tự thật của một tên lửa hai tầng lên quỹ đạo (docs/specs/ngay-phong.md mục 8, NP-R12…R16).
##   to: pha kết thúc ở mức tiến độ này (0…1). z: mức ga mà chuyến bay cần ở pha đó (tâm vùng xanh, 0…1).
##   t, alt, v: đồng hồ T+ (giây), độ cao (km), tốc độ (km/h) ở cuối pha, để hiện bảng đo xa; lấy theo một chuyến lên quỹ đạo thấp điển hình.
##   name: tên pha trên bảng. tip: việc người chơi phải làm.
const PHASES: Array = [
	{"key": "liftoff", "to": 0.14, "z": 0.86, "t": 45.0, "alt": 5.0, "v": 900.0, "name": "Cất cánh", "tip": "GIỮ: ga tối đa để rời bệ"},
	{"key": "maxq", "to": 0.30, "z": 0.48, "t": 80.0, "alt": 14.0, "v": 1900.0, "name": "Max-Q", "tip": "NỚI TAY giảm ga: ga cao lúc này hỏng thân vỏ gấp đôi"},
	{"key": "climb", "to": 0.50, "z": 0.86, "t": 150.0, "alt": 68.0, "v": 8000.0, "name": "Tăng ga lại", "tip": "GIỮ: đã qua Max-Q, đẩy hết ga"},
	{"key": "meco", "to": 0.58, "z": 0.06, "t": 165.0, "alt": 85.0, "v": 7900.0, "name": "Tắt máy tầng 1 · tách tầng", "tip": "THẢ TAY: tắt động cơ tầng 1 để tách tầng"},
	{"key": "stage2", "to": 0.86, "z": 0.74, "t": 420.0, "alt": 195.0, "v": 21000.0, "name": "Tầng 2 khai hỏa", "tip": "GIỮ: tầng 2 đẩy tàu lên tốc độ quỹ đạo"},
	{"key": "seco", "to": 1.0, "z": 0.32, "t": 520.0, "alt": 200.0, "v": 28000.0, "name": "Giảm ga · vào quỹ đạo", "tip": "NỚI TAY: tàu đã nhẹ, giảm ga tới lúc tắt máy"},
]
const FAIRING_AT := 0.66           # NP-R15: tiến độ lúc bỏ chụp mũi (đã ra khỏi tầng khí quyển đặc)
const ZONE_JITTER := 0.1           # vùng xanh dao động quanh mức ga của pha trong khoảng ± này
const MAXQ_DAMAGE := 2.0           # NP-R13: ở Max-Q, ga cao hơn vùng xanh thì thân vỏ hỏng nhanh gấp bấy nhiêu
## Kiểu actor của bản đồ → hàm vẽ. "building" là công trình làm cảnh (ảnh trong danh mục công trình), "sprite" là một ảnh lẻ của bộ hình.
const ACTOR_DRAW := {"tree": "_draw_prop", "lamp": "_draw_prop", "barrier": "_draw_prop", "car": "_draw_car", "wreck": "_draw_wreck",
	"shed": "_draw_shed", "cbuilding": "_draw_cbuilding", "building": "_draw_scenery", "sprite": "_draw_sprite_actor", "mast": "_draw_mast"}
const BLOCKING := ["tree", "lamp", "barrier", "shed", "building", "sprite", "mast"]
const MAST_H := 150.0              # chiều cao cột thu lôi (px thế giới)
## NP-R36: thời gian nghiêng và trượt tên lửa về vị trí của tàu trong cảnh quỹ đạo, lúc lên tới quỹ đạo.
const HANDOVER_SECS := 2.4
const BOOSTER_SECS := 7.0                  # NP-R38: thời gian cảnh tầng 1 về tháp
const STAGE_SPLIT := OrbitView.STAGE_SPLIT   # tầng 2 là phần trên ảnh tên lửa (NP-R37)
const SAFETY_R := 2.35             # bán kính vành an toàn quanh bệ phóng (ô)

var desc: Dictionary = {}
var running: bool = false
var time_scale: float = 1.0
## Tự giữ lực đẩy (dùng cho test tự động).
var auto_pilot: bool = false
## Hướng lái tay, toạ độ màn hình (x sang phải, y xuống dưới), dài 0…1. main.gd gán mỗi khung từ cần lái ảo hoặc phím mũi tên.
var stick := Vector2.ZERO

var _t := 0.0
var _map: GameMap
var _lot := Rect2i()                 # sân căn cứ (vùng đã lát tấm): khoang hồi về chỉ rơi trong sân
var _walk := Rect2i()                # vùng xe đi được: cả khung nhìn bản đồ nếu bản đồ có bãi phế liệu (BPL-R7), không thì chỉ là sân
var _eff := Rect2()
var _astar := AStarGrid2D.new()
var _doors: Dictionary = {}          # trạm → ô cửa (Vector2i)
var _rects: Dictionary = {}          # khoá chỗ đặt → Rect2
var _rover := Vector2.ZERO           # vị trí xe trên lưới
var _path: Array[Vector2] = []
var _goal_station := ""
var _goal_drop := -1
var _goal_heap := -1                 # đống phế liệu xe đang chạy tới để gom
var _gather_id := -1                 # đống đang gom (−1 = không gom)
var _gather_t := 0.0
var _heap_solid: Dictionary = {}     # ô đang bị một đống phế liệu chiếm (đã đánh dấu trong lưới tìm đường)
var _key_building: Dictionary = {}   # khoá của công trình làm cảnh có chức năng → id công trình trong danh mục
var _floats: Array = []              # chữ bay lên trên cảnh: {g: Vector2, life, text}
var _door_f := 0.0                   # cửa Kho hàng đang mở tới khung hình nào (0 = đóng, 11 = mở hết)
var _flip := false                   # xe quay sang trái màn hình (lật ngang ảnh)
var _face_up := false                # xe quay về phía sau màn hình (dùng ảnh nhìn từ đuôi xe)
var _moving := false
var _stick_on := false               # đang lái tay (cần lái đang được đẩy)
var _near := ""
var _drop_age: Dictionary = {}
var _drop_cool: Dictionary = {}
var _booted := false
var _dust: Array = []

var _cam := Vector2.ZERO             # điểm thế giới (toạ độ iso) nằm giữa màn hình
var _camrise := 0.0
var _dark := 0.0
var _ox := 0.0
var _oy := 0.0
var _sc := 1.0
var _items: Array = []
var _hits: Array = []                # vùng chạm của trạm: {key, rect (màn hình), depth}
var _stars: Array = []
var _redraw_acc := 0.0

# --- trạng thái lần phóng ---
var _le := 0.0
var _stage := "idle"                 # idle / count / fly / end
var _prog := 0.0                     # 0…1: đã lên được bao nhiêu
var _hull := 1.0                     # 0…1: thân vỏ còn chịu được
var _m := 0.3                        # điểm đánh dấu lực đẩy
var _mv := 0.0
var _z := 0.3                        # tâm vùng xanh
var _zt := 0.5
var _zt_left := 0.0
var _hold := false
var _phase_i := 0                    # chỉ số pha bay hiện tại trong PHASES
var _phase_key := ""                 # khoá của pha đó
var _phase_t := 0.0                  # giây đã ở trong pha hiện tại
var _phases_seen: Array = []         # các pha đã đi qua trong lần phóng này
var _booster_t := -1.0                # giây của cảnh tầng 1 về tháp (−1 = không chiếu)
var _sep_t := -1.0                   # giây kể từ lúc tách tầng (−1 = chưa tách)
var _fair_t := -1.0                  # giây kể từ lúc bỏ chụp mũi (−1 = chưa bỏ)
var _result := 0                    # 0 đang bay, 1 tới nơi, −1 mất tín hiệu
var _end_t := 0.0
var _puffs: Array = []
var _boom: Array = []
var _rng := RandomNumberGenerator.new()

var _tex_pad: Texture2D
var _art_pad: BuildingArt
var _font: Font
var _glass: StyleBoxFlat
var _track: StyleBoxFlat
var _chip: StyleBoxFlat


func _ready() -> void:
	_rng.randomize()
	var rs := RandomNumberGenerator.new()
	rs.seed = 7
	for i in 90:
		_stars.append({"x": rs.randf(), "y": rs.randf(), "r": rs.randf() * 1.6 + 0.8, "ph": rs.randf() * 6.0})
	_map = GameMap.load_map(GameData.MAP_ID)
	var sr := _map.stage_rect(GameMap.STAGES - 1)
	_lot = Rect2i(Vector2i(sr.position), Vector2i(sr.size))
	_eff = Rect2(_lot)
	_walk = _lot if _map.actors_of("salvage_zone").is_empty() else _map.bounds
	for k in _map.slot_keys():
		_rects[String(k)] = _map.slot(String(k))
	for a in _map.actors_of("building"):
		var key := String(a.get("Key", ""))
		if key != "":
			_rects[key] = Rect2(a.Location as Vector2, a.get("Size", Vector2.ONE) as Vector2)
			_key_building[key] = String(a.get("Building", ""))
	_tex_pad = Art.tex("launch_pad_empty")
	_art_pad = BuildingCatalog.get_def(&"launch_pad").art    # ảnh bệ trống cùng khung, cùng mốc đặt với ảnh này
	_font = UIKit.bold()
	_glass = UIKit.flat(UIKit.GLASS, Color(0, 0, 0, 0), 0, 18)
	_track = UIKit.flat(Color(1, 1, 1, 0.16), Color(0, 0, 0, 0), 0, 8)
	_chip = UIKit.flat(UIKit.GLASS_HI, Color(0, 0, 0, 0), 0, 11)
	_build_grid()
	# Ván lưu từ trước khi sân đổi bố cục: khoang hàng nằm trong ô nay có công trình thì dời ra ô trống gần nhất.
	for d in Game.s.drops:
		var dc := Vector2i(int(d.x), int(d.y))
		if not _free(dc):
			var nc := _nearest_free(Vector2(dc) + Vector2(0.5, 0.5))
			d.x = nc.x
			d.y = nc.y
	_sync_heaps()
	Game.changed.connect(_sync_heaps)
	var start: Vector2i = _doors.get("pad", _lot.position)
	_rover = Vector2(start) + Vector2(0.5, 0.5)
	_cam = _iso(_rover.x, _rover.y)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	Game.changed.connect(queue_redraw)
	resized.connect(queue_redraw)


# ======================= Lưới đi lại =======================

## Lưới ô của vùng xe đi được: ô của công trình và của cây, đèn, rào thì xe không đi vào được.
func _build_grid() -> void:
	_astar.region = _walk
	_astar.cell_size = Vector2.ONE
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	var keys: Array = STATIONS.values()
	keys.append_array(DECOR)
	for k in keys:
		if _rects.has(k):
			var r: Rect2 = _rects[k]
			for x in range(int(r.position.x), int(r.end.x)):
				for y in range(int(r.position.y), int(r.end.y)):
					_solid(Vector2i(x, y))
	for a in _map.actors:
		if not BLOCKING.has(String(a.Type)) or bool(a.get("Debris", false)):
			continue
		var g: Vector2 = a.Location
		var sz: Vector2 = a.get("Size", Vector2.ZERO)
		for x in range(floori(g.x), maxi(floori(g.x) + 1, ceili(g.x + sz.x))):
			for y in range(floori(g.y), maxi(floori(g.y) + 1, ceili(g.y + sz.y))):
				_solid(Vector2i(x, y))
	# Cửa trạm: ô bản đồ chỉ định (nằm trên đường, ở mặt trước công trình); không chỉ định thì tự tìm ô trống sát cạnh trước.
	for st in STATIONS:
		if _rects.has(STATIONS[st]):
			var want := _map.slot_door(String(STATIONS[st]))
			_doors[st] = want if want.x >= 0 and _free(want) else _find_door(_rects[STATIONS[st]])


func _solid(c: Vector2i) -> void:
	if _walk.has_point(c):
		_astar.set_point_solid(c, true)


func _free(c: Vector2i) -> bool:
	return _walk.has_point(c) and not _astar.is_point_solid(c)


## Đống phế liệu là vật cản; danh sách đống đổi theo ván chơi (gom hết thì mất, sang ngày thì sinh thêm) nên đồng bộ mỗi khi Game đổi.
func _sync_heaps() -> void:
	var now: Dictionary = {}
	for h in Game.s.get("heaps", []):
		now[Vector2i(int(h.x), int(h.y))] = true
	for c in _heap_solid.keys():
		if not now.has(c):
			_astar.set_point_solid(c, false)
			_heap_solid.erase(c)
	for c in now:
		if not _heap_solid.has(c) and _walk.has_point(c):
			_astar.set_point_solid(c, true)
			_heap_solid[c] = true


## Ô cửa của một công trình: ô trống sát cạnh trước (phía gần camera), gần giữa cạnh nhất.
func _find_door(r: Rect2) -> Vector2i:
	var cands: Array = []
	for x in range(int(r.position.x), int(r.end.x)):
		cands.append(Vector2i(x, int(r.end.y)))
	for y in range(int(r.position.y), int(r.end.y)):
		cands.append(Vector2i(int(r.end.x), y))
	var mid := Vector2(r.end.x - 0.5, r.end.y - 0.5)
	var best := Vector2i(-1, -1)
	var bd := 1.0e9
	for c in cands:
		if _free(c):
			var d := (Vector2(c) - mid).length()
			if d < bd:
				bd = d
				best = c
	if best.x >= 0:
		return best
	return _nearest_free(Vector2(r.end.x, r.end.y))


## Ô đi được gần điểm lưới `g` nhất.
func _nearest_free(g: Vector2) -> Vector2i:
	var c0 := Vector2i(clampi(floori(g.x), _walk.position.x, _walk.end.x - 1), clampi(floori(g.y), _walk.position.y, _walk.end.y - 1))
	if _free(c0):
		return c0
	var best := c0
	var bd := 1.0e9
	for rad in range(1, 9):
		for dx in range(-rad, rad + 1):
			for dy in range(-rad, rad + 1):
				if maxi(absi(dx), absi(dy)) != rad:
					continue
				var c := c0 + Vector2i(dx, dy)
				if _free(c):
					var d := (Vector2(c) + Vector2(0.5, 0.5) - g).length()
					if d < bd:
						bd = d
						best = c
		if bd < 1.0e8:
			return best
	return best


func rover_cell() -> Vector2i:
	return Vector2i(floori(_rover.x), floori(_rover.y))


## Đồng hồ vẽ của cảnh (cảnh quỹ đạo lấy đồng hồ này để nối tiếp).
## NP-R38: sau khi về căn cứ, tầng 1 rơi tail-first từ trên cao, đốt hãm ở cuối, rồi đứng cạnh tháp trên bệ.
func play_booster_return() -> void:
	_booster_t = 0.0
	var pc: Vector2 = (_rects[STATIONS.pad] as Rect2).get_center()
	_cam = _iso(pc.x, pc.y)


func _draw_booster() -> void:
	var f := clampf(_booster_t / BOOSTER_SECS, 0.0, 1.0)
	var tex := Art.ship(_ship_id())
	var ts := tex.get_size()
	var fo := Art.ship_foot(_ship_id())
	var h2 := ts.y * STAGE_SPLIT
	var k := Art.SCALE
	var base := _rocket_base() + Vector2(170.0, 30.0)
	var h := 900.0 * pow(1.0 - smoothstep(0.0, 0.8, f), 2.0)
	_xf(base + Vector2(0.0, -h), 0.0, Vector2(k, k))
	if h > 0.5 and f > 0.6:
		draw_colored_polygon(PackedVector2Array([Vector2(-8, ts.y - fo.y), Vector2(8, ts.y - fo.y), Vector2(0, ts.y - fo.y + 40.0 * (1.0 - f))]), Color.html("#ffb45a"))
	draw_texture_rect_region(tex, Rect2(-fo.x, -fo.y + h2, ts.x, ts.y - h2), Rect2(0.0, h2, ts.x, ts.y - h2))
	# Đặc trưng tầng nặng kiểu Super Heavy: cánh lưới ở đầu tầng 1 và cụm nhiều động cơ ở đáy (vẽ bằng mã).
	var top := -fo.y + h2
	for x in [-ts.x * 0.35, ts.x * 0.35]:
		draw_rect(Rect2(x - 5.0, top + 4.0, 10.0, 22.0), Color(0.3, 0.32, 0.36))
	var bot := -fo.y + ts.y
	for i in 9:
		draw_circle(Vector2(lerpf(-ts.x * 0.3, ts.x * 0.3, float(i % 3) / 2.0), bot - 4.0 - float(i / 3) * 4.0), 3.0, Color(0.2, 0.2, 0.22))
	_xf()


func clock() -> float:
	return _t


func is_moving() -> bool:
	return _moving


func _drive_to(cell: Vector2i) -> bool:
	_stop_gather()
	var from := _nearest_free(_rover)
	var ids := _astar.get_id_path(from, cell)
	_path.clear()
	for i in range(1, ids.size()):
		_path.append(Vector2(ids[i]) + Vector2(0.5, 0.5))
	if ids.is_empty():
		return false
	if _path.is_empty():
		_path.append(Vector2(cell) + Vector2(0.5, 0.5))
	return true


## Lái xe tới cửa một trạm; tới nơi phát `arrived`.
func go_station(key: String) -> void:
	if not _doors.has(key) or running:
		return
	_goal_drop = -1
	_goal_heap = -1
	var door: Vector2i = _doors[key]
	if rover_cell() == door and _path.is_empty():
		arrived.emit(key)
		return
	_goal_station = key
	if not _drive_to(door):
		_goal_station = ""


func go_drop(id: int) -> void:
	var d := Game.drop_by_id(id)
	if d.is_empty() or running:
		return
	_goal_station = ""
	_goal_heap = -1
	_goal_drop = id
	_drop_cool.erase(id)
	if not _drive_to(Vector2i(int(d.x), int(d.y))):
		_goal_drop = -1


## Lái xe tới cạnh một đống phế liệu rồi tự gom từng tải (BPL-R11). Khu chưa mở hoặc thùng đầy thì phát `blocked` kèm lý do.
func go_heap(id: int) -> bool:
	if running:
		return false
	var why := Game.gather_block(id)
	if why != "":
		blocked.emit(why)
		return false
	var h := Game.heap_by_id(id)
	var hc := Vector2i(int(h.x), int(h.y))
	# Chọn ô kề cạnh đống mà đường đi từ xe tới đó ngắn nhất.
	var from := _nearest_free(_rover)
	var best := Vector2i(-1, -1)
	var best_len := 1.0e9
	for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		var c: Vector2i = hc + (d as Vector2i)
		if not _free(c):
			continue
		var ids := _astar.get_id_path(from, c)
		if ids.is_empty():
			continue
		if float(ids.size()) < best_len:
			best_len = float(ids.size())
			best = c
	if best.x < 0:
		return false
	_goal_station = ""
	_goal_drop = -1
	if rover_cell() == best and _path.is_empty():
		_start_gather(id)
		return true
	if not _drive_to(best):
		return false
	_goal_heap = id
	return true


func is_gathering() -> bool:
	return _gather_id >= 0


func _start_gather(id: int) -> void:
	var h := Game.heap_by_id(id)
	if h.is_empty() or Game.gather_block(id) != "":
		return
	_gather_id = id
	_gather_t = 0.0
	# Quay đầu xe về phía đống.
	var dir := Vector2(float(h.x) + 0.5, float(h.y) + 0.5) - _rover
	if absf(dir.x - dir.y) > 0.05:
		_flip = (dir.x - dir.y) < 0.0
	if absf(dir.x + dir.y) > 0.05:
		_face_up = (dir.x + dir.y) < 0.0


func _stop_gather() -> void:
	_gather_id = -1
	_gather_t = 0.0


## Mỗi GATHER_SECONDS xe gom xong một tải: phát `gather_tick` cho main.gd đổi trạng thái, rồi xem còn gom tiếp được không.
func _step_gather(dt: float) -> void:
	if _gather_id < 0 or _moving:
		return
	_gather_t += dt
	if _gather_t < GameData.GATHER_SECONDS:
		return
	_gather_t = 0.0
	var id := _gather_id
	var h := Game.heap_by_id(id)
	if not h.is_empty():
		_floats.append({"g": Vector2(float(h.x) + 0.5, float(h.y) + 0.5), "life": 1.0, "text": "+1"})
	gather_tick.emit(id)
	var why := Game.gather_block(id)
	if why != "":
		_stop_gather()
		if not Game.heap_by_id(id).is_empty():
			blocked.emit(why)    # đống còn mà phải dừng: thùng xe đã đầy


## Chọn ô cho khoang hàng rơi xuống: ô trống, cách xe ít nhất 3 ô, không trùng cửa trạm hay khoang hàng khác.
func pick_drop_cell() -> Vector2i:
	var taken: Array = _doors.values()
	for d in Game.s.drops:
		taken.append(Vector2i(int(d.x), int(d.y)))
	var pool: Array = []
	for x in range(_lot.position.x + 1, _lot.end.x - 1):
		for y in range(_lot.position.y + 1, _lot.end.y - 1):
			var c := Vector2i(x, y)
			if _free(c) and not taken.has(c) and not _hidden_cell(c) and (Vector2(c) + Vector2(0.5, 0.5) - _rover).length() >= 3.0:
				pool.append(c)
	if pool.is_empty():
		return _nearest_free(_rover + Vector2(2, 2))
	return pool[_rng.randi() % pool.size()]


## Ô nằm ngay sau lưng một công trình (nhìn từ camera) thì bị công trình che: không thả khoang hàng vào đó.
func _hidden_cell(c: Vector2i) -> bool:
	var keys: Array = STATIONS.values()
	keys.append_array(DECOR)
	for k in keys:
		if not _rects.has(k):
			continue
		var r: Rect2 = _rects[k]
		var back := 6 if k == STATIONS.pad else 3    # tên lửa và giàn phóng cao nên che xa hơn
		if c.x < int(r.end.x) and c.y < int(r.end.y) and c.x >= int(r.position.x) - back and c.y >= int(r.position.y) - back:
			return true
	return false


# ======================= Nhập liệu =======================

func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if running:
		_hold = mb.pressed
		return
	if not mb.pressed:
		return
	# Khoang hàng trước, rồi tới trạm, cuối cùng là mặt đất.
	for d in Game.s.drops:
		var sp := _s(_iso(float(d.x) + 0.5, float(d.y) + 0.5, 18.0))
		if sp.distance_to(mb.position) < maxf(44.0 * _sc, 34.0):
			go_drop(int(d.id))
			return
	# Bong bóng biểu tượng nổi trên cửa trạm cũng là chỗ chạm của trạm đó.
	for st in _doors:
		if _marker_pos(st).distance_to(mb.position) < 24.0:
			go_station(String(st))
			return
	# Đống phế liệu: chạm vào thì xe ra gom.
	for h in Game.s.get("heaps", []):
		var hp := _s(_iso(float(h.x) + 0.5, float(h.y) + 0.5, 12.0))
		if hp.distance_to(mb.position) < maxf(30.0 * _sc, 24.0):
			go_heap(int(h.id))
			return
	# Trạm nào có khung ảnh chứa điểm chạm; trùng nhau thì lấy cái đứng trước (gần camera hơn).
	var best := ""
	var bd := -1.0e9
	for h in _hits:
		if (h.rect as Rect2).has_point(mb.position) and float(h.depth) > bd:
			bd = float(h.depth)
			best = String(h.key)
	if best != "":
		go_station(best)
		return
	_goal_station = ""
	_goal_drop = -1
	_goal_heap = -1
	var g := IsoGrid.world_to_grid((mb.position - Vector2(_ox, _oy)) / _sc)
	_drive_to(_nearest_free(g))


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.keycode == KEY_SPACE and running and not k.echo:
		_hold = k.pressed


# ======================= Cập nhật =======================

func _process(delta: float) -> void:
	_t += delta
	if _booster_t >= 0.0:
		_booster_t += delta
		if _booster_t >= BOOSTER_SECS:
			_booster_t = -1.0
			booster_done.emit()
	for d in Game.s.drops:
		var id := int(d.id)
		if not _drop_age.has(id):
			_drop_age[id] = 0.0 if _booted else 99.0
		else:
			_drop_age[id] = float(_drop_age[id]) + delta
	_booted = true
	for id in _drop_cool.keys():
		_drop_cool[id] = float(_drop_cool[id]) - delta
		if float(_drop_cool[id]) <= 0.0:
			_drop_cool.erase(id)

	if running:
		_step(delta * time_scale)
	else:
		_move_rover(delta)
		_step_gather(delta)
	# Cửa Kho hàng mở dần khi xe đứng ở cửa, đóng lại khi xe đi.
	_door_f = move_toward(_door_f, 11.0 if _near == "sell" else 0.0, delta * 10.0)
	for q in _floats:
		q.life -= delta * 1.1
	_floats = _floats.filter(func(q: Dictionary) -> bool: return q.life > 0.0)

	# Camera bám xe; lúc phóng thì bám bệ và đi lên theo tên lửa.
	var tgt := _iso(_rover.x, _rover.y)
	var rise_t := 0.0
	var dark_t := 0.0
	if running:
		var pc: Vector2 = (_rects[STATIONS.pad] as Rect2).get_center()
		tgt = _iso(pc.x, pc.y) + Vector2(0, -90.0)
		rise_t = maxf(0.0, _rise() - 120.0)
		dark_t = smoothstep(0.05, 0.7, _prog)
	_cam = _cam.lerp(tgt, 1.0 - exp(-5.0 * delta))
	_camrise = lerpf(_camrise, rise_t, 1.0 - exp(-6.0 * delta))
	_dark = lerpf(_dark, dark_t, 1.0 - exp(-4.0 * delta))

	_redraw_acc += delta
	if running or _moving or _redraw_acc >= 0.04 or _camrise > 1.0:
		_redraw_acc = 0.0
		queue_redraw()


func _move_rover(dt: float) -> void:
	var was := _moving
	if stick.length() > STICK_DEAD:
		_step_stick(dt)
	elif _stick_on:
		_stick_on = false
		_moving = false
		_park()
	else:
		_moving = not _path.is_empty()
	var remain := 0.0 if _stick_on else ROVER_SPEED * Game.rover_speed_mult() * dt
	while remain > 0.0 and not _path.is_empty():
		var d: Vector2 = _path[0] - _rover
		var dist := d.length()
		if dist <= remain:
			_rover = _path[0]
			_path.remove_at(0)
			remain -= dist
		else:
			var dir := d / dist
			_rover += dir * remain
			# Hướng trên màn hình: (dx − dy) là ngang, (dx + dy) là dọc. Bộ hình có ảnh xe nhìn từ đầu và từ đuôi; hai hướng còn lại lật ngang.
			if absf(dir.x - dir.y) > 0.05:
				_flip = (dir.x - dir.y) < 0.0
			if absf(dir.x + dir.y) > 0.05:
				_face_up = (dir.x + dir.y) < 0.0
			remain = 0.0
	# Bộ hình có tấm bụi sau bánh xe thì dùng nó (vẽ ở _draw_wheel_dust); không có mới rắc các đốm bụi vẽ bằng mã.
	if _moving and _rng.randf() < 0.35 and Art.anim_tex("wheel_dust") == null:
		_dust.append({"g": _rover, "life": 1.0})
	for q in _dust:
		q.life -= dt * 2.2
	_dust = _dust.filter(func(q: Dictionary) -> bool: return q.life > 0.0)

	if was and _path.is_empty() and not _stick_on:
		_moving = false
		if _goal_station != "":
			var k := _goal_station
			_goal_station = ""
			arrived.emit(k)
		_goal_drop = -1
		if _goal_heap >= 0:
			var hid := _goal_heap
			_goal_heap = -1
			_start_gather(hid)

	# Chạy ngang qua khoang hàng đã nằm yên thì nhặt luôn.
	for d in Game.s.drops:
		var id := int(d.id)
		if float(_drop_age.get(id, 0.0)) < DROP_FALL or _drop_cool.has(id):
			continue
		if (Vector2(float(d.x) + 0.5, float(d.y) + 0.5) - _rover).length() < 0.8:
			_drop_cool[id] = 2.5
			drop_reached.emit(id)
			break

	var near := ""
	for st in _doors:
		if (Vector2(_doors[st]) + Vector2(0.5, 0.5) - _rover).length() < 1.3:
			near = st
	if near != _near:
		_near = near
		near_changed.emit(near)


## Lái tay: xe đi theo đúng hướng người chơi đẩy cần trên màn hình, trượt dọc theo vật cản thay vì khựng lại.
## Bắt đầu lái tay thì bỏ điểm đến đang chạy tới và thôi gom phế liệu.
func _step_stick(dt: float) -> void:
	if not _stick_on:
		_stick_on = true
		_path.clear()
		_goal_station = ""
		_goal_drop = -1
		_goal_heap = -1
		_stop_gather()
	# Màn hình → lưới (nghịch đảo của _iso), rồi chuẩn hoá để tốc độ trên lưới bằng tốc độ lúc xe tự chạy.
	var g := Vector2(stick.x / TW + stick.y / TH, stick.y / TH - stick.x / TW).normalized()
	var step := g * ROVER_SPEED * Game.rover_speed_mult() * minf(stick.length(), 1.0) * minf(dt, 0.1)
	# Xe đang lấn vào ô có vật cản (vừa tự chạy chéo qua góc) thì chỉ xét tâm xe, kẻo kẹt cứng.
	var strict := _roomy(_rover, true)
	var before := _rover
	if _roomy(Vector2(_rover.x + step.x, _rover.y), strict):
		_rover.x += step.x
	if _roomy(Vector2(_rover.x, _rover.y + step.y), strict):
		_rover.y += step.y
	_moving = _rover.distance_squared_to(before) > 1.0e-9
	if absf(g.x - g.y) > 0.05:
		_flip = (g.x - g.y) < 0.0
	if absf(g.x + g.y) > 0.05:
		_face_up = (g.x + g.y) < 0.0


## Xe đứng được ở điểm lưới `p`: cả bốn góc thân xe nằm trong ô đi được (`strict`), hoặc chỉ cần tâm xe.
func _roomy(p: Vector2, strict: bool) -> bool:
	if not strict:
		return _free(Vector2i(floori(p.x), floori(p.y)))
	for d in [Vector2(-ROVER_R, -ROVER_R), Vector2(ROVER_R, -ROVER_R), Vector2(-ROVER_R, ROVER_R), Vector2(ROVER_R, ROVER_R)]:
		var q: Vector2 = p + (d as Vector2)
		if not _free(Vector2i(floori(q.x), floori(q.y))):
			return false
	return true


## Vừa nhả cần lái: xe đỗ cạnh một đống phế liệu thì gom đống gần nhất gom được, như khi chạm vào đống đó.
## Cạnh xe chỉ có đống chưa gom được (khu chưa mở, thùng đầy) thì báo lý do.
func _park() -> void:
	var best := -1
	var bd := PARK_REACH
	var why_near := ""
	var wd := PARK_REACH
	for h in Game.s.get("heaps", []):
		var d := (Vector2(float(h.x) + 0.5, float(h.y) + 0.5) - _rover).length()
		if d >= PARK_REACH:
			continue
		var why := Game.gather_block(int(h.id))
		if why == "":
			if d < bd:
				bd = d
				best = int(h.id)
		elif d < wd:
			wd = d
			why_near = why
	if best >= 0:
		_start_gather(best)
	elif why_near != "":
		blocked.emit(why_near)


func near_station() -> String:
	return _near


# ======================= Lần phóng =======================

func begin_launch(d: Dictionary) -> void:
	desc = d
	running = true
	time_scale = 1.0
	_path.clear()
	_goal_heap = -1
	_stop_gather()
	_moving = false
	_le = 0.0
	_stage = "count"
	_prog = 0.0
	_hull = 1.0
	_m = 0.3
	_mv = 0.0
	_z = 0.5
	_zt = float(PHASES[0].z)
	_zt_left = 1.2
	_hold = false
	_phase_i = 0
	_phase_key = String(PHASES[0].key)
	_phase_t = 0.0
	_phases_seen = [_phase_key]
	_sep_t = -1.0
	_fair_t = -1.0
	_result = 0
	_end_t = 0.0
	_puffs.clear()
	_boom.clear()


## Lần phóng này có thuê lái tự động (NP-R23).
func _hired() -> bool:
	return bool(desc.get("auto", false))


func _rise() -> float:
	return 1500.0 * pow(_prog, 1.8)


## Pha bay ứng với mức tiến độ `p` (0…1).
func phase_at(p: float) -> Dictionary:
	for ph in PHASES:
		if p < float(ph.to):
			return ph
	return PHASES[PHASES.size() - 1]


## Bảng đo xa ở mức tiến độ `p`: {t: giây kể từ lúc rời bệ, alt: km, v: km/h}, nội suy thẳng giữa các mốc cuối pha.
func telemetry(p: float) -> Dictionary:
	var prev := {"to": 0.0, "t": 0.0, "alt": 0.0, "v": 0.0}
	for ph in PHASES:
		if p < float(ph.to):
			var f := (p - float(prev.to)) / (float(ph.to) - float(prev.to))
			return {"t": lerpf(float(prev.t), float(ph.t), f), "alt": lerpf(float(prev.alt), float(ph.alt), f), "v": lerpf(float(prev.v), float(ph.v), f)}
		prev = ph
	return {"t": float(prev.t), "alt": float(prev.alt), "v": float(prev.v)}


func _step(dt: float) -> void:
	_le += dt
	if _le < COUNT:
		_stage = "count"
		return
	if _result != 0:
		_stage = "end"
		_end_t += dt
		if _end_t > (HANDOVER_SECS if _result > 0 else 2.2):
			var d := desc
			var ok := _result > 0
			running = false
			_stage = "idle"
			desc = {}
			launch_finished.emit(d, ok)
		return
	_stage = "fly"
	var hw: float = desc.hw
	var hold := _hold or (auto_pilot and _m < _z)
	if _hired():
		# NP-R23: máy tính bay đoán trước đà của tay ga nên bám vùng xanh êm hơn; tay người chơi không còn tác dụng.
		hold = _m + _mv * 0.22 < _z
	_mv += (3.2 if hold else -3.2) * dt
	_mv -= _mv * 2.2 * dt
	_m += _mv * dt
	if _m <= 0.0 or _m >= 1.0:
		_m = clampf(_m, 0.0, 1.0)
		_mv = 0.0
	# NP-R12: vùng xanh không trôi ngẫu nhiên nữa mà bám mức ga của pha bay, chỉ dao động quanh đó (gió mạnh thì dao động rộng hơn).
	# Pha chỉ đi tới: tiến độ có tụt lại (lệch vùng xanh) thì tàu cũng không quay về pha trước, tầng đã tách không ghép lại.
	var ph: Dictionary = PHASES[_phase_i]
	if _prog >= float(ph.to) and _phase_i < PHASES.size() - 1:
		_phase_i += 1
		ph = PHASES[_phase_i]
	_phase_t += dt
	_zt_left -= dt
	if String(ph.key) != _phase_key:
		_phase_key = String(ph.key)
		_phase_t = 0.0
		_phases_seen.append(_phase_key)
		_zt_left = 0.0
		if _phase_key == "stage2":
			_sep_t = 0.0
	if _zt_left <= 0.0:
		var jit := ZONE_JITTER * (1.0 + float(desc.get("over", 0.0)))
		_zt = clampf(float(ph.z) + _rng.randf_range(-jit, jit), hw, 1.0 - hw)
		_zt_left = _rng.randf_range(0.7, 1.7)
	# Vừa sang pha thì vùng xanh chuyển nhanh tới mức ga mới (như lệnh đổi ga của máy tính bay), sau đó trôi chậm.
	_z = move_toward(_z, _zt, float(desc.zspeed) * (3.0 if _phase_t < 0.8 else 1.0) * dt)
	if _sep_t >= 0.0:
		_sep_t += dt
	if _fair_t < 0.0 and _prog >= FAIRING_AT:
		_fair_t = 0.0
	elif _fair_t >= 0.0:
		_fair_t += dt
	if absf(_m - _z) <= hw:
		_prog += dt / float(desc.duration)
		_hull = minf(1.0, _hull + 0.06 * dt)
	else:
		# NP-R13: ở Max-Q mà ga cao hơn vùng xanh thì thân vỏ chịu tải khí động, hỏng nhanh gấp đôi.
		var harm := MAXQ_DAMAGE if _phase_key == "maxq" and _m > _z else 1.0
		_hull -= harm * dt / float(desc.hull)
		_prog = maxf(0.0, _prog - 0.2 * dt / float(desc.duration))
	if _prog >= 1.0:
		_prog = 1.0
		_result = 1
	elif _hull <= 0.0:
		_hull = 0.0
		_result = -1
		var cols := ["#ffb347", "#ff7a45", "#ffe08a", "#9aa7b5", "#ef6b5b"]
		for i in 70:
			var an := _rng.randf() * TAU
			var sp := _rng.randf_range(0.2, 1.6)
			_boom.append({"vx": cos(an) * sp, "vy": sin(an) * sp - 0.4, "r": _rng.randf_range(2.0, 6.0), "c": Color.html(cols[_rng.randi() % cols.size()])})


# ======================= Phép chiếu & hàm vẽ cơ bản =======================

## Toạ độ lưới (gx, gy) + độ cao h → toạ độ thế giới (chưa qua camera).
func _iso(gx: float, gy: float, h: float = 0.0) -> Vector2:
	return Vector2((gx - gy) * TW * 0.5, (gx + gy) * TH * 0.5 - h)


## Thế giới → pixel màn hình.
func _s(w: Vector2) -> Vector2:
	return Vector2(_ox + w.x * _sc, _oy + w.y * _sc)


func _xf(pos: Vector2 = Vector2.ZERO, rot: float = 0.0, sc: Vector2 = Vector2.ONE) -> void:
	draw_set_transform_matrix(Transform2D(0.0, Vector2(_sc, _sc), 0.0, Vector2(_ox, _oy)) * Transform2D(rot, sc, 0.0, pos))


func _screen_space() -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _ell(c: Vector2, rx: float, ry: float, col: Color) -> void:
	_xf(c, 0.0, Vector2(rx, ry))
	draw_circle(Vector2.ZERO, 1.0, col)
	_xf()


func _ring(c: Vector2, rx: float, ry: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * float(i) / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, w, true)


func _box_flat(gx: float, gy: float, w: float, d: float, h: float, top: Color, lc: Color, rc: Color, z: float = 0.0) -> void:
	var b10 := _iso(gx + w, gy, z)
	var b11 := _iso(gx + w, gy + d, z)
	var b01 := _iso(gx, gy + d, z)
	var t00 := _iso(gx, gy, z + h)
	var t10 := _iso(gx + w, gy, z + h)
	var t11 := _iso(gx + w, gy + d, z + h)
	var t01 := _iso(gx, gy + d, z + h)
	draw_colored_polygon(PackedVector2Array([b01, b11, t11, t01]), lc)
	draw_colored_polygon(PackedVector2Array([b10, b11, t11, t10]), rc)
	draw_colored_polygon(PackedVector2Array([t00, t10, t11, t01]), top)


# ======================= Vẽ cảnh =======================

func _draw() -> void:
	# Tỉ lệ: khoảng 11–12 ô theo bề ngang ở màn hình rộng; màn hẹp giữ ô đủ to để chạm.
	_sc = clampf(minf(size.x / 1100.0, size.y / 620.0), 0.62, 1.35)
	_ox = size.x * 0.5 - _cam.x * _sc
	_oy = size.y * 0.54 - _cam.y * _sc + _camrise * _sc

	_screen_space()
	# Nền phía ngoài mép bản đồ mang màu đất: xe ra tới sát mép khung nhìn thì góc màn hình có thể vượt mép bản đồ.
	var top := Color.html("#b98d72")
	var bot := Color.html("#a87d63")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([top, top, bot, bot]))

	_xf()
	_draw_terrain()
	_draw_safety_ring()
	_draw_ground_marks()
	_draw_fuel_hose()

	_items.clear()
	_hits.clear()
	_build_items()
	_items.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for it in _items:
		(it[1] as Callable).call()
	_xf()
	if not running:
		_draw_drone()

	_screen_space()
	_draw_haze()
	if not running:
		_draw_markers()
		for q in _floats:
			var fg: Vector2 = q.g
			var life: float = q.life
			var fp := _s(_iso(fg.x, fg.y, 44.0 + (1.0 - life) * 40.0))
			var fa := clampf(life * 2.0, 0.0, 1.0)
			draw_string_outline(_font, fp + Vector2(-60.0, 0.0), String(q.text), HORIZONTAL_ALIGNMENT_CENTER, 120.0, 18, 6, Color(UIKit.INK.r, UIKit.INK.g, UIKit.INK.b, fa))
			draw_string(_font, fp + Vector2(-60.0, 0.0), String(q.text), HORIZONTAL_ALIGNMENT_CENTER, 120.0, 18, Color(1, 1, 1, fa))

	# Lên cao thì trời tối dần về màu của điểm đến, rồi hiện sao.
	_screen_space()
	if _dark > 0.01:
		var sky := Color.html("#0b1438")
		if not desc.is_empty():
			sky = Color.html(String(GameData.planet(String(desc.dest)).sky))
		draw_rect(Rect2(Vector2.ZERO, size), Color(sky.r, sky.g, sky.b, minf(0.96, _dark * 1.05)))
		for st in _stars:
			draw_circle(Vector2(st.x * size.x, st.y * size.y), st.r, Color(0.92, 0.95, 1.0, clampf(_dark, 0.0, 1.0) * (0.65 + 0.35 * sin(_t * 1.4 + st.ph))))
		if running:
			_draw_space()

	if running:
		_draw_flight()
		_screen_space()
		_draw_launch_hud()
	if _booster_t >= 0.0 and not running:
		_draw_booster()
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Ô lưới đang nằm trong màn hình (nới thêm vài ô), cắt theo bản đồ.
func _visible_cells() -> Rect2i:
	var lo := Vector2(1.0e9, 1.0e9)
	var hi := Vector2(-1.0e9, -1.0e9)
	for c in [Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]:
		var g := IsoGrid.world_to_grid(((c as Vector2) - Vector2(_ox, _oy)) / _sc)
		lo = lo.min(g)
		hi = hi.max(g)
	var r := Rect2i(Vector2i(lo.floor()) - Vector2i(2, 2), Vector2i((hi - lo).ceil()) + Vector2i(5, 5))
	return r.intersection(Rect2i(Vector2i.ZERO, _map.size))


## Tỉ lệ vẽ ảnh ô: mặt hình thoi của ảnh khớp đúng một ô lưới (TW × TH).
func _tile_k() -> Vector2:
	return Vector2(TW / _map.tileset.face_size.x, TH / _map.tileset.face_size.y)


## Địa hình: mỗi ô là một ảnh ô của tileset, vẽ từ sau ra trước theo đường chéo. Cả khu đất của căn cứ đã đổ bê tông.
func _draw_terrain() -> void:
	var v := _visible_cells()
	var ts := _map.tileset
	var k := _tile_k()
	var sz := ts.tile_size * k
	var off := ts.top_vertex * k
	var rocky := ts.template_named("rocky")
	var plain := ts.template_named("regolith")
	var done_rects: Array = []
	for key in Game.s.get("zone_done", []):
		var dz := Game.salvage_zone(String(key))
		if not dz.is_empty():
			done_rects.append(dz.rect)
	for s in range(v.position.x + v.position.y, v.end.x + v.end.y - 1):
		for x in range(maxi(v.position.x, s - v.end.y + 1), mini(v.end.x, s - v.position.y + 1)):
			var y := s - x
			var c := Vector2i(x, y)
			var t := _map.template_at(c)
			if _map.zone_at(c) != GameMap.NO_ZONE and _lot.has_point(c) and _map.terrain_at(c) != "Road":
				t = ts.cleared[(x * 7 + y * 13) % ts.cleared.size()]
			elif t == rocky and plain >= 0:
				# Khu bãi đã dọn sạch (BPL-R19): ô đá vẽ thành ô đất trơn.
				for zr in done_rects:
					if (zr as Rect2i).has_point(c):
						t = plain
			var tex := ts.texture_of(t)
			if tex != null:
				draw_texture_rect(tex, Rect2(_iso(float(x), float(y)) - off, sz), false)
			else:
				var col := ts.color_of(t)
				if (x + y) % 2 == 0:
					col = col.lightened(0.05)
				var d := 0.02
				draw_colored_polygon(PackedVector2Array([_iso(float(x) - d, float(y) - d), _iso(float(x + 1) + d, float(y) - d), _iso(float(x + 1) + d, float(y + 1) + d), _iso(float(x) - d, float(y + 1) + d)]), col)
	# Tường dọc hai cạnh phía sau của khu đất, nếu bộ ô có ảnh tường (bộ ô đất đỏ không có).
	var kw := _tile_k().x * ts.prop_scale("wall_x")
	var tex_y := ts.prop_texture("wall_y", 0)
	if tex_y != null:
		var an_y := ts.prop_anchor("wall_y", 0)
		for y in range(_lot.position.y, _lot.end.y):
			draw_texture_rect(tex_y, Rect2(_iso(float(_lot.position.x), float(y + 1)) - an_y * kw, tex_y.get_size() * kw), false)
	var tex_x := ts.prop_texture("wall_x", 0)
	if tex_x != null:
		var an_x := ts.prop_anchor("wall_x", 0)
		for x in range(_lot.position.x, _lot.end.x):
			draw_texture_rect(tex_x, Rect2(_iso(float(x + 1), float(_lot.position.y)) - an_x * kw, tex_x.get_size() * kw), false)


## Vành an toàn sơn trên mặt sân quanh bệ phóng: vòng nét đứt màu vàng, như vùng cấm quanh bệ ở sân bay vũ trụ thật.
func _draw_safety_ring() -> void:
	var c: Vector2 = (_rects[STATIONS.pad] as Rect2).get_center()
	var n := 72
	for i in range(0, n, 2):
		var pts := PackedVector2Array()
		for j in 3:
			var a := TAU * (float(i) + float(j) * 0.5) / float(n)
			pts.append(_iso(c.x + cos(a) * SAFETY_R, c.y + sin(a) * SAFETY_R))
		draw_polyline(pts, Color(1.0, 0.82, 0.25, 0.8), 3.0, true)


## NP-R2: ống dẫn nhiên liệu nằm trên sân, từ xe bồn (hoặc mặt trước Kho nhiên liệu) tới mép bệ phóng, khi tàu đang nạp hoặc đã nạp.
## Đang nạp thì có các đốm sáng chạy dọc ống về phía bệ.
func _draw_fuel_hose() -> void:
	var state := Game.fuel_state()
	if running or state == "none" or not _rects.has("fuel"):
		return
	var pad: Rect2 = _rects[STATIONS.pad]
	var depot: Rect2 = _rects["fuel"]
	var from := Vector2(depot.get_center().x, depot.end.y + 0.5)
	for a in _map.actors_of("sprite"):
		if String(a.get("Sprite", "")).begins_with("tanker"):
			from = (a.Location as Vector2) + Vector2(0.5, 0.5)
	# Ống đi ngang hàng xe bồn rồi rẽ vào chân bệ; đầu ống nằm dưới ảnh bệ (vẽ sau) nên trông như cắm vào đế bệ.
	var side := pad.end.x if from.x >= pad.get_center().x else pad.position.x
	var out := 0.55 if from.x >= pad.get_center().x else -0.55
	var gpts: Array = [from + Vector2(-signf(out) * 0.45, 0.0), Vector2(side + out, from.y), pad.get_center() + Vector2(signf(out) * 0.8, 0.15)]
	var pts := PackedVector2Array()
	for g in gpts:
		pts.append(_iso((g as Vector2).x, (g as Vector2).y, 2.0))
	draw_polyline(pts, Color(0.1, 0.12, 0.16, 0.9), 7.0, true)
	draw_polyline(pts, Color.html("#3fa9f5") if state == "ready" else Color.html("#7f8b99"), 3.5, true)
	for p in pts:
		draw_circle(p, 4.5, Color(0.1, 0.12, 0.16, 0.9))
	if state == "pumping":
		var total := 0.0
		for i in range(1, pts.size()):
			total += pts[i - 1].distance_to(pts[i])
		for k in 4:
			var along := fposmod(_t * 0.9 + float(k) * 0.25, 1.0) * total
			for i in range(1, pts.size()):
				var seg := pts[i - 1].distance_to(pts[i])
				if along <= seg:
					draw_circle(pts[i - 1].lerp(pts[i], along / maxf(seg, 0.001)), 3.2, Color.html("#bfe6ff"))
					break
				along -= seg


## NP-R11: gió mạnh thì cảnh phủ một lớp bụi mờ, có các vệt gió bay ngang; đậm dần theo sức gió.
func _draw_haze() -> void:
	var k := smoothstep(GameData.WIND_HAZE_FROM, 95.0, Game.wind_now()) * (1.0 - clampf(_dark, 0.0, 1.0))
	if k <= 0.01:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(HAZE_COLOR.r, HAZE_COLOR.g, HAZE_COLOR.b, 0.36 * k))
	for st in _stars.slice(0, 34):
		var speed := 260.0 + 340.0 * float(st.y)
		var x := fposmod(float(st.x) * (size.x + 240.0) + _t * speed * (0.5 + k), size.x + 240.0) - 120.0
		var y := fposmod(float(st.ph) / 6.0 + float(st.x) * 0.37, 1.0) * size.y
		var w := 50.0 + 90.0 * float(st.x)
		draw_line(Vector2(x, y), Vector2(x + w, y + w * 0.12), Color(1.0, 0.9, 0.78, 0.34 * k), 2.0, true)


## Dấu trên mặt đất: vòng sáng ở cửa các trạm, vòng nhấp nháy quanh khoang hàng, điểm xe đang tới.
func _draw_ground_marks() -> void:
	if running:
		return
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	for st in _doors:
		var d: Vector2i = _doors[st]
		var c := _iso(float(d.x) + 0.5, float(d.y) + 0.5)
		var on: bool = st == _near
		_ell(c, 34.0, 17.0, Color(1, 1, 1, 0.22 if on else 0.1))
		_ring(c, 34.0, 17.0, Color(1, 1, 1, 0.9 if on else 0.4 + 0.2 * pulse), 3.0)
	for d in Game.s.drops:
		var c := _iso(float(d.x) + 0.5, float(d.y) + 0.5)
		var col := GameData.rarity_color(0)
		col = Color.html("#ffd84a")
		for k in 2:
			var ph := fposmod(_t * 0.8 + float(k) * 0.5, 1.0)
			_ring(c, 20.0 + ph * 38.0, 10.0 + ph * 19.0, Color(col.r, col.g, col.b, 0.85 * (1.0 - ph)), 3.0)
	if not _path.is_empty() and _goal_station == "" and _goal_drop < 0:
		var e: Vector2 = _path[_path.size() - 1]
		_ring(_iso(e.x, e.y), 16.0 + 4.0 * pulse, 8.0 + 2.0 * pulse, Color(1, 1, 1, 0.8), 2.5)


func _build_items() -> void:
	# Cảnh vật của bản đồ.
	for a in _map.actors:
		var type := String(a.Type)
		if not ACTOR_DRAW.has(type):
			continue
		var g: Vector2 = a.Location
		var sz: Vector2 = a.get("Size", Vector2.ZERO)
		var mid := g + sz * 0.5
		if bool(a.get("Debris", false)) and _eff.grow(0.3).has_point(mid):
			continue
		var sp := _s(_iso(mid.x, mid.y))
		if sp.x < -260.0 or sp.x > size.x + 260.0 or sp.y < -420.0 or sp.y > size.y + 260.0:
			continue
		var front := g + sz
		if type == "car" or type == "wreck":
			front += Vector2(1.0, 0.0)
		_items.append([front.x + front.y, Callable(self, String(ACTOR_DRAW[type])).bind(a)])

	# Trạm và công trình làm cảnh.
	for st in STATIONS:
		var key: String = STATIONS[st]
		if not _rects.has(key):
			continue
		var r: Rect2 = _rects[key]
		if st == "pad":
			_items.append([r.end.x + r.end.y, _draw_pad.bind(r)])
		elif _map.has_slot(key):
			_items.append([r.end.x + r.end.y, _draw_building.bind(key, r)])
		# Trạm không nằm ở chỗ đặt (Trạm ép) đã được vẽ như một công trình làm cảnh của bản đồ; ở đây chỉ thêm vùng chạm.
		_add_hits(st, r)
	for key in DECOR:
		if _rects.has(key):
			var r: Rect2 = _rects[key]
			_items.append([r.end.x + r.end.y, _draw_building.bind(key, r)])

	for q in _dust:
		var g: Vector2 = q.g
		_items.append([g.x + g.y - 0.2, _draw_dust.bind(q)])
	_items.append([_rover.x + _rover.y + 0.3, _draw_rover])
	if _moving and Art.anim_tex("wheel_dust") != null:
		# Vệt bụi nằm sau xe theo hướng chạy: xe chạy về phía sau màn hình thì vệt bụi ở phía trước xe (gần camera hơn).
		_items.append([_rover.x + _rover.y + (0.5 if _face_up else 0.1), _draw_wheel_dust])
	for d in Game.s.drops:
		_items.append([float(d.x) + float(d.y) + 1.2, _draw_drop.bind(d)])
	for h in Game.s.get("heaps", []):
		var hs := _s(_iso(float(h.x) + 0.5, float(h.y) + 0.5))
		if hs.x > -80.0 and hs.x < size.x + 80.0 and hs.y > -80.0 and hs.y < size.y + 80.0:
			_items.append([float(h.x) + float(h.y) + 2.0, _draw_heap.bind(h)])


## Ảnh của công trình ở một trạm: bệ phóng, công trình của chỗ đặt, hoặc công trình làm cảnh mang khoá của trạm.
func _station_art(st: String) -> BuildingArt:
	if st == "pad":
		return _art_pad
	var key := String(STATIONS[st])
	var id := _map.slot_building(key) if _map.has_slot(key) else StringName(String(_key_building.get(key, "")))
	return BuildingCatalog.get_def(id).art


## Vùng chạm của một trạm = khung ảnh của nó trên màn hình (thu vào một chút vì ảnh có lề trong suốt).
## Bệ phóng: phần đế rộng ở dưới và cột tên lửa hẹp ở trên, để chạm vào khoảng trống hai bên tên lửa vẫn là chạm mặt đất.
func _add_hits(st: String, r: Rect2) -> void:
	var c := r.get_center()
	var depth := r.end.x + r.end.y
	var art := _station_art(st)
	var k := art.art_scale
	var wr := Rect2(_iso(c.x, c.y) - art.anchor * k, art.texture.get_size() * k)
	var parts: Array = []
	if st == "pad":
		# Tấm nền (hình thoi 3 × 3 ô, lấy khung chữ nhật thu vào) và thân tàu đang đứng trên bệ.
		var pc := _iso(c.x, c.y)
		parts.append(Rect2(pc.x - TW * 1.1, pc.y - TH * 0.9, TW * 2.2, TH * 1.9))
		var ship := Art.ship(_ship_id())
		var base := _rocket_base()
		parts.append(Rect2(base - Art.ship_foot(_ship_id()) * Art.SCALE, ship.get_size() * Art.SCALE))
	else:
		parts.append(wr.grow_individual(-wr.size.x * 0.1, -wr.size.y * 0.08, -wr.size.x * 0.1, -wr.size.y * 0.06))
	for q in parts:
		var w: Rect2 = q
		_hits.append({"key": st, "rect": Rect2(_s(w.position), w.size * _sc), "depth": depth})


# ---------- cảnh vật của bản đồ ----------

func _window_bands(gx: float, gy: float, w: float, d: float, h: float) -> void:
	var glass := Color(0.36, 0.55, 0.72)
	var lit := Color(1.0, 0.92, 0.66)
	var rows := int((h - 18.0) / 24.0)
	for i in rows:
		var z0 := 16.0 + float(i) * 24.0
		var on: bool = (i * 7 + int(gx * 3.0) + int(gy)) % 5 == 0
		var col := lit if on else glass
		draw_colored_polygon(PackedVector2Array([_iso(gx + w * 0.08, gy + d, z0), _iso(gx + w * 0.92, gy + d, z0), _iso(gx + w * 0.92, gy + d, z0 + 11.0), _iso(gx + w * 0.08, gy + d, z0 + 11.0)]), col)
		draw_colored_polygon(PackedVector2Array([_iso(gx + w, gy + d * 0.08, z0), _iso(gx + w, gy + d * 0.92, z0), _iso(gx + w, gy + d * 0.92, z0 + 11.0), _iso(gx + w, gy + d * 0.08, z0 + 11.0)]), col.darkened(0.15))


func _draw_cbuilding(a: Dictionary) -> void:
	var g: Vector2 = a.Location
	var sz: Vector2 = a.Size
	var h: float = float(a.get("Height", 80.0))
	var col: Color = a.get("Color", Color(0.8, 0.78, 0.72))
	_box_flat(g.x, g.y, sz.x, sz.y, h, col.lightened(0.12), col, col.darkened(0.16))
	_window_bands(g.x, g.y, sz.x, sz.y, h)
	_box_flat(g.x + sz.x * 0.55, g.y + sz.y * 0.2, 0.9, 0.7, 7.0, Color(0.85, 0.87, 0.88), Color(0.7, 0.73, 0.76), Color(0.6, 0.63, 0.66), h)


func _draw_shed(a: Dictionary) -> void:
	var g: Vector2 = a.Location
	var sz: Vector2 = a.Size
	var h: float = float(a.get("Height", 40.0))
	var col: Color = a.get("Color", Color(0.72, 0.7, 0.64))
	_box_flat(g.x, g.y, sz.x, sz.y, h, col.lightened(0.1), col, col.darkened(0.18))
	_window_bands(g.x, g.y, sz.x, sz.y, h)


func _draw_car(a: Dictionary) -> void:
	_vehicle(a.Location, int(a.get("Facing", 0)) == 256, a.get("Color", Color(0.88, 0.35, 0.3)), false, -5.0)


func _draw_wreck(a: Dictionary) -> void:
	_vehicle(a.Location, int(a.get("Facing", 0)) == 256, a.get("Color", Color(0.65, 0.42, 0.3)), true, 0.0)


func _vehicle(g: Vector2, along_y: bool, col: Color, wreck: bool, z: float) -> void:
	var w := 0.6 if along_y else 1.2
	var d := 1.2 if along_y else 0.6
	_ell(_iso(g.x + w * 0.5, g.y + d * 0.5, z) + Vector2(0, 2), 24.0, 8.0, Color(0, 0, 0, 0.18))
	_box_flat(g.x, g.y, w, d, 8.0, col.lightened(0.14), col, col.darkened(0.18), z)
	var glass := Color(0.62, 0.8, 0.9) if not wreck else Color(0.3, 0.34, 0.38)
	_box_flat(g.x + w * 0.2, g.y + d * 0.2, w * 0.6, d * 0.6, 7.0, glass.lightened(0.1), glass, glass.darkened(0.15), z + 8.0)


func _draw_prop(a: Dictionary) -> void:
	var ts := _map.tileset
	var type := String(a.Type)
	var variant := int(a.get("Variant", 0))
	var tex := ts.prop_texture(type, variant)
	if tex == null:
		return
	var k := ts.prop_scale(type) * float(a.get("Scale", 1.0)) * _tile_k().x
	var g: Vector2 = a.Location
	draw_texture_rect(tex, Rect2(_iso(g.x, g.y) - ts.prop_anchor(type, variant) * k, tex.get_size() * k), false)


## Cột thu lôi quanh bệ phóng: cột thép mảnh thuôn dần, đế bê tông, đèn đỏ nhấp nháy trên đỉnh.
func _draw_mast(a: Dictionary) -> void:
	var g: Vector2 = a.Location
	var foot := _iso(g.x + 0.5, g.y + 0.5)
	var top := foot + Vector2(0, -MAST_H)
	_ell(foot + Vector2(0, 2), 13.0, 6.0, Color(0, 0, 0, 0.22))
	_box_flat(g.x + 0.36, g.y + 0.36, 0.28, 0.28, 7.0, Color.html("#d9d6cf"), Color.html("#a9a8a4"), Color.html("#8f8f8c"))
	var base := foot + Vector2(0, -7.0)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-3.5, 0), base + Vector2(0, 0), top + Vector2(0, 0), top + Vector2(-1.2, 0)]), Color.html("#c9ced3"))
	draw_colored_polygon(PackedVector2Array([base + Vector2(0, 0), base + Vector2(3.5, 0), top + Vector2(1.2, 0), top + Vector2(0, 0)]), Color.html("#8d959c"))
	# Vài đai ngang cho cột có nhịp, kim thu lôi trên đỉnh.
	for i in range(1, 5):
		var p := base.lerp(top, float(i) / 5.0)
		var half := lerpf(3.5, 1.2, float(i) / 5.0) + 1.0
		draw_line(p + Vector2(-half, 0), p + Vector2(half, 0), Color.html("#6f777e"), 1.5)
	draw_line(top, top + Vector2(0, -16.0), Color.html("#6f777e"), 1.5)
	var blink := 0.35 + 0.65 * maxf(0.0, sin(_t * 3.2 + g.x * 1.7 + g.y))
	draw_circle(top, 5.0, Color(1.0, 0.25, 0.2, 0.25 * blink))
	draw_circle(top, 2.4, Color(1.0, 0.3, 0.25, 0.5 + 0.5 * blink))


## Công trình làm cảnh của bản đồ: ảnh và mốc đặt lấy từ danh mục công trình, như các trạm.
func _draw_scenery(a: Dictionary) -> void:
	var def := BuildingCatalog.get_def(StringName(String(a.get("Building", ""))))
	if def == null or def.art == null:
		return
	var g: Vector2 = a.Location
	var sz: Vector2 = a.get("Size", Vector2.ONE)
	var c := g + sz * 0.5
	# Công trình cũ chưa khôi phục (BPL-R16) vẽ tối và ngả nâu; khôi phục xong thì trở lại bình thường.
	var id := String(a.get("Building", ""))
	var derelict := not Game.restore_entry(id).is_empty() and not Game.restored(id)
	_sprite(def.art, _iso(c.x, c.y), null, DERELICT_TINT if derelict else Color.WHITE)
	if derelict:
		# Đủ khối ép và xu để khôi phục thì đèn báo nhấp nháy trên nóc.
		if Game.restore_block(id) == "":
			Art.draw_beacon(self, _t, _iso(c.x, c.y) + Vector2(0.0, -78.0), 46.0)
	elif not Art.overlay_for(id).is_empty():
		# Công trình đã hoạt động có chuyển động riêng (ánh sáng quét qua dãy pin của Nhà máy điện).
		Art.draw_overlay(self, id, Art.anim_frame(String(Art.overlay_for(id).anim), _t), _iso(c.x, c.y) - def.art.anchor * def.art.art_scale, def.art.art_scale)


## Một ảnh lẻ của bộ hình đặt giữa ô (xe nâng đỗ, kiện hàng xếp ngoài sân): "Sprite" là tên ảnh, "Scale" nhân với tỉ lệ công trình.
func _draw_sprite_actor(a: Dictionary) -> void:
	var key := String(a.get("Sprite", ""))
	var tex := Art.tex(key)
	if tex == null:
		return
	var g: Vector2 = a.Location
	var sz: Vector2 = a.get("Size", Vector2.ONE)
	var c := _iso(g.x + sz.x * 0.5, g.y + sz.y * 0.5)
	var k := Art.SCALE * float(a.get("Scale", 1.0))
	var ts := tex.get_size()
	_ell(c + Vector2(0, 3), ts.x * k * 0.46, ts.x * k * 0.2, Color(0, 0, 0, 0.2))
	# Ảnh vuông cắt sát (kiện hàng) không có điểm chạm đất riêng: lấy giữa đáy, nhích lên cho đáy hộp nằm trong ô.
	var foot := Art.ground_centre(key) if key.find("/") < 0 else Vector2(ts.x * 0.5, ts.y * 0.78)
	draw_texture_rect(tex, Rect2(c - foot * k, ts * k), false)


# ---------- công trình, xe, khoang hàng ----------

## Vẽ một sprite sao cho điểm `art.anchor` của ảnh nằm đúng tâm nền `c` (toạ độ thế giới).
func _sprite(art: BuildingArt, c: Vector2, tex: Texture2D = null, mod: Color = Color.WHITE) -> void:
	var t: Texture2D = tex if tex != null else art.texture
	var k := art.art_scale
	draw_texture_rect(t, Rect2(c - art.anchor * k, t.get_size() * k), false, mod)


func _draw_building(key: String, r: Rect2) -> void:
	var c := r.get_center()
	var id := String(_map.slot_building(key))
	var art := BuildingCatalog.get_def(StringName(id)).art
	_sprite(art, _iso(c.x, c.y))
	# Chuyển động phủ lên thân công trình: ăng-ten của Trạm thông tin quay liên tục; cửa Kho hàng mở theo _door_f.
	if not Art.overlay_for(id).is_empty():
		var frame := int(_door_f) if id == "hangar" else Art.anim_frame(String(Art.overlay_for(id).anim), _t)
		if id != "hangar" or frame > 0:
			Art.draw_overlay(self, id, frame, _iso(c.x, c.y) - art.anchor * art.art_scale, art.art_scale)


## Tàu đang đứng trên bệ (lúc phóng cũng là tàu này: không đổi tàu được khi đang bay).
func _ship_id() -> String:
	return String(Game.s.ship)


## Điểm đặt chân tàu trên bệ phóng (toạ độ thế giới).
func _rocket_base() -> Vector2:
	var c := (_rects[STATIONS.pad] as Rect2).get_center()
	return _iso(c.x, c.y) + (Art.rocket_foot() - _art_pad.anchor) * _art_pad.art_scale


func _draw_pad(r: Rect2) -> void:
	var c := r.get_center()
	_sprite(_art_pad, _iso(c.x, c.y), _tex_pad)
	if not running:
		_draw_rocket_at(_rocket_base(), 1.0, 0.0, 0.0)


func _draw_dust(q: Dictionary) -> void:
	var g: Vector2 = q.g
	var life: float = q.life
	draw_circle(_iso(g.x, g.y, 4.0 + (1.0 - life) * 10.0), 5.0 + (1.0 - life) * 9.0, Color(0.93, 0.9, 0.82, 0.45 * life))


## Vệt bụi sau bánh xe (tấm wheel_dust): đầu đặc của vệt nằm ngay sau xe, vệt kéo về phía ngược hướng chạy.
## Tấm gốc vẽ cho xe chạy xuống-phải; hướng khác thì lật ngang, lật dọc.
func _draw_wheel_dust() -> void:
	var an := "wheel_dust"
	var box := Art.anim_bbox(an)
	var src := Art.anim_region(an, Art.anim_frame(an, _t))
	var k := 0.42
	var head := Vector2(box.end.x - 6.0, box.end.y - 8.0)
	_xf(_iso(_rover.x, _rover.y) + Vector2(0, 4), 0.0, Vector2(-k if _flip else k, -k if _face_up else k))
	draw_texture_rect_region(Art.anim_tex(an), Rect2(-head + Vector2(-50.0, -22.0), src.size), src)
	_xf()


## Drone khảo sát bay vòng trên sân căn cứ: chỉ để cảnh có thứ chuyển động, không đụng tới luật chơi.
func _draw_drone() -> void:
	var tex := Art.tex("scout_drone")
	if tex == null:
		return
	var yc := Vector2(_lot.position) + Vector2(_lot.size) * 0.5
	var a := _t * 0.22
	var g := yc + Vector2(cos(a) * 6.5, sin(a * 1.3) * 5.0)
	var vel := Vector2(-sin(a) * 6.5, cos(a * 1.3) * 6.5)
	var ground := _iso(g.x, g.y)
	_ell(ground, 15.0, 7.0, Color(0, 0, 0, 0.12))
	var k := Art.SCALE * 1.2
	_xf(ground + Vector2(0.0, -150.0 + sin(_t * 2.0) * 4.0), 0.0, Vector2(-k if (vel.x - vel.y) < 0.0 else k, k))
	draw_texture_rect(tex, Rect2(-Art.foot("scout_drone"), tex.get_size()), false)
	_xf()


func _draw_rover() -> void:
	var c := _iso(_rover.x, _rover.y)
	_ell(c + Vector2(0, 2), 30.0, 13.0, Color(0, 0, 0, 0.22))
	var k := Art.SCALE * ROVER_K
	var bob := sin(_t * 18.0) * 1.2 if _moving else 0.0
	_xf(c + Vector2(0, bob), 0.0, Vector2(-k if _flip else k, k))
	Art.draw_rover(self, _face_up, _moving, _t)
	_xf()
	# Kiện hàng đang chở (TVT-R25): mỗi kiện một ảnh kiện theo loại hàng, xếp trên thùng xe (thùng nằm ở nửa sau của xe).
	var carried := Game.on_rover()
	var bed := Vector2(-13.0, -29.0) if not _face_up else Vector2(-10.0, -22.0)
	if _flip:
		bed.x = -bed.x
	for i in carried.size():
		var tex := Art.crate(String(carried[i].type))
		var q := c + bed + Vector2((float(i % 3) - 1.0) * 11.0, -float(i / 3) * 11.0 + bob - float(i % 3) * 1.5)
		draw_texture_rect(tex, Rect2(q - Vector2(11.0, 14.0), Vector2(22.0, 22.0)), false)
	# Tải phế liệu trên thùng (BPL-R11), xếp tiếp sau các kiện: mỗi tải một cục sắt gỉ.
	for j in int(Game.s.get("load", 0)):
		var i := carried.size() + j
		var q := c + bed + Vector2((float(i % 3) - 1.0) * 11.0, -float(i / 3) * 11.0 + bob - float(i % 3) * 1.5)
		draw_colored_polygon(PackedVector2Array([q + Vector2(-7, -3), q + Vector2(0, -8), q + Vector2(7, -3), q + Vector2(6, 4), q + Vector2(-6, 4)]), Color.html("#7a4a34"))
		draw_colored_polygon(PackedVector2Array([q + Vector2(-7, -3), q + Vector2(0, -8), q + Vector2(7, -3), q + Vector2(0, 0)]), Color.html("#a9694a"))


# Bảng màu và chỗ đặt các mảnh của một đống phế liệu (toạ độ trong ô, đã xếp từ sau ra trước).
const HEAP_COLORS: Array = ["#9a5a3a", "#8d9399", "#4b4d52", "#2f5e72", "#b07a4e"]
const HEAP_PIECES: Array = [
	[0.2, 0.18, 0.3, 0.26, 0.0], [0.52, 0.14, 0.26, 0.3, 0.0], [0.16, 0.5, 0.28, 0.28, 0.0], [0.5, 0.48, 0.32, 0.3, 0.0],
	[0.32, 0.3, 0.3, 0.3, 1.0], [0.56, 0.58, 0.22, 0.22, 1.0], [0.26, 0.6, 0.24, 0.2, 1.0], [0.38, 0.38, 0.22, 0.22, 2.0],
]


## Đống phế liệu (BPL mục 4.3): một ụ các mảnh sắt gỉ, thép và nhựa, to nhỏ theo số tải còn lại. Vẽ bằng mã cho tới khi có ảnh.
## Khu chưa mở thì vẽ mờ. Đang gom thì có vòng tiến độ phía trên.
func _draw_heap(h: Dictionary) -> void:
	var gx := float(h.x)
	var gy := float(h.y)
	var n := clampi(int(h.left), 1, 3)
	var z := Game.salvage_zone(String(h.zone))
	var a := 1.0 if (z.is_empty() or Game.zone_open(z)) else 0.38
	_ell(_iso(gx + 0.5, gy + 0.56), 30.0 + 5.0 * float(n), 13.0 + 2.5 * float(n), Color(0, 0, 0, 0.2 * a))
	var count := 2 + n * 2
	var level_h := [0.0, 9.0, 17.0]
	for i in count:
		var p: Array = HEAP_PIECES[i]
		var k := absi(int(h.id) * 7919 + i * 104729)
		var col := Color.html(String(HEAP_COLORS[k % HEAP_COLORS.size()]))
		col.a = a
		var hgt := 7.0 + float(k % 5)
		_box_flat(gx + float(p[0]), gy + float(p[1]), float(p[2]), float(p[3]), hgt, col.lightened(0.16), col, col.darkened(0.2), float(level_h[int(p[4])]))
	if _gather_id == int(h.id):
		var c := _iso(gx + 0.5, gy + 0.5, 46.0)
		draw_arc(c, 13.0, 0.0, TAU, 28, Color(0, 0, 0, 0.35), 6.0, true)
		draw_arc(c, 13.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(_gather_t / GameData.GATHER_SECONDS, 0.0, 1.0), 28, Color.WHITE, 4.0, true)


func _draw_drop(d: Dictionary) -> void:
	var age: float = float(_drop_age.get(int(d.id), 99.0))
	var f := clampf(age / DROP_FALL, 0.0, 1.0)
	var h := 460.0 * pow(1.0 - f, 1.3)
	var g := Vector2(float(d.x) + 0.5, float(d.y) + 0.5)
	var ground := _iso(g.x, g.y)
	_ell(ground + Vector2(0, 2), 20.0 * (0.4 + 0.6 * f), 9.0 * (0.4 + 0.6 * f), Color(0, 0, 0, 0.25 * f))
	# Đang rơi: ảnh khoang treo dưới dù. Đã nằm yên: ảnh khoang, nhấp nhô nhẹ cho dễ thấy.
	var bob := 0.0 if f < 1.0 else sin(_t * 3.0 + float(d.id)) * 2.0
	var key := "capsule_chute" if f < 1.0 else "capsule"
	var tex := Art.tex(key)
	var k := Art.SCALE * DROP_K
	draw_texture_rect(tex, Rect2(ground + Vector2(0, -h + bob) - Art.foot(key) * k, tex.get_size() * k), false)


# ---------- tên lửa ----------

## Tàu đang dùng (ảnh theo loại tàu), quay quanh chân `pos`. `flame` > 0 thì vẽ lửa phun dưới chân; tàu to thì lửa to theo.
func _draw_rocket_at(pos: Vector2, sc: float, flame: float, ang: float) -> void:
	var id := _ship_id()
	var tex := Art.ship(id)
	var foot := Art.ship_foot(id)
	var k: float = Art.SCALE * sc
	_xf(pos, ang, Vector2(k, k))
	if flame > 0.0:
		# Lõi lửa ấm vẽ bằng mã, ngoài cùng là luồng phụt của bộ hình.
		var ts := tex.get_size()
		var fl := ts.y * (0.2 + randf() * 0.1) * flame
		var fw := ts.x * 0.14
		draw_colored_polygon(PackedVector2Array([Vector2(-fw, -14), Vector2(fw, -14), Vector2(0, fl)]), Color.html("#ffb45a"))
		Art.draw_plume(self, _t, ts.y * 0.7 * flame, ts.x * 0.55)
	draw_texture_rect(tex, Rect2(-foot, tex.get_size()), false)
	_xf()


## NP-R36: lúc tới quỹ đạo, tên lửa nghiêng dần về nằm ngang và trượt tới đúng chỗ tàu nằm trong cảnh quỹ đạo.
## Khung hình chuyển liền mạch: cùng nền sao, Trái Đất, Mặt Trời (xem OrbitView.sun_at), chỉ tên lửa di chuyển.
func _draw_handover(pos: Vector2) -> void:
	var f := smoothstep(0.0, 1.0, _end_t / HANDOVER_SECS)
	var id := _ship_id()
	var tex := Art.ship(id)
	var ts := tex.get_size()
	var foot := Art.ship_foot(id)
	var h2 := ts.y * STAGE_SPLIT
	var k0 := Art.SCALE * 0.55 * _sc
	# Tâm tầng 2 lúc này (ảnh xoay 0,35 rad quanh chân bệ), trượt tới tâm tàu trong cảnh quỹ đạo.
	var c0 := _s(pos) + ((Vector2(ts.x, h2) * 0.5 - foot) * k0).rotated(0.35)
	var c := c0.lerp(OrbitView.ship_screen(size), f)
	var kk := lerpf(k0, OrbitView.ship_len(size) / ts.y, f)
	_screen_space()
	draw_set_transform(c, lerpf(0.35, PI * 0.5, f), Vector2(kk, kk))
	draw_texture_rect_region(tex, Rect2(-ts.x * 0.5, -h2 * 0.5, ts.x, h2), Rect2(0.0, 0.0, ts.x, h2))
	draw_set_transform_matrix(Transform2D.IDENTITY)


## NP-R37: sau khi tầng 1 tách, chỉ tầng 2 (phần trên ảnh) còn trên tàu và có lửa riêng ở đáy của nó. Trước lúc tách vẽ cả tên lửa.
func _draw_rocket_parts(pos: Vector2, sc: float, flame: float, ang: float) -> void:
	if _sep_t < 0.0:
		_draw_rocket_at(pos, sc, flame, ang)
		return
	var id := _ship_id()
	var tex := Art.ship(id)
	var ts := tex.get_size()
	var foot := Art.ship_foot(id)
	var h2 := ts.y * STAGE_SPLIT
	var k := Art.SCALE * sc
	_xf(pos, ang, Vector2(k, k))
	if flame > 0.0:
		var fy := h2 - foot.y
		var fw := ts.x * 0.12
		var fl := ts.y * 0.25 * flame * (0.9 + 0.2 * randf())
		draw_colored_polygon(PackedVector2Array([Vector2(-fw, fy - 6.0), Vector2(fw, fy - 6.0), Vector2(0.0, fy + fl)]), Color.html("#ffb45a"))
	draw_texture_rect_region(tex, Rect2(-foot, Vector2(ts.x, h2)), Rect2(0.0, 0.0, ts.x, h2))
	_xf()


## NP-R14, R15: tầng 1 đã tách rơi lại phía sau và hai nửa chụp mũi văng ra hai bên, mỗi thứ hiện vài giây sau sự kiện của nó.
func _draw_stage_debris(pos: Vector2, sc: float, tilt: float) -> void:
	if _sep_t >= 0.0 and _sep_t < 2.6:
		var t := _sep_t
		# Lùi về phía đuôi tàu (ngược hướng mũi) rồi rơi xuống, xoay chậm.
		var back := Vector2(-sin(tilt), cos(tilt))
		_xf(pos + back * (30.0 + 70.0 * t) * sc + Vector2(0.0, 55.0 * t * t), tilt + t * 0.9, Vector2(sc, sc) * Art.SCALE)
		var a := clampf(1.0 - t / 2.6, 0.0, 1.0)
		# Tầng 1: phần dưới của chính ảnh tên lửa, không còn tầng 2 đè lên.
		var tx := Art.ship(_ship_id())
		var tsz := tx.get_size()
		var fo := Art.ship_foot(_ship_id())
		var hh := tsz.y * STAGE_SPLIT
		draw_texture_rect_region(tx, Rect2(-fo.x, -fo.y + hh, tsz.x, tsz.y - hh), Rect2(0.0, hh, tsz.x, tsz.y - hh), Color(1, 1, 1, a))
	if _fair_t >= 0.0 and _fair_t < 1.8:
		var t := _fair_t
		var nose := pos + Vector2(sin(tilt), -cos(tilt)) * 150.0 * sc
		var a := clampf(1.0 - t / 1.8, 0.0, 1.0)
		for side in [-1.0, 1.0]:
			var out := Vector2(cos(tilt), sin(tilt)) * float(side)
			_xf(nose + out * (10.0 + 80.0 * t) * sc + Vector2(0.0, 40.0 * t * t), tilt + float(side) * t * 2.2, Vector2(sc, sc))
			draw_colored_polygon(PackedVector2Array([Vector2(0, -22), Vector2(float(side) * 9.0, -6), Vector2(float(side) * 9.0, 20), Vector2(0, 20)]), Color(0.93, 0.94, 0.95, a))
	_xf()


## NP-R17: cảnh không gian khi tàu đã lên cao (toạ độ màn hình, vẽ sau lớp trời tối và sao, trước tên lửa):
## Mặt Trời, Mặt Trăng, và đường cong Trái Đất nhô dần lên từ đáy màn hình, mặt đất trôi lùi về sau theo quãng tàu đã bay.
func _draw_space() -> void:
	var k := clampf(_dark, 0.0, 1.0)
	# Mặt Trời: quầng sáng nhiều lớp và các tia, góc trái trên.
	# Màn rộng: bên trái bảng tiến độ. Màn hẹp (bảng chiếm hết bề ngang): nhỏ hơn, nằm giữa bảng và bản đồ quỹ đạo.
	var wide := size.x >= 700.0
	var ss := OrbitView.sun_scale(size)
	var sun := OrbitView.sun_at(size)
	for i in 5:
		draw_circle(sun, (26.0 + float(i) * 16.0) * ss, Color(1.0, 0.9, 0.6, 0.09 * k))
	for i in 8:
		var a := TAU * float(i) / 8.0 + _t * 0.05
		draw_line(sun + Vector2(cos(a), sin(a)) * 30.0 * ss, sun + Vector2(cos(a), sin(a)) * (58.0 + 6.0 * sin(_t * 2.0 + float(i))) * ss, Color(1.0, 0.93, 0.7, 0.35 * k), 2.0, true)
	draw_circle(sun, 24.0 * ss, Color(1.0, 0.97, 0.85, k))
	# Mặt Trăng: ảnh của bộ hình; chuyến đi Mặt Trăng thì to hơn.
	var moon_tex := Art.planet("moon")
	var to_moon := not desc.is_empty() and String(desc.dest) == "moon"
	var mm := OrbitView.moon_at(size, to_moon)
	var mr: float = mm[1]
	var moon: Vector2 = mm[0]
	if moon_tex != null:
		draw_texture_rect(moon_tex, Rect2(moon - Vector2(mr, mr), Vector2(mr, mr) * 2.0), false, Color(1, 1, 1, k))
	else:
		draw_circle(moon, mr, Color(0.85, 0.86, 0.9, k))
	# Trái Đất: nhô lên từ đáy khi tiến độ qua 30%, cao nhất khoảng 30% màn hình lúc vào quỹ đạo.
	var e := smoothstep(0.3, 1.0, _prog) * k
	if e <= 0.005:
		return
	var rad := maxf(size.x, size.y) * 1.3
	var c := Vector2(size.x * 0.5, size.y + rad - e * size.y * 0.3)
	for i in 4:
		draw_circle(c, rad + 22.0 - float(i) * 6.0, Color(0.45, 0.72, 1.0, 0.07 * k))
	draw_circle(c, rad, Color(0.09, 0.3, 0.62, k))
	# Lục địa và mây trôi lùi: tàu càng bay xa thì mặt đất bên dưới càng trượt về sau.
	var span := size.x + 400.0
	for i in 14:
		var st: Dictionary = _stars[i]
		var x := fposmod(float(st.x) * span - _prog * 900.0 - _t * 46.0, span) - 200.0
		var dx := x - c.x
		var limb := c.y - sqrt(maxf(0.0, rad * rad - dx * dx))
		var depth := 26.0 + float(st.y) * 150.0
		var w := 60.0 + float(st.ph) * 22.0
		var land := i % 3 != 0
		var col := Color(0.24, 0.52, 0.3, 0.85 * k) if land else Color(1, 1, 1, 0.55 * k)
		draw_colored_polygon(Icons._ellipse(Vector2(x, limb + depth), w, w * (0.16 + 0.1 * float(st.y)), 18), col)
	draw_arc(c, rad, PI * 1.2, PI * 1.8, 64, Color(0.7, 0.88, 1.0, 0.8 * k), 2.5, true)


## NP-R18: bản đồ quỹ đạo ở mép trái: Trái Đất, quỹ đạo đích (nét đứt), đường bay (đoạn đã bay sáng, đoạn sắp bay mờ) và chấm tàu.
func _draw_orbit_map() -> void:
	var box := Rect2(14.0, clampf(size.y * 0.5 - 60.0, 200.0, maxf(190.0, size.y - 330.0)), 128.0, 150.0)
	draw_style_box(_glass, box)
	var c := box.position + Vector2(64.0, 84.0)
	var re := 30.0
	var ro := 46.0
	draw_string(_font, Vector2(box.position.x, box.position.y + 20.0), "QUỸ ĐẠO", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 12, Color.WHITE)
	draw_circle(c, re + 3.0, Color(0.45, 0.72, 1.0, 0.25))
	draw_circle(c, re, Color.html("#1c5fb8"))
	draw_colored_polygon(Icons._ellipse(c + Vector2(-8.0, -6.0), 12.0, 8.0, 12), Color(0.24, 0.52, 0.3, 0.9))
	draw_colored_polygon(Icons._ellipse(c + Vector2(10.0, 10.0), 9.0, 6.0, 12), Color(0.24, 0.52, 0.3, 0.9))
	for i in range(0, 36, 2):
		draw_arc(c, ro, TAU * float(i) / 36.0, TAU * float(i + 1) / 36.0, 4, Color(1, 1, 1, 0.45), 1.5, true)
	# Đường bay: rời mặt đất gần như thẳng đứng rồi ngả dần cho tới khi tiếp tuyến với quỹ đạo.
	var a0 := -PI * 0.8
	var flown := PackedVector2Array()
	var ahead := PackedVector2Array()
	var ship := c
	for i in 41:
		var p := float(i) / 40.0
		var pt := c + Vector2.from_angle(a0 + p * 1.7) * lerpf(re, ro, pow(smoothstep(0.0, 1.0, p), 0.7))
		if p <= _prog:
			flown.append(pt)
			ship = pt
		if p >= _prog - 0.03:
			ahead.append(pt)
	if ahead.size() >= 2:
		draw_polyline(ahead, Color(1, 1, 1, 0.3), 1.5, true)
	if flown.size() >= 2:
		draw_polyline(flown, Color.html("#ffb45a"), 2.5, true)
	draw_circle(ship, 4.5, Color.WHITE)
	draw_circle(ship, 2.5, UIKit.IGNITE)
	var tm := telemetry(_prog)
	draw_string(_font, Vector2(box.position.x, box.end.y - 8.0), "%d / 200 km" % roundi(float(tm.alt)), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 11, Color.html("#cfe9ff"))


func _draw_flight() -> void:
	var base := _rocket_base()
	var p := _prog
	var rise := _rise()
	_xf()
	if _stage != "count" and p < 0.4 and _result >= 0:
		for i in 2:
			_puffs.append({"x": base.x + randf_range(-26, 26), "y": base.y - 4.0, "vx": randf_range(-2.4, 2.4), "vy": randf_range(-1.0, -0.2), "r": randf_range(9, 16), "life": 1.0})
	for q in _puffs:
		q.x += q.vx
		q.y += q.vy
		q.r += 0.6
		q.life -= 0.012
	_puffs = _puffs.filter(func(q: Dictionary) -> bool: return q.life > 0.0)
	for q in _puffs:
		draw_circle(Vector2(q.x, q.y), q.r, Color(1, 1, 1, q.life * 0.7))
	# Vòng bụi tỏa ra quanh bệ lúc động cơ nổ (một lần, tính từ hết đếm ngược).
	Art.draw_ring_dust(self, "liftoff_dust", _le - COUNT, base + Vector2(0.0, 6.0), 280.0)
	var pos := base + Vector2(60.0 * p * p, -rise)
	if _result > 0:
		_draw_handover(pos)
	elif _result == 0:
		# Lực đẩy lệch khỏi vùng xanh thì tên lửa rung lắc.
		var off := 0.0
		if _stage == "fly":
			off = clampf((absf(_m - _z) - float(desc.hw)) * 6.0, 0.0, 1.0)
		var shake := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 5.0 * off
		var flame := 0.0
		if _stage == "count":
			flame = 0.5 if _le > 1.7 else 0.0
		elif _phase_key == "meco":
			# Tắt máy tầng 1: lửa tắt dần theo tay ga, tàu trôi theo đà.
			flame = maxf(0.0, _m - 0.2) * 1.2
		else:
			flame = 0.3 + 0.85 * _m
		# NP-R16: tàu ngả dần theo quỹ đạo (rẽ trọng lực): gần thẳng đứng lúc rời bệ, gần nằm ngang lúc vào quỹ đạo.
		var sc := 1.0 - 0.45 * smoothstep(0.4, 1.0, p)
		var tilt := 0.9 * smoothstep(0.08, 1.0, p)
		_draw_stage_debris(pos, sc, tilt)
		_draw_rocket_parts(pos + shake, sc, flame, tilt + off * 0.08 * sin(_t * 40.0))
	else:
		for q in _boom:
			var px: float = pos.x + q.vx * _end_t * 90.0
			var py: float = pos.y - 60.0 + q.vy * _end_t * 90.0 + 130.0 * _end_t * _end_t
			var col: Color = q.c
			col.a = clampf(1.0 - _end_t / 1.8, 0.0, 1.0)
			draw_circle(Vector2(px, py), q.r * (1.0 + _end_t), col)
		if _end_t < 0.25:
			draw_circle(pos + Vector2(0, -60.0), 70.0 + _end_t * 280.0, Color(1.0, 0.95, 0.8, 0.9 - _end_t * 3.4))
	_xf()


# ---------- dấu nổi trên cảnh (toạ độ màn hình) ----------

## Tâm bong bóng biểu tượng của một trạm trên màn hình (chưa kể nhấp nhô).
func _marker_pos(st: String) -> Vector2:
	var d: Vector2i = _doors[st]
	# Xe đang đứng ở cửa trạm này thì bong bóng nổi cao hơn, khỏi che mất xe.
	return _s(_iso(float(d.x) + 0.5, float(d.y) + 0.5, 100.0 if st == _near else 58.0))


## Bong bóng biểu tượng trên cửa mỗi trạm, tên trạm khi xe đứng cạnh, và mũi tên chỉ khoang hàng nằm ngoài màn hình.
func _draw_markers() -> void:
	for st in _doors:
		var d: Vector2i = _doors[st]
		var on: bool = st == _near
		var bob := sin(_t * 2.6 + float(d.x)) * 3.0
		var p := _marker_pos(String(st)) + Vector2(0, bob)
		var r := 19.0 if on else 15.0
		draw_circle(p + Vector2(0, 3), r, Color(0, 0, 0, 0.22))
		draw_circle(p, r, UIKit.IGNITE if on else Color.WHITE)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-6, r - 3), p + Vector2(6, r - 3), p + Vector2(0, r + 7)]), UIKit.IGNITE if on else Color.WHITE)
		Icons.draw(self, String(STATION_ICON[st]), p, r * 1.15, Color.WHITE if on else UIKit.INK)
		if on:
			_label(p + Vector2(0, -r - 16.0), String(STATION_NAME[st]))
		# Số kiện đang chờ ở kho, và số kiện đã chất lên tàu.
		var cnt := 0
		if st == "sell":
			cnt = Game.at_depot().size()
		elif st == "pad":
			cnt = Game.on_ship().size()
		elif st == "press":
			cnt = int(Game.s.get("load", 0))
		if cnt > 0:
			var bp := p + Vector2(r * 0.8, -r * 0.8)
			draw_circle(bp, 10.0, Color.WHITE)
			draw_circle(bp, 8.5, UIKit.BAD if st == "sell" else UIKit.GOOD_DARK)
			draw_string(_font, bp + Vector2(-10.0, 4.5), str(cnt), HORIZONTAL_ALIGNMENT_CENTER, 20.0, 12, Color.WHITE)
		# Phiếu phóng (NP mục 1): ba chấm dưới bong bóng Bệ phóng (hàng, nhiên liệu, thời tiết), xanh là đạt.
		if st == "pad":
			var fuel := Game.fuel_state()
			var band := Game.wind_band()
			var marks: Array = [
				UIKit.GOOD if not Game.on_ship().is_empty() else Color(1, 1, 1, 0.45),
				UIKit.GOOD if fuel == "ready" else (Color.html("#3fa9f5") if fuel == "pumping" and fmod(_t, 0.6) < 0.3 else Color(1, 1, 1, 0.45)),
				UIKit.GOOD if band == 0 else (UIKit.IGNITE if band == 1 else UIKit.BAD),
			]
			for i in marks.size():
				var mp := p + Vector2((float(i) - 1.0) * 13.0, r + 16.0)
				draw_circle(mp, 5.5, UIKit.INK)
				draw_circle(mp, 4.0, marks[i])
		# Trạm thông tin (NP-R11): gió vượt giới hạn của tàu thì hiện số gió, cam là phóng liều, đỏ là đóng bãi.
		if st == "wx" and Game.wind_band() > 0:
			var wp := p + Vector2(r * 0.8, -r * 0.8)
			draw_circle(wp, 11.0, Color.WHITE)
			draw_circle(wp, 9.5, UIKit.IGNITE if Game.wind_band() == 1 else UIKit.BAD)
			draw_string(_font, wp + Vector2(-11.0, 4.0), str(roundi(Game.wind_now())), HORIZONTAL_ALIGNMENT_CENTER, 22.0, 11, Color.WHITE)
	# Mũi tên nhỏ trên xe: vẫn thấy xe ở đâu khi nó chạy ra sau một công trình.
	var rp := _s(_iso(_rover.x, _rover.y, 74.0)) + Vector2(0, sin(_t * 4.0) * 2.0)
	draw_colored_polygon(PackedVector2Array([rp + Vector2(-7, -8), rp + Vector2(7, -8), rp + Vector2(0, 2)]), Color(1, 1, 1, 0.9))
	for d in Game.s.drops:
		if float(_drop_age.get(int(d.id), 99.0)) >= DROP_FALL:
			var bp := _s(_iso(float(d.x) + 0.5, float(d.y) + 0.5, 66.0)) + Vector2(0, sin(_t * 3.0 + float(d.id)) * 4.0)
			draw_circle(bp + Vector2(0, 3), 16.0, Color(0, 0, 0, 0.22))
			draw_circle(bp, 16.0, Color.html("#ffd84a"))
			draw_colored_polygon(PackedVector2Array([bp + Vector2(-6, 13), bp + Vector2(6, 13), bp + Vector2(0, 23)]), Color.html("#ffd84a"))
			Icons.draw(self, "capsule", bp, 17.0, UIKit.INK)
		var sp := _s(_iso(float(d.x) + 0.5, float(d.y) + 0.5, 40.0))
		var inside := Rect2(Vector2(30, 80), (size - Vector2(60, 190)).max(Vector2.ONE))
		if inside.has_point(sp):
			continue
		var q := Vector2(clampf(sp.x, inside.position.x, inside.end.x), clampf(sp.y, inside.position.y, inside.end.y))
		var dir := (sp - q).normalized()
		draw_circle(q, 20.0, UIKit.GLASS_HI)
		draw_colored_polygon(PackedVector2Array([q + dir * 30.0, q + dir * 18.0 + dir.orthogonal() * 8.0, q + dir * 18.0 - dir.orthogonal() * 8.0]), Color.html("#ffd84a"))
		Icons.draw(self, "capsule", q, 22.0, Color.html("#f4f1e8"))


func _label(center: Vector2, text: String, fs: int = 13) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 20.0
	var rc := Rect2(clampf(center.x - w * 0.5, 4.0, maxf(4.0, size.x - w - 4.0)), center.y - 11.0, w, 22.0)
	draw_style_box(_chip, rc)
	draw_string(_font, Vector2(rc.position.x, rc.position.y + 16.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color.WHITE)


func _big(text: String, y: float, fs: int, col: Color) -> void:
	draw_string_outline(_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 10, UIKit.INK)
	draw_string(_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, col)


# ---------- bảng điều khiển lúc phóng ----------

func _draw_launch_hud() -> void:
	var d := GameData.planet(String(desc.dest))
	# Thanh độ cao + thân vỏ ở giữa trên.
	var bw := minf(440.0, size.x - 40.0)
	var bx := (size.x - bw) * 0.5
	draw_style_box(_glass, Rect2(bx, 14.0, bw, 108.0))
	draw_string(_font, Vector2(bx + 18.0, 38.0), String(d.name).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, bw - 100.0, 15, Color.WHITE)
	draw_string(_font, Vector2(bx, 38.0), "%d%%" % roundi(_prog * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, bw - 18.0, 15, Color.html("#8fe3ff"))
	var tr := Rect2(bx + 18.0, 48.0, bw - 36.0, 12.0)
	draw_style_box(_track, tr)
	if _prog > 0.01:
		draw_style_box(UIKit.flat(Color.html("#5ad1ff"), Color(0, 0, 0, 0), 0, 6), Rect2(tr.position, Vector2(maxf(12.0, tr.size.x * _prog), tr.size.y)))
	Icons.draw(self, "shield", Vector2(bx + 27.0, 79.0), 18.0)
	var hr := Rect2(bx + 44.0, 74.0, bw - 62.0, 10.0)
	draw_style_box(_track, hr)
	if _hull > 0.01:
		var hc := UIKit.BAD.lerp(UIKit.GOOD, clampf(_hull * 1.4 - 0.2, 0.0, 1.0))
		draw_style_box(UIKit.flat(hc, Color(0, 0, 0, 0), 0, 5), Rect2(hr.position, Vector2(maxf(10.0, hr.size.x * _hull), hr.size.y)))
	# NP-R12: vạch mốc của từng pha trên thanh tiến độ, và mốc bỏ chụp mũi.
	for ph in PHASES:
		if float(ph.to) < 1.0:
			var tx := tr.position.x + tr.size.x * float(ph.to)
			draw_line(Vector2(tx, tr.position.y - 2.0), Vector2(tx, tr.end.y + 2.0), Color(1, 1, 1, 0.85), 2.0)
	var fx := tr.position.x + tr.size.x * FAIRING_AT
	draw_circle(Vector2(fx, tr.get_center().y), 3.0, Color(1, 1, 1, 0.85))
	# Bảng đo xa: đồng hồ T+, độ cao, tốc độ.
	var tm := telemetry(_prog)
	var secs := int(float(tm.t)) if _stage != "count" else 0
	var tele := "T+%02d:%02d   %d km   %s km/h" % [secs / 60, secs % 60, roundi(float(tm.alt)), str(roundi(float(tm.v) / 100.0) * 100)]
	draw_string(_font, Vector2(bx, 110.0), tele, HORIZONTAL_ALIGNMENT_CENTER, bw, 13, Color.html("#cfe9ff"))

	# Tên pha bay ngay dưới bảng; vừa sang pha thì nháy sáng một nhịp cho dễ thấy.
	if _stage == "fly":
		var cur: Dictionary = PHASES[_phase_i]
		var flash := _phase_t < 0.9 and fmod(_phase_t, 0.3) < 0.15
		draw_string_outline(_font, Vector2(0, 150.0), String(cur.name).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, 8, UIKit.INK)
		draw_string(_font, Vector2(0, 150.0), String(cur.name).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color.html("#ffe08a") if flash else Color.WHITE)
		if _fair_t >= 0.0 and _fair_t < 1.8:
			_label(Vector2(size.x * 0.5, 176.0), "Bỏ chụp mũi: tàu nhẹ hơn", 12)
		elif _sep_t >= 0.0 and _sep_t < 1.8:
			_label(Vector2(size.x * 0.5, 176.0), "Tách tầng 1", 12)

	# NP-R8: phóng trong gió vượt giới hạn thì nhắc dưới tên pha.
	if float(desc.get("over", 0.0)) > 0.0:
		_label(Vector2(size.x * 0.5, 202.0), "Gió %d%%: vùng xanh hẹp và dao động rộng hơn" % roundi(float(desc.get("wind", 0.0))), 12)

	# Thước lực đẩy dọc bên phải: vùng xanh trôi lên xuống, điểm trắng là lực đẩy hiện tại.
	var gh := clampf(size.y * 0.5, 190.0, 380.0)
	var gw := 44.0
	var gx := minf(size.x - 30.0 - gw, size.x * 0.5 + 330.0)
	var gy := (size.y - gh) * 0.5 + 20.0
	draw_style_box(_glass, Rect2(gx - 10.0, gy - 10.0, gw + 20.0, gh + 20.0))
	draw_style_box(UIKit.flat(Color(1, 1, 1, 0.14), Color(0, 0, 0, 0), 0, 14), Rect2(gx, gy, gw, gh))
	var hw: float = desc.hw
	var inside := absf(_m - _z) <= hw
	var zy0 := gy + gh * (1.0 - clampf(_z + hw, 0.0, 1.0))
	var zy1 := gy + gh * (1.0 - clampf(_z - hw, 0.0, 1.0))
	var zc := UIKit.GOOD if inside else UIKit.GOOD.darkened(0.25)
	draw_style_box(UIKit.flat(Color(zc.r, zc.g, zc.b, 0.92), Color(1, 1, 1, 0.75), 2, 12), Rect2(gx, zy0, gw, zy1 - zy0))
	var my := gy + gh * (1.0 - _m)
	var mc := Vector2(gx + gw * 0.5, my)
	if inside:
		draw_circle(mc, 24.0, Color(1, 1, 1, 0.25))
	draw_circle(mc + Vector2(0, 2), 17.0, Color(0, 0, 0, 0.3))
	draw_circle(mc, 17.0, Color.WHITE if inside else Color.html("#ffd0c4"))
	Icons.draw(self, "rocket", mc, 22.0, UIKit.INK if inside else UIKit.BAD)

	# Nút giữ ở giữa dưới.
	var hc2 := Vector2(size.x * 0.5, size.y - 86.0)
	var holding := _hold or (auto_pilot and _m < _z)
	if _hired():
		holding = _m + _mv * 0.22 < _z
	draw_circle(hc2 + Vector2(0, 5), 40.0, UIKit.IGNITE_DARK if holding else Color(0, 0, 0, 0.25))
	draw_circle(hc2 + Vector2(0, 3.0 if holding else 0.0), 40.0, UIKit.IGNITE if holding else UIKit.GLASS_HI)
	Icons.draw(self, "flame", hc2 + Vector2(0, 3.0 if holding else 0.0), 40.0)
	# Dòng dưới cùng nói việc của pha hiện tại; lúc đếm ngược thì nhắc cách điều khiển.
	var tip := "GIỮ để tăng ga · THẢ để giảm · giữ tên lửa trong vùng xanh"
	if _stage == "fly":
		tip = "LÁI TỰ ĐỘNG: máy tính bay đang giữ ga" if _hired() else String(PHASES[_phase_i].tip)
	_label(Vector2(size.x * 0.5, size.y - 26.0), tip, 12)

	if _stage != "count":
		_draw_orbit_map()

	var big := int(clampf(size.y * 0.13, 40.0, 84.0))
	var mid := size.y * 0.42
	if _stage == "count":
		var n := ceili(3.0 - _le / 0.8)
		_big(str(n) if n > 0 else "PHÓNG!", mid, big, Color.WHITE)
	elif _result < 0:
		_big("MẤT TÍN HIỆU", mid, int(big * 0.6), Color.html("#ff8a75"))
