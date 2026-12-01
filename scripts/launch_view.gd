class_name LaunchView
extends Control
## Cảnh bãi phóng nhìn iso nghiêng (kiểu hoạt hình, viền mực dày), vẽ bằng canvas 2D.
## Chiếm toàn màn hình; các bảng điều khiển nổi lên trên (xem main.gd).
## Không đổi trạng thái trò chơi: hoạt ảnh xong chỉ phát `finished`, main.gd mới gọi Game.finish_launch.
## Chạm vào bệ / công trình / ô trống phát `tapped(kind, key)`.

signal finished(desc: Dictionary)
signal tapped(kind: String, key: Variant)    # kind = "" khi chạm ra khoảng trống

const TW := 96.0              # bề rộng một ô iso
const TH := 48.0              # bề cao một ô iso (tỉ lệ 2:1) — cùng lưới với hệ thống xây dựng (IsoGrid)
const COUNT := 2.4            # giây đếm ngược
const FLIGHT := 9.0           # giây bay

# Địa hình, chỗ đặt công trình, vùng giải tỏa và cảnh vật KHÔNG nằm trong mã: tất cả đọc từ gói bản đồ
# res://maps/<GameData.MAP_ID>/ (xem GameMap). Mã này chỉ biết cách VẼ từng loại ô và từng loại actor.
const RIM := 1.5              # lề chừa quanh vùng đất khi căn khung (vỉa hè và một chút lòng đường)

# Hình ảnh công trình: ảnh, tỉ lệ, mốc đặt lấy từ BuildingArt (danh mục công trình); công trình nào ở chỗ nào do bản đồ quyết định.
const SPRITE_DIR := "res://assets/spaceport/"
# Tên lửa được dựng riêng khỏi sprite bệ (tools/render_buildings.gd, cùng khung ảnh với bệ);
# ROCKET_PIVOT là đáy giữa của nó trong ảnh (lấy từ render_meta.json, khoá "pivot" của launch_pad).
const ROCKET_PIVOT := Vector2(282.0, 632.0)
const ROCKET_SCALE := {"sparrow": 0.74, "kestrel": 1.0, "condor": 1.32}
# Kiểu actor của bản đồ → hàm vẽ nó (kiểu "slot" là chỗ đặt công trình, xử lý riêng).
const ACTOR_DRAW := {"tree": "_draw_prop", "lamp": "_draw_prop", "barrier": "_draw_prop", "car": "_draw_car", "wreck": "_draw_wreck",
	"shed": "_draw_shed", "cbuilding": "_draw_cbuilding"}

var desc: Dictionary = {}
var running: bool = false
var time_scale: float = 1.0
## Chừa chỗ cho thanh trên / thanh dưới khi căn cảnh vừa màn hình.
var top_inset: float = 64.0
var bottom_inset: float = 84.0
## Bề rộng bị bảng bên phải che (landscape): cảnh căn vào phần còn lại.
var side_inset: float = 0.0

var INK := Color.html("#1c2a27")
var _t := 0.0
var _le := 0.0
var _p := 0.0
var _stage := "idle"
var _ignite := false
var _boom_t := -1.0
var _p_fail := 0.0
var _end_t := -1.0
var _puffs: Array = []
var _boom_parts: Array = []
var _stars: Array = []
var _clouds: Array = []
var _map: GameMap
var _slot_rects: Dictionary = {}    # chỗ đặt công trình đọc từ bản đồ
var _redraw_acc := 0.0
var _eff := Rect2(0, 0, 1, 1)    # vùng đã giải tỏa đang hiện (nở dần khi cải tạo)
var _vr := Rect2(0, 0, 1, 1)     # vùng lưới đang căn khung; thu phóng mượt khi đất mở rộng
var _items: Array = []
var _anchors: Array = []
var _ox := 0.0
var _oy := 0.0
var _sc := 1.0
var _cam := 0.0
var _mono: Font
var _disp: Font
var _chip_sb: StyleBoxFlat
var _tex_pad_empty: Texture2D   # bệ phóng không có tên lửa
var _tex_rocket: Texture2D      # tên lửa riêng
var _reduce_motion := false


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 80:
		_stars.append({"x": rng.randf(), "y": rng.randf(), "r": rng.randf() * 1.6 + 0.8, "ph": rng.randf() * 6.0})
	for i in 7:
		_clouds.append({"x": rng.randf(), "y": 0.03 + rng.randf() * 0.3, "s": 0.7 + rng.randf() * 0.9, "v": 4.0 + rng.randf() * 6.0})
	_map = GameMap.load_map(GameData.MAP_ID)
	_load_slots()
	Game.changed.connect(queue_redraw)
	resized.connect(queue_redraw)
	_vr = _vr_target()
	_eff = _eff_target()
	_mono = SystemFont.new()
	_mono.font_names = PackedStringArray(["Cascadia Mono", "Consolas", "Courier New"])
	_disp = SystemFont.new()
	_disp.font_names = PackedStringArray(["Bahnschrift", "Segoe UI Semibold", "Segoe UI"])
	_chip_sb = UIKit.flat(UIKit.PANEL, UIKit.LINE, 2, 8)
	_tex_pad_empty = load(SPRITE_DIR + "launch_pad_empty.png")
	_tex_rocket = load(SPRITE_DIR + "launch_pad_rocket.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_reduce_motion = ProjectSettings.get_setting("gui/theme/reduce_motion", false)
	mouse_filter = Control.MOUSE_FILTER_STOP


## Vùng đất theo giai đoạn (0 = bãi khởi điểm, 1 = quảng trường, 2 = toàn đảo).
func _region(stage: int) -> Rect2:
	return _map.stage_rect(stage)


func _land_stage() -> int:
	return int(Game.s.land.stage)


## Nạp chỗ đặt công trình từ bản đồ (kiểu actor "slot").
func _load_slots() -> void:
	_slot_rects.clear()
	for k in _map.slot_keys():
		_slot_rects[String(k)] = _map.slot(String(k))


func _slot(key: String) -> Rect2:
	return _slot_rects.get(key, Rect2())


## Chỗ đặt của bệ phóng thứ i (0, 1, 2) → slot "pad1", "pad2", "pad3".
func _pad_slot(i: int) -> Rect2:
	return _slot("pad%d" % (mini(i, 2) + 1))


# ======================= Điều khiển phóng =======================

func begin(d: Dictionary) -> void:
	desc = d
	running = true
	time_scale = 1.0
	_le = 0.0
	_p = 0.0
	_stage = "count"
	_ignite = false
	_boom_t = -1.0
	_end_t = -1.0
	_puffs.clear()
	_boom_parts.clear()


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if running:
		time_scale = 4.0
		return
	var best: Dictionary = {}
	var bd := 1.0e9
	for a in _anchors:
		var dist: float = (a.pos as Vector2).distance_to(event.position)
		if dist < a.r and dist < bd:
			bd = dist
			best = a
	if not best.is_empty():
		tapped.emit(best.kind, best.key)
	else:
		tapped.emit("", null)


## Vị trí màn hình hiện tại của một điểm chạm (menu nổi bám theo khi khung nhìn thu phóng).
func anchor_pos(kind: String, key: Variant) -> Variant:
	for a in _anchors:
		if a.kind == kind and a.key == key:
			return a.pos
	return null


func _process(delta: float) -> void:
	_t += delta
	var tgt := _vr_target()
	var w := 1.0 - exp(-3.0 * delta)
	_vr = Rect2(_vr.position.lerp(tgt.position, w), _vr.size.lerp(tgt.size, w))
	var et := _eff_target()
	var we := 1.0 - exp(-2.5 * delta)
	_eff = Rect2(_eff.position.lerp(et.position, we), _eff.size.lerp(et.size, we))
	if running:
		_step(delta * time_scale)
	# Cảnh đứng yên chỉ cần ~24 khung/giây (cây đung đưa, sóng); đang phóng thì vẽ mọi khung.
	_redraw_acc += delta
	if running or _redraw_acc >= 0.04:
		_redraw_acc = 0.0
		queue_redraw()


## Vùng cần hiện: đất hiện có; khi đang thi công thì hiện cả lô đang cải tạo (bản đồ to ra).
func _vr_target() -> Rect2:
	var land: Dictionary = Game.s.land
	if int(land.left) > 0:
		return _region(int(land.target))
	return _region(int(land.stage))


func _step(dt: float) -> void:
	_le += dt
	if _le < COUNT:
		_stage = "count"
		_p = 0.0
		_ignite = _le > 1.7
		return
	_stage = "fly"
	var p := (_le - COUNT) / FLIGHT
	var out: Dictionary = desc.out
	if not out.success and _boom_t < 0.0 and p >= out.fail_at:
		_boom_t = 0.0
		_p_fail = out.fail_at
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var cols := ["#ffb347", "#ff7a45", "#ffe08a", "#9aa7b5", "#ef6b5b"]
		for i in 70:
			var an := rng.randf() * TAU
			var sp := rng.randf_range(0.2, 1.6)
			_boom_parts.append({"vx": cos(an) * sp, "vy": sin(an) * sp - 0.4, "r": rng.randf_range(2.0, 6.0), "c": Color.html(cols[rng.randi() % cols.size()])})
	if _boom_t >= 0.0:
		_boom_t += dt
		_p = _p_fail
		if _boom_t > 2.4:
			_done()
		return
	_p = minf(1.0, p)
	if p >= 1.0:
		if _end_t < 0.0:
			_end_t = 0.0
		else:
			_end_t += dt
			if _end_t > 1.6:
				_done()


func _done() -> void:
	var d := desc
	running = false
	desc = {}
	_stage = "idle"
	finished.emit(d)


# ======================= Phép chiếu & hàm vẽ cơ bản =======================

## Tọa độ lưới (gx, gy) + độ cao h → tọa độ thế giới (chưa qua camera).
func _iso(gx: float, gy: float, h: float = 0.0) -> Vector2:
	return Vector2((gx - gy) * TW * 0.5, (gx + gy) * TH * 0.5 - h)


## Thế giới → pixel màn hình.
func _s(w: Vector2) -> Vector2:
	return Vector2(_ox + w.x * _sc, _oy + w.y * _sc)


func _xf(pos: Vector2 = Vector2.ZERO, rot: float = 0.0, sc: Vector2 = Vector2.ONE) -> void:
	draw_set_transform_matrix(Transform2D(0.0, Vector2(_sc, _sc), 0.0, Vector2(_ox, _oy)) * Transform2D(rot, sc, 0.0, pos))


func _screen_space() -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Bề dày nét viền: giữ gần cố định theo pixel để cảnh không bị mảnh khi thu nhỏ.
func _ow() -> float:
	return clampf(2.2 / _sc, 2.2, 4.5)


func _poly(pts: Array, fill: Color, ow: float = -1.0) -> void:
	var pv := PackedVector2Array(pts)
	var w: float = _ow() if ow < 0.0 else ow
	draw_colored_polygon(pv, fill)
	var line := pv.duplicate()
	line.append(pv[0])
	draw_polyline(line, INK, w)
	for v in pv:
		draw_circle(v, w * 0.5, INK)


func _ell(c: Vector2, rx: float, ry: float, col: Color) -> void:
	_xf(c, 0.0, Vector2(rx, ry))
	draw_circle(Vector2.ZERO, 1.0, col)
	_xf()


func _curve(p0: Vector2, p1: Vector2, p2: Vector2, n: int = 8) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		pts.append(p0 * (1.0 - t) * (1.0 - t) + p1 * 2.0 * (1.0 - t) * t + p2 * t * t)
	return pts


## Khối hộp iso: mặt trái (hướng +gy), mặt phải (hướng +gx), mặt trên. z = độ cao đáy.
func _box(gx: float, gy: float, w: float, d: float, h: float, top: Color, lc: Color, rc: Color, z: float = 0.0) -> void:
	var b10 := _iso(gx + w, gy, z)
	var b11 := _iso(gx + w, gy + d, z)
	var b01 := _iso(gx, gy + d, z)
	var t00 := _iso(gx, gy, z + h)
	var t10 := _iso(gx + w, gy, z + h)
	var t11 := _iso(gx + w, gy + d, z + h)
	var t01 := _iso(gx, gy + d, z + h)
	_poly([b01, b11, t11, t01], lc)
	_poly([b10, b11, t11, t10], rc)
	_poly([t00, t10, t11, t01], top)


func _flat_tile(gx: float, gy: float, w: float, d: float, col: Color, z: float = 0.0) -> void:
	draw_colored_polygon(PackedVector2Array([_iso(gx, gy, z), _iso(gx + w, gy, z), _iso(gx + w, gy + d, z), _iso(gx, gy + d, z)]), col)


# ======================= Vẽ cảnh =======================

func _draw() -> void:
	var wx: String = Game.s.weather
	var p := _p if running else 0.0
	var rise := 0.0
	var rx := 0.0
	var ang := 0.0
	var rsc := 1.0
	_cam = 0.0
	if running:
		rise = 1500.0 * pow(p, 1.8)
		_cam = maxf(0.0, rise - 150.0)
		rx = 90.0 * p * p
		ang = 0.7 * p * p
		rsc = 1.0 - 0.5 * smoothstep(0.4, 1.0, p)
	var a := smoothstep(0.05, 0.65, p) if running else 0.0

	# Căn khung thế giới vừa màn hình (chừa thanh trên/dưới), thu nhỏ theo bề rộng khi màn dọc.
	# Màn thấp (điện thoại nằm ngang): để cảnh lấn dưới HUD một phần cho đỡ nhỏ.
	var ik := 1.0 if size.y > 600.0 else 0.55
	var avail_h := maxf(120.0, size.y - (top_inset + bottom_inset) * ik)
	var avail_w := maxf(160.0, size.x - side_inset)
	var vr := _vr.grow(RIM - 0.2)
	var lx := _iso(vr.position.x, vr.end.y).x
	var rxe := _iso(vr.end.x, vr.position.y).x
	var ty := _iso(vr.position.x, vr.position.y).y - 130.0    # chừa chỗ cho tháp và tàu cao phía sau (toạ độ bản đồ có thể ở bất kỳ đâu)
	var by := _iso(vr.end.x, vr.end.y).y + 60.0
	var ww := rxe - lx
	if size.x < size.y:
		ww = minf(ww, 780.0)    # màn dọc: cắt bớt hai góc khu phố cho đỡ nhỏ
	_sc = minf(minf(avail_w / ww, avail_h / (by - ty)), 1.4)
	_ox = avail_w * 0.5 - (lx + rxe) * 0.5 * _sc
	_oy = top_inset * ik + avail_h * 0.5 - (ty + by) * 0.5 * _sc + _cam * _sc

	_draw_backdrop(wx)
	_xf()
	_draw_terrain()

	_items.clear()
	_anchors.clear()
	_build_items()
	_items.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for it in _items:
		(it[1] as Callable).call()
	_xf()
	_draw_reclaim()

	var n: int = Game.s.pads.size()
	if not running:
		_screen_space()
		_draw_labels()

	# Phủ tối dần khi lên cao, rồi sao.
	_screen_space()
	if a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.05, 0.14, minf(0.97, a * 1.05)))
		for st in _stars:
			var al := clampf(a * 0.95, 0.0, 1.0)
			if not _reduce_motion:
				al *= 0.65 + 0.35 * sin(_t * 1.4 + st.ph)
			draw_circle(Vector2(st.x * size.x, st.y * size.y), st.r, Color(0.92, 0.95, 1.0, al))

	if running:
		_draw_flight(n, rise, rx, ang, rsc)

	_screen_space()
	_draw_clouds(wx, a)
	_draw_weather(wx, a)
	if running:
		_draw_hud()
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Nền sau cùng: màu xanh da trời của bộ ô Kenney (bản đồ vẽ phủ lên trên, chỉ lộ ra ngoài mép bản đồ).
func _draw_backdrop(wx: String) -> void:
	_screen_space()
	var top := Color.html("#7fb3de")
	var bot := Color.html("#4f89bd")
	if wx == "storm":
		top = Color.html("#5f7f9c")
		bot = Color.html("#3a566f")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([top, top, bot, bot]))


## Hình chữ nhật bo góc trên lưới → các điểm iso (dùng cho nền bê tông dưới công trình).
func _rrect(r: Rect2, rad: float, n: int = 5, z: float = 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var cs: Array = [Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad), Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad)]
	var a0: Array = [-PI * 0.5, 0.0, PI * 0.5, PI]
	for c in 4:
		var ctr: Vector2 = cs[c]
		for i in n + 1:
			var a: float = float(a0[c]) + PI * 0.5 * float(i) / float(n)
			pts.append(_iso(ctr.x + cos(a) * rad, ctr.y + sin(a) * rad, z))
	return pts


## Vùng đã giải tỏa đích: vùng của giai đoạn đất hiện tại, nở dần ra vùng đích theo số ngày thi công.
func _eff_target() -> Rect2:
	var cur := _region(_land_stage())
	var land: Dictionary = Game.s.land
	if int(land.left) <= 0:
		return cur
	var tgt := _region(int(land.target))
	var f := float(int(land.total) - int(land.left)) / float(maxi(1, int(land.total)))
	return Rect2(cur.position.lerp(tgt.position, f), cur.size.lerp(tgt.size, f))


# ---------- địa hình (đọc từ bản đồ, ảnh ô Kenney) ----------
# Mỗi ô của bản đồ là một ảnh ô trong tileset (mẫu ô → ảnh). Vẽ từ sau ra trước theo đường chéo (gx + gy tăng dần)
# để cạnh dày của ô trước che đúng ô sau. Ô thuộc vùng giải tỏa mà nằm trong `_eff` (nở dần khi cải tạo) được thay bằng ô bê tông.
# Quanh vùng đã giải tỏa có tường gạch ở hai cạnh phía sau (vẽ trước công trình).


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


func _draw_terrain() -> void:
	var v := _visible_cells()
	var ts := _map.tileset
	var k := _tile_k()
	var sz := ts.tile_size * k
	var off := ts.top_vertex * k
	var e := _eff
	for s in range(v.position.x + v.position.y, v.end.x + v.end.y - 1):
		for x in range(maxi(v.position.x, s - v.end.y + 1), mini(v.end.x, s - v.position.y + 1)):
			var y := s - x
			var c := Vector2i(x, y)
			var t := _map.template_at(c)
			if _map.zone_at(c) != GameMap.NO_ZONE and e.has_point(Vector2(float(x) + 0.5, float(y) + 0.5)):
				t = ts.cleared[(x * 7 + y * 13) % ts.cleared.size()]
			var tex := ts.texture_of(t)
			if tex != null:
				draw_texture_rect(tex, Rect2(_iso(float(x), float(y)) - off, sz), false)
			else:
				# Mẫu không có ảnh (cỏ hoang): hình thoi phẳng màu loại địa hình, xen kẽ hai sắc cho đỡ đều.
				var col := ts.color_of(t)
				if (x + y) % 2 == 0:
					col = col.lightened(0.05)
				var d := 0.02
				draw_colored_polygon(PackedVector2Array([_iso(float(x) - d, float(y) - d), _iso(float(x + 1) + d, float(y) - d), _iso(float(x + 1) + d, float(y + 1) + d), _iso(float(x) - d, float(y + 1) + d)]), col)
	_draw_lot_walls()


## Tường gạch đỏ dọc hai cạnh phía sau của vùng đã giải tỏa (mỗi tấm dài đúng một cạnh ô).
func _draw_lot_walls() -> void:
	var ts := _map.tileset
	var k := _tile_k().x * ts.prop_scale("wall_x")
	var x0 := roundi(_eff.position.x)
	var y0 := roundi(_eff.position.y)
	var x1 := roundi(_eff.end.x)
	var y1 := roundi(_eff.end.y)
	var tex_y := ts.prop_texture("wall_y", 0)
	var an_y := ts.prop_anchor("wall_y", 0)
	for y in range(y0, y1):
		draw_texture_rect(tex_y, Rect2(_iso(float(x0), float(y + 1)) - an_y * k, tex_y.get_size() * k), false)
	var tex_x := ts.prop_texture("wall_x", 0)
	var an_x := ts.prop_anchor("wall_x", 0)
	for x in range(x0, x1):
		draw_texture_rect(tex_x, Rect2(_iso(float(x + 1), float(y0)) - an_x * k, tex_x.get_size() * k), false)


# ---------- cải tạo đất: dọn đá, phát quang ----------

func _stake(base: Vector2, col: Color) -> void:
	var ow := _ow()
	draw_line(base, base + Vector2(0, -30), INK, ow + 1.5)
	draw_line(base, base + Vector2(0, -30), Color.html("#efe9cc"), 2.0)
	_poly([base + Vector2(0, -30), base + Vector2(17, -24), base + Vector2(0, -18)], col, ow * 0.6)


## Viền nét đứt + cọc cờ quanh lô đang thi công (vẽ sau cùng để không bị vách che).
func _draw_reclaim() -> void:
	var st := _land_stage()
	if st >= 2:
		return
	var land: Dictionary = Game.s.land
	if int(land.left) <= 0:
		return
	var tr := _region(st + 1)
	var ow := _ow()
	var corners := [_iso(tr.position.x, tr.position.y), _iso(tr.end.x, tr.position.y), _iso(tr.end.x, tr.end.y), _iso(tr.position.x, tr.end.y)]
	for e in 4:
		draw_dashed_line(corners[e], corners[(e + 1) % 4], Color.html("#ff8a3d"), ow * 0.9, 10.0)
	for e in 4:
		_stake(corners[e], Color.html("#ff8a3d"))


func _draw_land_marker(cr: Rect2) -> void:
	var c := _iso(cr.end.x + 0.9, cr.get_center().y, 26.0 + (0.0 if _reduce_motion else sin(_t * 3.0) * 4.0))
	draw_circle(c, 19.0 + _ow(), INK)
	draw_circle(c, 19.0, UIKit.IGNITE)
	draw_rect(Rect2(c.x - 9, c.y - 2, 18, 4), INK)
	draw_rect(Rect2(c.x - 2, c.y - 9, 4, 18), INK)


## Chỗ máy ủi đứng: sát mép phải của vùng cỏ đang nở ra (trên cỏ, không lơ lửng trên vách).
func _digger_at() -> Vector2:
	return Vector2(_eff.end.x - 1.0, _eff.position.y + _eff.size.y * 0.55)


## Máy ủi vàng + bụi bốc lên, hoạt động trong lúc cải tạo.
func _draw_digger() -> void:
	var at := _digger_at()
	var gx := at.x
	var gy := at.y - 0.3
	var bob := 0.0 if _reduce_motion else sin(_t * 9.0) * 0.8
	_box(gx, gy, 0.9, 0.6, 7.0, Color.html("#4a5058"), Color.html("#2c3036"), Color.html("#3a3f46"), bob)
	_box(gx + 0.08, gy + 0.1, 0.62, 0.4, 13.0, Color.html("#f2c23c"), Color.html("#c99a22"), Color.html("#deaa2d"), 7.0 + bob)
	_box(gx + 0.12, gy + 0.16, 0.28, 0.26, 12.0, Color.html("#e8eef4"), Color.html("#9db0c6"), Color.html("#b9c8d6"), 20.0 + bob)
	_box(gx - 0.06, gy + 0.05, 0.12, 0.5, 9.0, Color.html("#8a9199"), Color.html("#5d636a"), Color.html("#757c84"), 3.0)
	for k in 7:
		var ph := 0.3 if _reduce_motion else fposmod(_t * 0.9 + float(k) / 7.0, 1.0)
		var pp := _iso(at.x + 0.4 + (float(k % 3) - 1.0) * 0.35, at.y + (float(k % 2) - 0.5) * 0.4, 8.0 + ph * 46.0)
		draw_circle(pp, 9.0 + ph * 12.0, Color(0.78, 0.68, 0.52, 0.55 * (1.0 - ph)))


# ---------- nền bê tông dưới công trình ----------

func _plot(r: Rect2) -> void:
	var q := r.intersection(_eff.grow(-0.1))
	if q.size.x < 0.3 or q.size.y < 0.3:
		return
	var pts := _rrect(q, minf(0.3, minf(q.size.x, q.size.y) * 0.4), 3)
	draw_colored_polygon(pts, Color(0.78, 0.75, 0.66))
	var ln := pts.duplicate()
	ln.append(pts[0])
	draw_polyline(ln, Color(0.5, 0.46, 0.38, 0.7), 2.5)


func _add_plots() -> void:
	var s: Dictionary = Game.s
	var f_: Dictionary = s.fac
	var rects: Array = [_slot("ctrl")]
	for i in s.pads.size():
		rects.append(_pad_slot(i))
	for k in ["asm", "shop", "wx", "fuel"]:
		if int(f_[k]) > 0:
			rects.append(_slot(k))
	for r in rects:
		var g := (r as Rect2).grow(0.3)
		var c := g.get_center()
		_items.append([c.x + c.y - 8.0, _plot.bind(g)])


# ---------- danh sách vẽ theo độ sâu ----------

## Khoá sắp xếp chiều sâu của một nền: đỉnh gần camera nhất (gx + gy), cùng khoá với cây và bụi.
func _depth(r: Rect2) -> float:
	return r.end.x + r.end.y


func _build_items() -> void:
	var s: Dictionary = Game.s
	var st: int = int(s.land.stage)
	_add_plots()
	_add_actors()

	var f_: Dictionary = s.fac
	var cur: Dictionary = {} if running else Game.current_sel()

	# Trung tâm điều khiển (luôn có): chạm để mở hợp đồng.
	var ctrl := _slot("ctrl")
	_items.append([_depth(ctrl), _draw_building.bind("ctrl", ctrl, 0)])
	_reg_at("contracts", 0, ctrl, 150.0, 70.0)

	# Công trình: chỉ có ô trống để xây khi đã cải tạo Lô II.
	for key in ["asm", "shop", "wx", "fuel"]:
		_facility_item(key, int(f_[key]))

	# Bệ phóng + ô bệ mới.
	var n: int = s.pads.size()
	for i in n:
		var pad: Dictionary = s.pads[i]
		var r := _pad_slot(i)
		var sel: bool = (not running) and (not cur.p.is_empty()) and cur.p.id == pad.id
		_items.append([_depth(r), _draw_pad.bind(r, pad, sel)])
		_reg_at("pad", pad.id, r, 170.0, 80.0)
		if sel and not cur.r.is_empty() and not running:
			_items.append([_depth(r) + 0.6, _draw_rocket_at.bind(_rocket_base(r), cur.r.type, 1.0, 0.0, 0.0)])
	if n < 3 and st >= 1:
		var r2 := _pad_slot(n)
		_items.append([_depth(r2), _draw_marker.bind(r2, "pad%d" % (n + 1))])
		_reg_at("newpad", n, r2, 70.0, 70.0)

	# Cải tạo đất: máy ủi khi đang thi công, bong bóng "+" khi còn có thể cải tạo.
	if st < 2:
		if int(s.land.left) > 0:
			var da := _digger_at()
			_items.append([da.x + da.y + 1.0, _draw_digger])
			_reg("land", 0, _iso(da.x + 0.5, da.y, 26.0), 70.0)
		else:
			var cr := _eff
			_items.append([cr.end.x + cr.get_center().y + 1.0, _draw_land_marker.bind(cr)])
			_reg("land", 0, _iso(cr.end.x + 0.9, cr.get_center().y, 24.0), 62.0)


## Đưa các actor trang trí của bản đồ vào danh sách vẽ: bỏ những cái ngoài màn hình, và đồ đổ nát (Debris) đã nằm trong vùng giải tỏa.
func _add_actors() -> void:
	var cleared := _eff.grow(0.3)
	for a in _map.actors:
		var type := String(a.Type)
		if not ACTOR_DRAW.has(type):
			continue
		var g: Vector2 = a.Location
		var sz: Vector2 = a.get("Size", Vector2.ZERO)
		var mid := g + sz * 0.5
		if bool(a.get("Debris", false)) and cleared.has_point(mid):
			continue
		var sp := _s(_iso(mid.x, mid.y))
		if sp.x < -260.0 or sp.x > size.x + 260.0 or sp.y < -420.0 or sp.y > size.y + 260.0:
			continue
		var front := g + sz
		if type == "car" or type == "wreck":
			front += Vector2(1.0, 0.0)
		_items.append([front.x + front.y, Callable(self, String(ACTOR_DRAW[type])).bind(a)])


func _facility_item(key: String, lv: int) -> void:
	if lv == 0 and _land_stage() < 1:
		return    # chưa có đất để xây: chưa hiện ô trống
	var r := _slot(key)
	if lv == 0:
		_items.append([_depth(r), _draw_marker.bind(r, key)])
		_reg_at("fac", key, r, 70.0, 70.0)
	else:
		_items.append([_depth(r), _draw_building.bind(key, r, lv)])
		_reg_at("fac", key, r, 120.0, 80.0)


## Điểm chạm: tâm nền `r` nâng lên `h` px, bán kính chạm `rad` (đều tính theo toạ độ thế giới).
func _reg_at(kind: String, key: Variant, r: Rect2, h: float, rad: float) -> void:
	var c := r.get_center()
	_reg(kind, key, _iso(c.x, c.y, h), rad)


func _reg(kind: String, key: Variant, world_pos: Vector2, r_world: float) -> void:
	_anchors.append({"kind": kind, "key": key, "pos": _s(world_pos), "r": maxf(r_world * _sc, 30.0)})


# ---------- actor của bản đồ ----------
# Mỗi hàm nhận một actor (Dictionary đọc từ map.json): Location, Size, Facing (0 = dọc theo x, 256 = dọc theo y), Color, Scale, Height, Variant…
# Phong cách Kenney: màu phẳng, không viền; cây, đèn, rào là ảnh prop trong tileset.

## Khối hộp phẳng không viền (mặt trái +gy, mặt phải +gx, mặt trên), dùng cho nhà phố, xe, nhà hoang.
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


## Dải cửa sổ kính chạy quanh hai mặt nhìn thấy của một khối nhà (một đa giác mỗi tầng mỗi mặt: nhẹ cho canvas).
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


## Nhà phố ở các khu láng giềng (chỉ để dựng khung cảnh, không chơi được).
func _draw_cbuilding(a: Dictionary) -> void:
	var g: Vector2 = a.Location
	var sz: Vector2 = a.Size
	var h: float = float(a.get("Height", 80.0))
	var col: Color = a.get("Color", Color(0.8, 0.78, 0.72))
	_box_flat(g.x, g.y, sz.x, sz.y, h, col.lightened(0.12), col, col.darkened(0.16))
	_window_bands(g.x, g.y, sz.x, sz.y, h)
	_box_flat(g.x + sz.x * 0.55, g.y + sz.y * 0.2, 0.9, 0.7, 7.0, Color(0.85, 0.87, 0.88), Color(0.7, 0.73, 0.76), Color(0.6, 0.63, 0.66), h)


## Nhà hoang trong bãi chưa giải tỏa.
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


## Ô tô (hoặc xác xe): thân và ca-bin, xoay theo trục x hoặc y. `z` âm khi đỗ dưới lòng đường (đường lõm xuống giữa hai vỉa hè).
func _vehicle(g: Vector2, along_y: bool, col: Color, wreck: bool, z: float) -> void:
	var w := 0.6 if along_y else 1.2
	var d := 1.2 if along_y else 0.6
	_ell(_iso(g.x + w * 0.5, g.y + d * 0.5, z) + Vector2(0, 2), 24.0, 8.0, Color(0, 0, 0, 0.18))
	_box_flat(g.x, g.y, w, d, 8.0, col.lightened(0.14), col, col.darkened(0.18), z)
	var glass := Color(0.62, 0.8, 0.9) if not wreck else Color(0.3, 0.34, 0.38)
	_box_flat(g.x + w * 0.2, g.y + d * 0.2, w * 0.6, d * 0.6, 7.0, glass.lightened(0.1), glass, glass.darkened(0.15), z + 8.0)


## Prop trong tileset (cây, đèn, rào): ảnh + điểm neo + tỉ lệ lấy từ tileset; `Variant` chọn biến thể, `Scale` nhân thêm.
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


# ---------- công trình ----------

# ---------- công trình bằng sprite ----------

## Dữ liệu hình ảnh (ảnh, tỉ lệ, mốc đặt) của công trình `id` — lấy từ danh mục của hệ thống xây dựng.
func _art(key: String) -> BuildingArt:
	return BuildingCatalog.get_def(_map.slot_building(key)).art


## Vẽ một sprite sao cho điểm `art.anchor` của ảnh nằm đúng tâm nền `c` (toạ độ thế giới).
func _sprite(art: BuildingArt, c: Vector2, tex: Texture2D = null, alpha: float = 1.0) -> void:
	var t: Texture2D = tex if tex != null else art.texture
	var k := art.art_scale
	draw_texture_rect(t, Rect2(c - art.anchor * k, t.get_size() * k), false, Color(1, 1, 1, alpha))


## Chấm cấp (vàng = đã đạt) đặt dưới đỉnh nền gần camera.
func _pips(base: Vector2, lv: int, total: int = 3) -> void:
	var gap := 16.0
	for i in total:
		var p := base + Vector2((float(i) - float(total - 1) * 0.5) * gap, 0.0)
		draw_circle(p, 7.0, INK)
		draw_circle(p, 5.0, Color.html("#ffc83d") if i < lv else Color.html("#cfd8e6"))


func _front(r: Rect2) -> Vector2:
	return _iso(r.end.x, r.end.y)


func _draw_building(id: String, r: Rect2, lv: int) -> void:
	var c := r.get_center()
	_sprite(_art(id), _iso(c.x, c.y))
	if lv > 0:
		_pips(_front(r) + Vector2(0, 16), lv)


func _footprint(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([_iso(r.position.x, r.position.y), _iso(r.end.x, r.position.y), _iso(r.end.x, r.end.y), _iso(r.position.x, r.end.y)])


## Ô trống: bóng mờ của công trình sẽ xây, viền nét đứt quanh nền và bong bóng "+".
func _draw_marker(r: Rect2, key: String) -> void:
	var pts := _footprint(r)
	var ink := Color(INK.r, INK.g, INK.b, 0.7)
	draw_colored_polygon(pts, Color(1, 1, 1, 0.2))
	for i in 4:
		draw_dashed_line(pts[i], pts[(i + 1) % 4], ink, _ow() * 0.8, 9.0)
	var c := r.get_center()
	var cw := _iso(c.x, c.y)
	var tex: Texture2D = _tex_pad_empty if key.begins_with("pad") else null
	_sprite(_art(key), cw, tex, 0.34)
	var b := cw + Vector2(0, -52.0 + (0.0 if _reduce_motion else sin(_t * 3.0) * 4.0))
	draw_circle(b, 18.0 + _ow(), INK)
	draw_circle(b, 18.0, UIKit.ACCENT)
	draw_rect(Rect2(b.x - 8, b.y - 2, 16, 4), Color.WHITE)
	draw_rect(Rect2(b.x - 2, b.y - 8, 4, 16), Color.WHITE)


func _draw_pad(r: Rect2, pad: Dictionary, selected: bool) -> void:
	var pts := _footprint(r)
	if selected:
		var pulse := 1.0 if _reduce_motion else 0.5 + 0.5 * sin(_t * 3.2)
		var ring := _footprint(r.grow(0.4))
		draw_colored_polygon(ring, Color(UIKit.ACCENT.r, UIKit.ACCENT.g, UIKit.ACCENT.b, 0.24 + 0.2 * pulse))
		var rl := ring.duplicate()
		rl.append(ring[0])
		draw_polyline(rl, UIKit.ACCENT, 4.0)
	if int(pad.busy) > 0:
		var q := _footprint(r.grow(-0.1))
		for i in 4:
			draw_line(q[i], q[(i + 1) % 4], INK, _ow())
			draw_dashed_line(q[i], q[(i + 1) % 4], Color.html("#f6c33b"), _ow() * 0.8, 8.0)
	var c := r.get_center()
	_sprite(_art("pad1"), _iso(c.x, c.y), _tex_pad_empty)
	_pips(_front(r) + Vector2(0, 16), int(pad.lvl))


## Chân tên lửa khi đứng trên bệ `r` (điểm đáy giữa của ảnh tên lửa quy về toạ độ thế giới).
func _rocket_base(r: Rect2) -> Vector2:
	var art := _art("pad1")
	var c := r.get_center()
	return _iso(c.x, c.y) + (ROCKET_PIVOT - art.anchor) * art.art_scale


# ---------- tên lửa ----------

## Tên lửa bằng sprite (ảnh tách từ bệ phóng), quay quanh chân `pos`. `flame` > 0 thì vẽ lửa phun dưới chân.
## Ba loại tàu dùng chung một ảnh, khác nhau ở kích thước (ROCKET_SCALE).
func _draw_rocket_at(pos: Vector2, type: String, sc: float, flame: float, ang: float) -> void:
	var k: float = _art("pad1").art_scale * float(ROCKET_SCALE.get(type, 1.0)) * sc
	_xf(pos, ang, Vector2(k, k))
	if flame > 0.0:
		var fl := (118.0 + randf() * 68.0) * flame
		# Ba tia lửa: giữa to, hai bên (tên lửa đẩy) ngắn hơn.
		for fx in [-80.0, 0.0, 80.0]:
			var mid: bool = fx == 0.0
			var fw := 30.0 if mid else 19.0
			var f := fl if mid else fl * 0.7
			draw_colored_polygon(PackedVector2Array([Vector2(fx - fw, -12), Vector2(fx + fw, -12), Vector2(fx, f)]), Color.html("#ff8a3d"))
			draw_colored_polygon(PackedVector2Array([Vector2(fx - fw * 0.55, -12), Vector2(fx + fw * 0.55, -12), Vector2(fx, f * 0.66)]), Color.html("#ffe08a"))
	draw_texture_rect(_tex_rocket, Rect2(-ROCKET_PIVOT, _tex_rocket.get_size()), false)
	_xf()


func _draw_flight(n: int, rise: float, rx: float, ang: float, rsc: float) -> void:
	var base := _rocket_base(_pad_slot(int(desc.pad_index)))
	_xf()
	if _p < 0.4 and _boom_t < 0.0 and _stage != "count":
		for i in 2:
			_puffs.append({"x": base.x + randf_range(-26, 26), "y": base.y - 4.0, "vx": randf_range(-2.4, 2.4), "vy": randf_range(-1.0, -0.2), "r": randf_range(9, 16), "life": 1.0})
	for q in _puffs:
		q.x += q.vx
		q.y += q.vy
		q.r += 0.6
		q.life -= 0.012
	_puffs = _puffs.filter(func(q): return q.life > 0.0)
	for q in _puffs:
		draw_circle(Vector2(q.x, q.y), q.r, Color(1, 1, 1, q.life * 0.7))
	if _boom_t < 0.0:
		if _p < 0.3 and _stage != "count":
			draw_circle(base, 56.0, Color(1.0, 0.7, 0.3, 0.28 * (1.0 - _p / 0.3)))
		_draw_rocket_at(base + Vector2(rx, -rise), desc.r.type, rsc, (0.5 if _ignite else 0.0) if _stage == "count" else 1.0, ang)
	else:
		var bx := base.x + 90.0 * _p_fail * _p_fail
		var by := base.y - 1500.0 * pow(_p_fail, 1.8)
		for q in _boom_parts:
			var px: float = bx + q.vx * _boom_t * 90.0
			var py: float = by + q.vy * _boom_t * 90.0 + 130.0 * _boom_t * _boom_t
			var col: Color = q.c
			col.a = clampf(1.0 - _boom_t / 1.8, 0.0, 1.0)
			draw_circle(Vector2(px, py), q.r * (1.0 + _boom_t), col)
		if _boom_t < 0.25:
			draw_circle(Vector2(bx, by), 70.0 + _boom_t * 280.0, Color(1.0, 0.95, 0.8, 0.9 - _boom_t * 3.4))
	_xf()


# ---------- nhãn, mây, thời tiết ----------

func _chip(sp: Vector2, text: String, col: Color = Color(0, 0, 0, 0)) -> void:
	var fs := 13
	var tw := _disp.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 18.0
	var rc := Rect2(clampf(sp.x - tw * 0.5, 4.0, maxf(4.0, size.x - tw - 4.0)), sp.y - 12.0, tw, 24.0)
	draw_style_box(_chip_sb, rc)
	draw_string(_disp, Vector2(rc.position.x + 9.0, rc.position.y + 17.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col if col.a > 0.0 else UIKit.INK)


func _draw_labels() -> void:
	var s: Dictionary = Game.s
	var st: int = int(s.land.stage)
	for i in s.pads.size():
		var pad: Dictionary = s.pads[i]
		var txt := "Bệ %s · cấp %d" % [pad.name, pad.lvl]
		if pad.busy > 0:
			txt += " · bận %dn" % pad.busy
		_chip(_s(_front(_pad_slot(i))) + Vector2(0, 16.0 * _sc + 24.0), txt)
	# Nhãn cải tạo đất (luôn hiện khi còn lô để cải tạo).
	if st < 2:
		var L: Dictionary = GameData.LAND[st + 1]
		if int(s.land.left) > 0:
			var da := _digger_at()
			_chip(_s(_iso(da.x + 0.5, da.y + 0.8, 0.0)) + Vector2(0, 30), "Cải tạo %s · còn %dn" % [L.short, int(s.land.left)], UIKit.WARN)
		else:
			var blk: String = Game.reclaim_blocked()
			var cr := _eff
			_chip(_s(_iso(cr.end.x + 0.9, cr.get_center().y, 0.0)) + Vector2(0, 34), "Mở rộng %s" % L.short, UIKit.BAD if blk != "" else UIKit.INK)
	# Công trình / ô trống: không dán nhãn lên cảnh, chạm vào sẽ hiện menu nổi (tên, cấp, giá).


func _draw_clouds(wx: String, a: float) -> void:
	if a > 0.85:
		return
	var drift := 0.0 if _reduce_motion else _t * (3.0 if wx == "wind" else 1.0)
	for c in _clouds:
		var x: float = fposmod(c.x * (size.x + 300.0) + drift * c.v, size.x + 300.0) - 150.0
		var y: float = c.y * size.y
		var col := Color(1, 1, 1, 0.6)
		if wx == "wind":
			col = Color(0.93, 0.96, 0.98, 0.6)
		if wx == "storm":
			col = Color(0.4, 0.46, 0.54, 0.92)
		col.a *= 1.0 - a
		var k: float = c.s * (1.45 if wx == "storm" else 1.0)
		for e in [[0.0, 0.0, 60.0, 18.0], [-34.0, 7.0, 40.0, 14.0], [36.0, 6.0, 44.0, 15.0]]:
			draw_set_transform_matrix(Transform2D(0.0, Vector2(e[2] * k, e[3] * k), 0.0, Vector2(x + e[0] * k, y + e[1] * k)))
			draw_circle(Vector2.ZERO, 1.0, col)
		_screen_space()


func _draw_weather(wx: String, a: float) -> void:
	if wx == "storm" and a < 0.6:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.1, 0.18, 0.3 * (1.0 - a)))
		var off := 0.0 if _reduce_motion else fposmod(_t * 30.0, 40.0)
		for i in 70:
			var rx2 := float((i * 53) % int(maxf(size.x, 1.0)))
			var ry := fposmod(i * 37.0 + off * 8.0, size.y)
			draw_line(Vector2(rx2, ry), Vector2(rx2 - 5, ry + 15), Color(0.75, 0.85, 0.95, 0.4), 1.6)
		if not _reduce_motion and fposmod(_t, 7.0) < 0.12:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.9, 0.95, 1.0, 0.24))
	elif wx == "wind" and a < 0.6 and not _reduce_motion:
		for i in 16:
			var x: float = fposmod(float(i * 211) + _t * 260.0, size.x + 200.0) - 100.0
			var y: float = fposmod(float(i * 137), size.y)
			draw_line(Vector2(x, y), Vector2(x + 46.0, y), Color(1, 1, 1, 0.3), 2.0)


# ---------- HUD khi bay ----------

func _phase(p: float) -> String:
	var ph := [[0.0, "Cất cánh"], [0.12, "Max-Q"], [0.3, "Tách tầng 1"], [0.5, "Thả mũ chắn"], [0.72, "Đốt đưa lên quỹ đạo"], [0.95, "Tách tải trọng"]]
	var s: String = ph[0][1]
	for x in ph:
		if p >= x[0]:
			s = x[1]
	return s


func _draw_hud() -> void:
	var o: Dictionary = GameData.ORB[desc.c.orbit]
	var p := _p
	var sec := roundi(p * (540.0 + desc.c.orbit * 900.0))
	var alt: float = o.alt * pow(p, 2.2)
	var vel: float = o.vel * smoothstep(0.0, 1.0, pow(p, 0.8))
	var ink := UIKit.INK
	draw_style_box(_chip_sb, Rect2(12, 12, 250, 108))
	draw_string(_mono, Vector2(24, 36), "T+ %02d:%02d" % [sec / 60, sec % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
	draw_string(_mono, Vector2(24, 58), "ĐỘ CAO %s km" % _thousands(roundi(alt)), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
	draw_string(_mono, Vector2(24, 80), "VẬN TỐC %.1f km/s" % vel, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
	var st := "MẤT TÍN HIỆU" if _boom_t >= 0.0 else _phase(p).to_upper()
	draw_string(_mono, Vector2(24, 104), st, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UIKit.BAD if _boom_t >= 0.0 else UIKit.ACCENT)
	var big := clampf(size.y * 0.13, 40.0, 84.0)
	var mid := size.y * 0.32
	if _stage == "count":
		var n := ceili(3.0 - _le / 0.8)
		_outlined(str(n) if n > 0 else "KHỞI ĐỘNG", Vector2(0, mid), big, Color.WHITE)
	elif _end_t >= 0.0:
		_outlined("VÀO QUỸ ĐẠO " + o.label.to_upper(), Vector2(0, mid), big * 0.4, Color.html("#7ee08f"))
	elif _boom_t >= 0.0:
		_outlined(String(desc.out.cause).to_upper(), Vector2(0, mid), big * 0.4, Color.html("#ff7a65"))
	var note := ("x%d" % int(time_scale)) if time_scale > 1.0 else "chạm để tua nhanh"
	draw_string(_mono, Vector2(size.x - 220, 30), note, HORIZONTAL_ALIGNMENT_RIGHT, 208, 14, Color(1, 1, 1, 0.9))


func _outlined(text: String, pos: Vector2, fs: float, col: Color) -> void:
	var o := 3
	for d in [Vector2(o, 0), Vector2(-o, 0), Vector2(0, o), Vector2(0, -o), Vector2(o, o), Vector2(-o, -o), Vector2(o, -o), Vector2(-o, o)]:
		draw_string(_disp, pos + d + Vector2(0, fs), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, int(fs), INK)
	draw_string(_disp, pos + Vector2(0, fs), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, int(fs), col)


func _thousands(v: int) -> String:
	var s := str(v)
	var out := ""
	var cnt := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		cnt += 1
		if cnt % 3 == 0 and i > 0:
			out = "." + out
	return out
