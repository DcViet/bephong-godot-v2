class_name IconView
extends Control
## Ô vẽ một biểu tượng (Icons.draw) hoặc hình một khám phá (Icons.draw_item).

var kind: String = "coin":
	set(v):
		kind = v
		queue_redraw()
var color: Color = Color.WHITE:
	set(v):
		color = v
		queue_redraw()
## Khác "" thì vẽ hình khám phá kiểu này thay cho biểu tượng.
var item_kind: String = ""
var unknown: bool = false
## Màu đĩa tròn phía sau (alpha 0 = không vẽ).
var disc: Color = Color(0, 0, 0, 0)


static func make(icon: String, px: float, col: Color = Color.WHITE) -> IconView:
	var v := IconView.new()
	v.kind = icon
	v.color = col
	v.custom_minimum_size = Vector2(px, px)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func make_item(it: Dictionary, px: float, hidden: bool = false) -> IconView:
	var v := IconView.new()
	v.item_kind = String(it.kind)
	v.color = it.color
	v.unknown = hidden
	v.custom_minimum_size = Vector2(px, px)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func _draw() -> void:
	var c := size * 0.5
	var s := minf(size.x, size.y)
	if disc.a > 0.0:
		draw_circle(c, s * 0.5, disc)
		s *= 0.62
	if item_kind != "":
		Icons.draw_item(self, item_kind, c, s * 0.9, color, unknown)
		if unknown:
			var f := UIKit.bold()
			var fs := int(s * 0.42)
			draw_string(f, c + Vector2(-s * 0.5, fs * 0.36), "?", HORIZONTAL_ALIGNMENT_CENTER, s, fs, Color(1, 1, 1, 0.85))
	else:
		Icons.draw(self, kind, c, s, color)
