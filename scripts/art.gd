class_name Art
extends RefCounted
## Bộ hình "Bệ Phóng · MARS 2060" (res://assets/mars2060/, nhập bằng tools/import_art.gd).
## Đây là chỗ duy nhất biết tên file và điểm neo của ảnh; mã vẽ chỉ hỏi theo tên trong game (id tàu, loại hàng, tên biểu tượng…).
## Ảnh công trình, xe và tàu vẽ trên lưới 192 × 96 px mỗi ô; game dùng ô 96 × 48 nên tỉ lệ vẽ là SCALE.
## Không đụng tới Game: dùng được trong công cụ và test.

const DIR := "res://assets/mars2060/"
const SCALE := 0.5

## Tên biểu tượng trong game (Icons.draw) → ảnh trong ui_icons/. Tên nào không có ở đây thì vẫn vẽ bằng mã (dấu tích, mũi tên…).
const ICONS := {
	"coin": "coin", "gem": "gem", "box": "cargo_box", "phone": "phone", "rocket": "rocket", "wrench": "wrench",
	"flag": "flag", "book": "book", "lock": "padlock", "star": "star", "flame": "flame", "shield": "shield",
	"chip": "chip", "avatar": "helmet", "capsule": "return_capsule", "calendar": "calendar",
}
## Loại hàng (GameData.CARGO_TYPES) → ảnh kiện trong crates/.
const CRATES := {"normal": "standard_crate", "fresh": "thermal_crate", "bulky": "freight_container"}
## Điểm đến (GameData.PLANETS) → ảnh trong planets/.
const PLANETS := {"leo": "earth_orbit", "moon": "moon", "mars": "mars", "venus": "venus", "jupiter": "europa", "mercury": "mercury"}
## Điểm giao thứ i của một chuyến dùng công trình nào (ảnh trong sites/, nửa cỡ, tấm nền màu thép).
const SITES: Array = ["control_tower", "communications_center", "defense_turret", "communications_satellite"]

static var _tex: Dictionary = {}
static var _meta: Dictionary = {}


## Ảnh `name`.png trong bộ hình (ví dụ "rover_se", "tiles/panel"); null nếu không có.
static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		var path := DIR + name + ".png"
		_tex[name] = load(path) if ResourceLoader.exists(path) else null
	return _tex[name] as Texture2D


static func has(name: String) -> bool:
	return tex(name) != null


## Nội dung sprite_meta.json: điểm neo công trình, chân tàu và xe (px ảnh, gốc ở góc trên trái).
static func meta() -> Dictionary:
	if _meta.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "sprite_meta.json"))
		if parsed is Dictionary:
			_meta = parsed
		else:
			push_error("Không đọc được " + DIR + "sprite_meta.json")
	return _meta


static func _vec(v: Variant) -> Vector2:
	var a: Array = v
	return Vector2(float(a[0]), float(a[1]))


## Điểm ảnh nằm đúng tâm nền của công trình `id`.
static func building_anchor(id: String) -> Vector2:
	var b: Dictionary = (meta().get("buildings", {}) as Dictionary).get(id, {})
	if b.is_empty():
		return Vector2.ZERO
	return _vec(b.anchor_px)


## Kích thước nền (ô) của công trình `id` theo bộ hình.
static func building_footprint(id: String) -> Vector2i:
	var b: Dictionary = (meta().get("buildings", {}) as Dictionary).get(id, {})
	if b.is_empty():
		return Vector2i.ZERO
	return Vector2i(_vec(b.footprint_xy))


## Điểm trên ảnh bệ phóng mà chân tàu đặt vào.
static func rocket_foot() -> Vector2:
	return _vec(meta().buildings.launch_pad_empty.rocket_foot_px)


## Điểm chạm đất (giữa đáy) của một vật: tàu, xe, khoang hồi về.
static func foot(name: String) -> Vector2:
	var o: Dictionary = (meta().get("objects", {}) as Dictionary).get(name, {})
	if not o.is_empty():
		return _vec(o.foot_px)
	var t := tex(name)
	return Vector2(t.get_width() * 0.5, t.get_height()) if t != null else Vector2.ZERO


## Tâm vùng xe đè lên mặt đất: cao hơn điểm chạm đất một chút vì xe nhìn chéo từ trên xuống.
static func ground_centre(name: String) -> Vector2:
	var t := tex(name)
	var up := float(t.get_height()) * 0.16 if t != null else 0.0
	return foot(name) - Vector2(0.0, up)


static func icon(kind: String) -> Texture2D:
	return tex("ui_icons/" + String(ICONS[kind])) if ICONS.has(kind) else null


static func crate(cargo_type: String) -> Texture2D:
	return tex("crates/" + String(CRATES.get(cargo_type, "standard_crate")))


static func planet(id: String) -> Texture2D:
	return tex("planets/" + String(PLANETS[id])) if PLANETS.has(id) else null


static func ship(id: String) -> Texture2D:
	return tex("ship_" + id)


static func ship_foot(id: String) -> Vector2:
	return foot("ship_" + id)


## Công trình dùng làm ảnh cho một điểm giao: `key` nếu bộ hình có bản điểm giao của nó (sites/), không thì lấy theo số thứ tự `i`.
static func site_key(key: String, i: int) -> String:
	return key if key != "" and has("sites/" + key) else String(SITES[posmod(i, SITES.size())])


static func site_tex(key: String) -> Texture2D:
	return tex("sites/" + key)


## Điểm ảnh nằm đúng tâm nền của ảnh điểm giao (ảnh sites/ chỉ bằng nửa cỡ ảnh gốc).
static func site_anchor(key: String) -> Vector2:
	return building_anchor(key) * 0.5


## Tỉ lệ vẽ ảnh điểm giao sao cho tấm nền rộng `width_px` px thế giới, bất kể nền gốc của công trình là mấy ô.
static func site_scale(key: String, width_px: float) -> float:
	var fp := building_footprint(key)
	# Tấm nền trong ảnh gốc rộng (x + y) × 96 px; ảnh điểm giao bằng nửa cỡ.
	return width_px / (float(maxi(2, fp.x + fp.y)) * 48.0)


# ======================= Chuyển động (phần mở rộng: 12 tấm, mỗi tấm 12 khung) =======================

## Thông số một tấm chuyển động trong sprite_meta.json: frame_px, grid, frame_count, fps, playback, bbox_px, attach.
static func anim(name: String) -> Dictionary:
	return (meta().get("animations", {}) as Dictionary).get(name, {})


static func anim_tex(name: String) -> Texture2D:
	return tex("motion/" + name)


## Vùng của khung hình thứ `frame` trong tấm (đọc từ trái qua phải, trên xuống dưới).
static func anim_region(name: String, frame: int) -> Rect2:
	var a := anim(name)
	if a.is_empty():
		return Rect2()
	var fs := _vec(a.frame_px)
	var cols := int(a.grid[0])
	var i := posmod(frame, int(a.frame_count))
	return Rect2(Vector2(float(i % cols) * fs.x, float(i / cols) * fs.y), fs)


## Khung hình ứng với thời điểm `t` giây, theo tốc độ của tấm. `looped` = false thì dừng ở khung cuối.
static func anim_frame(name: String, t: float, looped: bool = true) -> int:
	var a := anim(name)
	if a.is_empty():
		return 0
	var i := int(maxf(0.0, t) * float(a.fps))
	return posmod(i, int(a.frame_count)) if looped else mini(i, int(a.frame_count) - 1)


## Khung bao phần đặc của mọi khung hình, tính trong một khung (đo lúc nhập ảnh).
static func anim_bbox(name: String) -> Rect2:
	var b: Array = anim(name).get("bbox_px", [0, 0, 1, 1])
	return Rect2(float(b[0]), float(b[1]), float(b[2]), float(b[3]))


static var _overlays: Dictionary = {}
static var _overlays_ready := false


## Tấm chuyển động vẽ đè lên thân công trình `building`: {anim, offset: Vector2, scale}; rỗng nếu công trình không có.
static func overlay_for(building: String) -> Dictionary:
	if not _overlays_ready:
		_overlays_ready = true
		var all: Dictionary = meta().get("animations", {})
		for name in all:
			var at: Dictionary = (all[name] as Dictionary).get("attach", {})
			if not at.is_empty():
				_overlays[String(at.sprite)] = {"anim": String(name), "offset": _vec(at.offset_px), "scale": float(at.get("scale", 1.0))}
	return _overlays.get(building, {})


## Vẽ khung `frame` của tấm phủ lên công trình, biết ảnh công trình đang được vẽ với góc trên trái ở `top_left` và tỉ lệ `k`.
static func draw_overlay(ci: CanvasItem, building: String, frame: int, top_left: Vector2, k: float, mod: Color = Color.WHITE) -> void:
	var ov := overlay_for(building)
	var sheet := anim_tex(String(ov.get("anim", "")))
	if ov.is_empty() or sheet == null:
		return
	var src := anim_region(String(ov.anim), frame)
	var s: float = float(ov.scale) * k
	ci.draw_texture_rect_region(sheet, Rect2(top_left + (ov.offset as Vector2) * k, src.size * s), src, mod)


## Xe tự hành: ảnh theo hướng, bánh quay khi `moving`. Vẽ vào `ci` đang đặt gốc toạ độ ở tâm vùng xe đè lên mặt đất
## (tỉ lệ và phép lật ngang do nơi gọi đặt sẵn trong phép biến đổi).
static func draw_rover(ci: CanvasItem, face_up: bool, moving: bool, t: float) -> void:
	var key := "rover_ne" if face_up else "rover_se"
	var still := tex(key)
	var an := key + "_rolling"
	var sheet := anim_tex(an)
	if sheet == null or anim(an).is_empty():
		ci.draw_texture_rect(still, Rect2(-ground_centre(key), still.get_size()), false)
		return
	var box := anim_bbox(an)
	var grow := float(still.get_width()) / box.size.x    # trong khung hình, xe được vẽ nhỏ hơn ảnh tĩnh một chút
	var pivot := Vector2(box.position.x + box.size.x * 0.5, box.end.y - 1.0 - box.size.y * 0.16)
	var src := anim_region(an, anim_frame(an, t) if moving else 0)
	ci.draw_texture_rect_region(sheet, Rect2(-pivot * grow, src.size * grow), src)


## Luồng phụt động cơ dưới chân tàu. Vẽ vào `ci` đang đặt gốc ở chân tàu, đơn vị là px của ảnh tàu.
static func draw_plume(ci: CanvasItem, t: float, length: float, width: float) -> void:
	var an := "engine_plume"
	var sheet := anim_tex(an)
	if sheet == null or anim(an).is_empty():
		return
	var box := anim_bbox(an)
	var src := anim_region(an, anim_frame(an, t))
	var k := Vector2(width / box.size.x, length / box.size.y)
	var top := Vector2(box.position.x + box.size.x * 0.5, box.position.y)
	ci.draw_texture_rect_region(sheet, Rect2(Vector2(-top.x * k.x, -14.0 - top.y * k.y), src.size * k), src)


## Vòng bụi phát một lần (liftoff_dust, landing_dust): khung ứng với tuổi `age` giây, tâm vòng ở `centre`, vòng rộng `width` px.
static func draw_ring_dust(ci: CanvasItem, an: String, age: float, centre: Vector2, width: float) -> void:
	var a := anim(an)
	var sheet := anim_tex(an)
	if a.is_empty() or sheet == null or age < 0.0:
		return
	var i := int(age * float(a.fps))
	if i >= int(a.frame_count):
		return
	var box := anim_bbox(an)
	var k := width / box.size.x
	var src := anim_region(an, i)
	ci.draw_texture_rect_region(sheet, Rect2(centre - box.get_center() * k, src.size * k), src)


## Đèn báo nhấp nháy, tâm ở `pos`, vệt sáng rộng `size` px.
static func draw_beacon(ci: CanvasItem, t: float, pos: Vector2, size: float) -> void:
	var an := "status_beacon"
	var sheet := anim_tex(an)
	if sheet == null or anim(an).is_empty():
		return
	var src := anim_region(an, anim_frame(an, t))
	ci.draw_texture_rect_region(sheet, Rect2(pos - Vector2(size, size) * 0.5, Vector2(size, size)), src)
