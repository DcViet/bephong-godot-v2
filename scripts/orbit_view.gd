class_name OrbitView
extends Control
## Cảnh trên quỹ đạo (docs/specs/ngay-phong.md mục 11, NP-R24…R29): sau khi lên tới quỹ đạo, tàu vẫn hiện đang bay quanh Trái Đất,
## bản đồ tuyến (RouteMap) chỉ nằm ở một góc màn hình. Hai kiểu:
##   cruise  tuyến tới Mặt Trăng và các hành tinh: tàu rời quỹ đạo, Trái Đất lùi xa, điểm đến lớn dần; hết thì phát `arrived` (main.gd sang pha hạ cánh).
##   dock    Trạm quỹ đạo (ISS): tàu không đáp. Tàu bay sau trạm trên cùng quỹ đạo, người chơi thả từng kiện ra không trung;
##           kiện trôi dọc quỹ đạo tới cổng ghép nối phía đuôi trạm. Trúng cổng thì cánh tay robot bắt lấy (Game.mission_orbit_deliver),
##           trượt thì kiện trôi qua và tàu thu về (đơn theo tàu về Kho). Hết kiện thì phát `finished`.
## Không đổi trạng thái trò chơi ngoài lời gọi mission_orbit_deliver.

signal arrived
signal finished

const CRUISE_SECS := 5.0       # NP-R25: số giây của chặng bay tới điểm đến
const APPROACH_SECS := 3.0     # NP-R26: số giây tàu tiến lại gần trạm trước khi được thả hàng
const CRATE_SECS := 1.5        # NP-R27: số giây một kiện trôi từ tàu tới trạm
const BOB_RATE := 1.5          # NP-R27: trạm dao động lên xuống so với tàu (rad/giây)
## Chuyển Hohmann từ quỹ đạo chờ 200 km lên quỹ đạo trạm 400 km (NP-R31…R33). Số thật lấy từ OrbitMath.to_iss(); ở đây chỉ là nhịp chơi.
const LEAD_START := 10.0       # độ: lúc vào cảnh, trạm đi trước tàu bấy nhiêu
const LEAD_RATE := 1.5         # độ/giây: tàu ở quỹ đạo thấp hơn nên đuổi dần (ngoài đời 0,17° mỗi phút; ở đây tua nhanh)
const LEAD_MISS := -2.0        # độ: tàu vượt qua trạm tới mức này mà chưa đốt thì lỡ cửa sổ, phải chờ một vòng đuổi nữa
const LEAD_OK := 0.7           # độ: đốt lần một lệch trong khoảng này là chính xác
const TRANSFER_SECS := 4.0     # số giây chơi của nửa elip chuyển (ngoài đời khoảng 46 phút)
const APO_OK := 0.07           # đốt lần hai trong khoảng ± này của nửa elip quanh viễn điểm là chính xác
const APO_FROM := 0.8          # trước mốc này của nửa elip thì chưa đốt lần hai được
const APO_LATE := 1.15         # quá mốc này mà chưa đốt thì máy tự đốt (muộn)
const MAP_ANGLE := 5.0         # bản đồ góc phóng đại góc pha bấy nhiêu lần cho dễ thấy
const HIT_SHARE := 0.42        # NP-R27: kiện trúng cổng nếu lệch không quá tỉ lệ này của biên độ dao động

var auto_pilot: bool = false   # tự canh lúc thả (kiểm thử, F8 ở bản debug)
var time_scale: float = 1.0
var hired: bool = false        # lần phóng này có thuê lái tự động (NP-R23): máy tự canh hai lần đốt Hohmann

var _mode := ""
var _dest := "leo"
var _t := 0.0                  # giây kể từ lúc bắt đầu cảnh
var _clock := 0.0              # đồng hồ vẽ (không tua nhanh)
var _queue: Array = []         # id các đơn còn trên tàu, chờ thả
var _crate := {}               # kiện đang trôi: {id, t, type}; rỗng nếu không có
var _lost: Array = []          # kiện đã trượt, đang trôi ra xa: {t, y, type}
var _got := 0
var _missed := 0
var _end_t := -1.0
var _flash := ""               # dòng chữ nổi vừa hiện ("Trạm đã nhận", "Trượt")
var _flash_t := 0.0
var _pre := ""                 # chặng trước khi tiếp cận trạm: "phase" (chờ góc pha), "transfer" (đang trên nửa elip), "" (đã lên quỹ đạo trạm)
var _lead := 0.0               # độ: trạm đang đi trước tàu bao nhiêu
var _u := 0.0                  # 0…1: đã đi bao nhiêu của nửa elip chuyển
var _err1 := 0.0               # độ: góc pha lệch lúc đốt lần một
var _err2 := 0.0               # phần của nửa elip: đốt lần hai lệch khỏi viễn điểm
var _burn_t := 0.0             # giây còn lại của luồng lửa đang phụt
var _map_a := 2.2              # góc của tàu trên bản đồ góc (rad)
var _map_a0 := 0.0             # góc của tàu lúc đốt lần một
var _hoh: Dictionary = {}      # số thật của chuyến chuyển Hohmann (OrbitMath.to_iss)
var _route: RouteMap
var _font: Font
var _glass: StyleBoxFlat
var _stars: Array = []


func _ready() -> void:
	_font = UIKit.bold()
	_glass = UIKit.flat(UIKit.GLASS, Color(0, 0, 0, 0), 0, 18)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rs := RandomNumberGenerator.new()
	rs.seed = 7
	for i in 90:
		_stars.append({"x": rs.randf(), "y": rs.randf(), "r": rs.randf() * 1.6 + 0.8, "ph": rs.randf() * 6.0})
	_route = RouteMap.new()
	_route.loop = false
	_route.position = Vector2(12, 12)
	_route.size = Vector2(196, 176)
	add_child(_route)


## Cảnh chung với lúc tên lửa còn bay (WorldView._draw_space): cùng Mặt Trời, Mặt Trăng, sao và đường cong Trái Đất ở cùng chỗ,
## để lúc tới quỹ đạo khung hình không nhảy. Hàm static để WorldView dùng chung.
## Tỉ lệ chiều cao tầng 2 (phần trên) trên ảnh tên lửa: tầng 1 là phần dưới (NP-R37).
const STAGE_SPLIT := 0.5


static func sun_at(sz: Vector2) -> Vector2:
	return Vector2(sz.x * 0.14, 84.0) if sz.x >= 700.0 else Vector2(40.0, 160.0)


static func sun_scale(sz: Vector2) -> float:
	return 1.0 if sz.x >= 700.0 else 0.55


## [tâm, bán kính] của Mặt Trăng: to hơn khi tàu đi Mặt Trăng.
static func moon_at(sz: Vector2, big: bool) -> Array:
	var r := 34.0 if big else 20.0
	return [Vector2(sz.x * 0.8, 156.0 + r), r]


## Chiều dài thân tàu trên màn hình (px): màn hẹp thì tàu nhỏ lại cho khỏi tràn mép.
static func ship_len(sz: Vector2) -> float:
	return clampf(minf(sz.y * 0.24, sz.x * 0.3), 96.0, 190.0)


## Tâm tàu trên màn hình khi ở cảnh quỹ đạo.
static func ship_screen(sz: Vector2) -> Vector2:
	return Vector2(maxf(sz.x * 0.22, ship_len(sz) * 0.5 + 10.0), sz.y * 0.46)


## Đồng hồ của cảnh này bắt đầu từ đồng hồ của cảnh phóng (sync_clock), để sao, mây và sóng sáng không nhảy lúc chuyển cảnh.
var _clock0 := 0.0


func sync_clock(t: float) -> void:
	_clock = t
	_clock0 = t


func mode() -> String:
	return _mode


func _start(kind: String, dest: String) -> void:
	_mode = kind
	_dest = dest
	_t = 0.0
	_queue.clear()
	_crate = {}
	_lost.clear()
	_got = 0
	_missed = 0
	_end_t = -1.0
	_flash = ""
	_route.dest = dest
	_route.t = 0.0
	_route.speed = 0.0
	_route.visible = true
	_pre = ""
	visible = true
	queue_redraw()


## Chặng bay tới Mặt Trăng hoặc một hành tinh.
func begin_cruise(dest: String) -> void:
	_start("cruise", dest)


## Giao hàng cho trạm trên quỹ đạo: các đơn đang trên tàu lần lượt được thả.
func begin_dock(dest: String) -> void:
	_start("dock", dest)
	for o in Game.on_ship():
		_queue.append(int(o.id))
	# Trạm quỹ đạo: bản đồ góc là bản đồ chuyển Hohmann vẽ riêng (quỹ đạo chờ, quỹ đạo trạm, góc pha), không dùng bản đồ tuyến chung.
	_route.visible = false
	_hoh = OrbitMath.to_iss()
	_pre = "phase"
	_lead = LEAD_START
	_u = 0.0
	_err1 = 0.0
	_err2 = 0.0
	_burn_t = 0.0
	_map_a = 2.2


func _process(delta: float) -> void:
	if not visible or _mode == "":
		return
	_clock += delta
	var dt := delta * time_scale
	_t += dt
	_flash_t -= dt
	if _mode == "cruise":
		_route.t = clampf(_t / CRUISE_SECS, 0.0, 1.0)
		if _t >= CRUISE_SECS:
			_mode = ""
			arrived.emit()
	else:
		_burn_t = maxf(0.0, _burn_t - dt)
		if _pre != "":
			_t = 0.0          # đồng hồ tiếp cận trạm chỉ chạy sau khi đã lên quỹ đạo của trạm
			_step_hohmann(dt)
		else:
			_step_dock(dt)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if _mode == "cruise" and _t > 0.5:
		_t = CRUISE_SECS          # chạm để bỏ qua chặng bay
	elif _mode == "dock":
		if _pre != "":
			burn()
		else:
			release()


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_SPACE and visible and _mode == "dock":
		if _pre != "":
			burn()
		else:
			release()


## Góc pha cần có lúc đốt lần một (độ): trạm phải đi trước tàu đúng bấy nhiêu thì nửa vòng sau hai bên gặp nhau.
func need_lead() -> float:
	return rad_to_deg(float(_hoh.get("phase", 0.0)))


## Đốt động cơ: lần một ở quỹ đạo chờ (vào nửa elip chuyển), lần hai ở viễn điểm (làm tròn quỹ đạo ở độ cao của trạm).
## Trả về false nếu lúc này chưa đốt được.
func burn() -> bool:
	if _mode != "dock":
		return false
	if _pre == "phase":
		_err1 = _lead - need_lead()
		_pre = "transfer"
		_u = 0.0
		_map_a0 = _map_a
		_burn_t = 0.7
		_say("Đốt lần 1: +%d m/s" % roundi(float(_hoh.dv1) * 1000.0))
		Sfx.play("tap")
		return true
	if _pre == "transfer" and _u >= APO_FROM:
		_err2 = _u - 1.0
		_pre = ""
		_t = 0.0
		_burn_t = 0.7
		# Sai số góc pha và sai số viễn điểm cộng lại thành quãng lệch so với trạm; tàu phải đốt hiệu chỉnh thêm để bù.
		var miss := absf(_err1) / LEAD_OK + absf(_err2) / APO_OK
		if absf(_err1) <= LEAD_OK and absf(_err2) <= APO_OK:
			_say("Đốt lần 2: +%d m/s · vào đúng quỹ đạo trạm" % roundi(float(_hoh.dv2) * 1000.0))
		else:
			_say("Đốt lần 2 · lệch trạm, hiệu chỉnh thêm %d m/s" % roundi(miss * 4.0))
		Sfx.play("ok")
		return true
	return false


func _say(text: String) -> void:
	_flash = text
	_flash_t = 1.8


func _step_hohmann(dt: float) -> void:
	if _pre == "phase":
		_lead -= LEAD_RATE * dt
		_map_a -= dt * 0.35
		if (auto_pilot or hired) and _lead <= need_lead():
			burn()
		elif _lead < LEAD_MISS:
			# Lỡ cửa sổ: tàu đã vượt trạm, phải đi thêm một vòng đuổi mới lại gặp góc pha này.
			_lead = LEAD_START
			_say("Lỡ góc pha: chờ thêm một vòng đuổi")
	elif _pre == "transfer":
		_u += dt / TRANSFER_SECS
		if ((auto_pilot or hired) and _u >= 1.0) or _u >= APO_LATE:
			burn()


## Thả kiện kế tiếp ra không trung (chỉ khi tàu đã tới gần trạm và không có kiện nào đang trôi).
func release() -> bool:
	if _mode != "dock" or _t < APPROACH_SECS or not _crate.is_empty() or _queue.is_empty() or _end_t >= 0.0:
		return false
	var id := int(_queue.pop_front())
	_crate = {"id": id, "t": 0.0, "type": String(Game.order(id).get("type", "normal"))}
	Sfx.play("tap")
	return true


## Độ lệch dọc của trạm so với đường bay của kiện tại thời điểm `at` (px): trạm dao động quanh tầm của tàu.
func _bob(at: float) -> float:
	return _amp() * sin(BOB_RATE * (at - APPROACH_SECS))


func _amp() -> float:
	return clampf(size.y * 0.13, 46.0, 92.0)


func _step_dock(dt: float) -> void:
	if _t < APPROACH_SECS:
		return
	if auto_pilot and _crate.is_empty() and not _queue.is_empty() and absf(_bob(_t + CRATE_SECS)) < _amp() * HIT_SHARE * 0.3:
		release()
	if not _crate.is_empty():
		_crate.t = float(_crate.t) + dt
		if float(_crate.t) >= CRATE_SECS:
			var off := _bob(_t)
			if absf(off) <= _amp() * HIT_SHARE:
				Game.mission_orbit_deliver(int(_crate.id))
				_got += 1
				_flash = "Trạm đã nhận kiện"
				Sfx.play("ok")
			else:
				_missed += 1
				_lost.append({"t": 0.0, "type": String(_crate.type)})
				_flash = "Trượt cổng: tàu thu kiện về"
				Sfx.play("bad")
			_flash_t = 1.4
			_crate = {}
	for q in _lost:
		q.t = float(q.t) + dt
	_lost = _lost.filter(func(q: Dictionary) -> bool: return float(q.t) < 2.0)
	if _queue.is_empty() and _crate.is_empty():
		if _end_t < 0.0:
			_end_t = 0.0
		_end_t += dt
		if _end_t > 1.6:
			_mode = ""
			finished.emit()


# ======================= Vẽ =======================

func _ship_pos() -> Vector2:
	return ship_screen(size) + Vector2(0.0, sin(_clock * 0.8) * 3.0 * clampf(_t, 0.0, 1.0))


## Chiều dài thân tàu trên màn hình (px): màn hẹp thì tàu nhỏ lại cho khỏi tràn mép.
func _ship_len() -> float:
	return ship_len(size)


## Tâm trạm ISS trên màn hình: lúc tiếp cận trượt vào từ mép phải, sau đó dao động lên xuống quanh tầm của tàu.
func _iss_pos() -> Vector2:
	var f := clampf(_t / APPROACH_SECS, 0.0, 1.0)
	f = 1.0 - pow(1.0 - f, 3.0)
	return Vector2(lerpf(size.x + 260.0, size.x * 0.74, f), size.y * 0.46 + (_bob(_t) if _t >= APPROACH_SECS else 0.0))


func _iss_scale() -> float:
	return clampf(minf(size.x / 900.0, size.y / 560.0), 0.5, 1.15)


func _port() -> Vector2:
	return _iss_pos() + Vector2(-82.0 * _iss_scale(), 0.0)


func _draw() -> void:
	var p := GameData.planet(_dest)
	draw_rect(Rect2(Vector2.ZERO, size), Color.html(String(GameData.planet(_dest).sky)))
	# Sao trôi chậm về phía sau: tàu đang lao đi trên quỹ đạo.
	for st in _stars:
		var x := fposmod(float(st.x) * size.x - (_clock - _clock0) * 9.0 * (0.4 + float(st.r) * 0.4), size.x)
		draw_circle(Vector2(x, float(st.y) * size.y), float(st.r), Color(0.92, 0.95, 1.0, 0.65 + 0.35 * sin(_clock * 1.4 + float(st.ph))))
	_draw_sun()
	var leave := 0.0 if _mode == "dock" or _dest == "leo" else clampf(_t / CRUISE_SECS, 0.0, 1.0)
	_draw_target(p, leave)
	_draw_earth(1.0 - smoothstep(0.1, 0.75, leave))
	if _dest == "leo":
		_draw_iss(_iss_pos(), _iss_scale())
		_draw_dock_guides()
	_draw_cargo()
	_draw_ship()
	if _mode == "dock" or (_dest == "leo" and not _route.visible):
		_draw_hohmann_map()
		_draw_burn_gauge()
	_draw_hud(p)


func _draw_sun() -> void:
	var sun := sun_at(size)
	var ss := sun_scale(size)
	for i in 5:
		draw_circle(sun, (26.0 + float(i) * 16.0) * ss, Color(1.0, 0.9, 0.6, 0.09))
	for i in 8:
		var a := TAU * float(i) / 8.0 + _clock * 0.05
		draw_line(sun + Vector2(cos(a), sin(a)) * 30.0 * ss, sun + Vector2(cos(a), sin(a)) * (58.0 + 6.0 * sin(_clock * 2.0 + float(i))) * ss, Color(1.0, 0.93, 0.7, 0.35), 2.0, true)
	draw_circle(sun, 24.0 * ss, Color(1.0, 0.97, 0.85))


## Điểm đến hiện dần ở góc phải trên trong chặng bay (ảnh hành tinh của bộ hình); ở quỹ đạo thấp thì chỉ có Mặt Trăng nhỏ ở xa.
func _draw_target(p: Dictionary, leave: float) -> void:
	var id := String(p.id)
	if id == "leo" or id == "moon":
		var mm := moon_at(size, id == "moon")
		var c: Vector2 = mm[0]
		var r: float = mm[1]
		var tex := Art.planet("moon")
		if tex != null:
			draw_texture_rect(tex, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false)
		else:
			draw_circle(c, r, Color(0.8, 0.8, 0.85))
		return
	# Hành tinh đích hiện dần khi tàu đã rời quỹ đạo.
	var tex2 := Art.planet(id)
	var fade := clampf(_t / 1.5, 0.0, 1.0) * clampf(leave * 4.0, 0.0, 1.0)
	var r2 := lerpf(18.0, minf(size.x, size.y) * 0.2, smoothstep(0.2, 1.0, leave))
	var c2 := Vector2(size.x - 60.0 - r2, 150.0 + r2)
	if tex2 != null:
		draw_texture_rect(tex2, Rect2(c2 - Vector2(r2, r2), Vector2(r2, r2) * 2.0), false, Color(1, 1, 1, fade))
	else:
		draw_circle(c2, r2, Color(0.8, 0.8, 0.85, fade))


## Đường cong Trái Đất ở đáy màn hình; `k` = 1 lúc đang trên quỹ đạo thấp, giảm về 0 khi tàu đã đi xa.
func _draw_earth(k: float) -> void:
	if k <= 0.01:
		return
	var rad := maxf(size.x, size.y) * 1.3
	var c := Vector2(size.x * 0.5, size.y + rad - size.y * 0.3 * k + size.y * 0.5 * (1.0 - k))
	for i in 4:
		draw_circle(c, rad + 22.0 - float(i) * 6.0, Color(0.45, 0.72, 1.0, 0.07))
	draw_circle(c, rad, Color(0.09, 0.3, 0.62))
	# Mặt đất trượt về phía sau liên tục: một vòng quỹ đạo thấp mất khoảng 92 phút.
	var span := size.x + 400.0
	for i in 14:
		var st: Dictionary = _stars[i]
		var x := fposmod(float(st.x) * span - 900.0 - _clock * 46.0, span) - 200.0
		var dx := x - c.x
		var limb := c.y - sqrt(maxf(0.0, rad * rad - dx * dx))
		var w := 60.0 + float(st.ph) * 22.0
		var col := Color(0.24, 0.52, 0.3, 0.85) if i % 3 != 0 else Color(1, 1, 1, 0.55)
		draw_colored_polygon(Icons._ellipse(Vector2(x, limb + 26.0 + float(st.y) * 150.0), w, w * (0.16 + 0.1 * float(st.y)), 18), col)
	draw_arc(c, rad, PI * 1.2, PI * 1.8, 64, Color(0.7, 0.88, 1.0, 0.8), 2.5, true)


## Tàu nằm ngang, mũi hướng theo chiều bay (sang phải), trôi theo đà.
func _draw_ship() -> void:
	var tex := Art.ship(String(Game.s.ship))
	if tex == null:
		return
	var ts := tex.get_size()
	var k := _ship_len() / ts.y
	if _burn_t > 0.0:
		# Luồng lửa của lần đốt, phụt về phía đuôi.
		var tail := _ship_pos() - Vector2(_ship_len() * 0.5, 0.0)
		var fl := _ship_len() * (0.35 + 0.1 * sin(_clock * 50.0)) * clampf(_burn_t / 0.3, 0.0, 1.0)
		draw_colored_polygon(PackedVector2Array([tail + Vector2(4, -9), tail + Vector2(4, 9), tail - Vector2(fl, 0)]), Color.html("#ffb45a"))
		draw_colored_polygon(PackedVector2Array([tail + Vector2(4, -4), tail + Vector2(4, 4), tail - Vector2(fl * 0.55, 0)]), Color.html("#fff1c4"))
	draw_set_transform(_ship_pos(), PI * 0.5, Vector2(k, k))
	# Ở quỹ đạo chỉ còn tầng 2 (phần trên) cùng khoang: tầng 1 đã tách và rơi lại.
	draw_texture_rect_region(tex, Rect2(-ts.x * 0.5, -ts.y * STAGE_SPLIT * 0.5, ts.x, ts.y * STAGE_SPLIT), Rect2(0.0, 0.0, ts.x, ts.y * STAGE_SPLIT))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_cargo() -> void:
	var from := _ship_pos() + Vector2(_ship_len() * 0.5, 0.0)
	if not _crate.is_empty():
		var f := clampf(float(_crate.t) / CRATE_SECS, 0.0, 1.0)
		var to := Vector2(_port().x, from.y)
		_crate_at(from.lerp(to, f), String(_crate.type), 1.0, _clock * 1.6)
	for q in _lost:
		var qt := float(q.t)
		_crate_at(Vector2(_port().x + qt * 150.0, from.y - qt * 14.0), String(q.type), clampf(1.0 - qt / 2.0, 0.0, 1.0), _clock * 3.0)


func _crate_at(pos: Vector2, type: String, alpha: float, rot: float) -> void:
	var tex := Art.crate(type)
	draw_set_transform(pos, rot, Vector2.ONE)
	if tex != null:
		draw_texture_rect(tex, Rect2(-15, -15, 30, 30), false, Color(1, 1, 1, alpha))
	else:
		draw_rect(Rect2(-11, -11, 22, 22), Color(0.8, 0.6, 0.4, alpha))
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Đường bay của kiện (nét đứt) và khung cổng: kiện trúng nếu cổng ghép nối nằm trong khung lúc kiện tới.
## Máy tính dẫn đường báo trước: vạch mờ là chỗ cổng sẽ ở khi kiện thả bây giờ tới nơi.
func _draw_dock_guides() -> void:
	if _mode != "dock" or _t < APPROACH_SECS or _end_t >= 0.0:
		return
	var y := size.y * 0.46
	var from := _ship_pos().x + _ship_len() * 0.5
	var px := _port().x
	var x := from
	while x < px - 8.0:
		draw_line(Vector2(x, y), Vector2(minf(x + 10.0, px - 8.0), y), Color(1, 1, 1, 0.35), 1.5)
		x += 20.0
	var tol := _amp() * HIT_SHARE
	var ahead := y + _bob(_t + CRATE_SECS - (float(_crate.t) if not _crate.is_empty() else 0.0))
	var good := absf(ahead - y) <= tol
	draw_rect(Rect2(px - 14.0, y - tol, 10.0, tol * 2.0), Color(0.3, 0.85, 0.45, 0.28) if good else Color(1, 1, 1, 0.14))
	draw_rect(Rect2(px - 14.0, y - tol, 10.0, tol * 2.0), UIKit.GOOD if good else Color(1, 1, 1, 0.5), false, 1.5)
	draw_line(Vector2(px - 22.0, ahead), Vector2(px - 2.0, ahead), Color(1.0, 0.88, 0.5, 0.9), 2.5)


## Trạm ISS nhìn ngang quỹ đạo, chiều bay sang phải. Bố cục theo trạm thật:
## dãy khoang điều áp nằm dọc chiều bay (Zvezda ở đuôi, rồi Zarya, Unity, Destiny, Harmony ở mũi), Columbus và Kibo gắn hai bên Harmony;
## giàn chính vuông góc với dãy khoang, đi qua Destiny; tám cánh pin mặt trời lớn chia bốn cặp ở hai đầu giàn; các tấm tản nhiệt trắng gần giữa giàn;
## khoang Nga có cánh pin nhỏ riêng; cánh tay robot Canadarm2 gắn trên giàn. Tàu hàng ghép nối ở cổng đuôi của Zvezda.
func _draw_iss(c: Vector2, u: float) -> void:
	draw_set_transform(c, 0.0, Vector2(u, u))
	var metal := Color.html("#d9dde3")
	var dark := Color.html("#8c95a3")
	var gold := Color.html("#b9772e")
	var gold2 := Color.html("#8a5620")
	# Giàn chính (dọc trên màn hình) và các khớp quay cánh pin.
	draw_rect(Rect2(14.0, -128.0, 9.0, 256.0), dark)
	for i in 17:
		var ty := -128.0 + float(i) * 16.0
		draw_line(Vector2(14.0, ty), Vector2(23.0, ty + 16.0), metal, 1.0)
	# Tám cánh pin lớn: bốn cặp, mỗi đầu giàn hai cặp, vươn ra hai phía.
	for ty in [-122.0, -90.0, 90.0, 122.0]:
		for side in [-1.0, 1.0]:
			var x0 := 18.5 + float(side) * 8.0
			var x1 := 18.5 + float(side) * 92.0
			var r := Rect2(minf(x0, x1), float(ty) - 9.0, absf(x1 - x0), 18.0)
			draw_rect(r, gold)
			draw_rect(r, gold2, false, 1.0)
			draw_line(Vector2(r.position.x, float(ty)), Vector2(r.end.x, float(ty)), metal, 1.0)
			for j in range(1, 7):
				var gx := r.position.x + r.size.x * float(j) / 7.0
				draw_line(Vector2(gx, r.position.y), Vector2(gx, r.end.y), gold2, 1.0)
	# Tấm tản nhiệt trắng, gần giữa giàn, vươn về phía đuôi.
	for ty in [-52.0, 52.0]:
		draw_rect(Rect2(-34.0, float(ty) - 7.0, 48.0, 14.0), Color.html("#f2f4f7"))
		for j in range(1, 6):
			draw_line(Vector2(-34.0 + float(j) * 8.0, float(ty) - 7.0), Vector2(-34.0 + float(j) * 8.0, float(ty) + 7.0), dark, 1.0)
	# Dãy khoang điều áp dọc chiều bay.
	var mods: Array = [[-80.0, 30.0, 9.0], [-48.0, 28.0, 8.0], [-18.0, 14.0, 10.0], [-2.0, 30.0, 9.0], [30.0, 18.0, 10.0]]
	for m in mods:
		var r := Rect2(float(m[0]), -float(m[2]), float(m[1]), float(m[2]) * 2.0)
		draw_rect(r, metal)
		draw_rect(Rect2(r.position.x, 2.0, r.size.x, r.size.y * 0.5 - 2.0), Color(0, 0, 0, 0.12))
		draw_rect(r, dark, false, 1.0)
	# Columbus (một bên) và Kibo (bên kia, dài hơn, có sàn ngoài) gắn vào Harmony ở mũi.
	draw_rect(Rect2(33.0, -30.0, 12.0, 20.0), metal)
	draw_rect(Rect2(33.0, -30.0, 12.0, 20.0), dark, false, 1.0)
	draw_rect(Rect2(32.0, 10.0, 14.0, 30.0), metal)
	draw_rect(Rect2(32.0, 10.0, 14.0, 30.0), dark, false, 1.0)
	draw_rect(Rect2(46.0, 26.0, 12.0, 10.0), dark)
	# Cánh pin nhỏ của khoang Nga (Zvezda, Zarya).
	for mx in [-66.0, -34.0]:
		draw_rect(Rect2(float(mx) - 3.0, -34.0, 6.0, 24.0), Color.html("#3b63b8"))
		draw_rect(Rect2(float(mx) - 3.0, 10.0, 6.0, 24.0), Color.html("#3b63b8"))
	# Cổng ghép nối phía đuôi của Zvezda, nơi tàu hàng cập trạm.
	draw_rect(Rect2(-86.0, -5.0, 6.0, 10.0), dark)
	draw_circle(Vector2(-86.0, 0.0), 3.0, Color.html("#ffd166") if fmod(_clock, 1.0) < 0.5 else Color.html("#7a6a3a"))
	# Canadarm2: vươn ra bắt kiện khi kiện tới gần.
	var reach := 0.0
	if not _crate.is_empty():
		reach = smoothstep(0.6, 1.0, float(_crate.t) / CRATE_SECS)
	var elbow := Vector2(-20.0, -26.0).lerp(Vector2(-58.0, -30.0), reach)
	var hand := Vector2(-44.0, -18.0).lerp(Vector2(-92.0, -4.0), reach)
	draw_polyline(PackedVector2Array([Vector2(16.0, -18.0), elbow, hand]), Color.WHITE, 2.5, true)
	draw_circle(hand, 2.5, Color.WHITE)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Bản đồ chuyển Hohmann ở góc trái trên (NP-R33): Trái Đất, quỹ đạo chờ 200 km, quỹ đạo trạm 400 km (khoảng cách hai vòng vẽ phóng đại),
## tàu, trạm, và "điểm hẹn": chỗ trạm phải đứng lúc tàu đốt lần một. Góc pha trên bản đồ phóng đại MAP_ANGLE lần.
func _draw_hohmann_map() -> void:
	var box := Rect2(12.0, 12.0, 196.0, 176.0)
	draw_style_box(UIKit.flat(Color(0.05, 0.08, 0.18), Color(0, 0, 0, 0), 0, 14), box)
	draw_string(_font, box.position + Vector2(12.0, 20.0), "Chuyển Hohmann 200 → 400 km".replace("→", "lên"), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 20.0, 12, Color.WHITE)
	var c := box.position + Vector2(98.0, 100.0)
	var re := 38.0
	var r1 := 50.0
	var r2 := 68.0
	draw_circle(c, re + 3.0, Color(0.45, 0.72, 1.0, 0.25))
	draw_circle(c, re, Color.html("#2f7fe0"))
	draw_arc(c, r1, 0.0, TAU, 64, Color(1, 1, 1, 0.45), 1.2, true)
	draw_arc(c, r2, 0.0, TAU, 64, Color(1.0, 0.82, 0.4, 0.6), 1.2, true)
	var need := deg_to_rad(need_lead()) * MAP_ANGLE
	var ship := Vector2.ZERO
	var iss := Vector2.ZERO
	if _pre == "phase":
		ship = _mp(c, r1, _map_a)
		iss = _mp(c, r2, _map_a + deg_to_rad(_lead) * MAP_ANGLE)
		var rv := _mp(c, r2, _map_a + need)
		draw_line(_mp(c, r2 - 6.0, _map_a + need), _mp(c, r2 + 6.0, _map_a + need), Color.html("#8ff0a0"), 2.5)
		draw_string(_font, rv + Vector2(6.0, -4.0), "điểm hẹn", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.html("#8ff0a0"))
	else:
		var u := clampf(_u, 0.0, 1.0) if _pre == "transfer" else 1.0
		var path := PackedVector2Array()
		var flown := PackedVector2Array()
		for i in 41:
			var q := float(i) / 40.0
			var sp: Array = RouteMap.transfer_point(r1, r2, q)
			var pt := _mp(c, float(sp[0]), _map_a0 + float(sp[1]))
			path.append(pt)
			if q <= u:
				flown.append(pt)
				ship = pt
		draw_polyline(path, Color(1, 1, 1, 0.35), 1.2, true)
		if flown.size() >= 2:
			draw_polyline(flown, Color.html("#ffb45a"), 2.2, true)
		# Trạm đi nốt quãng của nó trong lúc tàu bay nửa elip; góc pha đúng thì hai bên tới viễn điểm cùng lúc.
		iss = _mp(c, r2, _map_a0 + deg_to_rad(_err1) * MAP_ANGLE + need + u * (PI - need))
	draw_circle(iss, 4.5, Color.html("#ffd166"))
	draw_string(_font, iss + Vector2(6.0, 4.0), "ISS", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.html("#ffd166"))
	draw_circle(ship, 4.5, Color.WHITE)
	draw_circle(ship, 2.6, UIKit.IGNITE)


func _mp(c: Vector2, r: float, ang: float) -> Vector2:
	return c + Vector2(cos(ang), -sin(ang)) * r


## Thước canh lúc đốt, ngay dưới bảng trên cùng: lần một canh góc pha, lần hai canh viễn điểm. Khung xanh là khoảng đốt chính xác.
func _draw_burn_gauge() -> void:
	if _pre == "":
		return
	var w := minf(320.0, size.x - 40.0)
	var x0 := (size.x - w) * 0.5
	var y := (86.0 if size.x >= 700.0 else 268.0)
	draw_style_box(UIKit.flat(Color(1, 1, 1, 0.16), Color(0, 0, 0, 0), 0, 7), Rect2(x0, y, w, 14.0))
	var lo := 0.0
	var hi := 0.0
	var pos := 0.0
	if _pre == "phase":
		# Trái: trạm còn đi trước xa. Phải: tàu đã vượt trạm.
		var span := LEAD_START - LEAD_MISS
		lo = (LEAD_START - need_lead() - LEAD_OK) / span
		hi = (LEAD_START - need_lead() + LEAD_OK) / span
		pos = (LEAD_START - _lead) / span
	else:
		lo = (1.0 - APO_OK) / APO_LATE
		hi = (1.0 + APO_OK) / APO_LATE
		pos = _u / APO_LATE
	var inside := pos >= lo and pos <= hi
	draw_style_box(UIKit.flat(UIKit.GOOD if inside else UIKit.GOOD.darkened(0.3), Color(1, 1, 1, 0.7), 1, 6), Rect2(x0 + w * lo, y - 2.0, w * (hi - lo), 18.0))
	var mx := x0 + w * clampf(pos, 0.0, 1.0)
	draw_circle(Vector2(mx, y + 7.0), 9.0, Color.WHITE)
	draw_circle(Vector2(mx, y + 7.0), 5.0, UIKit.IGNITE)


func _draw_hud(p: Dictionary) -> void:
	var bw := minf(420.0, size.x - 232.0) if size.x >= 700.0 else size.x - 24.0
	var bx := (size.x - bw) * 0.5
	var by := 14.0 if size.x >= 700.0 else 196.0
	draw_style_box(_glass, Rect2(bx, by, bw, 58.0))
	if _mode == "dock" or _dest == "leo":
		var total := _got + _missed + _queue.size() + (0 if _crate.is_empty() else 1)
		var head := "TRẠM ISS · 400 KM · %s KM/H" % _kmh(OrbitMath.v_circ(OrbitMath.R_EARTH + OrbitMath.ISS_ALT))
		var line2 := "Trạm đã nhận %d trên %d kiện" % [_got, total]
		var tip := "Đang tiếp cận trạm trên cùng quỹ đạo"
		if _pre == "phase":
			head = "QUỸ ĐẠO CHỜ 200 KM · %s KM/H" % _kmh(OrbitMath.v_circ(OrbitMath.R_EARTH + OrbitMath.PARK_ALT))
			line2 = "Trạm đi trước %s° · đốt khi còn %s°" % [("%.1f" % _lead).replace(".", ","), ("%.1f" % need_lead()).replace(".", ",")]
			tip = "CHẠM để đốt lần 1 (%d m/s) khi chấm vào khung xanh" % roundi(float(_hoh.dv1) * 1000.0)
		elif _pre == "transfer":
			var sp: Array = RouteMap.transfer_point(OrbitMath.R_EARTH + OrbitMath.PARK_ALT, OrbitMath.R_EARTH + OrbitMath.ISS_ALT, clampf(_u, 0.0, 1.0))
			head = "NỬA ELIP CHUYỂN · %d KM" % roundi(float(sp[0]) - OrbitMath.R_EARTH)
			line2 = "Còn %d phút tới viễn điểm" % roundi(maxf(0.0, 1.0 - _u) * float(_hoh.time) / 60.0)
			tip = "CHẠM để đốt lần 2 (%d m/s) ở viễn điểm: làm tròn quỹ đạo" % roundi(float(_hoh.dv2) * 1000.0)
		draw_string(_font, Vector2(bx, by + 24.0), head, HORIZONTAL_ALIGNMENT_CENTER, bw, 14, Color.WHITE)
		draw_string(_font, Vector2(bx, by + 46.0), line2, HORIZONTAL_ALIGNMENT_CENTER, bw, 13, Color.html("#cfe9ff"))
		if _pre == "" and _t >= APPROACH_SECS and _end_t < 0.0:
			tip = "CHẠM để thả kiện khi vạch vàng nằm trong khung cổng" if _crate.is_empty() else "Kiện đang trôi dọc quỹ đạo tới trạm"
		elif _end_t >= 0.0:
			tip = "Giao xong: tàu rời quỹ đạo về căn cứ"
		_tip(tip)
		if _flash_t > 0.0:
			var a := clampf(_flash_t * 2.0, 0.0, 1.0)
			var fy := maxf(size.y * 0.3, by + 96.0)
			draw_string_outline(_font, Vector2(0, fy), _flash, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, 8, Color(UIKit.INK.r, UIKit.INK.g, UIKit.INK.b, a))
			draw_string(_font, Vector2(0, fy), _flash, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(1, 1, 1, a))
	else:
		draw_string(_font, Vector2(bx, by + 24.0), ("ĐANG BAY TỚI %s" % String(p.name)).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, bw, 14, Color.WHITE)
		draw_string(_font, Vector2(bx, by + 46.0), "Bay một chiều %d ngày trạm" % int(p.flight), HORIZONTAL_ALIGNMENT_CENTER, bw, 13, Color.html("#cfe9ff"))
		_tip("Chạm để bỏ qua")


## km/s → "27.600" (km/h, làm tròn trăm, dấu chấm ngăn hàng nghìn).
func _kmh(v: float) -> String:
	var n := roundi(v * 36.0) * 100
	return "%d.%03d" % [n / 1000, n % 1000]


func _tip(text: String) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 22.0
	var rc := Rect2((size.x - w) * 0.5, size.y - 38.0, w, 24.0)
	draw_style_box(UIKit.flat(UIKit.GLASS_HI, Color(0, 0, 0, 0), 0, 12), rc)
	draw_string(_font, Vector2(rc.position.x, rc.position.y + 17.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color.WHITE)
