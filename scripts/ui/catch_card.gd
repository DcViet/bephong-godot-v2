class_name CatchCard
extends Control
## Thẻ khám phá hiện giữa màn hình khi mở một khoang hàng (như thẻ "bắt được cá"):
## nền tối, tia sáng xoay theo màu độ hiếm, hình khám phá to, tên, độ hiếm, khối lượng, giá trị. Chạm để đóng.

signal closed

var entry: Dictionary = {}
var _t := 0.0
var _col := Color.WHITE
var _box: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)    # đã có cha: phải đặt cả offset, nếu không khung giữ nguyên cỡ 0
	mouse_filter = Control.MOUSE_FILTER_STOP
	var it := GameData.item(String(entry.item))
	_col = GameData.rarity_color(int(it.rarity))

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_box = UIKit.vbox(10)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_box)

	var badge := ""
	if bool(entry.get("new", false)):
		badge = "MẪU VẬT MỚI!"
	elif bool(entry.get("record", false)):
		badge = "KỶ LỤC MỚI!"
	if badge != "":
		var bl := UIKit.lbl(badge, "Big")
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bl.add_theme_constant_override("outline_size", 10)
		bl.add_theme_color_override("font_outline_color", UIKit.INK)
		_box.add_child(bl)

	var icon := IconView.make_item(it, 170.0)
	_box.add_child(icon)

	var nm := UIKit.lbl(String(it.name), "Title")
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.add_theme_color_override("font_color", Color.WHITE)
	nm.add_theme_font_size_override("font_size", 26)
	_box.add_child(nm)

	var tg := UIKit.tag(GameData.rarity_name(int(it.rarity)) + " · " + String(GameData.planet(String(entry.dest)).name), _col)
	tg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_box.add_child(tg)

	var stats := UIKit.hbox(8)
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_child(UIKit.pill("", GameData.fmt_mass(float(entry.mass)))[0])
	stats.add_child(UIKit.pill("coin", str(int(entry.value)))[0])
	stats.add_child(UIKit.pill("star", "+%d" % int(entry.get("xp", 0)))[0])
	_box.add_child(stats)

	var ok := UIKit.btn("Cất vào bộ sưu tập", "Primary", _close)
	ok.custom_minimum_size = Vector2(200, 0)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_box.add_child(ok)

	_box.pivot_offset = Vector2(120, 160)
	_box.scale = Vector2(0.6, 0.6)
	modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.18)
	tw.tween_property(_box, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and _t > 0.4:
		_close()


func _close() -> void:
	closed.emit()
	queue_free()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.1, 0.18, 0.78))
	var c := size * 0.5 + Vector2(0, -40.0)
	var rad := maxf(size.x, size.y) * 0.8
	var n := 14
	for i in n:
		var a0 := _t * 0.25 + TAU * float(i) / float(n)
		var a1 := a0 + TAU / float(n) * 0.5
		draw_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * rad, c + Vector2(cos(a1), sin(a1)) * rad]),
			PackedColorArray([Color(_col.r, _col.g, _col.b, 0.42), Color(_col.r, _col.g, _col.b, 0.0), Color(_col.r, _col.g, _col.b, 0.0)]))
	draw_circle(c, 118.0, Color(_col.r, _col.g, _col.b, 0.3))
	draw_circle(c, 96.0, Color(1, 1, 1, 0.16))
