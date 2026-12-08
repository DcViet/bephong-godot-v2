class_name MapTileset
extends RefCounted
## Bộ ô địa hình của một bản đồ (tương đương tileset của OpenRA/RA2): các LOẠI địa hình (màu dùng cho radar),
## các MẪU ô đánh số (mỗi mẫu trỏ tới một loại địa hình và một ảnh ô) và các "prop" (cây, đèn, rào, tường…) kèm điểm neo.
## Mỗi ô của bản đồ lưu số mẫu + chỉ số biến thể; mã vẽ chỉ biết tên mẫu và tên prop, không biết ảnh nào là gì.
## File: res://tilesets/<id>.json. Ảnh hiện dùng: Kenney "Isometric City" (CC0), xem assets/kenney/isometric_city/.

const DIR := "res://tilesets/"

var id := ""
var display_name := ""
var tile_dir := ""
var prop_dir := ""
var tile_size := Vector2(132, 101)        # kích thước ảnh một ô (px)
var top_vertex := Vector2(65.5, 1.0)      # đỉnh trên của mặt hình thoi trong ảnh ô
var face_size := Vector2(131.0, 64.0)     # rộng × cao của mặt hình thoi trong ảnh ô
var cleared: Array[int] = []              # các mẫu dùng cho ô đã giải tỏa (chọn xen kẽ theo toạ độ)
var terrain: Dictionary = {}              # tên loại → {"color": Color, "curb": bool}
var templates: Dictionary = {}            # số mẫu (int) → {"name", "terrain", "decal", "image"}
var props: Dictionary = {}                # tên prop → {"images": Array[String], "anchors": Array[Vector2], "scale": float}

var _textures: Dictionary = {}


static func load_tileset(tileset_id: String) -> MapTileset:
	var path := "%s%s.json" % [DIR, tileset_id.to_lower()]
	if not FileAccess.file_exists(path):
		push_error("Không thấy tileset: " + path)
		return null
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Dictionary):
		push_error("Tileset hỏng: " + path)
		return null
	var src: Dictionary = data
	var t := MapTileset.new()
	var gen: Dictionary = src.get("General", {})
	t.id = String(gen.get("Id", tileset_id))
	t.display_name = String(gen.get("Name", t.id))
	t.tile_dir = String(gen.get("TileDir", ""))
	t.prop_dir = String(gen.get("PropDir", ""))
	t.tile_size = _vec(gen.get("TileSize", [132, 101]))
	t.top_vertex = _vec(gen.get("TopVertex", [65.5, 1.0]))
	t.face_size = _vec(gen.get("FaceSize", [131.0, 64.0]))
	for c in gen.get("Cleared", []):
		t.cleared.append(int(c))
	var ter: Dictionary = src.get("Terrain", {})
	for k in ter:
		var d: Dictionary = ter[k]
		t.terrain[String(k)] = {"color": Color.html(String(d.get("Color", "808080"))), "curb": bool(d.get("Curb", true))}
	var tpl: Dictionary = src.get("Templates", {})
	for k in tpl:
		var d2: Dictionary = tpl[k]
		t.templates[int(String(k))] = {"name": String(d2.get("Name", "")), "terrain": String(d2.get("Terrain", "")),
			"decal": String(d2.get("Decal", "")), "image": String(d2.get("Image", ""))}
	var pr: Dictionary = src.get("Props", {})
	for k in pr:
		var d3: Dictionary = pr[k]
		var imgs: Array[String] = []
		for im in d3.get("Images", []):
			imgs.append(String(im))
		var anchors: Array[Vector2] = []
		for an in d3.get("Anchors", []):
			anchors.append(_vec(an))
		t.props[String(k)] = {"images": imgs, "anchors": anchors, "scale": float(d3.get("Scale", 1.0))}
	return t


static func _vec(v: Variant) -> Vector2:
	var a: Array = v
	return Vector2(float(a[0]), float(a[1]))


func has_template(template: int) -> bool:
	return templates.has(template)


## Số của mẫu ô có tên `template_name` (−1 nếu bộ ô không có).
func template_named(template_name: String) -> int:
	for k in templates:
		if String((templates[k] as Dictionary).name) == template_name:
			return int(k)
	return -1


func terrain_of(template: int) -> String:
	return String((templates.get(template, {}) as Dictionary).get("terrain", ""))


func decal_of(template: int) -> String:
	return String((templates.get(template, {}) as Dictionary).get("decal", ""))


func color_of_terrain(terrain_name: String) -> Color:
	return (terrain.get(terrain_name, {"color": Color.MAGENTA}) as Dictionary).get("color", Color.MAGENTA)


func color_of(template: int) -> Color:
	return color_of_terrain(terrain_of(template))


## Địa hình này nhô lên khỏi lòng đường (dùng khi muốn vẽ gờ lề đường theo ranh giới).
func is_raised(template: int) -> bool:
	return bool((terrain.get(terrain_of(template), {}) as Dictionary).get("curb", false))


## Ảnh của một mẫu ô (nạp một lần, nhớ lại).
func texture_of(template: int) -> Texture2D:
	var name := String((templates.get(template, {}) as Dictionary).get("image", ""))
	if name == "":
		return null
	return _texture(tile_dir + name)


## Ảnh của prop `prop_name`, biến thể `variant` (lấy theo vòng).
func prop_texture(prop_name: String, variant: int) -> Texture2D:
	var p: Dictionary = props.get(prop_name, {})
	if p.is_empty():
		return null
	var imgs: Array = p.images
	return _texture(prop_dir + String(imgs[posmod(variant, imgs.size())]))


func prop_anchor(prop_name: String, variant: int) -> Vector2:
	var p: Dictionary = props.get(prop_name, {})
	if p.is_empty():
		return Vector2.ZERO
	var anchors: Array = p.anchors
	return anchors[posmod(variant, anchors.size())]


func prop_scale(prop_name: String) -> float:
	return float((props.get(prop_name, {}) as Dictionary).get("scale", 1.0))


func _texture(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = load(path)
	return _textures[path]
