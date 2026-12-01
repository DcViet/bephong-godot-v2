extends SceneTree
## Dựng sprite công trình từ mô hình 3D Kenney "Space Kit" (CC0) + vài khối nguyên thuỷ, chụp bằng camera trực giao
## theo góc iso 2:1 (nhìn từ 30° so với mặt đất, xoay 45°) — cùng phép chiếu với lưới 96×48 của game.
##   godot --path . -s res://tools/render_buildings.gd            (cần cửa sổ, KHÔNG dùng --headless)
##   godot --path . -s res://tools/render_buildings.gd -- smoke  (chỉ dựng vài công trình để thử)
## Ghi ra:
##   res://assets/spaceport/<id>.png            ảnh công trình (cắt sát phần đặc)
##   res://assets/spaceport/render_meta.json    {id: {scale, anchor}} — tỉ lệ vẽ và điểm ảnh nằm đúng TÂM nền công trình;
##                                              tools/gen_buildings.gd đọc file này để đặt ảnh khớp nền tuyệt đối.
## Quy ước toạ độ trong công thức bên dưới: 1 ô lưới = 10 đơn vị; nền (fx × fy ô) chiếm X ∈ [0, 10·fx], Z ∈ [0, 10·fy];
## X = trục x của lưới (đi xuống-phải trên màn hình), Z = trục y của lưới (đi xuống-trái), Y = chiều cao.
## Mô hình Kenney có gốc ở góc ô: x ∈ [-10, 0], z ∈ [0, 10] (ô 10 × 10, cao ~10).

const OUT_DIR := "res://assets/spaceport/"
const MODEL_DIR := "res://assets/kenney/space_kit/models/"
const VIEW := 1400                      # cạnh khung chụp (px)
const PX_PER_UNIT := 13.58              # 1 ô lưới = 10 đơn vị → hình thoi rộng ≈ 192 px; tỉ lệ vẽ trong game = 0.5
const ELEV_DEG := 30.0                  # sin 30° = 0.5 → hình thoi nền đúng 2:1

# Bảng màu Kenney + màu của game (xanh navy / trắng / cam).
const WHITE := Color("f2f4f7")
const GREY := Color("9dadba")
const DARK := Color("4a5560")
const ORANGE := Color("e26645")
const BLUE := Color("2f6fc0")
const NAVY := Color("23407a")
const YELLOW := Color("f2b632")
const GLASS := Color("5a7fa8")
const CONCRETE := Color("c9c3ae")

var _root: Node3D
var _tag := ""                          # nhóm phần tử đang dựng (để tách bệ / tên lửa)
var _only_tag := ""                     # nếu khác rỗng: chỉ giữ phần tử có tag này ("" = giữ hết)
var _skip_tag := ""                     # bỏ phần tử có tag này
var _meshes: Dictionary = {}
var _meta: Dictionary = {}


func _initialize() -> void:
	var smoke := OS.get_cmdline_user_args().has("smoke")
	var ids: Array = RECIPES.keys()
	if smoke:
		ids = ["hangar", "launch_pad"]
	var vp := SubViewport.new()
	vp.size = Vector2i(VIEW, VIEW)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(VIEW) / PX_PER_UNIT
	cam.near = 1.0
	cam.far = 800.0
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.88, 0.97)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam.environment = env
	vp.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.95
	sun.light_color = Color(1.0, 0.98, 0.94)
	sun.shadow_enabled = false
	vp.add_child(sun)
	# Ánh sáng từ trên-trái-trước: mặt trên sáng nhất, mặt trái (hướng +Z) vừa, mặt phải (hướng +X) tối nhất.
	await process_frame
	sun.look_at_from_position(Vector3(4, 10, 8), Vector3.ZERO, Vector3.UP)

	for id in ids:
		var spec: Dictionary = RECIPES[id]
		var fp: Vector2i = spec.fp
		var variants: Array = spec.get("variants", [""])
		var shots := {}
		var centre := Vector3(fp.x * 5.0, 0.0, fp.y * 5.0)
		var dir := Vector3(cos(deg_to_rad(ELEV_DEG)) * 0.70710678, sin(deg_to_rad(ELEV_DEG)), cos(deg_to_rad(ELEV_DEG)) * 0.70710678)
		var lift := float(spec.get("lift", 0.0))            # nâng điểm ngắm lên để công trình cao lọt khung
		var target := centre + Vector3(0, lift, 0)
		cam.global_position = target + dir * 300.0
		cam.look_at(target, Vector3.UP)
		for v in variants:
			_only_tag = ""
			_skip_tag = ""
			if v == "_empty":
				_skip_tag = "rocket"
			elif v == "_rocket":
				_only_tag = "rocket"
			_root = Node3D.new()
			vp.add_child(_root)
			_tag = ""
			call(spec.build)
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			await process_frame
			await process_frame
			await process_frame
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			shots[v] = img
			_root.queue_free()
			await process_frame
		# Cắt chung một khung cho mọi biến thể để các ảnh chồng khít nhau.
		var box := Rect2i()
		var first := true
		for v in shots:
			var used := (shots[v] as Image).get_used_rect()
			if used.size == Vector2i.ZERO:
				continue
			box = used if first else box.merge(used)
			first = false
		box = box.grow(2).intersection(Rect2i(0, 0, VIEW, VIEW))
		for v in shots:
			var cropped := (shots[v] as Image).get_region(box)
			cropped.save_png(OUT_DIR + id + v + ".png")
		# Điểm chiếu của tâm nền = giữa khung chụp (camera nhìn đúng vào đó, đã trừ phần nâng).
		var cx := float(VIEW) * 0.5
		var cy := float(VIEW) * 0.5 + lift * PX_PER_UNIT * cos(deg_to_rad(ELEV_DEG))
		var entry := {
			"scale": snappedf(48.0 * sqrt(2.0) / (10.0 * PX_PER_UNIT), 0.00001),
			"anchor": [cx - box.position.x, cy - box.position.y],
			"size": [box.size.x, box.size.y],
		}
		if spec.has("pivot"):
			var d: Vector3 = (spec.pivot as Vector3) - centre
			var s2 := 1.0 / sqrt(2.0)
			var sx := cx + (d.x - d.z) * s2 * PX_PER_UNIT
			var sy := cy + ((d.x + d.z) * s2 * sin(deg_to_rad(ELEV_DEG)) - d.y * cos(deg_to_rad(ELEV_DEG))) * PX_PER_UNIT
			entry["pivot"] = [sx - box.position.x, sy - box.position.y]
		_meta[id] = entry
		print("%s: %s" % [id, box])
	var f := FileAccess.open(OUT_DIR + "render_meta.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(_meta, "\t"))
	f.close()
	print("Xong ", ids.size(), " công trình.")
	quit()


# ---------- khối dựng ----------

func _keep() -> bool:
	if _only_tag != "" and _tag != _only_tag:
		return false
	if _skip_tag != "" and _tag == _skip_tag:
		return false
	return true


func _mesh(name: String) -> Mesh:
	if not _meshes.has(name):
		_meshes[name] = load(MODEL_DIR + name + ".obj")
	return _meshes[name]


## Đặt một mô hình Kenney (đã chiếm trọn ô) vào ô (i, j), xoay yaw × 90° quanh tâm ô, nâng y, phóng s.
func tile(model: String, i: int, j: int, yaw := 0, y := 0.0, s := 1.0, recolor := {}) -> void:
	if not _keep():
		return
	var holder := Node3D.new()
	holder.position = Vector3((i + 0.5) * 10.0, y, (j + 0.5) * 10.0)
	holder.rotation_degrees.y = yaw * 90.0
	holder.scale = Vector3.ONE * s
	_root.add_child(holder)
	_add_mesh(holder, model, Vector3(5, 0, -5), recolor)


## Đặt mô hình theo GỐC của nó tại vị trí p (đơn vị), xoay yaw độ, phóng s — dùng cho mảnh không nằm gọn trong ô.
func obj(model: String, p: Vector3, yaw_deg := 0.0, s := 1.0, recolor := {}) -> void:
	if not _keep():
		return
	var holder := Node3D.new()
	holder.position = p
	holder.rotation_degrees.y = yaw_deg
	holder.scale = Vector3.ONE * s
	_root.add_child(holder)
	_add_mesh(holder, model, Vector3.ZERO, recolor)


func _add_mesh(parent: Node3D, model: String, offset: Vector3, recolor: Dictionary) -> void:
	var m := _mesh(model)
	if m == null:
		push_error("Thiếu mô hình " + model)
		return
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = offset
	for k in m.get_surface_count():
		var src := m.surface_get_material(k) as StandardMaterial3D
		if src == null:
			continue
		var mat := src.duplicate() as StandardMaterial3D
		mat.roughness = 0.9
		mat.metallic_specular = 0.15
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var key := src.resource_name
		if recolor.has(key):
			mat.albedo_color = recolor[key]
		mi.set_surface_override_material(k, mat)
	parent.add_child(mi)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	m.metallic_specular = 0.15
	return m


func _put(mi: MeshInstance3D, p: Vector3, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	if not _keep():
		mi.free()
		return null
	mi.position = p
	mi.rotation_degrees = rot_deg
	_root.add_child(mi)
	return mi


## Hộp có ĐÁY GIỮA tại p.
func box(p: Vector3, size: Vector3, c: Color, rot_deg := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(c)
	_put(mi, p + Vector3(0, size.y * 0.5, 0), rot_deg)


## Trụ (hoặc nón cụt nếu r_top ≥ 0) có ĐÁY GIỮA tại p.
func cyl(p: Vector3, r: float, h: float, c: Color, r_top := -1.0, rot_deg := Vector3.ZERO, sides := 28) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r if r_top < 0.0 else r_top
	cm.height = h
	cm.radial_segments = sides
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = _mat(c)
	_put(mi, p + Vector3(0, h * 0.5, 0), rot_deg)


## Trụ nằm ngang dọc trục X (axis = 0) hoặc Z (axis = 2), TÂM tại p.
func pipe(p: Vector3, r: float, length: float, c: Color, axis := 0) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r
	cm.height = length
	cm.radial_segments = 20
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = _mat(c)
	_put(mi, p, Vector3(0, 0, 90) if axis == 0 else Vector3(90, 0, 0))


## Cầu / chỏm cầu: TÂM tại p, `squash` ép chiều cao (0.5 ≈ vòm bán cầu).
func dome(p: Vector3, r: float, c: Color, squash := 1.0) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0 * squash
	sm.radial_segments = 28
	sm.rings = 14
	mi.mesh = sm
	mi.material_override = _mat(c)
	_put(mi, p)


# ---------- công thức từng công trình ----------

func _build_launch_pad() -> void:
	# Bệ 3×3: nền kim loại + giàn phóng cao ở góc sau + thiết bị, tên lửa ở giữa.
	_tag = "pad"
	for i in 3:
		for j in 3:
			tile("metalTile", i, j)
	tile("metalStructureBottom", 0, 0)
	tile("metalStructureCross", 0, 0, 0, 10.0)
	tile("metalStructure", 0, 0, 0, 20.0)
	tile("metalStructureCross", 0, 0, 0, 30.0)
	box(Vector3(5, 40, 5), Vector3(2.5, 2.0, 2.5), ORANGE)
	# Cần nối giàn với tên lửa.
	box(Vector3(10.5, 27, 10.5), Vector3(16, 1.2, 1.4), GREY, Vector3(0, -45, 0))
	obj("barrelLarge", Vector3(28.5, 0.8, 2.0), 90.0, 0.55)
	obj("console", Vector3(27.5, 0.8, 27), 180.0, 0.9)
	obj("barrel", Vector3(23.0, 0.8, 27.5), 0.0, 1.2)
	obj("barrel", Vector3(24.8, 0.8, 27.5), 0.0, 1.2)
	obj("satelliteDishAntenna", Vector3(5.0, 0.8, 26.0), 0.0, 0.5)
	# Tên lửa.
	_tag = "rocket"
	var c := Vector3(18, 0.8, 18)
	cyl(c, 4.4, 1.5, DARK, 3.6)                                    # chân đế
	cyl(c + Vector3(0, 1.5, 0), 3.4, 30.0, WHITE)                  # thân
	cyl(c + Vector3(0, 9.0, 0), 3.5, 2.2, BLUE)                    # đai xanh
	cyl(c + Vector3(0, 22.0, 0), 3.5, 1.4, BLUE)
	cyl(c + Vector3(0, 31.5, 0), 3.4, 9.0, ORANGE, 0.4)            # mũi nón cam
	dome(c + Vector3(3.3, 24.0, 0.0), 1.2, GLASS, 0.9)             # cửa sổ
	for k in 2:
		var sgn := -1.0 if k == 0 else 1.0
		var b := c + Vector3(sgn * 4.2, 0, -sgn * 4.2)
		cyl(b + Vector3(0, 1.0, 0), 1.7, 17.0, WHITE)              # tên lửa đẩy
		cyl(b + Vector3(0, 18.0, 0), 1.7, 5.0, ORANGE, 0.2)
		cyl(b + Vector3(0, 6.0, 0), 1.75, 1.6, BLUE)
	box(c + Vector3(0, 1.0, 0), Vector3(12.0, 0.5, 1.0), ORANGE, Vector3(0, 45, 0))
	box(c + Vector3(0, 1.0, 0), Vector3(12.0, 0.5, 1.0), ORANGE, Vector3(0, -45, 0))


func _build_control_tower() -> void:
	# 2×2: đế kim loại, khối nhà thấp, thân tháp, buồng kính, đĩa ăng-ten.
	for i in 2:
		for j in 2:
			tile("metalTile", i, j)
	tile("buildingCorner", 0, 0, 0, 0.8, 1.0, {"metal": BLUE})
	tile("buildingCorridor", 1, 1, 0, 0.8, 0.7, {"metal": ORANGE})
	box(Vector3(5, 11, 5), Vector3(7.0, 12.0, 7.0), WHITE)
	box(Vector3(5, 23, 5), Vector3(9.0, 1.2, 9.0), BLUE)
	box(Vector3(5, 24.2, 5), Vector3(7.6, 4.0, 7.6), GLASS)
	box(Vector3(5, 28.2, 5), Vector3(9.0, 1.0, 9.0), ORANGE)
	obj("satelliteDish", Vector3(5, 29.2, 5), 45.0, 0.62)
	cyl(Vector3(8.5, 29.2, 8.5), 0.15, 5.0, DARK)


func _build_hangar() -> void:
	# 3×3: hai dãy sảnh vòm kín, hàng ba là sân bê tông có giàn thấp và thùng.
	for i in 3:
		tile("buildingCorridor", i, 0, 1)
		tile("buildingCorridor", i, 1, 1)
	for i in 3:
		tile("metalTile", i, 2)
	tile("frameLow", 0, 2, 0, 0.8)
	obj("barrelLarge", Vector3(26, 0.8, 24), 0.0, 0.55)
	obj("barrel", Vector3(18, 0.8, 26), 0.0, 1.3)
	obj("barrel", Vector3(20, 0.8, 27.5), 0.0, 1.3)


func _build_research_lab() -> void:
	# 3×3: khối nhà xanh, mái vòm kính, đĩa ăng-ten, bình khí.
	for i in 3:
		for j in 3:
			tile("metalTile", i, j)
	tile("buildingCorner", 0, 0, 0, 0.8, 1.0, {"metal": BLUE})
	tile("buildingCorner", 1, 0, 0, 0.8, 1.0, {"metal": BLUE})
	tile("buildingCorridor", 0, 1, 1, 0.8, 1.0, {"metal": BLUE})
	box(Vector3(10, 11.2, 10), Vector3(16, 1.0, 9), WHITE)
	dome(Vector3(10, 12.2, 10), 5.0, GLASS, 0.9)
	obj("satelliteDishAntenna", Vector3(22, 0.8, 22), 30.0, 0.9)
	cyl(Vector3(26, 0.8, 6), 2.2, 7.0, WHITE)
	cyl(Vector3(26, 7.8, 6), 2.2, 0.8, ORANGE, 1.0)


func _build_fuel_depot() -> void:
	# 3×2: hai bồn trắng đai cam, đường ống nối, trạm bơm.
	for i in 3:
		for j in 2:
			tile("metalTile", i, j)
	for k in 2:
		var cx := 8.0 + k * 9.5
		cyl(Vector3(cx, 0.8, 8), 4.2, 10.0, WHITE)
		cyl(Vector3(cx, 4.5, 8), 4.3, 1.4, ORANGE)
		cyl(Vector3(cx, 10.8, 8), 4.2, 1.5, GREY, 2.4)
		cyl(Vector3(cx, 12.3, 8), 1.0, 1.2, ORANGE)
	pipe(Vector3(13, 6.5, 14.0), 0.9, 22.0, GREY, 0)
	pipe(Vector3(3, 3.0, 14.0), 0.9, 6.0, GREY, 2)
	tile("pipeStand", 0, 1, 0, 0.8, 0.8)
	box(Vector3(26, 0.8, 14), Vector3(5, 5, 4), BLUE)
	box(Vector3(26, 5.8, 14), Vector3(5.4, 0.8, 4.4), ORANGE)


func _build_communications_center() -> void:
	# 2×2: nhà thấp, đĩa vệ tinh lớn trên mái, cột anten.
	for i in 2:
		for j in 2:
			tile("metalTile", i, j)
	tile("buildingCorner", 0, 0, 0, 0.8, 1.0, {"metal": BLUE})
	obj("satelliteDishLarge", Vector3(5, 11.2, 5), 20.0, 0.95)
	cyl(Vector3(15.5, 0.8, 4), 0.35, 18.0, DARK)
	cyl(Vector3(15.5, 18.8, 4), 0.7, 0.9, ORANGE)
	box(Vector3(13, 0.8, 14), Vector3(6, 3, 5), ORANGE)


func _build_cargo_hub() -> void:
	# 3×2: nhà kho mở có lưới, thùng hàng xếp ngoài sân.
	for i in 3:
		for j in 2:
			tile("metalTile", i, j)
	tile("buildingOpen", 0, 0, 1, 0.8)
	tile("buildingCorridor", 1, 0, 1, 0.8, 1.0, {"metal": BLUE})
	for k in 3:
		box(Vector3(24.5 + k * 0.0, 0.8 + k * 4.0, 5.0), Vector3(5, 4, 5), ORANGE if k != 1 else BLUE)
	box(Vector3(10, 0.8, 16.5), Vector3(4.5, 3.5, 4.5), BLUE)
	box(Vector3(16, 0.8, 16.5), Vector3(4.5, 3.5, 4.5), ORANGE)
	box(Vector3(13, 4.3, 16.5), Vector3(4.5, 3.5, 4.5), WHITE)
	obj("barrel", Vector3(24, 0.8, 15), 0.0, 1.4)
	obj("barrel", Vector3(26.5, 0.8, 16), 0.0, 1.4)


func _build_workshop() -> void:
	# 3×2: sảnh vòm hở, robot sửa chữa, ống và bàn điều khiển.
	for i in 3:
		for j in 2:
			tile("metalTile", i, j)
	tile("buildingCorridorOpen", 0, 0, 1, 0.8, 1.0, {"metal": ORANGE})
	tile("buildingCorridorOpenEnd", 1, 0, 1, 0.8, 1.0, {"metal": ORANGE})
	obj("robot", Vector3(14, 0.8, 16), 0.0, 2.2)
	tile("pipeStraight", 2, 0, 1, 0.8, 0.8)
	obj("console", Vector3(26, 0.8, 16), 180.0, 1.1)
	obj("barrel", Vector3(5, 0.8, 16), 0.0, 1.3)


func _build_power_plant() -> void:
	# 3×3: lò phản ứng (trụ trắng, nắp xanh), ống dẫn, nhà điều khiển.
	for i in 3:
		for j in 3:
			tile("metalTile", i, j)
	cyl(Vector3(11, 0.8, 11), 7.0, 11.0, WHITE)
	cyl(Vector3(11, 5.0, 11), 7.1, 2.0, BLUE)
	cyl(Vector3(11, 11.8, 11), 7.0, 1.6, NAVY, 5.0)
	cyl(Vector3(11, 13.4, 11), 3.6, 1.2, GLASS)
	box(Vector3(11, 12.0, 11), Vector3(2.4, 0.4, 2.4), YELLOW)
	tile("buildingCorner", 2, 0, 0, 0.8, 0.8, {"metal": BLUE})
	tile("pipeCorner", 0, 2, 2, 0.8, 0.9)
	tile("pipeStraight", 1, 2, 1, 0.8, 0.9)
	box(Vector3(26, 0.8, 23), Vector3(5, 7, 5), WHITE)
	box(Vector3(26, 7.8, 23), Vector3(5.4, 0.8, 5.4), YELLOW)


func _build_operations_center() -> void:
	# 3×2: nhà điều hành hai tầng, màn hình lớn và anten.
	for i in 3:
		for j in 2:
			tile("metalTile", i, j)
	tile("buildingCorner", 0, 0, 0, 0.8, 1.0, {"metal": BLUE})
	tile("buildingCorner", 1, 0, 0, 0.8, 1.0, {"metal": BLUE})
	tile("buildingCorridor", 2, 0, 1, 0.8, 1.0)
	tile("buildingCorridor", 0, 1, 0, 0.8, 0.8)
	obj("stationLarge", Vector3(12, 11.2, 5), 0.0, 0.9)
	obj("consoleScreen", Vector3(24, 0.8, 16), 180.0, 1.2)
	obj("satelliteDishAntenna", Vector3(22, 0.8, 5), 0.0, 0.7)


func _build_storage_hangar() -> void:
	# 3×3: ba sảnh vòm kín mái xanh và thùng chứa.
	for i in 3:
		tile("buildingCorridor", i, 0, 1, 0.0, 1.0, {"metal": BLUE})
		tile("buildingCorridor", i, 1, 1, 0.0, 1.0, {"metal": BLUE})
	for i in 3:
		tile("metalTile", i, 2)
	box(Vector3(6, 0.8, 24), Vector3(5, 4, 5), ORANGE)
	box(Vector3(12, 0.8, 24), Vector3(5, 4, 5), WHITE)
	box(Vector3(9, 4.8, 24), Vector3(5, 4, 5), BLUE)
	obj("barrelLarge", Vector3(26, 0.8, 22), 0.0, 0.55)


func _build_defense_turret() -> void:
	# 2×2: bệ bê tông, khối ụ súng, nòng pháo dài.
	for i in 2:
		for j in 2:
			tile("metalTile", i, j)
	tile("buildingCorner", 0, 0, 0, 0.8, 0.62, {"metal": ORANGE})
	box(Vector3(10, 7.2, 10), Vector3(7.4, 2.0, 7.4), DARK)
	dome(Vector3(10, 9.6, 10), 3.4, GREY, 0.9)
	cyl(Vector3(10, 9.6, 10), 1.1, 9.0, DARK, -1.0, Vector3(0, 0, -62.0))
	cyl(Vector3(13.4, 11.4, 10), 1.5, 1.8, ORANGE, -1.0, Vector3(0, 0, -62.0))
	box(Vector3(10, 0.8, 3), Vector3(6, 1.2, 2.2), ORANGE)


func _build_space_shuttle() -> void:
	# 3×2: tàu Kenney đỗ trên bệ.
	for i in 3:
		for j in 2:
			tile("metalTile", i, j)
	obj("spaceCraft6", Vector3(15, 0.8, 10), 0.0, 1.2)


func _build_utility_rover() -> void:
	# 1×1: xe tự hành thân cam, mái kính, 4 bánh.
	box(Vector3(5, 1.6, 5), Vector3(5.6, 2.0, 3.8), ORANGE)
	box(Vector3(5.8, 3.6, 5), Vector3(3.0, 1.7, 3.2), GLASS)
	box(Vector3(5, 3.6, 5), Vector3(1.6, 0.4, 3.0), WHITE)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			cyl(Vector3(5 + sx * 2.0, 1.1, 5 + sz * 2.0), 1.1, 1.0, DARK, -1.0, Vector3(90, 0, 0))
	cyl(Vector3(3.6, 3.6, 5), 0.18, 3.0, DARK)


func _build_communications_satellite() -> void:
	# 2×2: vệ tinh trên giá đỡ: thân cầu cam, hai tấm pin mặt trời, đĩa nhỏ.
	for i in 2:
		for j in 2:
			tile("metalTile", i, j)
	obj("pipeStand", Vector3(12, 0.8, 9.5), 0.0, 0.8)
	cyl(Vector3(10, 0.8, 10), 3.4, 1.0, DARK, 2.4)
	cyl(Vector3(10, 1.8, 10), 0.8, 5.0, GREY)
	var c := Vector3(10, 10.0, 10)
	dome(c, 3.2, ORANGE)
	# Hai tấm pin nằm dọc trục Z của lưới, nối vào thân bằng một thanh.
	pipe(c, 0.35, 15.0, GREY, 2)
	box(c + Vector3(0, -0.25, 6.6), Vector3(5.0, 0.5, 6.4), NAVY)
	box(c + Vector3(0, -0.25, -6.6), Vector3(5.0, 0.5, 6.4), NAVY)
	dome(c + Vector3(2.6, 3.2, 2.6), 1.7, WHITE, 0.4)
	cyl(c + Vector3(0, 3.0, 0), 0.3, 3.2, DARK)


func _build_forklift() -> void:
	# 1×1: xe nâng: thân vàng, khung nâng, hai càng, 4 bánh.
	box(Vector3(5.2, 1.4, 5), Vector3(4.2, 2.2, 3.4), YELLOW)
	box(Vector3(4.2, 3.6, 5), Vector3(2.0, 0.4, 3.2), DARK)
	for sz in [-1.0, 1.0]:
		cyl(Vector3(2.6, 0.8, 5 + sz * 1.4), 0.2, 6.0, DARK)     # trụ khung nâng
		box(Vector3(8.4, 1.0, 5 + sz * 1.0), Vector3(3.6, 0.35, 0.7), GREY)  # càng
		for sx in [-1.0, 1.0]:
			cyl(Vector3(5 + sx * 1.5, 1.0, 5 + sz * 1.9), 0.95, 0.8, DARK, -1.0, Vector3(90, 0, 0))
	box(Vector3(2.4, 5.2, 5), Vector3(0.5, 0.4, 3.4), DARK)
	box(Vector3(5.6, 3.6, 5), Vector3(1.2, 2.0, 0.3), ORANGE)


# id → {fp: nền (ô), build: tên hàm dựng, lift: nâng điểm ngắm (đơn vị), variants: danh sách hậu tố ảnh}
const RECIPES := {
	"launch_pad": {"fp": Vector2i(3, 3), "build": "_build_launch_pad", "lift": 14.0, "variants": ["", "_empty", "_rocket"], "pivot": Vector3(18, 0.8, 18)},
	"control_tower": {"fp": Vector2i(2, 2), "build": "_build_control_tower", "lift": 8.0},
	"hangar": {"fp": Vector2i(3, 3), "build": "_build_hangar", "lift": 3.0},
	"research_lab": {"fp": Vector2i(3, 3), "build": "_build_research_lab", "lift": 3.0},
	"fuel_depot": {"fp": Vector2i(3, 2), "build": "_build_fuel_depot", "lift": 2.0},
	"communications_center": {"fp": Vector2i(2, 2), "build": "_build_communications_center", "lift": 6.0},
	"cargo_hub": {"fp": Vector2i(3, 2), "build": "_build_cargo_hub", "lift": 2.0},
	"workshop": {"fp": Vector2i(3, 2), "build": "_build_workshop", "lift": 2.0},
	"power_plant": {"fp": Vector2i(3, 3), "build": "_build_power_plant", "lift": 3.0},
	"operations_center": {"fp": Vector2i(3, 2), "build": "_build_operations_center", "lift": 4.0},
	"storage_hangar": {"fp": Vector2i(3, 3), "build": "_build_storage_hangar", "lift": 3.0},
	"defense_turret": {"fp": Vector2i(2, 2), "build": "_build_defense_turret", "lift": 3.0},
	"space_shuttle": {"fp": Vector2i(3, 2), "build": "_build_space_shuttle", "lift": 2.0},
	"utility_rover": {"fp": Vector2i(1, 1), "build": "_build_utility_rover", "lift": 1.0},
	"communications_satellite": {"fp": Vector2i(2, 2), "build": "_build_communications_satellite", "lift": 5.0},
	"forklift": {"fp": Vector2i(1, 1), "build": "_build_forklift", "lift": 1.0},
}
