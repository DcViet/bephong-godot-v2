class_name RouteMap
extends Control
## Bản đồ tuyến bay tới một điểm đến (docs/specs/ngay-phong.md mục 9, NP-R19…R22). Chỉ vẽ, không đổi trạng thái trò chơi.
##   leo      Trái Đất, quỹ đạo thấp, tàu lên quỹ đạo rồi đuổi kịp trạm.
##   moon     Trái Đất ở giữa, quỹ đạo Mặt Trăng; tàu rời quỹ đạo chờ theo nửa elip tới đúng chỗ Mặt Trăng sẽ có mặt.
##   còn lại  Mặt Trời ở giữa, quỹ đạo Trái Đất và hành tinh đích (bán kính thật, đơn vị thiên văn); tàu đi nửa elip chuyển Hohmann,
##            hai hành tinh chạy đúng tỉ lệ chu kỳ thật, nên lúc phóng hành tinh đích phải đứng lệch đúng một góc (cửa sổ phóng).
## Vị trí tàu trên elip tính bằng phương trình Kepler: chậm ở xa tâm hút, nhanh ở gần.
## Hai cách dùng: thẻ Bệ phóng (lặp lại, `loop` = true) và màn chuyển cảnh sau khi lên quỹ đạo (`full` = true, chạy một lần rồi phát `done`).

signal done

## Bán kính quỹ đạo quanh Mặt Trời (đơn vị thiên văn; Trái Đất = 1). Sao Mộc là nơi có Europa.
const AU := {"mercury": 0.387, "venus": 0.723, "mars": 1.524, "jupiter": 5.203}
const COLOR := {"mercury": "#b9a58c", "venus": "#e8c27a", "mars": "#d9603f", "jupiter": "#d8b08a", "moon": "#c9ccd4", "leo": "#ffffff"}
## Thời gian thật của tuyến, để người chơi đối chiếu (trong game tính bằng ngày trạm, ngắn hơn nhiều).
const REAL := {
	"leo": "Thực tế: 9 phút lên quỹ đạo, vài giờ đuổi kịp trạm",
	"moon": "Thực tế: 5 ngày theo Hohmann (Apollo bay nhanh hơn: 3 ngày)",
	"mars": "Thực tế: khoảng 259 ngày theo quỹ đạo chuyển Hohmann",
	"venus": "Thực tế: khoảng 146 ngày theo quỹ đạo chuyển Hohmann",
	"jupiter": "Thực tế: khoảng 2,7 năm theo quỹ đạo chuyển Hohmann",
	"mercury": "Thực tế: khoảng 105 ngày theo quỹ đạo chuyển Hohmann",
}
const EARTH := Color("#2f7fe0")
const FLOWN := Color("#ffb45a")

var dest := "leo":
	set(v):
		dest = v
		queue_redraw()
var t := 0.0             # 0…1: tàu đã đi được bao nhiêu của tuyến
var loop := true
var full := false        # phủ kín màn hình, có tiêu đề lớn (màn chuyển cảnh)
var secs := 6.0          # số giây cho một lượt
var speed := 1.0
var _age := 0.0
var _hold := 0.0         # giây dừng lại ở cuối lượt trước khi lặp
var _font: Font


func _ready() -> void:
	_font = UIKit.bold()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP if full else Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_age += delta
	if t < 1.0:
		t = minf(1.0, t + delta * speed / secs)
		if t >= 1.0 and not loop:
			done.emit()
	elif loop:
		_hold += delta
		if _hold > 1.2:
			_hold = 0.0
			t = 0.0
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	# Màn chuyển cảnh: chạm để bỏ qua (sau nửa giây đầu, tránh cú chạm còn sót từ lúc giữ ga).
	var mb := event as InputEventMouseButton
	if full and mb != null and mb.pressed and _age > 0.5 and t < 1.0:
		t = 1.0
		done.emit()


## Vị trí trên nửa elip chuyển quỹ đạo từ bán kính r1 tới r2 tại thời điểm u (0…1), theo phương trình Kepler.
## Trả [bán kính, góc quét kể từ điểm xuất phát (0…π)].
static func transfer_point(r1: float, r2: float, u: float) -> Array:
	var a := (r1 + r2) * 0.5
	var e := absf(r2 - r1) / (r1 + r2)
	var outward := r2 >= r1
	# Đi ra: xuất phát ở cận điểm (M = 0). Đi vào: xuất phát ở viễn điểm (M = π).
	var m := PI * u + (0.0 if outward else PI)
	var ecc := m
	for i in 8:
		ecc -= (ecc - e * sin(ecc) - m) / (1.0 - e * cos(ecc))
	var nu := fposmod(2.0 * atan2(sqrt(1.0 + e) * sin(ecc * 0.5), sqrt(1.0 - e) * cos(ecc * 0.5)), TAU)
	if u >= 1.0:
		nu = PI if outward else TAU
	return [a * (1.0 - e * cos(ecc)), nu if outward else nu - PI]


## Số năm bay theo quỹ đạo chuyển Hohmann từ Trái Đất tới quỹ đạo bán kính `r` (đơn vị thiên văn): nửa chu kỳ của elip chuyển.
static func hohmann_years(r: float) -> float:
	return 0.5 * pow((1.0 + r) * 0.5, 1.5)


## Góc hành tinh đích phải đi trước (dương) hoặc sau (âm) Trái Đất lúc phóng để tàu tới nơi gặp đúng nó (rad).
static func phase_angle(r: float) -> float:
	return PI - TAU * hohmann_years(r) / pow(r, 1.5)


func _pt(c: Vector2, r: float, ang: float) -> Vector2:
	return c + Vector2(cos(ang), -sin(ang)) * r


func _ring(c: Vector2, r: float, col: Color, w: float = 1.5, dashed: bool = false) -> void:
	if not dashed:
		draw_arc(c, r, 0.0, TAU, 72, col, w, true)
		return
	for i in range(0, 48, 2):
		draw_arc(c, r, TAU * float(i) / 48.0, TAU * float(i + 1) / 48.0, 4, col, w, true)


func _body(p: Vector2, r: float, col: Color, name: String = "") -> void:
	draw_circle(p, r + 2.0, Color(col.r, col.g, col.b, 0.3))
	draw_circle(p, r, col)
	if name != "":
		draw_string(_font, p + Vector2(r + 4.0, 4.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.85))


func _ship(p: Vector2) -> void:
	draw_circle(p, 5.0, Color.WHITE)
	draw_circle(p, 3.0, UIKit.IGNITE)


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	var p := GameData.planet(dest)
	if full:
		draw_rect(area, Color(0.03, 0.05, 0.13, 0.97))
		var side := minf(size.x - 24.0, size.y - 170.0)
		area = Rect2((size.x - side) * 0.5, 84.0 + (size.y - 170.0 - side) * 0.5, side, side)
		draw_string(_font, Vector2(0, 52.0), ("ĐANG BAY TỚI %s" % String(p.name)).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color.WHITE)
		draw_string(_font, Vector2(0, 74.0), "Bay một chiều %d ngày trạm" % int(p.flight), HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color.html("#cfe9ff"))
		draw_string(_font, Vector2(12.0, size.y - 46.0), String(REAL.get(dest, "")), HORIZONTAL_ALIGNMENT_CENTER, size.x - 24.0, 13, Color.html("#cfe9ff"))
		draw_string(_font, Vector2(0, size.y - 20.0), "Chạm để bỏ qua", HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(1, 1, 1, 0.55))
	else:
		draw_style_box(UIKit.flat(Color(0.05, 0.08, 0.18), Color(0, 0, 0, 0), 0, 14), area)
		draw_string(_font, Vector2(12.0, 20.0), "Tuyến tới %s" % String(p.name), HORIZONTAL_ALIGNMENT_LEFT, size.x - 24.0, 12, Color.WHITE)
		# Bản đồ nhỏ ở góc cảnh quỹ đạo thì bỏ dòng chú thích (không đủ chỗ).
		var caption := size.x >= 260.0
		if caption:
			draw_string(_font, Vector2(8.0, size.y - 9.0), String(REAL.get(dest, "")), HORIZONTAL_ALIGNMENT_CENTER, size.x - 16.0, 11, Color.html("#cfe9ff"))
		area = Rect2(0.0, 24.0, size.x, size.y - (46.0 if caption else 28.0))
	# Vài ngôi sao cố định.
	var rs := RandomNumberGenerator.new()
	rs.seed = 11
	for i in 26:
		draw_circle(area.position + Vector2(rs.randf() * area.size.x, rs.randf() * area.size.y), 0.8 + rs.randf(), Color(1, 1, 1, 0.5))
	var c := area.get_center()
	var reach := minf(area.size.x, area.size.y) * 0.5 - 12.0
	match dest:
		"leo":
			_draw_leo(c, reach)
		"moon":
			_draw_moon(c, reach)
		_:
			_draw_helio(c, reach)


## Lên quỹ đạo thấp rồi đuổi kịp trạm (trạm bay trước, tàu ở quỹ đạo thấp hơn một chút nên nhanh hơn).
func _draw_leo(c: Vector2, reach: float) -> void:
	var re := reach * 0.62
	var ro := reach * 0.86
	draw_circle(c, re + 4.0, Color(0.45, 0.72, 1.0, 0.25))
	draw_circle(c, re, EARTH)
	draw_colored_polygon(Icons._ellipse(c + Vector2(-re * 0.25, -re * 0.2), re * 0.4, re * 0.26, 16), Color(0.24, 0.52, 0.3))
	draw_colored_polygon(Icons._ellipse(c + Vector2(re * 0.3, re * 0.3), re * 0.3, re * 0.2, 16), Color(0.24, 0.52, 0.3))
	_ring(c, ro, Color(1, 1, 1, 0.45), 1.5, true)
	var a0 := PI * 0.8
	var up := 0.6        # phần đầu của tuyến là lên quỹ đạo, phần còn lại là đuổi theo trạm
	var meet := a0 - 1.7 - 1.3
	var flown := PackedVector2Array()
	var ship := _pt(c, re, a0)
	for i in 61:
		var u := float(i) / 60.0
		var pt: Vector2
		if u <= up:
			var f := u / up
			pt = _pt(c, lerpf(re, ro, pow(smoothstep(0.0, 1.0, f), 0.7)), a0 - 1.7 * f)
		else:
			pt = _pt(c, ro, a0 - 1.7 - 1.3 * (u - up) / (1.0 - up))
		if u <= t:
			flown.append(pt)
			ship = pt
	if flown.size() >= 2:
		draw_polyline(flown, FLOWN, 2.5, true)
	_body(_pt(c, ro, meet + 0.75 * (1.0 - t)), 4.0, Color.WHITE, "Trạm")
	_ship(ship)


## Từ quỹ đạo chờ quanh Trái Đất, đốt động cơ một lần rồi trôi theo nửa elip tới quỹ đạo Mặt Trăng.
func _draw_moon(c: Vector2, reach: float) -> void:
	var re := maxf(7.0, reach * 0.1)
	var rp := re + 5.0
	_ring(c, reach, Color(1, 1, 1, 0.3))
	draw_circle(c, re + 3.0, Color(0.45, 0.72, 1.0, 0.25))
	draw_circle(c, re, EARTH)
	_ring(c, rp, Color(1, 1, 1, 0.45), 1.0, true)
	var th0 := -PI * 0.25
	_draw_transfer(c, rp, reach, th0, 1.0)
	# Mặt Trăng đi một vòng mất 27,3 ngày; trong 3 ngày tàu bay nó quét khoảng 40°.
	_body(_pt(c, reach, th0 + PI - 0.69 * (1.0 - t)), 5.0, Color.html(String(COLOR.moon)), "Mặt Trăng")
	var sp: Array = transfer_point(rp, reach, t)
	_ship(_pt(c, float(sp[0]), th0 + float(sp[1])))


## Quỹ đạo chuyển Hohmann giữa Trái Đất và một hành tinh, nhìn từ phía trên mặt phẳng hoàng đạo.
func _draw_helio(c: Vector2, reach: float) -> void:
	var r := float(AU.get(dest, 1.5))
	var k := reach / maxf(1.0, r)
	var col := Color.html(String(COLOR.get(dest, "#ffffff")))
	for i in 3:
		draw_circle(c, 9.0 + float(i) * 4.0, Color(1.0, 0.9, 0.6, 0.12))
	draw_circle(c, 6.0, Color(1.0, 0.95, 0.75))
	_ring(c, k, Color(EARTH.r, EARTH.g, EARTH.b, 0.6))
	_ring(c, r * k, Color(col.r, col.g, col.b, 0.6))
	var th0 := PI * 1.15
	_draw_transfer(c, k, r * k, th0, 1.0)
	var years := hohmann_years(r)
	_body(_pt(c, k, th0 + TAU * years * t), 4.0, EARTH, "Trái Đất")
	_body(_pt(c, r * k, th0 + PI - TAU * years / pow(r, 1.5) * (1.0 - t)), 6.0 if dest == "jupiter" else 4.0, col, String(GameData.planet(dest).name))
	var sp: Array = transfer_point(1.0, r, t)
	_ship(_pt(c, float(sp[0]) * k, th0 + float(sp[1])))


## Nửa elip chuyển quỹ đạo từ bán kính r1 (ở góc th0) tới r2: cả đường mờ, đoạn đã bay màu cam.
func _draw_transfer(c: Vector2, r1: float, r2: float, th0: float, _scale: float) -> void:
	var ahead := PackedVector2Array()
	var flown := PackedVector2Array()
	for i in 61:
		var u := float(i) / 60.0
		var sp: Array = transfer_point(r1, r2, u)
		var pt := _pt(c, float(sp[0]), th0 + float(sp[1]))
		ahead.append(pt)
		if u <= t:
			flown.append(pt)
	draw_polyline(ahead, Color(1, 1, 1, 0.35), 1.5, true)
	if flown.size() >= 2:
		draw_polyline(flown, FLOWN, 2.5, true)
