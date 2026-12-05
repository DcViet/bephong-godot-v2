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

const TW := 96.0
const TH := 48.0
const COUNT := 2.4                 # giây đếm ngược
const ROVER_SPEED := 5.5           # ô / giây
const DROP_FALL := 1.6             # giây khoang hàng rơi dù
const SPRITE_DIR := "res://assets/spaceport/"
# Đáy giữa của tên lửa trong ảnh launch_pad_rocket.png (render_meta.json, khoá "pivot").
const ROCKET_PIVOT := Vector2(282.0, 632.0)

## Trạm (công trình có chức năng) → khoá chỗ đặt trong bản đồ.
const STATIONS := {"pad": "pad1", "quest": "ctrl", "shop": "shop", "sell": "asm"}
const STATION_ICON := {"pad": "rocket", "quest": "flag", "shop": "wrench", "sell": "coin"}
const STATION_NAME := {"pad": "Bệ phóng", "quest": "Đài chỉ huy", "shop": "Xưởng", "sell": "Kho hàng"}
## Công trình chỉ để làm cảnh.
const DECOR := ["wx", "fuel"]
const ACTOR_DRAW := {"tree": "_draw_prop", "lamp": "_draw_prop", "barrier": "_draw_prop", "car": "_draw_car", "wreck": "_draw_wreck",
	"shed": "_draw_shed", "cbuilding": "_draw_cbuilding"}
const BLOCKING := ["tree", "lamp", "barrier", "shed"]

var desc: Dictionary = {}
var running: bool = false
var time_scale: float = 1.0
## Tự giữ lực đẩy (dùng cho test tự động).
var auto_pilot: bool = false

var _t := 0.0
var _map: GameMap
var _lot := Rect2i()
var _eff := Rect2()
var _astar := AStarGrid2D.new()
var _doors: Dictionary = {}          # trạm → ô cửa (Vector2i)
var _rects: Dictionary = {}          # khoá chỗ đặt → Rect2
var _rover := Vector2.ZERO           # vị trí xe trên lưới
var _path: Array[Vector2] = []
var _goal_station := ""
var _goal_drop := -1
var _flip := false
var _moving := false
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
var _result := 0                     # 0 đang bay, 1 tới nơi, −1 mất tín hiệu
var _end_t := 0.0
var _puffs: Array = []
var _boom: Array = []
var _rng := RandomNumberGenerator.new()

var _tex_pad: Texture2D
var _tex_rocket: Texture2D
var _art_pad: BuildingArt
var _art_rover: BuildingArt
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
	for k in _map.slot_keys():
		_rects[String(k)] = _map.slot(String(k))
	_tex_pad = load(SPRITE_DIR + "launch_pad_empty.png")
	_tex_rocket = load(SPRITE_DIR + "launch_pad_rocket.png")
	_art_pad = BuildingCatalog.get_def(&"launch_pad").art
	_art_rover = BuildingCatalog.get_def(&"utility_rover").art
	_font = UIKit.bold()
	_glass = UIKit.flat(UIKit.GLASS, Color(0, 0, 0, 0), 0, 18)
	_track = UIKit.flat(Color(1, 1, 1, 0.16), Color(0, 0, 0, 0), 0, 8)
	_chip = UIKit.flat(UIKit.GLASS_HI, Color(0, 0, 0, 0), 0, 11)
	_build_grid()
	var start: Vector2i = _doors.get("pad", _lot.position)
	_rover = Vector2(start) + Vector2(0.5, 0.5)
	_cam = _iso(_rover.x, _rover.y)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	Game.changed.connect(queue_redraw)
	resized.connect(queue_redraw)


# ======================= Lưới đi lại =======================

## Lưới ô trong khu đất: ô của công trình và của cây, đèn, rào thì xe không đi vào được.
func _build_grid() -> void:
	_astar.region = _lot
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
	for st in STATIONS:
		_doors[st] = _find_door(_rects.get(STATIONS[st], Rect2(_lot.position, Vector2.ONE)))


func _solid(c: Vector2i) -> void:
	if _lot.has_point(c):
		_astar.set_point_solid(c, true)


func _free(c: Vector2i) -> bool:
	return _lot.has_point(c) and not _astar.is_point_solid(c)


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
	var c0 := Vector2i(clampi(floori(g.x), _lot.position.x, _lot.end.x - 1), clampi(floori(g.y), _lot.position.y, _lot.end.y - 1))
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


func is_moving() -> bool:
	return _moving


func _drive_to(cell: Vector2i) -> bool:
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
	_goal_drop = id
	_drop_cool.erase(id)
	if not _drive_to(Vector2i(int(d.x), int(d.y))):
		_goal_drop = -1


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
	var g := IsoGrid.world_to_grid((mb.position - Vector2(_ox, _oy)) / _sc)
	_drive_to(_nearest_free(g))


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.keycode == KEY_SPACE and running and not k.echo:
		_hold = k.pressed


# ======================= Cập nhật =======================

func _process(delta: float) -> void:
	_t += delta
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
	_moving = not _path.is_empty()
	var remain := ROVER_SPEED * dt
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
			if absf(dir.x - dir.y) > 0.05:
				_flip = (dir.x - dir.y) < 0.0
			remain = 0.0
	if _moving and _rng.randf() < 0.35:
		_dust.append({"g": _rover, "life": 1.0})
	for q in _dust:
		q.life -= dt * 2.2
	_dust = _dust.filter(func(q: Dictionary) -> bool: return q.life > 0.0)

	if was and _path.is_empty():
		_moving = false
		if _goal_station != "":
			var k := _goal_station
			_goal_station = ""
			arrived.emit(k)
		_goal_drop = -1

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


func near_station() -> String:
	return _near


# ======================= Lần phóng =======================

func begin_launch(d: Dictionary) -> void:
	desc = d
	running = true
	time_scale = 1.0
	_path.clear()
	_moving = false
	_le = 0.0
	_stage = "count"
	_prog = 0.0
	_hull = 1.0
	_m = 0.3
	_mv = 0.0
	_z = 0.3
	_zt = 0.5
	_zt_left = 1.2
	_hold = false
	_result = 0
	_end_t = 0.0
	_puffs.clear()
	_boom.clear()


func _rise() -> float:
	return 1500.0 * pow(_prog, 1.8)


func _step(dt: float) -> void:
	_le += dt
	if _le < COUNT:
		_stage = "count"
		return
	if _result != 0:
		_stage = "end"
		_end_t += dt
		if _end_t > (1.5 if _result > 0 else 2.2):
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
	_mv += (3.2 if hold else -3.2) * dt
	_mv -= _mv * 2.2 * dt
	_m += _mv * dt
	if _m <= 0.0 or _m >= 1.0:
		_m = clampf(_m, 0.0, 1.0)
		_mv = 0.0
	_zt_left -= dt
	if _zt_left <= 0.0:
		_zt = _rng.randf_range(hw, 1.0 - hw)
		_zt_left = _rng.randf_range(0.7, 1.7)
	_z = move_toward(_z, _zt, float(desc.zspeed) * dt)
	if absf(_m - _z) <= hw:
		_prog += dt / float(desc.duration)
		_hull = minf(1.0, _hull + 0.06 * dt)
	else:
		_hull -= dt / float(desc.hull)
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
	var top := Color.html("#7fb3de")
	var bot := Color.html("#4f89bd")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([top, top, bot, bot]))

	_xf()
	_draw_terrain()
	_draw_ground_marks()

	_items.clear()
	_hits.clear()
	_build_items()
	_items.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for it in _items:
		(it[1] as Callable).call()
	_xf()

	if not running:
		_screen_space()
		_draw_markers()

	# Lên cao thì trời tối dần về màu của điểm đến, rồi hiện sao.
	_screen_space()
	if _dark > 0.01:
		var sky := Color.html("#0b1438")
		if not desc.is_empty():
			sky = Color.html(String(GameData.dest(String(desc.dest)).sky))
		draw_rect(Rect2(Vector2.ZERO, size), Color(sky.r, sky.g, sky.b, minf(0.96, _dark * 1.05)))
		for st in _stars:
			draw_circle(Vector2(st.x * size.x, st.y * size.y), st.r, Color(0.92, 0.95, 1.0, clampf(_dark, 0.0, 1.0) * (0.65 + 0.35 * sin(_t * 1.4 + st.ph))))

	if running:
		_draw_flight()
		_screen_space()
		_draw_launch_hud()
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
	for s in range(v.position.x + v.position.y, v.end.x + v.end.y - 1):
		for x in range(maxi(v.position.x, s - v.end.y + 1), mini(v.end.x, s - v.position.y + 1)):
			var y := s - x
			var c := Vector2i(x, y)
			var t := _map.template_at(c)
			if _map.zone_at(c) != GameMap.NO_ZONE and _lot.has_point(c):
				t = ts.cleared[(x * 7 + y * 13) % ts.cleared.size()]
			var tex := ts.texture_of(t)
			if tex != null:
				draw_texture_rect(tex, Rect2(_iso(float(x), float(y)) - off, sz), false)
			else:
				var col := ts.color_of(t)
				if (x + y) % 2 == 0:
					col = col.lightened(0.05)
				var d := 0.02
				draw_colored_polygon(PackedVector2Array([_iso(float(x) - d, float(y) - d), _iso(float(x + 1) + d, float(y) - d), _iso(float(x + 1) + d, float(y + 1) + d), _iso(float(x) - d, float(y + 1) + d)]), col)
	# Tường gạch dọc hai cạnh phía sau của khu đất.
	var kw := _tile_k().x * ts.prop_scale("wall_x")
	var tex_y := ts.prop_texture("wall_y", 0)
	var an_y := ts.prop_anchor("wall_y", 0)
	for y in range(_lot.position.y, _lot.end.y):
		draw_texture_rect(tex_y, Rect2(_iso(float(_lot.position.x), float(y + 1)) - an_y * kw, tex_y.get_size() * kw), false)
	var tex_x := ts.prop_texture("wall_x", 0)
	var an_x := ts.prop_anchor("wall_x", 0)
	for x in range(_lot.position.x, _lot.end.x):
		draw_texture_rect(tex_x, Rect2(_iso(float(x + 1), float(_lot.position.y)) - an_x * kw, tex_x.get_size() * kw), false)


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
		else:
			_items.append([r.end.x + r.end.y, _draw_building.bind(key, r)])
		_add_hits(st, r)
	for key in DECOR:
		if _rects.has(key):
			var r: Rect2 = _rects[key]
			_items.append([r.end.x + r.end.y, _draw_building.bind(key, r)])

	for q in _dust:
		var g: Vector2 = q.g
		_items.append([g.x + g.y - 0.2, _draw_dust.bind(q)])
	_items.append([_rover.x + _rover.y + 0.3, _draw_rover])
	for d in Game.s.drops:
		_items.append([float(d.x) + float(d.y) + 1.2, _draw_drop.bind(d)])


## Vùng chạm của một trạm = khung ảnh của nó trên màn hình (thu vào một chút vì ảnh có lề trong suốt).
## Bệ phóng: phần đế rộng ở dưới và cột tên lửa hẹp ở trên, để chạm vào khoảng trống hai bên tên lửa vẫn là chạm mặt đất.
func _add_hits(st: String, r: Rect2) -> void:
	var c := r.get_center()
	var depth := r.end.x + r.end.y
	var art: BuildingArt = _art_pad if st == "pad" else BuildingCatalog.get_def(_map.slot_building(String(STATIONS[st]))).art
	var k := art.art_scale
	var tex: Texture2D = _tex_rocket if st == "pad" else art.texture
	var wr := Rect2(_iso(c.x, c.y) - art.anchor * k, tex.get_size() * k)
	var parts: Array = []
	if st == "pad":
		parts.append(Rect2(wr.position.x + wr.size.x * 0.1, wr.position.y + wr.size.y * 0.62, wr.size.x * 0.8, wr.size.y * 0.34))
		parts.append(Rect2(wr.position.x + wr.size.x * 0.34, wr.position.y + wr.size.y * 0.04, wr.size.x * 0.32, wr.size.y * 0.7))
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


# ---------- công trình, xe, khoang hàng ----------

## Vẽ một sprite sao cho điểm `art.anchor` của ảnh nằm đúng tâm nền `c` (toạ độ thế giới).
func _sprite(art: BuildingArt, c: Vector2, tex: Texture2D = null) -> void:
	var t: Texture2D = tex if tex != null else art.texture
	var k := art.art_scale
	draw_texture_rect(t, Rect2(c - art.anchor * k, t.get_size() * k), false)


func _draw_building(key: String, r: Rect2) -> void:
	var c := r.get_center()
	_sprite(BuildingCatalog.get_def(_map.slot_building(key)).art, _iso(c.x, c.y))


func _rocket_base() -> Vector2:
	var c := (_rects[STATIONS.pad] as Rect2).get_center()
	return _iso(c.x, c.y) + (ROCKET_PIVOT - _art_pad.anchor) * _art_pad.art_scale


func _draw_pad(r: Rect2) -> void:
	var c := r.get_center()
	_sprite(_art_pad, _iso(c.x, c.y), _tex_pad)
	if not running:
		_draw_rocket_at(_rocket_base(), 1.0, 0.0, 0.0)


func _draw_dust(q: Dictionary) -> void:
	var g: Vector2 = q.g
	var life: float = q.life
	draw_circle(_iso(g.x, g.y, 4.0 + (1.0 - life) * 10.0), 5.0 + (1.0 - life) * 9.0, Color(0.93, 0.9, 0.82, 0.45 * life))


func _draw_rover() -> void:
	var c := _iso(_rover.x, _rover.y)
	_ell(c + Vector2(0, 2), 26.0, 11.0, Color(0, 0, 0, 0.22))
	var k := _art_rover.art_scale * 1.25
	var bob := sin(_t * 18.0) * 1.2 if _moving else 0.0
	var t := _art_rover.texture
	_xf(c + Vector2(0, bob), 0.0, Vector2(-k if _flip else k, k))
	draw_texture_rect(t, Rect2(-_art_rover.anchor, t.get_size()), false)
	_xf()
	# Số khám phá đang chở, ghi ngay trên xe.
	var n: int = (Game.s.cargo as Array).size()
	if n > 0:
		var p := c + Vector2(22.0, -62.0)
		draw_circle(p, 12.0, Color.html("#17324a"))
		draw_circle(p, 10.0, UIKit.IGNITE)
		draw_string(_font, p + Vector2(-12.0, 5.0), str(n), HORIZONTAL_ALIGNMENT_CENTER, 24.0, 13, Color.WHITE)


func _draw_drop(d: Dictionary) -> void:
	var age: float = float(_drop_age.get(int(d.id), 99.0))
	var f := clampf(age / DROP_FALL, 0.0, 1.0)
	var h := 460.0 * pow(1.0 - f, 1.3)
	var g := Vector2(float(d.x) + 0.5, float(d.y) + 0.5)
	var ground := _iso(g.x, g.y)
	_ell(ground + Vector2(0, 2), 20.0 * (0.4 + 0.6 * f), 9.0 * (0.4 + 0.6 * f), Color(0, 0, 0, 0.25 * f))
	var bob := 0.0 if f < 1.0 else sin(_t * 3.0 + float(d.id)) * 2.0
	var c := ground + Vector2(0, -16.0 - h + bob)
	if f < 1.0:
		# Dù: vòm cam trắng và dây.
		var top := c + Vector2(0, -74.0)
		var dome := PackedVector2Array()
		for i in 13:
			var a := PI + PI * float(i) / 12.0
			dome.append(top + Vector2(cos(a) * 44.0, sin(a) * 30.0))
		draw_colored_polygon(dome, Color.html("#ff8a3d"))
		draw_colored_polygon(PackedVector2Array([top + Vector2(-16, 0), top + Vector2(16, 0), top + Vector2(10, -28), top + Vector2(-10, -28)]), Color.WHITE)
		for dx in [-44.0, -16.0, 16.0, 44.0]:
			draw_line(top + Vector2(dx, 0), c + Vector2(0, -14), Color(1, 1, 1, 0.8), 1.5, true)
	Icons.draw(self, "capsule", c, 40.0, Color.html("#f4f1e8"))


# ---------- tên lửa ----------

## Tên lửa bằng sprite, quay quanh chân `pos`. `flame` > 0 thì vẽ lửa phun dưới chân.
func _draw_rocket_at(pos: Vector2, sc: float, flame: float, ang: float) -> void:
	var k: float = _art_pad.art_scale * sc
	_xf(pos, ang, Vector2(k, k))
	if flame > 0.0:
		var fl := (118.0 + randf() * 68.0) * flame
		for fx in [-80.0, 0.0, 80.0]:
			var mid: bool = fx == 0.0
			var fw := 30.0 if mid else 19.0
			var f := fl if mid else fl * 0.7
			draw_colored_polygon(PackedVector2Array([Vector2(fx - fw, -12), Vector2(fx + fw, -12), Vector2(fx, f)]), Color.html("#ff8a3d"))
			draw_colored_polygon(PackedVector2Array([Vector2(fx - fw * 0.55, -12), Vector2(fx + fw * 0.55, -12), Vector2(fx, f * 0.66)]), Color.html("#ffe08a"))
	draw_texture_rect(_tex_rocket, Rect2(-ROCKET_PIVOT, _tex_rocket.get_size()), false)
	_xf()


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
	var pos := base + Vector2(60.0 * p * p, -rise)
	if _result >= 0:
		# Lực đẩy lệch khỏi vùng xanh thì tên lửa rung lắc.
		var off := 0.0
		if _stage == "fly":
			off = clampf((absf(_m - _z) - float(desc.hw)) * 6.0, 0.0, 1.0)
		var shake := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 5.0 * off
		var flame := 0.0
		if _stage == "count":
			flame = 0.5 if _le > 1.7 else 0.0
		else:
			flame = 0.55 + 0.6 * _m
		_draw_rocket_at(pos + shake, 1.0 - 0.45 * smoothstep(0.4, 1.0, p), flame, 0.35 * p * p + off * 0.08 * sin(_t * 40.0))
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

## Bong bóng biểu tượng trên cửa mỗi trạm, tên trạm khi xe đứng cạnh, và mũi tên chỉ khoang hàng nằm ngoài màn hình.
func _draw_markers() -> void:
	for st in _doors:
		var d: Vector2i = _doors[st]
		var on: bool = st == _near
		var bob := sin(_t * 2.6 + float(d.x)) * 3.0
		var p := _s(_iso(float(d.x) + 0.5, float(d.y) + 0.5, 58.0)) + Vector2(0, bob)
		var r := 19.0 if on else 15.0
		draw_circle(p + Vector2(0, 3), r, Color(0, 0, 0, 0.22))
		draw_circle(p, r, UIKit.IGNITE if on else Color.WHITE)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-6, r - 3), p + Vector2(6, r - 3), p + Vector2(0, r + 7)]), UIKit.IGNITE if on else Color.WHITE)
		Icons.draw(self, String(STATION_ICON[st]), p, r * 1.15, Color.WHITE if on else UIKit.INK)
		if on:
			_label(p + Vector2(0, -r - 16.0), String(STATION_NAME[st]))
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
	draw_string_outline(_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 10, Color.html("#17324a"))
	draw_string(_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, col)


# ---------- bảng điều khiển lúc phóng ----------

func _draw_launch_hud() -> void:
	var d := GameData.dest(String(desc.dest))
	# Thanh độ cao + thân vỏ ở giữa trên.
	var bw := minf(440.0, size.x - 40.0)
	var bx := (size.x - bw) * 0.5
	draw_style_box(_glass, Rect2(bx, 14.0, bw, 84.0))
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
	draw_circle(hc2 + Vector2(0, 5), 40.0, UIKit.IGNITE_DARK if holding else Color(0, 0, 0, 0.25))
	draw_circle(hc2 + Vector2(0, 3.0 if holding else 0.0), 40.0, UIKit.IGNITE if holding else UIKit.GLASS_HI)
	Icons.draw(self, "flame", hc2 + Vector2(0, 3.0 if holding else 0.0), 40.0)
	_label(Vector2(size.x * 0.5, size.y - 26.0), "GIỮ để tăng lực đẩy · THẢ để giảm · giữ tên lửa trong vùng xanh", 12)

	var big := int(clampf(size.y * 0.13, 40.0, 84.0))
	var mid := size.y * 0.42
	if _stage == "count":
		var n := ceili(3.0 - _le / 0.8)
		_big(str(n) if n > 0 else "PHÓNG!", mid, big, Color.WHITE)
	elif _result > 0:
		_big("TỚI NƠI!", mid, int(big * 0.7), Color.html("#8ff0a0"))
	elif _result < 0:
		_big("MẤT TÍN HIỆU", mid, int(big * 0.6), Color.html("#ff8a75"))
