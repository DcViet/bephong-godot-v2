extends SceneTree
## Tách sprite bệ phóng (đã làm sạch) thành hai ảnh CÙNG kích thước để vẽ chồng khít nhau:
##   godot --headless --path . -s res://tools/split_pad.gd
##   res://assets/spaceport/launch_pad_empty.png   giàn phóng và thiết bị, không có tên lửa
##   res://assets/spaceport/launch_pad_rocket.png  chỉ tên lửa (thân trắng, mũi cam, đai xanh, hai tên lửa đẩy)
## Lý do: tên lửa phải tách riêng để bay lên khi phóng. Chạy SAU tools/clean_sprites.gd.
##
## Cách tách: từ điểm giữa thân tên lửa, lan theo các điểm "giống tên lửa" (trắng/xám sáng, xanh bão hoà, cam bão hoà),
## rồi lấp các lỗ kín (cửa sổ). Giàn phóng màu xám xanh tối nên không bị lấy theo.

const DIR := "res://assets/spaceport/"
const SEED := Vector2i(147, 130)    # giữa thân tên lửa (px ảnh gốc)
const ROCKET_BOTTOM := 214          # hàng đáy tên lửa (px ảnh gốc)
const EDGE_GROW := 3               # số điểm ảnh xoá thêm quanh tên lửa trong ảnh bệ

const N8: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]


func _init() -> void:
	var img := Image.load_from_file(DIR + "launch_pad.png")
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var mask := PackedByteArray()
	mask.resize(w * h)
	var stack: Array[int] = [SEED.y * w + SEED.x]
	mask[SEED.y * w + SEED.x] = 1
	while not stack.is_empty():
		var p: int = stack.pop_back()
		var px := p % w
		var py := p / w
		for d in N8:
			var nx: int = px + d.x
			var ny: int = py + d.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var q := ny * w + nx
			if mask[q] == 1:
				continue
			var c := img.get_pixel(nx, ny)
			if c.a >= 0.5 and _rocket_color(c):
				mask[q] = 1
				stack.append(q)
	_fill_holes(img, mask, w, h)
	# Cắt mảnh cam vụn dưới chân tên lửa (đáy thật của các tên lửa đẩy nằm ở hàng ROCKET_BOTTOM).
	for y in range(ROCKET_BOTTOM + 1, h):
		for x in w:
			mask[y * w + x] = 0
	_drop_small(mask, w, h, 80)
	# Ảnh bệ: xoá thêm một vành quanh tên lửa (viền mờ của nó), rồi bỏ các mảnh vụn còn sót.
	var cut := _dilate(mask, w, h, EDGE_GROW)
	var rocket := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var empty := img.duplicate() as Image
	for i in w * h:
		if cut[i] == 1:
			empty.set_pixel(i % w, i / w, Color(0, 0, 0, 0))
	var keep := PackedByteArray()
	keep.resize(w * h)
	for i in w * h:
		if empty.get_pixel(i % w, i / w).a >= 0.5:
			keep[i] = 1
	_drop_small(keep, w, h, 40)
	for i in w * h:
		if keep[i] == 0:
			empty.set_pixel(i % w, i / w, Color(0, 0, 0, 0))
	var minx := w
	var maxx := 0
	var miny := h
	var maxy := 0
	var count := 0
	for y in h:
		for x in w:
			if mask[y * w + x] == 1:
				rocket.set_pixel(x, y, img.get_pixel(x, y))
				minx = mini(minx, x)
				maxx = maxi(maxx, x)
				miny = mini(miny, y)
				maxy = maxi(maxy, y)
				count += 1
	rocket.save_png(DIR + "launch_pad_rocket.png")
	empty.save_png(DIR + "launch_pad_empty.png")
	print("Tên lửa: %d điểm, hộp (%d,%d)-(%d,%d), đáy giữa = (%d, %d)" % [count, minx, miny, maxx, maxy, (minx + maxx) / 2, maxy])
	quit()


func _rocket_color(c: Color) -> bool:
	if c.v > 0.58 and c.s < 0.32:
		return true    # thân trắng / xám sáng
	if c.s > 0.55 and c.v > 0.35 and c.h > 0.55 and c.h < 0.68:
		return true    # xanh bão hoà (đai, mũi đẩy)
	if c.s > 0.6 and c.v > 0.55 and c.h > 0.03 and c.h < 0.11:
		return true    # cam bão hoà (mũi, chân tên lửa đẩy)
	return false


## Bỏ khỏi mặt nạ các vùng liền nhau nhỏ hơn `min_area` điểm.
func _drop_small(mask: PackedByteArray, w: int, h: int, min_area: int) -> void:
	var seen := PackedByteArray()
	seen.resize(w * h)
	for i in w * h:
		if mask[i] == 0 or seen[i] == 1:
			continue
		var comp: Array[int] = []
		var stack: Array[int] = [i]
		seen[i] = 1
		while not stack.is_empty():
			var p: int = stack.pop_back()
			comp.append(p)
			var px := p % w
			var py := p / w
			for d in N8:
				var nx: int = px + d.x
				var ny: int = py + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var q := ny * w + nx
				if mask[q] == 1 and seen[q] == 0:
					seen[q] = 1
					stack.append(q)
		if comp.size() < min_area:
			for p in comp:
				mask[p] = 0


## Mặt nạ nở ra `r` điểm ảnh (hình vuông).
func _dilate(mask: PackedByteArray, w: int, h: int, r: int) -> PackedByteArray:
	var out := mask.duplicate()
	for y in h:
		for x in w:
			if mask[y * w + x] == 0:
				continue
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var nx := x + dx
					var ny := y + dy
					if nx >= 0 and ny >= 0 and nx < w and ny < h:
						out[ny * w + nx] = 1
	return out


## Điểm không thuộc mặt nạ mà không nối được ra ngoài ảnh (cửa sổ, chi tiết tối) → thuộc về tên lửa.
func _fill_holes(img: Image, mask: PackedByteArray, w: int, h: int) -> void:
	var outside := PackedByteArray()
	outside.resize(w * h)
	var stack: Array[int] = []
	for x in w:
		for y in [0, h - 1]:
			if mask[y * w + x] == 0 and outside[y * w + x] == 0:
				outside[y * w + x] = 1
				stack.append(y * w + x)
	for y in h:
		for x in [0, w - 1]:
			if mask[y * w + x] == 0 and outside[y * w + x] == 0:
				outside[y * w + x] = 1
				stack.append(y * w + x)
	while not stack.is_empty():
		var p: int = stack.pop_back()
		var px := p % w
		var py := p / w
		for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			var nx: int = px + d.x
			var ny: int = py + d.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var q := ny * w + nx
			if mask[q] == 0 and outside[q] == 0:
				outside[q] = 1
				stack.append(q)
	# Chỉ lấp lỗ nhỏ nằm trong thân tên lửa, không lấy cả vùng kín lớn (tránh nuốt giàn phóng nếu có vòng kín).
	var holes := 0
	for i in w * h:
		if mask[i] == 0 and outside[i] == 0 and img.get_pixel(i % w, i / w).a >= 0.5:
			mask[i] = 1
			holes += 1
	print("lấp %d điểm lỗ" % holes)
