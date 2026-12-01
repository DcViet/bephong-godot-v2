class_name BuildCameo
extends Button
## Ô biểu tượng ("cameo") của thanh xây dựng, kiểu Red Alert 2: ảnh công trình, tên, giá hoặc trạng thái,
## chấm cấp và thanh tiến độ. Chỉ vẽ; hành động do BuildSidebar gắn vào tín hiệu `pressed`.

enum State { READY, LOCKED, MAXED, BUSY }

const SIZE_PX := Vector2(104.0, 100.0)
const IMG_H := 60.0

## Ảnh đã cắt sát phần điểm đặc (theo đường dẫn), dùng chung giữa các ô.
static var _crops: Dictionary = {}
static var _frame: StyleBoxFlat
static var _frame_hot: StyleBoxFlat
static var _frame_dim: StyleBoxFlat

var tex: Texture2D
var title := ""
var line := ""                   # dòng giá / trạng thái
var line_bad := false            # dòng giá hiện màu đỏ (thiếu tiền, bị khoá)
var cstate: State = State.READY
var level := -1                  # -1: không hiện chấm cấp
var max_level := 3
var progress := -1.0             # 0..1: hiện thanh tiến độ (đang thi công)
var img_scale := 1.0             # 1 = vừa khung ảnh


func _init() -> void:
	custom_minimum_size = SIZE_PX
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	text = ""
	if _frame == null:
		_frame = UIKit.flat(UIKit.PANEL, UIKit.LINE, 2, 9)
		_frame_hot = UIKit.flat(Color.WHITE, UIKit.ACCENT, 3, 9)
		_frame_dim = UIKit.flat(Color.html("#c9d3e6"), Color(UIKit.LINE.r, UIKit.LINE.g, UIKit.LINE.b, 0.5), 2, 9)


func set_image(path: String) -> void:
	tex = _crop(path)


## Cắt ảnh sát phần điểm đặc để ô nào cũng lấp đầy khung, không dư viền trong suốt.
static func _crop(path: String) -> Texture2D:
	if _crops.has(path):
		return _crops[path]
	var t := load(path) as Texture2D
	var out: Texture2D = t
	if t != null:
		var img := t.get_image()
		if img != null:
			var a := AtlasTexture.new()
			a.atlas = t
			a.region = Rect2(img.get_used_rect())
			a.filter_clip = true
			out = a
	_crops[path] = out
	return out


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var mode := get_draw_mode()
	var hot: bool = (mode == DRAW_HOVER or mode == DRAW_PRESSED or mode == DRAW_HOVER_PRESSED) and cstate != State.LOCKED
	var sb := _frame_dim if cstate == State.LOCKED else (_frame_hot if hot else _frame)
	draw_style_box(sb, r)
	var font := get_theme_font("font", "Button")
	# Ảnh.
	if tex != null:
		var area := Rect2(6.0, 6.0, size.x - 12.0, IMG_H)
		var ts := tex.get_size()
		var k := minf(area.size.x / ts.x, area.size.y / ts.y) * img_scale
		var sz := ts * k
		var tint := Color(1, 1, 1, 0.5) if cstate == State.LOCKED else Color.WHITE
		draw_texture_rect(tex, Rect2(area.position + Vector2((area.size.x - sz.x) * 0.5, area.size.y - sz.y), sz), false, tint)
	# Chấm cấp (góc trên phải).
	if level >= 0:
		for i in max_level:
			var c := Vector2(size.x - 10.0 - float(max_level - 1 - i) * 10.0, 11.0)
			draw_circle(c, 4.6, UIKit.INK)
			draw_circle(c, 3.2, Color.html("#ffc83d") if i < level else Color.html("#cfd8e6"))
	# Thanh tiến độ (đang thi công).
	if progress >= 0.0:
		var pb := Rect2(8.0, 6.0 + IMG_H - 8.0, size.x - 16.0, 7.0)
		draw_rect(pb.grow(1.5), UIKit.INK)
		draw_rect(pb, Color.html("#e3e9f5"))
		draw_rect(Rect2(pb.position, Vector2(pb.size.x * clampf(progress, 0.0, 1.0), pb.size.y)), UIKit.IGNITE)
	# Tên và dòng giá.
	var ink := UIKit.MUTE if cstate == State.LOCKED else UIKit.INK
	draw_string(font, Vector2(7.0, size.y - 21.0), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 12.0, 11, ink)
	var lc := UIKit.BAD if line_bad else (UIKit.GOOD if cstate == State.MAXED else UIKit.MUTE)
	draw_string(font, Vector2(7.0, size.y - 7.0), line, HORIZONTAL_ALIGNMENT_LEFT, size.x - 14.0, 11, lc)
