class_name SurfaceMap
extends RefCounted
## Bản đồ bề mặt của một chuyến giao hàng (TVT mục 8.4): lưới ô vuông, bãi đáp của tàu ở giữa, vài điểm giao rải quanh,
## vật cản ngẫu nhiên. Chỉ là dữ liệu và tìm đường, không vẽ gì và không biết tới Game: cảnh (SurfaceView) vẽ, Game giữ luật.
## Đơn vị: ô lưới. Độ dài đường đi tính bằng ô (đi chéo dài 1,414 ô).

const SIZE := 14
## Màu nhận diện của từng điểm giao: kiện hàng trên xe mang màu của nơi nó phải tới.
const SITE_COLORS: Array = ["#ff8a3d", "#5ad1ff", "#8ff0a0", "#ffd84a"]

var size := Vector2i(SIZE, SIZE)
var lander := Rect2i(6, 6, 2, 2)     # bãi đáp: 2 × 2 ô, tàu đứng ở giữa
var door := Vector2i(8, 7)           # ô xe robot lăn bánh xuống và quay về lấy kiện
var sites: Array = []                # {cell: Vector2i, door: Vector2i, name: String, color: Color, art: tên công trình làm ảnh}
var rocks: Array = []                # {cell: Vector2i, h: float}: vật cản (đá, thùng thiết bị)
var craters: Array = []              # {g: Vector2, r: float}: hố trang trí, xe đi qua được
var astar := AStarGrid2D.new()


## Dựng một bản đồ cho hành tinh `planet` (một phần tử của GameData.PLANETS) với `n_sites` điểm giao.
static func generate(planet: Dictionary, n_sites: int, rng: RandomNumberGenerator) -> SurfaceMap:
	var m := SurfaceMap.new()
	var surf: Dictionary = planet.surface
	var names: Array = surf.sites
	var arts: Array = surf.get("site_art", [])
	n_sites = clampi(n_sites, 1, mini(names.size(), SITE_COLORS.size()))
	m.astar.region = Rect2i(Vector2i.ZERO, m.size)
	m.astar.cell_size = Vector2.ONE
	m.astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	m.astar.update()
	for x in range(m.lander.position.x, m.lander.end.x):
		for y in range(m.lander.position.y, m.lander.end.y):
			m.astar.set_point_solid(Vector2i(x, y), true)

	# Điểm giao: cách bãi đáp ít nhất 4 ô, cách nhau ít nhất 4 ô, không nằm khuất sau thân tàu.
	var fallback: Array = [Vector2i(11, 3), Vector2i(3, 11), Vector2i(11, 11), Vector2i(2, 5)]
	for i in n_sites:
		var cell := Vector2i(-1, -1)
		for attempt in 300:
			var c := Vector2i(rng.randi_range(1, m.size.x - 3), rng.randi_range(1, m.size.y - 3))
			if m._site_ok(c):
				cell = c
				break
		if cell.x < 0:
			cell = fallback[i]
		m.astar.set_point_solid(cell, true)
		# Cửa của điểm giao ở mặt trước (phía gần camera): ô bên phải hoặc bên dưới.
		var d := cell + (Vector2i(1, 0) if rng.randf() < 0.5 else Vector2i(0, 1))
		m.sites.append({"cell": cell, "door": d, "name": String(names[i]), "color": Color.html(String(SITE_COLORS[i])), "art": String(arts[i]) if i < arts.size() else ""})

	# Vật cản: không đặt lên cửa, không sát bãi đáp.
	var keep_clear: Array = [m.door]
	for s in m.sites:
		keep_clear.append(s.door)
	var density: float = float(surf.rocks)
	for x in m.size.x:
		for y in m.size.y:
			var c := Vector2i(x, y)
			if m.astar.is_point_solid(c) or keep_clear.has(c) or m.lander.grow(1).has_point(c):
				continue
			if rng.randf() < density:
				m.astar.set_point_solid(c, true)
				m.rocks.append({"cell": c, "h": rng.randf_range(12.0, 26.0)})
	# Mọi điểm giao phải tới được từ bãi đáp: gỡ dần vật cản cho tới khi thông đường.
	for s in m.sites:
		while m.path_len(m.door, s.door) < 0.0 and not m.rocks.is_empty():
			var k := rng.randi() % m.rocks.size()
			m.astar.set_point_solid(m.rocks[k].cell, false)
			m.rocks.remove_at(k)

	if String(surf.kind) != "dock":
		for i in 9:
			m.craters.append({"g": Vector2(rng.randf_range(-3.0, float(m.size.x) + 3.0), rng.randf_range(-3.0, float(m.size.y) + 3.0)), "r": rng.randf_range(0.5, 1.5)})
	return m


func _site_ok(c: Vector2i) -> bool:
	var centre := Vector2(lander.position) + Vector2(lander.size) * 0.5
	var v := Vector2(c) + Vector2(0.5, 0.5) - centre
	if maxf(absf(v.x), absf(v.y)) < 4.0:
		return false
	# Thân tàu cao che các ô nằm thẳng phía sau nó trên màn hình (cùng đường chéo, x + y nhỏ hơn).
	if v.x + v.y < 0.0 and absf(v.x - v.y) < 2.5:
		return false
	for s in sites:
		var q: Vector2i = s.cell
		if maxi(absi(q.x - c.x), absi(q.y - c.y)) < 4:
			return false
	return true


func is_free(c: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(c) and not astar.is_point_solid(c)


## Ô đi được gần điểm lưới `g` nhất.
func nearest_free(g: Vector2) -> Vector2i:
	var c0 := Vector2i(clampi(floori(g.x), 0, size.x - 1), clampi(floori(g.y), 0, size.y - 1))
	if is_free(c0):
		return c0
	var best := c0
	var bd := 1.0e9
	for rad in range(1, SIZE):
		for dx in range(-rad, rad + 1):
			for dy in range(-rad, rad + 1):
				if maxi(absi(dx), absi(dy)) != rad:
					continue
				var c := c0 + Vector2i(dx, dy)
				if is_free(c):
					var d := (Vector2(c) + Vector2(0.5, 0.5) - g).length()
					if d < bd:
						bd = d
						best = c
		if bd < 1.0e8:
			return best
	return best


## Các tâm ô trên đường đi từ ô `a` tới ô `b` (không kể ô xuất phát); rỗng nếu không có đường.
func path(a: Vector2i, b: Vector2i) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var ids := astar.get_id_path(a, b)
	for i in range(1, ids.size()):
		out.append(Vector2(ids[i]) + Vector2(0.5, 0.5))
	return out


## Độ dài đường đi từ ô `a` tới ô `b`, tính bằng ô; −1 nếu không có đường.
func path_len(a: Vector2i, b: Vector2i) -> float:
	if a == b:
		return 0.0
	var ids := astar.get_id_path(a, b)
	if ids.is_empty():
		return -1.0
	var total := 0.0
	for i in range(1, ids.size()):
		total += Vector2(ids[i] - ids[i - 1]).length()
	return total


## Thứ tự lấy kiện ở tàu: điểm giao gần bãi đáp trước.
func sites_by_distance() -> Array:
	var order: Array = range(sites.size())
	order.sort_custom(func(a: int, b: int) -> bool: return path_len(door, sites[a].door) < path_len(door, sites[b].door))
	return order


## Quãng đường (ô) của một kế hoạch giao "đủ dùng": mỗi lượt lấy kiện theo `sites_by_distance()` cho tới khi xe đầy (`cap` kiện),
## giao lần lượt cho điểm gần nhất, còn kiện trên tàu thì quay về lấy. `counts[i]` = số kiện của điểm giao i.
## Dùng để định dung lượng pin của xe robot (TVT-R38): không phải đường ngắn nhất, nên người chơi đi khéo sẽ dư pin.
func plan_length(counts: Array, cap: int) -> float:
	var left: Array = counts.duplicate()
	var order := sites_by_distance()
	var pos := door
	var total := 0.0
	var guard := 0
	while guard < 64:
		guard += 1
		var truck: Array = []
		truck.resize(sites.size())
		truck.fill(0)
		var room := maxi(1, cap)
		for i in order:
			var take := mini(room, int(left[i]))
			truck[i] = take
			left[i] = int(left[i]) - take
			room -= take
		var carried := 0
		for n in truck:
			carried += int(n)
		if carried == 0:
			break
		while carried > 0:
			var best := -1
			var bd := 1.0e9
			for i in sites.size():
				if int(truck[i]) > 0:
					var d := path_len(pos, sites[i].door)
					if d >= 0.0 and d < bd:
						bd = d
						best = i
			if best < 0:
				return total
			total += bd
			pos = sites[best].door
			carried -= int(truck[best])
			truck[best] = 0
		var remain := 0
		for n in left:
			remain += int(n)
		if remain == 0:
			break
		total += maxf(0.0, path_len(pos, door))
		pos = door
	return total
