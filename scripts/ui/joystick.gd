class_name Joystick
extends Control
## Cần lái ảo ở góc trái dưới: giữ và kéo núm để lái xe theo hướng đó trên màn hình.
## Chỉ báo hướng (`vector`); xe đi thế nào là việc của cảnh (WorldView, SurfaceView nhận qua biến `stick`).
## Dùng sự kiện chuột: trên điện thoại Godot tự đổi ngón tay đầu tiên thành chuột, nên một mã chạy cho cả hai.

const SPAN := 132.0          # cạnh vùng chạm
const RADIUS := 44.0         # núm đi xa nhất chừng này tính từ tâm
const KNOB := 21.0

## Hướng đang đẩy, toạ độ màn hình (x sang phải, y xuống dưới), dài 0…1. Nhả tay thì về (0, 0).
var vector := Vector2.ZERO

var _held := false


func _init() -> void:
	custom_minimum_size = Vector2(SPAN, SPAN)
	mouse_filter = Control.MOUSE_FILTER_STOP


func is_held() -> bool:
	return _held


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_held = true
			_aim(mb.position)
		else:
			_release()
		accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm != null and _held:
		_aim(mm.position)
		accept_event()


## Bị ẩn giữa lúc đang giữ (mở thẻ, bắt đầu phóng) thì coi như đã nhả, kẻo xe chạy mãi.
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_release()


func _aim(p: Vector2) -> void:
	vector = ((p - size * 0.5) / RADIUS).limit_length(1.0)
	queue_redraw()


func _release() -> void:
	_held = false
	vector = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var a := 1.0 if _held else 0.62
	draw_circle(c, RADIUS + 14.0, Color(UIKit.GLASS.r, UIKit.GLASS.g, UIKit.GLASS.b, UIKit.GLASS.a * a))
	draw_arc(c, RADIUS + 14.0, 0.0, TAU, 48, Color(1, 1, 1, 0.5 * a), 2.0, true)
	# Bốn mũi tên nhỏ quanh vành: nhìn là biết đây là cần lái.
	for i in 4:
		var dir := Vector2.RIGHT.rotated(TAU * float(i) / 4.0)
		var tip := c + dir * (RADIUS + 7.0)
		var side := dir.orthogonal() * 5.0
		draw_colored_polygon(PackedVector2Array([tip, tip - dir * 7.0 + side, tip - dir * 7.0 - side]), Color(1, 1, 1, 0.55 * a))
	var k := c + vector * RADIUS
	draw_circle(k + Vector2(0, 2), KNOB, Color(0, 0, 0, 0.22 * a))
	draw_circle(k, KNOB, Color(1, 1, 1, 0.95 if _held else 0.8))
	draw_circle(k, KNOB - 6.0, UIKit.ACCENT if _held else Color(UIKit.INK.r, UIKit.INK.g, UIKit.INK.b, 0.35))
