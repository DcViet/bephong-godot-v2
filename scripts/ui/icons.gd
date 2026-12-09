class_name Icons
extends RefCounted
## Biểu tượng giao diện và hình các khám phá. Biểu tượng nào có ảnh trong bộ hình (Art.ICONS) thì vẽ ảnh;
## còn lại (dấu tích, dấu đóng, mũi tên…) và các mẫu vật chưa có ảnh thì vẽ bằng mã.
## Mọi hình vẽ trong ô vuông cạnh `s` tâm `c`; toạ độ trong mã chuẩn hoá về [−0,5 … 0,5].
## Nơi gọi phải đặt texture_filter có mipmap (IconView, RoundButton và hai cảnh đã đặt): ảnh gốc hơn 200 px, vẽ ra chỉ vài chục px.

## Ảnh vẽ to hơn ô của biểu tượng vẽ bằng mã một chút: ảnh nhiều chi tiết, cùng cỡ thì trông nhỏ hơn.
const PAINT_GROW := 1.16

static func _pts(c: Vector2, s: float, arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in arr:
		out.append(c + (p as Vector2) * s)
	return out


static func _poly(ci: CanvasItem, c: Vector2, s: float, arr: Array, col: Color) -> void:
	ci.draw_colored_polygon(_pts(c, s, arr), col)


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 20) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


static func _line(ci: CanvasItem, c: Vector2, s: float, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	ci.draw_line(c + a * s, c + b * s, col, w * s, true)
	ci.draw_circle(c + a * s, w * s * 0.5, col)
	ci.draw_circle(c + b * s, w * s * 0.5, col)


## Biểu tượng giao diện. `col` là màu chính của biểu tượng vẽ bằng mã; biểu tượng có ảnh giữ màu của ảnh, chỉ lấy độ trong của `col`.
static func draw(ci: CanvasItem, kind: String, c: Vector2, s: float, col: Color = Color.WHITE) -> void:
	var tex := Art.icon(kind)
	if tex != null:
		var d := s * PAINT_GROW
		ci.draw_texture_rect(tex, Rect2(c - Vector2(d, d) * 0.5, Vector2(d, d)), false, Color(1, 1, 1, col.a))
		return
	var dk := Color(col.r * 0.45, col.g * 0.5, col.b * 0.55, col.a)
	match kind:
		"coin":
			ci.draw_circle(c, s * 0.5, Color.html("#d98a0a"))
			ci.draw_circle(c, s * 0.42, Color.html("#ffc83d"))
			ci.draw_circle(c + Vector2(-0.04, -0.04) * s, s * 0.26, Color.html("#ffe07a"))
		"gem":
			_poly(ci, c, s, [Vector2(-0.3, -0.42), Vector2(0.3, -0.42), Vector2(0.5, -0.1), Vector2(0, 0.5), Vector2(-0.5, -0.1)], Color.html("#f0409a"))
			_poly(ci, c, s, [Vector2(-0.3, -0.42), Vector2(0.3, -0.42), Vector2(0.18, -0.1), Vector2(-0.18, -0.1)], Color.html("#ff9cc8"))
			_poly(ci, c, s, [Vector2(-0.18, -0.1), Vector2(0.18, -0.1), Vector2(0, 0.5)], Color.html("#ff6fb3"))
		"box":
			_poly(ci, c, s, [Vector2(-0.4, -0.18), Vector2(0.4, -0.18), Vector2(0.4, 0.44), Vector2(-0.4, 0.44)], col)
			_poly(ci, c, s, [Vector2(-0.48, -0.42), Vector2(0.48, -0.42), Vector2(0.48, -0.2), Vector2(-0.48, -0.2)], col)
			_poly(ci, c, s, [Vector2(-0.12, -0.06), Vector2(0.12, -0.06), Vector2(0.12, 0.08), Vector2(-0.12, 0.08)], dk)
		"phone":
			_poly(ci, c, s, [Vector2(-0.26, -0.5), Vector2(0.26, -0.5), Vector2(0.3, -0.44), Vector2(0.3, 0.44), Vector2(0.26, 0.5), Vector2(-0.26, 0.5), Vector2(-0.3, 0.44), Vector2(-0.3, -0.44)], col)
			_poly(ci, c, s, [Vector2(-0.21, -0.38), Vector2(0.21, -0.38), Vector2(0.21, 0.28), Vector2(-0.21, 0.28)], dk)
			ci.draw_circle(c + Vector2(0, 0.39) * s, s * 0.05, dk)
		"rocket":
			_poly(ci, c, s, [Vector2(-0.12, 0.3), Vector2(0.12, 0.3), Vector2(0, 0.52)], Color.html("#ff8a3d"))
			_poly(ci, c, s, [Vector2(-0.19, 0.02), Vector2(-0.4, 0.38), Vector2(-0.19, 0.3)], col)
			_poly(ci, c, s, [Vector2(0.19, 0.02), Vector2(0.4, 0.38), Vector2(0.19, 0.3)], col)
			_poly(ci, c, s, [Vector2(0, -0.52), Vector2(0.15, -0.3), Vector2(0.2, -0.1), Vector2(0.2, 0.3), Vector2(-0.2, 0.3), Vector2(-0.2, -0.1), Vector2(-0.15, -0.3)], col)
			ci.draw_circle(c + Vector2(0, -0.1) * s, s * 0.09, dk)
		"wrench":
			_line(ci, c, s, Vector2(-0.32, 0.34), Vector2(0.12, -0.1), col, 0.17)
			ci.draw_circle(c + Vector2(0.2, -0.2) * s, s * 0.24, col)
			ci.draw_circle(c + Vector2(0.32, -0.32) * s, s * 0.12, dk)
		"flag":
			_line(ci, c, s, Vector2(-0.3, -0.42), Vector2(-0.3, 0.44), col, 0.1)
			_poly(ci, c, s, [Vector2(-0.26, -0.44), Vector2(0.42, -0.22), Vector2(-0.26, 0.02)], col)
		"book":
			_poly(ci, c, s, [Vector2(-0.48, -0.36), Vector2(-0.04, -0.28), Vector2(-0.04, 0.42), Vector2(-0.48, 0.34)], col)
			_poly(ci, c, s, [Vector2(0.48, -0.36), Vector2(0.04, -0.28), Vector2(0.04, 0.42), Vector2(0.48, 0.34)], col)
		"check":
			_line(ci, c, s, Vector2(-0.34, 0.02), Vector2(-0.1, 0.28), col, 0.16)
			_line(ci, c, s, Vector2(-0.1, 0.28), Vector2(0.36, -0.28), col, 0.16)
		"close":
			_line(ci, c, s, Vector2(-0.28, -0.28), Vector2(0.28, 0.28), col, 0.15)
			_line(ci, c, s, Vector2(0.28, -0.28), Vector2(-0.28, 0.28), col, 0.15)
		"plus":
			_line(ci, c, s, Vector2(-0.3, 0), Vector2(0.3, 0), col, 0.15)
			_line(ci, c, s, Vector2(0, -0.3), Vector2(0, 0.3), col, 0.15)
		"left":
			_line(ci, c, s, Vector2(0.14, -0.3), Vector2(-0.16, 0), col, 0.15)
			_line(ci, c, s, Vector2(-0.16, 0), Vector2(0.14, 0.3), col, 0.15)
		"right":
			_line(ci, c, s, Vector2(-0.14, -0.3), Vector2(0.16, 0), col, 0.15)
			_line(ci, c, s, Vector2(0.16, 0), Vector2(-0.14, 0.3), col, 0.15)
		"lock":
			ci.draw_arc(c + Vector2(0, -0.08) * s, s * 0.2, PI, TAU, 12, col, s * 0.11, true)
			_poly(ci, c, s, [Vector2(-0.32, -0.08), Vector2(0.32, -0.08), Vector2(0.32, 0.44), Vector2(-0.32, 0.44)], col)
			ci.draw_circle(c + Vector2(0, 0.16) * s, s * 0.07, dk)
		"star":
			var st: Array = []
			for i in 10:
				var r := 0.5 if i % 2 == 0 else 0.22
				var a := -PI * 0.5 + TAU * float(i) / 10.0
				st.append(Vector2(cos(a), sin(a)) * r)
			_poly(ci, c, s, st, col)
		"flame":
			_poly(ci, c, s, [Vector2(0, -0.5), Vector2(0.3, -0.05), Vector2(0.32, 0.22), Vector2(0.16, 0.44), Vector2(-0.16, 0.44), Vector2(-0.32, 0.22), Vector2(-0.3, -0.05)], Color.html("#ff8a3d"))
			_poly(ci, c, s, [Vector2(0, -0.12), Vector2(0.15, 0.14), Vector2(0.1, 0.38), Vector2(-0.1, 0.38), Vector2(-0.15, 0.14)], Color.html("#ffe08a"))
		"shield":
			_poly(ci, c, s, [Vector2(-0.38, -0.42), Vector2(0.38, -0.42), Vector2(0.38, 0.06), Vector2(0, 0.5), Vector2(-0.38, 0.06)], Color.html("#4a9be8"))
			_poly(ci, c, s, [Vector2(0, -0.3), Vector2(0.24, -0.3), Vector2(0.24, 0.02), Vector2(0, 0.32)], Color.html("#8ec8ff"))
		"chip":
			for k in 3:
				var o := (float(k) - 1.0) * 0.2
				_line(ci, c, s, Vector2(o, -0.46), Vector2(o, 0.46), Color.html("#9fb3c8"), 0.07)
				_line(ci, c, s, Vector2(-0.46, o), Vector2(0.46, o), Color.html("#9fb3c8"), 0.07)
			_poly(ci, c, s, [Vector2(-0.32, -0.32), Vector2(0.32, -0.32), Vector2(0.32, 0.32), Vector2(-0.32, 0.32)], Color.html("#2fb37a"))
			_poly(ci, c, s, [Vector2(-0.14, -0.14), Vector2(0.14, -0.14), Vector2(0.14, 0.14), Vector2(-0.14, 0.14)], Color.html("#bff5d8"))
		"cube":
			# Khối ép (BPL mục 4.4): khối lập phương nhìn chéo, ba mặt ba độ sáng. Vẽ bằng mã cho tới khi có ảnh.
			var steel := Color.html("#9aa0a6")
			_poly(ci, c, s, [Vector2(0, -0.46), Vector2(0.42, -0.24), Vector2(0, -0.02), Vector2(-0.42, -0.24)], steel.lightened(0.3))
			_poly(ci, c, s, [Vector2(-0.42, -0.24), Vector2(0, -0.02), Vector2(0, 0.46), Vector2(-0.42, 0.24)], steel)
			_poly(ci, c, s, [Vector2(0.42, -0.24), Vector2(0, -0.02), Vector2(0, 0.46), Vector2(0.42, 0.24)], steel.darkened(0.25))
			_poly(ci, c, s, [Vector2(-0.42, 0.02), Vector2(0, 0.24), Vector2(0, 0.32), Vector2(-0.42, 0.1)], Color.html("#a9694a"))
			_poly(ci, c, s, [Vector2(0.42, 0.02), Vector2(0, 0.24), Vector2(0, 0.32), Vector2(0.42, 0.1)], Color.html("#7a4a34"))
		"avatar":
			ci.draw_circle(c, s * 0.5, Color.html("#f4f1e8"))
			ci.draw_colored_polygon(_ellipse(c + Vector2(0, -0.02) * s, s * 0.34, s * 0.26), Color.html("#17324a"))
			ci.draw_colored_polygon(_ellipse(c + Vector2(-0.12, -0.1) * s, s * 0.1, s * 0.06), Color(1, 1, 1, 0.55))
			_poly(ci, c, s, [Vector2(-0.2, 0.34), Vector2(0.2, 0.34), Vector2(0.14, 0.46), Vector2(-0.14, 0.46)], Color.html("#e26645"))
		"capsule":
			_poly(ci, c, s, [Vector2(-0.2, -0.36), Vector2(0.2, -0.36), Vector2(0.44, 0.3), Vector2(-0.44, 0.3)], col)
			_poly(ci, c, s, [Vector2(-0.44, 0.3), Vector2(0.44, 0.3), Vector2(0.36, 0.44), Vector2(-0.36, 0.44)], Color.html("#e26645"))
			ci.draw_circle(c + Vector2(0, -0.06) * s, s * 0.1, dk)
		"fuel":
			# Giọt nhiên liệu (NP): thân tròn, đỉnh nhọn, một vệt sáng.
			var drop := Color.html("#3fa9f5") if col == Color.WHITE else col
			ci.draw_circle(c + Vector2(0, 0.14) * s, s * 0.3, drop)
			_poly(ci, c, s, [Vector2(0, -0.48), Vector2(0.26, 0.0), Vector2(-0.26, 0.0)], drop)
			ci.draw_circle(c + Vector2(-0.1, 0.2) * s, s * 0.08, Color(1, 1, 1, 0.7 * col.a))
		"wind":
			# Gió (NP): ba vệt ngang, hai vệt ngoài cuộn lại ở đầu.
			_line(ci, c, s, Vector2(-0.42, -0.2), Vector2(0.14, -0.2), col, 0.11)
			ci.draw_arc(c + Vector2(0.14, -0.32) * s, s * 0.12, -PI * 0.5, PI * 0.5, 10, col, s * 0.11, true)
			_line(ci, c, s, Vector2(-0.42, 0.02), Vector2(0.4, 0.02), col, 0.11)
			_line(ci, c, s, Vector2(-0.42, 0.24), Vector2(0.06, 0.24), col, 0.11)
			ci.draw_arc(c + Vector2(0.06, 0.36) * s, s * 0.12, -PI * 0.5, PI * 0.5, 10, col, s * 0.11, true)
		_:
			ci.draw_circle(c, s * 0.3, col)


## Hình một khám phá theo kiểu và màu. `unknown` = chưa tìm thấy: chỉ vẽ bóng mờ.
static func draw_item(ci: CanvasItem, kind: String, c: Vector2, s: float, col: Color, unknown: bool = false) -> void:
	var shade := Color(0.09, 0.2, 0.3, 0.28)
	var base := shade if unknown else col
	var lite := shade if unknown else col.lightened(0.35)
	var dark := shade if unknown else col.darkened(0.3)
	var metal := shade if unknown else Color.html("#b9c4d0")
	match kind:
		"rock":
			_poly(ci, c, s, [Vector2(-0.44, 0.1), Vector2(-0.3, -0.26), Vector2(0.02, -0.42), Vector2(0.36, -0.24), Vector2(0.46, 0.12), Vector2(0.24, 0.4), Vector2(-0.22, 0.42)], base)
			_poly(ci, c, s, [Vector2(-0.3, -0.26), Vector2(0.02, -0.42), Vector2(0.36, -0.24), Vector2(0.06, -0.08)], lite)
			_poly(ci, c, s, [Vector2(0.06, -0.08), Vector2(0.36, -0.24), Vector2(0.46, 0.12), Vector2(0.24, 0.4)], dark)
		"crystal":
			_poly(ci, c, s, [Vector2(0, -0.5), Vector2(0.26, -0.2), Vector2(0.26, 0.22), Vector2(0, 0.5), Vector2(-0.26, 0.22), Vector2(-0.26, -0.2)], base)
			_poly(ci, c, s, [Vector2(0, -0.5), Vector2(0.26, -0.2), Vector2(0, -0.06), Vector2(-0.26, -0.2)], lite)
			_poly(ci, c, s, [Vector2(0, -0.06), Vector2(0.26, -0.2), Vector2(0.26, 0.22), Vector2(0, 0.5)], dark)
		"jar":
			var glass := shade if unknown else Color(0.86, 0.94, 1.0, 0.85)
			_poly(ci, c, s, [Vector2(-0.3, -0.28), Vector2(0.3, -0.28), Vector2(0.36, -0.14), Vector2(0.36, 0.38), Vector2(0.28, 0.48), Vector2(-0.28, 0.48), Vector2(-0.36, 0.38), Vector2(-0.36, -0.14)], glass)
			if not unknown:
				_poly(ci, c, s, [Vector2(-0.31, 0.02), Vector2(0.31, 0.02), Vector2(0.31, 0.36), Vector2(0.25, 0.43), Vector2(-0.25, 0.43), Vector2(-0.31, 0.36)], base)
				_poly(ci, c, s, [Vector2(-0.31, 0.02), Vector2(0.31, 0.02), Vector2(0.31, 0.1), Vector2(-0.31, 0.1)], lite)
			_poly(ci, c, s, [Vector2(-0.26, -0.48), Vector2(0.26, -0.48), Vector2(0.26, -0.28), Vector2(-0.26, -0.28)], metal)
		"sat":
			var panel := shade if unknown else Color.html("#3566c8")
			_poly(ci, c, s, [Vector2(-0.5, -0.14), Vector2(-0.2, -0.14), Vector2(-0.2, 0.2), Vector2(-0.5, 0.2)], panel)
			_poly(ci, c, s, [Vector2(0.5, -0.14), Vector2(0.2, -0.14), Vector2(0.2, 0.2), Vector2(0.5, 0.2)], panel)
			_poly(ci, c, s, [Vector2(-0.18, -0.26), Vector2(0.18, -0.26), Vector2(0.18, 0.32), Vector2(-0.18, 0.32)], base)
			_poly(ci, c, s, [Vector2(-0.18, -0.26), Vector2(0.18, -0.26), Vector2(0.18, -0.12), Vector2(-0.18, -0.12)], lite)
			_line(ci, c, s, Vector2(0, -0.26), Vector2(0.12, -0.46), metal, 0.05)
			ci.draw_circle(c + Vector2(0.12, -0.46) * s, s * 0.06, metal)
		"part":
			for i in 8:
				var a := TAU * float(i) / 8.0
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * s * 0.36, s * 0.1, base)
			ci.draw_circle(c, s * 0.34, base)
			ci.draw_circle(c, s * 0.22, lite)
			ci.draw_circle(c, s * 0.1, dark)
		"ice":
			_poly(ci, c, s, [Vector2(-0.4, 0.44), Vector2(-0.26, -0.2), Vector2(-0.1, 0.1), Vector2(0.04, -0.5), Vector2(0.2, 0.06), Vector2(0.34, -0.14), Vector2(0.42, 0.44)], base)
			_poly(ci, c, s, [Vector2(0.04, -0.5), Vector2(0.2, 0.06), Vector2(0.1, 0.44), Vector2(-0.02, 0.44)], lite)
		"probe":
			_line(ci, c, s, Vector2(-0.2, 0.2), Vector2(-0.38, 0.46), metal, 0.06)
			_line(ci, c, s, Vector2(0.2, 0.2), Vector2(0.38, 0.46), metal, 0.06)
			_poly(ci, c, s, [Vector2(-0.18, -0.34), Vector2(0.18, -0.34), Vector2(0.38, 0.24), Vector2(-0.38, 0.24)], base)
			_poly(ci, c, s, [Vector2(-0.18, -0.34), Vector2(0.18, -0.34), Vector2(0.24, -0.16), Vector2(-0.24, -0.16)], lite)
			ci.draw_circle(c + Vector2(0, 0.04) * s, s * 0.1, dark)
			_line(ci, c, s, Vector2(0, -0.34), Vector2(0, -0.5), metal, 0.05)
		"flag":
			_poly(ci, c, s, [Vector2(-0.4, 0.46), Vector2(-0.2, 0.3), Vector2(0.14, 0.28), Vector2(0.4, 0.46)], shade if unknown else Color.html("#8a8f98"))
			_line(ci, c, s, Vector2(-0.14, -0.46), Vector2(-0.14, 0.34), metal, 0.06)
			_poly(ci, c, s, [Vector2(-0.12, -0.46), Vector2(0.42, -0.46), Vector2(0.42, -0.08), Vector2(-0.12, -0.08)], base)
			if not unknown:
				_poly(ci, c, s, [Vector2(-0.12, -0.34), Vector2(0.42, -0.34), Vector2(0.42, -0.2), Vector2(-0.12, -0.2)], Color.html("#e26645"))
		"alien":
			for i in 3:
				var o := (float(i) - 1.0) * 0.24
				_line(ci, c, s, Vector2(o, 0.16), Vector2(o * 1.5, 0.46), base, 0.1)
			ci.draw_colored_polygon(_ellipse(c + Vector2(0, -0.08) * s, s * 0.4, s * 0.36), base)
			ci.draw_colored_polygon(_ellipse(c + Vector2(-0.12, -0.22) * s, s * 0.14, s * 0.08), lite)
			if not unknown:
				ci.draw_circle(c + Vector2(0.02, -0.06) * s, s * 0.18, Color.WHITE)
				ci.draw_circle(c + Vector2(0.06, -0.04) * s, s * 0.09, Color.html("#17324a"))
		_:
			ci.draw_circle(c, s * 0.36, base)
