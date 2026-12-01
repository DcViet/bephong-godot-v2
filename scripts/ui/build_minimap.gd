class_name BuildMinimap
extends Control
## Bản đồ nhỏ ("radar") ở đầu thanh xây dựng, vẽ từ chính gói bản đồ: nền theo màu địa hình của tileset,
## vùng đã giải tỏa, lô đang cải tạo và các chỗ đặt công trình. Chỉ cắt theo `Bounds` của bản đồ (vùng quanh căn cứ).
## Chỉ đọc Game và GameMap.


func _init() -> void:
	custom_minimum_size = Vector2(0, 112)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Hộp bao (theo toạ độ iso đơn vị) của vùng cắt: u = gx − gy, v = (gx + gy) / 2.
func _extent(crop: Rect2i) -> Rect2:
	var u0 := float(crop.position.x - crop.end.y)
	var u1 := float(crop.end.x - crop.position.y)
	var v0 := float(crop.position.x + crop.position.y) * 0.5
	var v1 := float(crop.end.x + crop.end.y) * 0.5
	return Rect2(u0, v0, u1 - u0, v1 - v0)


## Ô lưới (gx, gy) → điểm trong khung (cùng phép chiếu 2:1 với cảnh chính, co vừa khung).
func _p(g: Vector2, ext: Rect2) -> Vector2:
	var s := minf(size.x / ext.size.x, size.y / ext.size.y)
	var o := Vector2((size.x - ext.size.x * s) * 0.5, (size.y - ext.size.y * s) * 0.5)
	return o + Vector2((g.x - g.y - ext.position.x) * s, ((g.x + g.y) * 0.5 - ext.position.y) * s)


func _poly(r: Rect2, ext: Rect2) -> PackedVector2Array:
	return PackedVector2Array([_p(r.position, ext), _p(Vector2(r.end.x, r.position.y), ext), _p(r.end, ext), _p(Vector2(r.position.x, r.end.y), ext)])


func _fill(r: Rect2, ext: Rect2, fill: Color, line: Color = Color(0, 0, 0, 0)) -> void:
	var pts := _poly(r, ext)
	draw_colored_polygon(pts, fill)
	if line.a > 0.0:
		var ln := pts.duplicate()
		ln.append(pts[0])
		draw_polyline(ln, line, 1.5)


func _draw() -> void:
	var s: Dictionary = Game.s
	if s.is_empty():
		return
	var m := GameMap.load_map(GameData.MAP_ID)
	if m == null:
		return
	draw_style_box(UIKit.flat(Color.html("#3b434c"), UIKit.NAVY_LINE, 2, 8), Rect2(Vector2.ZERO, size))
	var crop := m.bounds
	var ext := _extent(crop)
	# Nền địa hình: các đoạn ô cùng mẫu, cắt theo vùng nhìn.
	for y in range(crop.position.y, crop.end.y):
		for run in m.row_runs(y):
			var r: Vector3i = run
			var x0 := maxi(r.x, crop.position.x)
			var x1 := mini(r.y, crop.end.x)
			if x1 > x0:
				_fill(Rect2(float(x0), float(y), float(x1 - x0), 1.0), ext, m.tileset.color_of(r.z))
	var st: int = int(s.land.stage)
	_fill(m.stage_rect(st), ext, m.tileset.color_of_terrain("Slab"), Color(0.98, 0.8, 0.12, 0.9))
	if int(s.land.left) > 0:
		var pts := _poly(m.stage_rect(int(s.land.target)), ext)
		for i in 4:
			draw_dashed_line(pts[i], pts[(i + 1) % 4], UIKit.IGNITE, 1.8, 5.0)
	var f_: Dictionary = s.fac
	_fill(m.slot("ctrl"), ext, Color.html("#f4f8ff"), UIKit.NAVY_LINE)
	var sel: Dictionary = Game.current_sel()
	for i in 3:
		var r: Rect2 = m.slot("pad%d" % (i + 1))
		if i < s.pads.size():
			var chosen: bool = not sel.p.is_empty() and sel.p.id == s.pads[i].id
			_fill(r, ext, Color.html("#ffb347") if not chosen else Color.html("#ff8a1f"), UIKit.NAVY_LINE if not chosen else Color.WHITE)
		elif st >= 1:
			_fill(r, ext, Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.5))
	for k in ["asm", "shop", "wx", "fuel"]:
		if int(f_[k]) > 0:
			_fill(m.slot(k), ext, Color.html("#4aa3ff"), UIKit.NAVY_LINE)
		elif st >= 1:
			_fill(m.slot(k), ext, Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.5))
