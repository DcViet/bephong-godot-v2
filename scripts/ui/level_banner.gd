class_name LevelBanner
extends Control
## Băng "LÊN CẤP" hiện giữa màn hình trong vài giây rồi tự tắt: tia sáng xoay, số cấp, phần thưởng,
## và ảnh điểm đến vừa mở (nếu có). Không chặn thao tác: người chơi vẫn chạm được vào cảnh và các thẻ bên dưới.

const HOLD := 3.2    # giây đứng yên trước khi mờ dần

var level := 1
## Tên và id của điểm đến vừa mở ở cấp này ("" nếu không có).
var unlocked_name := ""
var unlocked_id := ""

var _t := 0.0
var _box: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_box = UIKit.vbox(6)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_box)

	var head := UIKit.lbl("LÊN CẤP %d" % level, "Big")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 40)
	head.add_theme_color_override("font_color", Color.WHITE)
	head.add_theme_constant_override("outline_size", 12)
	head.add_theme_color_override("font_outline_color", UIKit.INK)
	_box.add_child(head)
	if unlocked_id != "" and Art.planet(unlocked_id) != null:
		_box.add_child(IconView.make_tex(Art.planet(unlocked_id), Vector2(96, 96)))
	var rewards := UIKit.hbox(8)
	rewards.alignment = BoxContainer.ALIGNMENT_CENTER
	rewards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rewards.add_child(UIKit.pill("gem", "+1")[0])
	if unlocked_name != "":
		rewards.add_child(UIKit.pill("rocket", "Mở " + unlocked_name)[0])
	_box.add_child(rewards)

	_box.pivot_offset = Vector2(120, 60)
	_box.scale = Vector2(0.5, 0.5)
	modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.18)
	tw.tween_property(_box, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.set_parallel(false)
	tw.tween_interval(HOLD)
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var col := UIKit.IGNITE
	var rad := minf(size.x, size.y) * 0.5
	var n := 12
	for i in n:
		var a0 := _t * 0.35 + TAU * float(i) / float(n)
		var a1 := a0 + TAU / float(n) * 0.5
		draw_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * rad, c + Vector2(cos(a1), sin(a1)) * rad]),
			PackedColorArray([Color(col.r, col.g, col.b, 0.34), Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.0)]))
	draw_circle(c, 120.0, Color(UIKit.INK.r, UIKit.INK.g, UIKit.INK.b, 0.42))
