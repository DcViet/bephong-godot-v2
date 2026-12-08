class_name IconView
extends Control
## Ô vẽ một biểu tượng (Icons.draw), hình một khám phá, hoặc một ảnh bất kỳ của bộ hình (tàu, hành tinh, kiện hàng).

var kind: String = "coin":
	set(v):
		kind = v
		queue_redraw()
var color: Color = Color.WHITE:
	set(v):
		color = v
		queue_redraw()
## Khác "" thì vẽ hình khám phá kiểu này (vẽ bằng mã) thay cho biểu tượng.
var item_kind: String = ""
var unknown: bool = false
## Khác null thì vẽ ảnh này, thu vừa ô và giữ tỉ lệ; `unknown` thì chỉ vẽ bóng của ảnh.
var texture: Texture2D = null:
	set(v):
		texture = v
		queue_redraw()
## Màu đĩa tròn phía sau (alpha 0 = không vẽ).
var disc: Color = Color(0, 0, 0, 0)


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func make(icon: String, px: float, col: Color = Color.WHITE) -> IconView:
	var v := IconView.new()
	v.kind = icon
	v.color = col
	v.custom_minimum_size = Vector2(px, px)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


## Ô vẽ một ảnh của bộ hình, cỡ `box` (ảnh cao hẹp như tàu thì cho ô cao hơn rộng).
static func make_tex(tex: Texture2D, box: Vector2) -> IconView:
	var v := IconView.new()
	v.texture = tex
	v.custom_minimum_size = box
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


## Hình một mẫu vật (từ GameData.item): có ảnh trong bộ hình thì dùng ảnh, chưa có thì vẽ bằng mã theo kiểu và màu.
static func make_item(it: Dictionary, px: float, hidden: bool = false) -> IconView:
	var v := IconView.new()
	v.item_kind = String(it.kind)
	v.color = it.color
	v.unknown = hidden
	var art := String(it.get("art", ""))
	if art != "":
		v.texture = Art.tex(art)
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
	if texture != null:
		# Thu ảnh vừa ô, giữ tỉ lệ. Có đĩa nền thì ảnh nằm gọn trong đĩa.
		var box := size if disc.a <= 0.0 else Vector2(s, s) * 1.2
		var ts := texture.get_size()
		var k := minf(box.x / ts.x, box.y / ts.y)
		var rc := Rect2(c - ts * k * 0.5, ts * k)
		draw_texture_rect(texture, rc, false, Color(0.05, 0.14, 0.22, 0.34) if unknown else Color.WHITE)
		if unknown:
			_question(c, s)
	elif item_kind != "":
		Icons.draw_item(self, item_kind, c, s * 0.9, color, unknown)
		if unknown:
			_question(c, s)
	else:
		Icons.draw(self, kind, c, s, color)


func _question(c: Vector2, s: float) -> void:
	var f := UIKit.bold()
	var fs := int(s * 0.42)
	draw_string(f, c + Vector2(-s * 0.5, fs * 0.36), "?", HORIZONTAL_ALIGNMENT_CENTER, s, fs, Color(1, 1, 1, 0.85))
