class_name UIKit
extends RefCounted
## Bộ giao diện: cảnh chiếm trọn màn hình, HUD là các ô bo tròn mờ (kính) chữ trắng, nút tròn,
## thẻ nổi màu ngà bo góc lớn, nút bấm dày có đáy đậm. (Cách tổ chức học theo "Creatures of the Deep".)
##
## Bảng màu lấy từ năm ô màu của bộ hình MARS 2060 (style_master_pbr.png): trắng ngà #f2f0ec, xám kim loại #b4b7bb,
## than #4b4d52, xanh đậm #1c3d52, cam gỉ #c8623c. Quy ước dùng:
##   cam (IGNITE)       chỉ cho việc chính của màn hình: PHÓNG, nút hành động giữa dưới
##   xanh đậm (ACCENT)  nút trong danh sách (Nhận, Lấy, Chất) và thanh tiến độ
##   xanh lá, đỏ, vàng  chỉ để báo trạng thái (xong, hỏng, sắp hết hạn), không dùng làm màu nút
static var GLASS := Color(0.07, 0.16, 0.22, 0.68)        # nền các ô HUD nổi trên cảnh
static var GLASS_HI := Color(0.09, 0.2, 0.27, 0.88)
static var CARD := Color.html("#f4f1ea")
static var CARD2 := Color.html("#e6e1d6")
static var LINE := Color.html("#cdc6b8")
static var INK := Color.html("#1a3546")
static var MUTE := Color.html("#6b7780")
static var ACCENT := Color.html("#2c7fa0")
static var ACCENT_DARK := Color.html("#1c5871")
static var IGNITE := Color.html("#dd6a35")
static var IGNITE_DARK := Color.html("#a8471f")
static var GOOD := Color.html("#4fae5f")
static var GOOD_DARK := Color.html("#35803f")
static var BAD := Color.html("#d4503c")
static var WARN := Color.html("#d99a1f")
static var STEEL := Color.html("#b4b7bb")
static var URGENT := Color(0.6, 0.2, 0.13, 0.92)         # nền ô HUD khi có việc gấp
static var SHADOW := Color(0.04, 0.09, 0.12, 0.35)

## Phông chữ: Exo 2 (giấy phép OFL, file và giấy phép ở res://assets/fonts/), phông biến thiên theo độ đậm.
const FONT_PATH := "res://assets/fonts/Exo2.ttf"
const TAG_WGHT := 2003265652    # thẻ trục "wght" của phông biến thiên

static var _theme: Theme
static var _bold: Font
static var _regular: Font


static func flat(bg: Color, border: Color = Color(0, 0, 0, 0), bw: int = 0, radius: int = 8, mh: int = 0, mv: int = 0, shadow: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	if shadow > 0:
		sb.shadow_color = SHADOW
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 3)
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = mh
	sb.content_margin_right = mh
	sb.content_margin_top = mv
	sb.content_margin_bottom = mv
	return sb


## Nút dày: mặt màu `bg`, đáy đậm `dark` dày `depth` px (nhấn xuống thì đáy mỏng lại).
static func chunky(bg: Color, dark: Color, depth: int, radius: int = 16, mh: int = 18, mv: int = 9) -> StyleBoxFlat:
	var sb := flat(bg, dark, 0, radius, mh, mv)
	sb.border_width_bottom = depth
	sb.content_margin_bottom = mv + depth
	return sb


## Exo 2 ở độ đậm `weight`; ký tự nào Exo 2 không có thì lấy ở phông mặc định của Godot.
## Thiếu file phông thì lùi về phông mặc định tô đậm `embolden`, để công cụ và test vẫn chạy.
static func _face(weight: int, embolden: float) -> Font:
	var fv := FontVariation.new()
	var base: Font = load(FONT_PATH) if ResourceLoader.exists(FONT_PATH) else null
	if base != null:
		var fallbacks: Array[Font] = [ThemeDB.fallback_font]
		fv.base_font = base
		fv.variation_opentype = {TAG_WGHT: weight}
		fv.fallbacks = fallbacks
	else:
		fv.base_font = ThemeDB.fallback_font
		fv.variation_embolden = embolden
	return fv


## Chữ đậm dùng chung: tiêu đề, số, nút.
static func bold() -> Font:
	if _bold == null:
		_bold = _face(700, 0.75)
	return _bold


## Chữ thường: câu mô tả, ghi chú.
static func regular() -> Font:
	if _regular == null:
		_regular = _face(500, 0.25)
	return _regular


static func _label_var(t: Theme, name: String, color: Color, size: int, font: Font) -> void:
	t.set_type_variation(name, "Label")
	t.set_color("font_color", name, color)
	t.set_font_size("font_size", name, size)
	t.set_font("font", name, font)


static func _button_var(t: Theme, name: String, bg: Color, dark: Color, fg: Color, size: int, radius: int = 16, mh: int = 18, mv: int = 9) -> void:
	if name != "Button":
		t.set_type_variation(name, "Button")
	t.set_stylebox("normal", name, chunky(bg, dark, 4, radius, mh, mv))
	t.set_stylebox("hover", name, chunky(bg.lightened(0.08), dark, 4, radius, mh, mv))
	var pressed := chunky(bg.darkened(0.06), dark, 1, radius, mh, mv)
	pressed.content_margin_top = mv + 3
	pressed.content_margin_bottom = mv + 1
	t.set_stylebox("pressed", name, pressed)
	t.set_stylebox("disabled", name, chunky(Color.html("#c9ccd0"), Color.html("#a6aaae"), 4, radius, mh, mv))
	t.set_stylebox("focus", name, StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, name, fg)
	t.set_color("font_disabled_color", name, Color.html("#f2f4f6"))
	t.set_font("font", name, bold())
	t.set_font_size("font_size", name, size)


static func build_theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = regular()
	t.default_font_size = 15
	t.set_color("font_color", "Label", INK)
	t.set_font("font", "Label", regular())
	t.set_font_size("font_size", "Label", 15)
	_label_var(t, "Muted", MUTE, 13, regular())
	_label_var(t, "Small", INK, 13, regular())
	_label_var(t, "Title", INK, 22, bold())
	_label_var(t, "Head", INK, 17, bold())
	_label_var(t, "Glass", Color.WHITE, 15, bold())
	_label_var(t, "GlassSmall", Color(1, 1, 1, 0.92), 12, bold())
	_label_var(t, "Big", IGNITE, 30, bold())
	_label_var(t, "Num", INK, 16, bold())

	_button_var(t, "Button", CARD2, LINE, INK, 15)
	_button_var(t, "Ghost", CARD2, LINE, INK, 15)
	_button_var(t, "Primary", ACCENT, ACCENT_DARK, Color.WHITE, 17)
	_button_var(t, "Ignite", IGNITE, IGNITE_DARK, Color.WHITE, 22, 22, 26, 12)
	_button_var(t, "Blue", Color.html("#3d6aa3"), Color.html("#294a78"), Color.WHITE, 15)
	_button_var(t, "Tab", CARD2, LINE, MUTE, 13, 12, 12, 6)
	_button_var(t, "TabOn", INK, Color.html("#0e2230"), Color.WHITE, 13, 12, 12, 6)

	t.set_stylebox("panel", "PanelContainer", flat(CARD, Color(0, 0, 0, 0), 0, 22, 18, 16, 10))
	t.set_type_variation("Glass", "PanelContainer")
	t.set_stylebox("panel", "Glass", flat(GLASS, Color(0, 0, 0, 0), 0, 18, 12, 6))
	t.set_type_variation("Row", "PanelContainer")
	t.set_stylebox("panel", "Row", flat(Color.html("#fcfbf8"), LINE, 2, 16, 12, 10))
	t.set_type_variation("RowDim", "PanelContainer")
	t.set_stylebox("panel", "RowDim", flat(CARD2, LINE, 2, 16, 12, 10))

	t.set_stylebox("background", "ProgressBar", flat(Color(0.09, 0.2, 0.3, 0.16), Color(0, 0, 0, 0), 0, 8))
	t.set_stylebox("fill", "ProgressBar", flat(ACCENT, Color(0, 0, 0, 0), 0, 8))
	var sep := StyleBoxLine.new()
	sep.color = LINE
	sep.thickness = 2
	t.set_stylebox("separator", "HSeparator", sep)
	_theme = t
	return t


static func lbl(text: String, variation: String = "", wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	if variation != "":
		l.theme_type_variation = variation
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func btn(text: String, variation: String, cb: Callable, disabled: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	if variation != "":
		b.theme_type_variation = variation
	b.disabled = disabled
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(Sfx.play.bind("tap"))
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


static func vbox(sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func flow(hsep: int = 6, vsep: int = 6) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", hsep)
	f.add_theme_constant_override("v_separation", vsep)
	return f


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func panel(variation: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	if variation != "":
		p.theme_type_variation = variation
	return p


## Ô kính bo tròn: biểu tượng + chữ trắng (ô xu, ô ngọc, thanh kinh nghiệm…). Trả [ô, nhãn] để đổi chữ sau.
static func pill(icon: String, text: String) -> Array:
	var p := panel("Glass")
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := hbox(6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var l := lbl(text, "Glass")
	h.add_child(l)
	if icon != "":
		h.add_child(IconView.make(icon, 20))
	return [p, l]


## Nhãn nhỏ màu theo độ hiếm.
static func tag(text: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", flat(color, Color(0, 0, 0, 0), 0, 9, 8, 2))
	var l := lbl(text, "GlassSmall")
	p.add_child(l)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p


static func bar(value: float, height: int = 8, color: Color = Color(0, 0, 0, 0)) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0.0
	b.max_value = 1.0
	b.value = clampf(value, 0.0, 1.0)
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if color.a > 0.0:
		b.add_theme_stylebox_override("fill", flat(color, Color(0, 0, 0, 0), 0, 8))
	return b


static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
