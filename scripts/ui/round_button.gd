class_name RoundButton
extends Control
## Nút tròn mờ kiểu "Creatures of the Deep": đĩa kính, biểu tượng trắng, chữ nhỏ bên dưới (số lượng, tên).

signal pressed

var icon: String = "box":
	set(v):
		icon = v
		queue_redraw()
var caption: String = "":
	set(v):
		caption = v
		queue_redraw()
var diameter: float = 54.0
## Màu đĩa; mặc định là kính mờ. Nút hành động chính dùng màu cam.
var fill: Color = UIKit.GLASS
var icon_color: Color = Color.WHITE
## Chấm đỏ báo có việc (nhiệm vụ xong, hàng chờ bán).
var badge: bool = false:
	set(v):
		badge = v
		queue_redraw()

var _down := false
var _hover := false


static func make(icon_name: String, d: float = 54.0, fill_col: Color = UIKit.GLASS) -> RoundButton:
	var b := RoundButton.new()
	b.icon = icon_name
	b.diameter = d
	b.fill = fill_col
	b.custom_minimum_size = Vector2(d + 8.0, d + 26.0)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS    # biểu tượng là ảnh lớn thu nhỏ
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		_down = false
		queue_redraw())


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_down = true
	elif _down:
		_down = false
		Sfx.play("tap")
		pressed.emit()
	queue_redraw()
	accept_event()


func _draw() -> void:
	var r := diameter * 0.5
	var c := Vector2(size.x * 0.5, r + 2.0 + (2.0 if _down else 0.0))
	var col := fill
	if _hover and not _down:
		col = col.lightened(0.12)
	if fill.a > 0.9:
		draw_circle(c + Vector2(0, 4), r, fill.darkened(0.3))    # đáy đậm của nút đặc
	draw_circle(c, r, col)
	draw_arc(c, r - 1.5, 0.0, TAU, 40, Color(1, 1, 1, 0.28), 2.0, true)
	Icons.draw(self, icon, c, diameter * 0.52, icon_color)
	if badge:
		draw_circle(c + Vector2(r * 0.72, -r * 0.72), 8.0, Color.WHITE)
		draw_circle(c + Vector2(r * 0.72, -r * 0.72), 6.0, UIKit.BAD)
	if caption != "":
		var f := UIKit.bold()
		var fs := 12
		var w := f.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 14.0
		var rc := Rect2(size.x * 0.5 - w * 0.5, diameter + 6.0, w, 18.0)
		draw_style_box(UIKit.flat(UIKit.GLASS, Color(0, 0, 0, 0), 0, 9), rc)
		draw_string(f, Vector2(rc.position.x, rc.position.y + 13.5), caption, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color.WHITE)
