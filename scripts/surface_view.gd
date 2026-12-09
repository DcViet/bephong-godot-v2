class_name SurfaceView
extends Control
## Màn giao hàng (TVT mục 8.4): tàu vừa lên tới nơi thì cảnh này thay cảnh căn cứ.
##   1. Hạ cánh: giữ chuột / ngón tay / phím cách để hãm, sao cho lúc chạm đất tốc độ rơi nằm trong vùng xanh.
##   2. Giao hàng: tàu thả xe robot. Chạm vào tàu để xe quay về lấy kiện, chạm vào điểm giao để xe chở kiện tới; tới cửa là tự lấy / tự giao.
##      Mỗi ô đi được tốn pin. Giao hết, hết pin, hoặc người chơi gọi xe về thì tàu rời đi.
## Luật (kiện nào đi đâu, pin, tiền công) nằm ở Game.mission_*; bản đồ và tìm đường ở SurfaceMap. File này chỉ vẽ và nhận thao tác.
## Tàu, xe robot, điểm giao và thùng thiết bị dùng ảnh của bộ hình (lớp Art); nền, đá, bãi đáp và các dấu chỉ dẫn vẽ bằng mã
## vì mỗi hành tinh một màu đất mà bộ hình chỉ có nền đất đỏ.

signal finished

const TW := 96.0
const TH := 48.0
const TRUCK_SPEED := 5.0           # ô / giây
const TRUCK_R := 0.3               # nửa bề ngang xe khi lái tay (ô)
const STICK_DEAD := 0.18           # cần lái đẩy nhẹ hơn mức này thì coi như chưa đẩy
const DROP_H := 420.0              # độ cao 1 của pha hạ cánh ứng với bấy nhiêu px thế giới
const MARGIN := 14                 # số ô nền vẽ thêm quanh bản đồ (bề mặt hành tinh không có mép); ô ngoài màn hình không vẽ
const DUSTY: Array = ["mars", "venus", "mercury"]    # hành tinh có đất màu ấm, hợp với ảnh bụi của bộ hình
const TRUCK_K := 1.6               # xe robot vẽ to hơn tỉ lệ công trình: nó là nhân vật chính của màn này
const SITE_W := 130.0              # bề rộng tấm nền của điểm giao trên bản đồ (px thế giới): hơn một ô một chút cho rõ

var auto_pilot: bool = false       # tự hạ cánh bằng tay giả và tự lái xe đi giao (kiểm thử, F8 ở bản debug)
var time_scale: float = 1.0

var _t := 0.0
var _map: SurfaceMap
var _planet: Dictionary = {}
var _lp: Dictionary = {}
var _dock := false
var _stage := "idle"                # idle / intro / land / touch / crash / drive / leave
var _st := 0.0                      # số giây đã ở pha hiện tại
var _why := ""                      # lý do rời đi: done / battery / recall

# --- hạ cánh ---
var _alt := 1.0
var _v := 0.0
var _fuel := 0.0
var _hold := false
var _burning := false
var _auto := false                  # người chơi chọn "Tự hạ cánh" (TVT-R30)
var _auto_vt := 0.0
var _gust_left := 1.0

# --- xe robot ---
var _truck := Vector2.ZERO
var _fwd := Vector2(1, 0)
var _path: Array[Vector2] = []
var _moving := false
## Hướng lái tay, toạ độ màn hình, dài 0…1 (main.gd gán mỗi khung, cùng quy ước với WorldView.stick).
var stick := Vector2.ZERO
var _near_site := -1
var _confirm := false
var _flip := false                  # xe quay sang trái màn hình (lật ngang ảnh)
var _face_up := false               # xe quay về phía sau màn hình (dùng ảnh nhìn từ đuôi xe)

var _floats: Array = []
var _dust: Array = []
var _boom: Array = []
var _stars: Array = []
var _items: Array = []
var _cam := Vector2.ZERO
var _camrise := 0.0
var _ox := 0.0
var _oy := 0.0
var _sc := 1.0
var _btn_end := Rect2()
var _btn_auto := Rect2()

var _font: Font
var _glass: StyleBoxFlat
var _track: StyleBoxFlat
var _chip: StyleBoxFlat


func _ready() -> void:
	var rs := RandomNumberGenerator.new()
	rs.seed = 11
	for i in 110:
		_stars.append({"x": rs.randf(), "y": rs.randf(), "r": rs.randf() * 1.5 + 0.7, "ph": rs.randf() * 6.0})
	_font = UIKit.bold()
	_glass = UIKit.flat(UIKit.GLASS, Color(0, 0, 0, 0), 0, 18)
	_track = UIKit.flat(Color(1, 1, 1, 0.16), Color(0, 0, 0, 0), 0, 8)
	_chip = UIKit.flat(UIKit.GLASS_HI, Color(0, 0, 0, 0), 0, 11)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	Game.changed.connect(queue_redraw)
	resized.connect(queue_redraw)


## Bắt đầu màn giao hàng cho chuyến đang nằm trong Game.mission.
func begin() -> void:
	var m: Dictionary = Game.mission
	_map = m.map
	_planet = GameData.planet(String(m.desc.dest))
	_lp = Game.landing_params(String(_planet.id), bool(m.desc.get("boost", false)))
	_dock = String(_lp.kind) == "dock"
	_alt = 1.0
	_v = 0.1
	_fuel = float(_lp.fuel)
	_hold = false
	_burning = false
	_auto = false
	_gust_left = 1.0
	_truck = Vector2(_map.door) + Vector2(0.5, 0.5)
	_fwd = Vector2(1, 0)
	_flip = false
	_face_up = false
	_path.clear()
	_moving = false
	_near_site = -1
	_confirm = false
	_why = ""
	_floats.clear()
	_dust.clear()
	_boom.clear()
	var c := _pad_centre()
	_cam = _iso(c.x, c.y)
	_camrise = DROP_H
	_set_stage("intro")
	visible = true
	queue_redraw()


func is_active() -> bool:
	return _stage != "idle"


func stage() -> String:
	return _stage


func truck_cell() -> Vector2i:
	return Vector2i(floori(_truck.x), floori(_truck.y))


func _set_stage(id: String) -> void:
	_stage = id
	_st = 0.0


func _pad_centre() -> Vector2:
	return Vector2(_map.lander.position) + Vector2(_map.lander.size) * 0.5


# ======================= Nhập liệu =======================

func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if _stage == "land":
		if mb.pressed and not _auto and _btn_auto.has_point(mb.position):
			_start_auto()
			return
		_hold = mb.pressed
		return
	if _stage != "drive" or not mb.pressed:
		return
	if _btn_end.has_point(mb.position):
		if _confirm:
			_leave("recall")
		else:
			_confirm = true
		return
	_confirm = false
	# Điểm giao trước, rồi tới tàu, cuối cùng là mặt đất.
	for i in _map.sites.size():
		var cell: Vector2i = _map.sites[i].cell
		var sp := _s(_iso(float(cell.x) + 0.5, float(cell.y) + 0.5, 24.0))
		if sp.distance_to(mb.position) < maxf(48.0 * _sc, 36.0):
			drive_to(_map.sites[i].door)
			return
	var pc := _pad_centre()
	var foot := _iso(pc.x, pc.y)
	var column := Rect2(_s(foot + Vector2(-48.0, -300.0)), Vector2(96.0, 330.0) * _sc)
	if column.has_point(mb.position) or _s(foot).distance_to(mb.position) < 70.0 * _sc:
		drive_to(_map.door)
		return
	var g := IsoGrid.world_to_grid((mb.position - Vector2(_ox, _oy)) / _sc)
	drive_to(_map.nearest_free(g))


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.keycode == KEY_SPACE and _stage == "land" and not k.echo:
		_hold = k.pressed


## Cho xe robot chạy tới ô `cell`. Trả về false nếu không có đường.
func drive_to(cell: Vector2i) -> bool:
	if _stage != "drive":
		return false
	var from := _map.nearest_free(_truck)
	var p := _map.path(from, cell)
	if p.is_empty():
		if from != cell:
			return false
		p.append(Vector2(cell) + Vector2(0.5, 0.5))
	_path = p
	return true


## TVT-R30: giao cho tàu tự hạ cánh. Trượt xác suất thì tàu chạm mạnh.
func _start_auto() -> void:
	_auto = true
	_hold = false
	var ok := Game.rng.randf() < Game.auto_land_chance(String(_planet.id))
	_auto_vt = float(_lp.v_soft) * 0.6 if ok else float(_lp.v_soft) + 0.08


# ======================= Cập nhật =======================

func _process(delta: float) -> void:
	if _stage == "idle":
		return
	_t += delta
	var dt := delta * time_scale
	_st += dt
	match _stage:
		"intro":
			if _st >= 1.2:
				_set_stage("land")
		"land":
			_step_land(dt)
		"touch":
			if _st >= 1.4:
				_set_stage("drive")
		"crash":
			if _st >= 2.4:
				_finish()
		"drive":
			_step_drive(dt)
		"leave":
			if _st >= 2.0:
				_finish()

	for q in _dust:
		q.life -= dt * 2.2
	_dust = _dust.filter(func(q: Dictionary) -> bool: return q.life > 0.0)
	for q in _floats:
		q.life -= delta * 0.7
	_floats = _floats.filter(func(q: Dictionary) -> bool: return q.life > 0.0)

	# Camera: lúc hạ cánh bám tàu (mặt đất dâng lên từ dưới), lúc giao hàng bám xe.
	var pc := _pad_centre()
	var tgt := _iso(pc.x, pc.y)
	var rise := 0.0
	if _stage == "drive":
		tgt = _iso(_truck.x, _truck.y)
	elif _stage == "intro" or _stage == "land":
		rise = _alt * DROP_H
	_cam = _cam.lerp(tgt, 1.0 - exp(-5.0 * delta))
	_camrise = lerpf(_camrise, rise, 1.0 - exp(-9.0 * delta))
	queue_redraw()


## Tốc độ rơi lớn nhất ở độ cao hiện tại mà hãm hết cỡ vẫn kịp chạm đất ở tốc độ `vt`.
func _brake_line(vt: float) -> float:
	var a_net: float = float(_lp.thrust) - float(_lp.g)
	return sqrt(vt * vt + 2.0 * a_net * _alt * 0.8)


func _step_land(dt: float) -> void:
	var g: float = _lp.g
	var left := dt
	while left > 0.0 and _stage == "land":
		var h := minf(left, 1.0 / 120.0)
		left -= h
		var burn := _hold
		if _auto:
			burn = _v > _brake_line(_auto_vt)
		elif auto_pilot:
			burn = _v > _brake_line(float(_lp.v_soft) * 0.6)
		# Tàu tự đáp thì máy tính lo nhiên liệu; tự tay thì hết nhiên liệu hãm là rơi tự do.
		_burning = burn and (_fuel > 0.0 or _auto)
		if _burning:
			_v -= float(_lp.thrust) * h
			_fuel = maxf(0.0, _fuel - h)
		_v += g * h
		if float(_lp.gust) > 0.0:
			_gust_left -= h
			if _gust_left <= 0.0:
				_gust_left = randf_range(0.6, 1.4)
				_v += randf_range(-0.4, 1.0) * float(_lp.gust)
		_v = maxf(_v, 0.02)    # không bay ngược lên
		_alt -= _v * h
		if _alt <= 0.0:
			_alt = 0.0
			_touchdown()


func _touchdown() -> void:
	_burning = false
	var kind := "soft"
	if _v > float(_lp.v_crash):
		kind = "crash"
	elif _v > float(_lp.v_soft):
		kind = "hard"
	elif _auto:
		kind = "auto"
	Game.mission_landed(kind)
	var pc := _pad_centre()
	for i in 14:
		var a := TAU * float(i) / 14.0
		_dust.append({"g": pc + Vector2(cos(a), sin(a)) * 0.9, "life": 1.0})
	if kind == "crash":
		var cols := ["#ffb347", "#ff7a45", "#ffe08a", "#9aa7b5", "#ef6b5b"]
		for i in 70:
			var an := randf() * TAU
			var sp := randf_range(0.2, 1.6)
			_boom.append({"vx": cos(an) * sp, "vy": sin(an) * sp - 0.6, "r": randf_range(2.0, 6.0), "c": Color.html(cols[randi() % cols.size()])})
		_set_stage("crash")
	else:
		_set_stage("touch")


func _step_drive(dt: float) -> void:
	if auto_pilot and _path.is_empty():
		_auto_drive()
	_moving = not _path.is_empty()
	var remain := TRUCK_SPEED * dt
	var moved := 0.0
	if stick.length() > STICK_DEAD and not auto_pilot:
		# Lái tay: bỏ điểm đến đang chạy tới, đi theo hướng cần lái và trượt dọc theo vật cản. Pin vẫn hao theo quãng đường thật.
		_path.clear()
		remain = 0.0
		var g := Vector2(stick.x / TW + stick.y / TH, stick.y / TH - stick.x / TW).normalized()
		var step := g * TRUCK_SPEED * minf(stick.length(), 1.0) * minf(dt, 0.1)
		var strict := _roomy(_truck, true)
		var before := _truck
		if _roomy(Vector2(_truck.x + step.x, _truck.y), strict):
			_truck.x += step.x
		if _roomy(Vector2(_truck.x, _truck.y + step.y), strict):
			_truck.y += step.y
		moved = _truck.distance_to(before)
		_moving = moved > 1.0e-5
		_fwd = g
		if absf(g.x - g.y) > 0.05:
			_flip = (g.x - g.y) < 0.0
		if absf(g.x + g.y) > 0.05:
			_face_up = (g.x + g.y) < 0.0
	while remain > 0.0 and not _path.is_empty():
		var d: Vector2 = _path[0] - _truck
		var dist := d.length()
		if dist > 0.001:
			_fwd = d / dist
			# Hướng trên màn hình: (dx − dy) là ngang, (dx + dy) là dọc; thành phần nào gần 0 thì giữ hướng cũ.
			if absf(_fwd.x - _fwd.y) > 0.05:
				_flip = (_fwd.x - _fwd.y) < 0.0
			if absf(_fwd.x + _fwd.y) > 0.05:
				_face_up = (_fwd.x + _fwd.y) < 0.0
		if dist <= remain:
			_truck = _path[0]
			_path.remove_at(0)
			remain -= dist
			moved += dist
		else:
			_truck += _fwd * remain
			moved += remain
			remain = 0.0
	if _moving and randf() < 0.35:
		_dust.append({"g": _truck, "life": 1.0})
	var alive := true
	if moved > 0.0:
		alive = Game.mission_drain(moved)

	# Tới cửa tàu thì tự lấy kiện, tới cửa điểm giao thì tự giao.
	var half := Vector2(0.5, 0.5)
	if (Vector2(_map.door) + half - _truck).length() < 1.1:
		var took := Game.mission_take()
		if took > 0:
			_float("+%d kiện" % took, Color.WHITE)
	_near_site = -1
	for i in _map.sites.size():
		if (Vector2(_map.sites[i].door) + half - _truck).length() < 1.1:
			_near_site = i
			var n := Game.mission_deliver(i)
			if n > 0:
				_float("Đã giao %d kiện" % n, _map.sites[i].color)
	if Game.mission_complete():
		_leave("done")
	elif not alive:
		_leave("battery")


## Xe đứng được ở điểm lưới `p`: cả bốn góc thân xe nằm trong ô đi được (`strict`), hoặc chỉ cần tâm xe.
func _roomy(p: Vector2, strict: bool) -> bool:
	if not strict:
		return _map.is_free(Vector2i(floori(p.x), floori(p.y)))
	for d in [Vector2(-TRUCK_R, -TRUCK_R), Vector2(TRUCK_R, -TRUCK_R), Vector2(-TRUCK_R, TRUCK_R), Vector2(TRUCK_R, TRUCK_R)]:
		var q: Vector2 = p + (d as Vector2)
		if not _map.is_free(Vector2i(floori(q.x), floori(q.y))):
			return false
	return true


## Tự lái: đang chở kiện thì tới điểm giao gần nhất có kiện trên xe; xe trống mà tàu còn kiện thì quay về tàu.
func _auto_drive() -> void:
	var here := _map.nearest_free(_truck)
	var best := -1
	var bd := 1.0e9
	for i in _map.sites.size():
		if Game.mission_count(i, "truck") > 0:
			var d := _map.path_len(here, _map.sites[i].door)
			if d >= 0.0 and d < bd:
				bd = d
				best = i
	if best >= 0:
		drive_to(_map.sites[best].door)
	elif Game.mission_count(-1, "ship") > 0 and here != _map.door:
		drive_to(_map.door)


func _leave(why: String) -> void:
	_why = why
	_path.clear()
	_moving = false
	_confirm = false
	_set_stage("leave")


func _finish() -> void:
	_stage = "idle"
	finished.emit()


func _float(text: String, col: Color) -> void:
	_floats.append({"g": _truck, "text": text, "col": col, "life": 1.0})


# ======================= Phép chiếu & hàm vẽ cơ bản (cùng quy ước với WorldView) =======================

func _iso(gx: float, gy: float, h: float = 0.0) -> Vector2:
	return Vector2((gx - gy) * TW * 0.5, (gx + gy) * TH * 0.5 - h)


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


func _label(center: Vector2, text: String, fs: int = 13) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 20.0
	var rc := Rect2(clampf(center.x - w * 0.5, 4.0, maxf(4.0, size.x - w - 4.0)), center.y - 11.0, w, 22.0)
	draw_style_box(_chip, rc)
	draw_string(_font, Vector2(rc.position.x, rc.position.y + 16.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color.WHITE)


func _big(text: String, y: float, fs: int, col: Color) -> void:
	draw_string_outline(_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 10, UIKit.INK)
	draw_string(_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, col)


# ======================= Vẽ cảnh =======================

func _draw() -> void:
	if _stage == "idle" or _map == null:
		return
	_sc = clampf(minf(size.x / 1100.0, size.y / 620.0), 0.62, 1.35)
	_ox = size.x * 0.5 - _cam.x * _sc
	_oy = size.y * 0.6 - _cam.y * _sc + _camrise * _sc

	_screen_space()
	_draw_sky()
	_xf()
	_draw_ground()
	_draw_ground_marks()

	_items.clear()
	for r in _map.rocks:
		var c: Vector2i = r.cell
		_items.append([float(c.x + c.y) + 1.8, _draw_rock.bind(r)])
	for i in _map.sites.size():
		var c: Vector2i = _map.sites[i].cell
		_items.append([float(c.x + c.y) + 1.9, _draw_site.bind(i)])
	_items.append([float(_map.lander.end.x + _map.lander.end.y), _draw_lander])
	for q in _dust:
		var g: Vector2 = q.g
		_items.append([g.x + g.y - 0.2, _draw_dust.bind(q)])
	if _stage == "drive" or (_stage == "leave" and _st < 1.0):
		_items.append([_truck.x + _truck.y + 0.3, _draw_truck])
	_items.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for it in _items:
		(it[1] as Callable).call()
	_xf()

	_screen_space()
	if _stage == "drive":
		_draw_markers()
	for q in _floats:
		var g: Vector2 = q.g
		var life: float = q.life
		var p := _s(_iso(g.x, g.y, 70.0 + (1.0 - life) * 46.0))
		var col: Color = q.col
		col.a = clampf(life * 2.0, 0.0, 1.0)
		draw_string_outline(_font, p + Vector2(-120.0, 0.0), String(q.text), HORIZONTAL_ALIGNMENT_CENTER, 240.0, 17, 6, Color(0.09, 0.2, 0.29, col.a))
		draw_string(_font, p + Vector2(-120.0, 0.0), String(q.text), HORIZONTAL_ALIGNMENT_CENTER, 240.0, 17, col)
	_draw_hud()
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_sky() -> void:
	var sky := Color.html(String(_planet.sky))
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([sky.darkened(0.35), sky.darkened(0.35), sky.lightened(0.12), sky.lightened(0.12)]))
	for st in _stars:
		draw_circle(Vector2(st.x * size.x, st.y * size.y), st.r, Color(0.92, 0.95, 1.0, 0.55 + 0.35 * sin(_t * 1.4 + st.ph)))
	if _dock:
		# Trạm quỹ đạo: Trái Đất cong ở dưới chân.
		var r := maxf(size.x, size.y) * 1.25
		var c := Vector2(size.x * 0.5, size.y + r * 0.78)
		draw_circle(c, r + 10.0, Color(0.45, 0.72, 1.0, 0.25))
		draw_circle(c, r, Color.html("#2c6fbe"))
		draw_circle(c + Vector2(-r * 0.2, r * 0.06), r * 0.86, Color.html("#3b82cf"))


func _hash(x: int, y: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663)) % 16


func _draw_ground() -> void:
	var surf: Dictionary = _planet.surface
	var cols: Array = surf.ground
	var ca := Color.html(String(cols[0]))
	var cb := Color.html(String(cols[1]))
	var w := _map.size.x
	var h := _map.size.y
	var pad := 0 if _dock else MARGIN
	if _dock:
		# Sàn trạm có bề dày: hai mặt bên phía trước.
		var edge := ca.darkened(0.45)
		draw_colored_polygon(PackedVector2Array([_iso(0.0, float(h)), _iso(float(w), float(h)), _iso(float(w), float(h), -34.0), _iso(0.0, float(h), -34.0)]), edge)
		draw_colored_polygon(PackedVector2Array([_iso(float(w), 0.0), _iso(float(w), float(h)), _iso(float(w), float(h), -34.0), _iso(float(w), 0.0, -34.0)]), edge.darkened(0.2))
	var e := 0.02
	for x in range(-pad, w + pad):
		for y in range(-pad, h + pad):
			var sp := _s(_iso(float(x) + 0.5, float(y) + 0.5))
			if sp.x < -80.0 or sp.x > size.x + 80.0 or sp.y < -50.0 or sp.y > size.y + 50.0:
				continue
			var col := ca if (x + y) % 2 == 0 else cb
			var k := _hash(x, y)
			if k < 3:
				col = col.lightened(0.05)
			elif k > 12:
				col = col.darkened(0.05)
			if x < 0 or y < 0 or x >= w or y >= h:
				col = col.darkened(0.13)
			draw_colored_polygon(PackedVector2Array([_iso(float(x) - e, float(y) - e), _iso(float(x + 1) + e, float(y) - e), _iso(float(x + 1) + e, float(y + 1) + e), _iso(float(x) - e, float(y + 1) + e)]), col)
	if _dock:
		var line := Color(0.1, 0.16, 0.22, 0.22)
		for i in range(0, w + 1):
			draw_line(_iso(float(i), 0.0), _iso(float(i), float(h)), line, 1.5)
		for j in range(0, h + 1):
			draw_line(_iso(0.0, float(j)), _iso(float(w), float(j)), line, 1.5)
	for q in _map.craters:
		var g: Vector2 = q.g
		var r: float = q.r
		var c := _iso(g.x, g.y)
		_ell(c, r * 50.0, r * 25.0, cb.darkened(0.2))
		_ell(c + Vector2(0.0, r * 4.0), r * 42.0, r * 19.0, cb.darkened(0.3))
		_ring(c, r * 50.0, r * 25.0, ca.lightened(0.12), 2.0)


## Dấu trên mặt đất: vòng ở cửa tàu và cửa các điểm giao, điểm xe đang tới.
func _draw_ground_marks() -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	var pc := _pad_centre()
	if _stage == "intro" or _stage == "land":
		var c := _iso(pc.x, pc.y, 5.0)
		for k in 2:
			var ph := fposmod(_t * 0.8 + float(k) * 0.5, 1.0)
			_ring(c, 40.0 + ph * 50.0, 20.0 + ph * 25.0, Color(1.0, 0.85, 0.3, 0.8 * (1.0 - ph)), 3.0)
		return
	if _stage != "drive":
		return
	var d := _map.door
	var dc := _iso(float(d.x) + 0.5, float(d.y) + 0.5)
	_ell(dc, 34.0, 17.0, Color(1, 1, 1, 0.12))
	_ring(dc, 34.0, 17.0, Color(1, 1, 1, 0.45 + 0.2 * pulse), 3.0)
	for i in _map.sites.size():
		var sd: Vector2i = _map.sites[i].door
		var col: Color = _map.sites[i].color
		var c := _iso(float(sd.x) + 0.5, float(sd.y) + 0.5)
		var waiting := Game.mission_count(i, "truck") > 0
		_ell(c, 34.0, 17.0, Color(col.r, col.g, col.b, 0.3 if waiting else 0.14))
		_ring(c, 34.0, 17.0, Color(col.r, col.g, col.b, 0.95 if waiting else 0.5), 3.0)
		if waiting:
			var ph := fposmod(_t * 0.9, 1.0)
			_ring(c, 34.0 + ph * 30.0, 17.0 + ph * 15.0, Color(col.r, col.g, col.b, 0.8 * (1.0 - ph)), 3.0)
	if not _path.is_empty():
		var e: Vector2 = _path[_path.size() - 1]
		_ring(_iso(e.x, e.y), 16.0 + 4.0 * pulse, 8.0 + 2.0 * pulse, Color(1, 1, 1, 0.8), 2.5)


func _draw_rock(r: Dictionary) -> void:
	var c: Vector2i = r.cell
	var h: float = r.h
	var col := Color.html(String(_planet.surface.rock))
	var gx := float(c.x)
	var gy := float(c.y)
	if _dock:
		# Thùng thiết bị buộc trên sàn trạm: ảnh kiện lớn của bộ hình, to nhỏ theo `h`.
		var tex := Art.tex("crates/freight_container")
		var ts := tex.get_size()
		var k := 0.25 + h * 0.004
		var p := _iso(gx + 0.5, gy + 0.5)
		_ell(p + Vector2(0, 3), ts.x * k * 0.46, ts.x * k * 0.2, Color(0, 0, 0, 0.2))
		draw_texture_rect(tex, Rect2(p - Vector2(ts.x * 0.5, ts.y * 0.78) * k, ts * k), false)
	else:
		_ell(_iso(gx + 0.5, gy + 0.56), 34.0, 15.0, Color(0, 0, 0, 0.16))
		_box_flat(gx + 0.14, gy + 0.2, 0.72, 0.6, h * 0.6, col.lightened(0.14), col, col.darkened(0.2))
		_box_flat(gx + 0.3, gy + 0.3, 0.42, 0.4, h * 0.5, col.lightened(0.22), col.lightened(0.05), col.darkened(0.14), h * 0.6)


## Điểm giao: một công trình nhỏ của bộ hình trên tấm nền thép (Art.site). Màu nhận diện của điểm nằm ở vạch trước cửa
## và ở đèn hiệu trên cột (nhấp nháy khi còn chờ kiện).
func _draw_site(i: int) -> void:
	var st: Dictionary = _map.sites[i]
	var cell: Vector2i = st.cell
	var col: Color = st.color
	var gx := float(cell.x)
	var gy := float(cell.y)
	var c := _iso(gx + 0.5, gy + 0.5)
	var key := Art.site_key(String(st.get("art", "")), i)
	var tex := Art.site_tex(key)
	var sk := Art.site_scale(key, SITE_W)
	draw_texture_rect(tex, Rect2(c - Art.site_anchor(key) * sk, tex.get_size() * sk), false)
	# Vạch màu dọc mép nền hướng ra ô cửa.
	var door: Vector2i = st.door
	if door.x > cell.x:
		draw_colored_polygon(PackedVector2Array([_iso(gx + 1.1, gy + 0.14), _iso(gx + 1.1, gy + 0.86), _iso(gx + 1.24, gy + 0.86), _iso(gx + 1.24, gy + 0.14)]), col)
	else:
		draw_colored_polygon(PackedVector2Array([_iso(gx + 0.14, gy + 1.1), _iso(gx + 0.86, gy + 1.1), _iso(gx + 0.86, gy + 1.24), _iso(gx + 0.14, gy + 1.24)]), col)
	# Cột đèn hiệu ở góc phải của tấm nền (góc ít bị công trình che nhất).
	var mast := _iso(gx + 1.0, gy + 0.0)
	draw_line(mast, mast + Vector2(0.0, -30.0), Color.html("#59636e"), 2.5)
	var waiting := _stage == "drive" and Game.mission_count(i, "ship") + Game.mission_count(i, "truck") > 0
	var glow := 0.6 + 0.4 * sin(_t * 5.0 + float(i)) if waiting else 0.45
	draw_circle(mast + Vector2(0.0, -32.0), 7.0, Color(col.r, col.g, col.b, glow * 0.4))
	draw_circle(mast + Vector2(0.0, -32.0), 4.5, Color(col.r, col.g, col.b, glow))


func _draw_dust(q: Dictionary) -> void:
	var g: Vector2 = q.g
	var life: float = q.life
	var col := Color.html(String(_planet.surface.ground[0])).lightened(0.25)
	draw_circle(_iso(g.x, g.y, 4.0 + (1.0 - life) * 10.0), 5.0 + (1.0 - life) * 9.0, Color(col.r, col.g, col.b, 0.45 * life))


## Bãi đáp và thân tàu. Tàu lơ lửng theo độ cao lúc hạ cánh, đứng yên lúc giao hàng, bay lên lúc rời đi.
func _draw_lander() -> void:
	var l := _map.lander
	var pc := _pad_centre()
	var plate := Color.html("#4f5a66")
	_box_flat(float(l.position.x) + 0.06, float(l.position.y) + 0.06, float(l.size.x) - 0.12, float(l.size.y) - 0.12, 5.0, plate.lightened(0.12), plate, plate.darkened(0.2))
	var c := _iso(pc.x, pc.y, 5.0)
	_ring(c, 66.0, 33.0, Color.html("#ffd84a"), 3.0)
	_ring(c, 30.0, 15.0, Color(1, 1, 1, 0.6), 2.0)
	if _stage == "crash":
		for q in _boom:
			var px: float = c.x + q.vx * _st * 90.0
			var py: float = c.y - 40.0 + q.vy * _st * 90.0 + 130.0 * _st * _st
			var col: Color = q.c
			col.a = clampf(1.0 - _st / 1.9, 0.0, 1.0)
			draw_circle(Vector2(px, py), q.r * (1.0 + _st), col)
		if _st < 0.25:
			draw_circle(c + Vector2(0, -40.0), 70.0 + _st * 280.0, Color(1.0, 0.95, 0.8, 0.9 - _st * 3.4))
		return
	var up := 0.0
	var flame := 0.0
	if _stage == "intro" or _stage == "land":
		up = _alt * DROP_H
		flame = 0.8 if _burning else 0.0
	elif _stage == "leave" and _st > 1.0:
		var k := _st - 1.0
		up = 520.0 * k * k
		flame = 1.0
	var near := clampf(1.0 - up / 260.0, 0.0, 1.0)
	_ell(c + Vector2(0, 2), 44.0 * (0.4 + 0.6 * near), 20.0 * (0.4 + 0.6 * near), Color(0, 0, 0, 0.3 * near))
	# Vòng bụi lúc chạm đất và lúc cất cánh. Ảnh bụi màu đất đỏ nên chỉ dùng ở nơi có đất màu ấm; sàn trạm quỹ đạo không có bụi.
	if DUSTY.has(String(_planet.id)):
		if _stage == "touch":
			Art.draw_ring_dust(self, "landing_dust", _st, c, 250.0)
		elif _stage == "leave" and _st > 1.0:
			Art.draw_ring_dust(self, "liftoff_dust", _st - 1.0, c, 250.0)
	# Thân tàu là ảnh của tàu đang dùng, đặt chân tàu vào giữa bãi đáp; tàu to thì lửa hãm to theo.
	var id := String(Game.s.ship)
	var tex := Art.ship(id)
	var ts := tex.get_size()
	_xf(c + Vector2(0.0, -up), 0.0, Vector2(Art.SCALE, Art.SCALE))
	if flame > 0.0:
		# Lõi lửa ấm vẽ bằng mã, ngoài cùng là luồng phụt của bộ hình.
		var fl := ts.y * (0.2 + randf() * 0.1) * flame
		var fw := ts.x * 0.14
		draw_colored_polygon(PackedVector2Array([Vector2(-fw, -14), Vector2(fw, -14), Vector2(0, fl)]), Color.html("#ffb45a"))
		Art.draw_plume(self, _t, ts.y * 0.7 * flame, ts.x * 0.55)
	draw_texture_rect(tex, Rect2(-Art.ship_foot(id), ts), false)
	_xf()


# ---------- xe robot ----------

## Xe robot giao hàng: ảnh xe tự hành của bộ hình (sáu bánh, thùng hở phía sau, không có buồng lái cho người).
## Bốn hướng lấy từ hai ảnh (nhìn từ đầu xe, nhìn từ đuôi xe) và phép lật ngang.
func _draw_truck() -> void:
	var c := _iso(_truck.x, _truck.y)
	_ell(c + Vector2(0, 3), 36.0, 16.0, Color(0, 0, 0, 0.26))
	var k := Art.SCALE * TRUCK_K
	var bob := sin(_t * 20.0) * 0.8 if _moving else 0.0
	_xf(c + Vector2(0, bob), 0.0, Vector2(-k if _flip else k, k))
	Art.draw_rover(self, _face_up, _moving, _t)
	_xf()
	# Kiện đang chở: ảnh kiện nhuộm màu của điểm giao nó phải tới, xếp trên thùng xe (thùng nằm ở nửa sau của xe).
	var carried: Array = Game.mission.truck if Game.in_mission() else []
	var bed := Vector2(-14.0, -33.0) if not _face_up else Vector2(-11.0, -25.0)
	if _flip:
		bed.x = -bed.x
	var crate := Art.tex("crates/standard_crate")
	for i in carried.size():
		var col: Color = _map.sites[int(Game.mission.site_of[carried[i]])].color
		var q := c + bed + Vector2((float(i % 3) - 1.0) * 12.0, -float(i / 3) * 12.0 + bob - float(i % 3) * 1.5)
		draw_texture_rect(crate, Rect2(q - Vector2(13.0, 16.0), Vector2(26.0, 26.0)), false, col.lightened(0.3))


# ======================= Dấu nổi và bảng điều khiển (toạ độ màn hình) =======================

func _bubble(p: Vector2, r: float, col: Color) -> void:
	draw_circle(p + Vector2(0, 3), r, Color(0, 0, 0, 0.22))
	draw_circle(p, r, col)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-6, r - 3), p + Vector2(6, r - 3), p + Vector2(0, r + 7)]), col)


## Mũi tên ở mép màn hình chỉ về một điểm đang nằm ngoài khung nhìn.
func _edge_arrow(sp: Vector2, col: Color, text: String) -> void:
	var inside := Rect2(Vector2(30, 110), (size - Vector2(60, 220)).max(Vector2.ONE))
	if inside.has_point(sp):
		return
	var q := Vector2(clampf(sp.x, inside.position.x, inside.end.x), clampf(sp.y, inside.position.y, inside.end.y))
	var dir := (sp - q).normalized()
	draw_circle(q, 18.0, UIKit.GLASS_HI)
	draw_colored_polygon(PackedVector2Array([q + dir * 28.0, q + dir * 17.0 + dir.orthogonal() * 8.0, q + dir * 17.0 - dir.orthogonal() * 8.0]), col)
	draw_circle(q, 11.0, col)
	draw_string(_font, q + Vector2(-12.0, 5.0), text, HORIZONTAL_ALIGNMENT_CENTER, 24.0, 13, UIKit.INK)


func _draw_markers() -> void:
	var on_truck := Game.mission_count(-1, "truck")
	var on_ship := Game.mission_count(-1, "ship")
	for i in _map.sites.size():
		var st: Dictionary = _map.sites[i]
		var cell: Vector2i = st.cell
		var col: Color = st.color
		var left := Game.mission_count(i, "ship") + Game.mission_count(i, "truck")
		var carrying := Game.mission_count(i, "truck") > 0
		var bob := sin(_t * 2.6 + float(i)) * 3.0
		var world := _iso(float(cell.x) + 0.5, float(cell.y) + 0.5, 96.0)
		var p := _s(world) + Vector2(0, bob)
		var r := 18.0 if carrying else 14.0
		if left > 0:
			_bubble(p, r, col)
			draw_string(_font, p + Vector2(-14.0, 6.0), str(left), HORIZONTAL_ALIGNMENT_CENTER, 28.0, 16, UIKit.INK)
			if carrying:
				_edge_arrow(_s(world), col, str(left))
		else:
			_bubble(p, 13.0, UIKit.GOOD)
			Icons.draw(self, "check", p, 15.0, Color.WHITE)
		if i == _near_site or carrying:
			_label(p + Vector2(0, -r - 16.0), String(st.name))
	var pc := _pad_centre()
	if on_ship > 0:
		var world := _iso(pc.x, pc.y, 60.0) + Vector2(64.0, 0.0)
		var p := _s(world) + Vector2(0, sin(_t * 2.6) * 3.0)
		var want := on_truck == 0
		_bubble(p, 18.0 if want else 14.0, UIKit.IGNITE if want else Color.WHITE)
		Icons.draw(self, "box", p + Vector2(0, -1), 17.0, Color.WHITE if want else UIKit.INK)
		var bp := p + Vector2(15.0, -15.0)
		draw_circle(bp, 10.0, Color.WHITE)
		draw_circle(bp, 8.5, UIKit.BAD)
		draw_string(_font, bp + Vector2(-10.0, 4.5), str(on_ship), HORIZONTAL_ALIGNMENT_CENTER, 20.0, 12, Color.WHITE)
		if want:
			_label(p + Vector2(0, -36.0), "Lấy kiện ở tàu")
			_edge_arrow(_s(world), UIKit.IGNITE, str(on_ship))
	var rp := _s(_iso(_truck.x, _truck.y, 62.0)) + Vector2(0, sin(_t * 4.0) * 2.0)
	if on_truck == 0:
		draw_colored_polygon(PackedVector2Array([rp + Vector2(-7, -8), rp + Vector2(7, -8), rp + Vector2(0, 2)]), Color(1, 1, 1, 0.9))


func _bar(rc: Rect2, value: float, col: Color) -> void:
	draw_style_box(_track, rc)
	if value > 0.01:
		draw_style_box(UIKit.flat(col, Color(0, 0, 0, 0), 0, int(rc.size.y * 0.5)), Rect2(rc.position, Vector2(maxf(rc.size.y, rc.size.x * clampf(value, 0.0, 1.0)), rc.size.y)))


func _pill_button(rc: Rect2, text: String, col: Color, fs: int = 14) -> void:
	draw_style_box(UIKit.flat(Color(0, 0, 0, 0.25), Color(0, 0, 0, 0), 0, int(rc.size.y * 0.5)), Rect2(rc.position + Vector2(0, 3), rc.size))
	draw_style_box(UIKit.flat(col, Color(1, 1, 1, 0.5), 2, int(rc.size.y * 0.5)), rc)
	draw_string(_font, Vector2(rc.position.x, rc.position.y + rc.size.y * 0.5 + float(fs) * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, rc.size.x, fs, Color.WHITE)


func _draw_hud() -> void:
	var landing := _stage == "intro" or _stage == "land"
	var bw := minf(440.0, size.x - 40.0)
	var bx := (size.x - bw) * 0.5
	draw_style_box(_glass, Rect2(bx, 14.0, bw, 84.0))
	draw_string(_font, Vector2(bx + 18.0, 38.0), String(_planet.name).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, bw - 150.0, 15, Color.WHITE)
	_btn_auto = Rect2()
	_btn_end = Rect2()
	if landing:
		# Độ cao và nhiên liệu hãm.
		draw_string(_font, Vector2(bx, 38.0), "Độ cao %d%%" % roundi(_alt * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, bw - 18.0, 15, Color.html("#8fe3ff"))
		_bar(Rect2(bx + 18.0, 48.0, bw - 36.0, 12.0), 1.0 - _alt, Color.html("#5ad1ff"))
		Icons.draw(self, "flame", Vector2(bx + 27.0, 79.0), 18.0)
		var fr := _fuel / maxf(0.01, float(_lp.fuel))
		_bar(Rect2(bx + 44.0, 74.0, bw - 62.0, 10.0), fr, UIKit.BAD.lerp(UIKit.IGNITE, clampf(fr * 2.0, 0.0, 1.0)))
		_draw_speed_gauge()
	else:
		var total := Game.on_ship().size()
		var done := Game.mission_count(-1, "done") if Game.in_mission() else 0
		draw_string(_font, Vector2(bx, 38.0), "Đã giao %d/%d" % [done, total], HORIZONTAL_ALIGNMENT_RIGHT, bw - 18.0, 15, Color.html("#8fe3ff"))
		_bar(Rect2(bx + 18.0, 48.0, bw - 36.0, 12.0), float(done) / float(maxi(1, total)), UIKit.GOOD)
		var b := 0.0
		if Game.in_mission():
			b = float(Game.mission.battery) / maxf(1.0, float(Game.mission.battery_max))
		draw_string(_font, Vector2(bx + 18.0, 88.0), "Pin", HORIZONTAL_ALIGNMENT_LEFT, 40.0, 13, Color.WHITE)
		_bar(Rect2(bx + 52.0, 76.0, bw - 122.0, 12.0), b, UIKit.BAD.lerp(UIKit.GOOD, clampf(b * 2.5 - 0.3, 0.0, 1.0)))
		draw_string(_font, Vector2(bx, 88.0), "%d%%" % roundi(b * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, bw - 18.0, 13, Color.WHITE)

	var big := int(clampf(size.y * 0.11, 34.0, 70.0))
	var mid := size.y * 0.36
	match _stage:
		"intro":
			_big("GHÉP NỐI" if _dock else "HẠ CÁNH", mid, big, Color.WHITE)
		"land":
			var hc := Vector2(size.x * 0.5, size.y - 86.0)
			draw_circle(hc + Vector2(0, 5), 40.0, UIKit.IGNITE_DARK if _burning else Color(0, 0, 0, 0.25))
			draw_circle(hc + Vector2(0, 3.0 if _burning else 0.0), 40.0, UIKit.IGNITE if _burning else UIKit.GLASS_HI)
			Icons.draw(self, "flame", hc + Vector2(0, 3.0 if _burning else 0.0), 40.0)
			if _auto:
				_label(Vector2(size.x * 0.5, size.y - 26.0), "Tàu đang tự hạ cánh", 12)
			else:
				_label(Vector2(size.x * 0.5, size.y - 26.0), "GIỮ để hãm · chạm đất khi tốc độ rơi nằm trong vùng xanh", 12)
				var pct := roundi(Game.auto_land_chance(String(_planet.id)) * 100.0)
				_btn_auto = Rect2(14.0, size.y - 118.0, 150.0, 40.0)
				_pill_button(_btn_auto, "Tự hạ cánh · %d%%" % pct, UIKit.GLASS_HI, 13)
			if not _auto and _fuel <= 0.0:
				_big("HẾT NHIÊN LIỆU HÃM", mid, int(big * 0.5), Color.html("#ff8a75"))
			elif not _auto and _v > _brake_line(float(_lp.v_soft)) and fmod(_t, 0.4) < 0.25:
				_big("HÃM!", mid, int(big * 0.8), Color.html("#ffd84a"))
		"touch":
			match String(Game.mission.get("landing", "")):
				"soft":
					_big("HẠ CÁNH ÊM!", mid, int(big * 0.8), Color.html("#8ff0a0"))
					_label(Vector2(size.x * 0.5, mid + 26.0), "Thưởng %d%% tiền công" % roundi(GameData.SOFT_BONUS * 100.0))
				"auto":
					_big("TÀU ĐÃ ĐÁP", mid, int(big * 0.8), Color.WHITE)
				_:
					_big("CHẠM MẠNH", mid, int(big * 0.8), Color.html("#ffd84a"))
					_label(Vector2(size.x * 0.5, mid + 26.0), "Xe robot chỉ còn %d%% pin" % roundi(GameData.HARD_BATTERY * 100.0))
		"crash":
			_big("VỠ TÀU", mid, int(big * 0.8), Color.html("#ff8a75"))
		"drive":
			var left := Game.on_ship().size() - Game.mission_count(-1, "done")
			var text := ("Bấm lần nữa: %d kiện về Kho" % left) if _confirm else "Về trạm"
			var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 36.0
			_btn_end = Rect2(size.x - w - 14.0, size.y - 58.0, w, 42.0)
			_pill_button(_btn_end, text, UIKit.BAD if _confirm else UIKit.GLASS_HI)
			if _st < 6.0:
				_label(Vector2(size.x * 0.5, size.y - 26.0), "Chạm vào tàu để lấy kiện · chạm vào điểm giao cùng màu để giao", 12)
		"leave":
			match _why:
				"done":
					_big("GIAO XONG!", mid, int(big * 0.8), Color.html("#8ff0a0"))
				"battery":
					_big("XE HẾT PIN", mid, int(big * 0.8), Color.html("#ff8a75"))
					_label(Vector2(size.x * 0.5, mid + 26.0), "Tàu thu xe, kiện chưa giao về Kho")
				_:
					_big("VỀ TRẠM", mid, int(big * 0.8), Color.WHITE)


## Thước tốc độ rơi dọc bên phải: xanh = chạm đất êm, vàng = chạm mạnh, đỏ = vỡ tàu.
## Vạch trắng ngang là "vạch hãm": tốc độ lớn nhất ở độ cao này mà hãm hết cỡ vẫn kịp đáp êm.
func _draw_speed_gauge() -> void:
	var gh := clampf(size.y * 0.5, 190.0, 380.0)
	var gw := 44.0
	var gx := minf(size.x - 30.0 - gw, size.x * 0.5 + 330.0)
	var gy := (size.y - gh) * 0.5 + 20.0
	var v_soft: float = _lp.v_soft
	var v_crash: float = _lp.v_crash
	var v_max := maxf(v_crash * 1.5, 0.6)
	draw_style_box(_glass, Rect2(gx - 10.0, gy - 10.0, gw + 20.0, gh + 20.0))
	var y_soft := gy + gh * (1.0 - v_soft / v_max)
	var y_crash := gy + gh * (1.0 - v_crash / v_max)
	draw_style_box(UIKit.flat(Color(UIKit.BAD.r, UIKit.BAD.g, UIKit.BAD.b, 0.75), Color(0, 0, 0, 0), 0, 12), Rect2(gx, gy, gw, gh))
	draw_rect(Rect2(gx, y_crash, gw, y_soft - y_crash), Color.html("#f2b632"))
	draw_style_box(UIKit.flat(UIKit.GOOD, Color(1, 1, 1, 0.75), 2, 10), Rect2(gx, y_soft, gw, gy + gh - y_soft))
	var yb := gy + gh * (1.0 - clampf(_brake_line(v_soft) / v_max, 0.0, 1.0))
	draw_line(Vector2(gx - 6.0, yb), Vector2(gx + gw + 6.0, yb), Color.WHITE, 3.0)
	var my := gy + gh * (1.0 - clampf(_v / v_max, 0.0, 1.0))
	var mc := Vector2(gx + gw * 0.5, my)
	var safe := _v <= _brake_line(v_soft)
	draw_circle(mc + Vector2(0, 2), 17.0, Color(0, 0, 0, 0.3))
	draw_circle(mc, 17.0, Color.WHITE if safe else Color.html("#ffd0c4"))
	Icons.draw(self, "rocket", mc, 22.0, UIKit.INK if safe else UIKit.BAD)
	draw_string(_font, Vector2(gx - 30.0, gy - 18.0), "Tốc độ rơi", HORIZONTAL_ALIGNMENT_CENTER, gw + 60.0, 12, Color.WHITE)
