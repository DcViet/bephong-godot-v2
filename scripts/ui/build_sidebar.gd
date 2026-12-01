class_name BuildSidebar
extends PanelContainer
## Thanh xây dựng bên phải kiểu Red Alert 2: radar nhỏ, bộ đếm tiền / nợ / uy tín, ba tab (Công trình, Bệ phóng, Tàu)
## và lưới ô cameo bằng ảnh sprite. Bấm ô để xây / nâng cấp / mua; ô bị khoá hiện lý do khi bấm.
## Không có luật trò chơi: mọi hành động gọi hàm có sẵn của Game (xây ngay tại vị trí cố định của cảnh).
##
## `embedded` = true (màn dọc): nằm trong bảng trượt, không có radar và bộ đếm (đã có ở thanh trên), nền sáng.

enum Tab { BUILDINGS, PADS, ROCKETS }

const SPRITE_DIR := "res://assets/spaceport/"
const FAC_KEYS: Array = ["shop", "wx", "fuel", "asm"]
## Ảnh của một chỗ đặt công trình: lấy từ công trình mà bản đồ gán cho chỗ đó (slot.Building) trong danh mục công trình.

@export var embedded := false

var _tab: Tab = Tab.BUILDINGS
var _minimap: BuildMinimap
var _grid: GridContainer
var _land_icon: Texture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	if embedded:
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	else:
		theme_type_variation = "Sidebar"


func refresh() -> void:
	UIKit.clear(self)
	if Game.s.is_empty():
		return
	var root := UIKit.vbox(8)
	add_child(root)
	if not embedded:
		_minimap = BuildMinimap.new()
		root.add_child(_minimap)
		_minimap.queue_redraw()
		root.add_child(_counters())
	root.add_child(_tabs())
	_grid = GridContainer.new()
	_grid.columns = 3 if embedded else 2
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if embedded:
		root.add_child(_grid)    # bảng trượt chứa trang này đã tự cuộn
	else:
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		root.add_child(scroll)
		scroll.add_child(_grid)
	match _tab:
		Tab.BUILDINGS:
			_fill_buildings()
		Tab.PADS:
			_fill_pads()
		_:
			_fill_rockets()


## Các ô cameo đang hiện (để test và để cảnh nhấp nháy đúng ô).
func cameos() -> Array[BuildCameo]:
	var out: Array[BuildCameo] = []
	if _grid != null:
		for c in _grid.get_children():
			if c is BuildCameo:
				out.append(c)
	return out


func set_tab(t: Tab) -> void:
	_tab = t
	refresh()


# ---------------- phần đầu: bộ đếm, tab ----------------

func _counters() -> Control:
	var s: Dictionary = Game.s
	var net: int = Game.upkeep() + Game.interest()
	var box := UIKit.vbox(2)
	var money := UIKit.lbl(Game.fmt(s.money), "SideBig")
	money.tooltip_text = "Tiền. Chi phí vận hành −%s mỗi ngày" % Game.fmt(net)
	if s.money < 0:
		money.add_theme_color_override("font_color", Color.html("#ff8a80"))
	box.add_child(_row("TIỀN", money))
	var debt := UIKit.lbl(Game.fmt(s.debt), "SideValue")
	debt.tooltip_text = "Lãi 0,25%% mỗi ngày" if s.debt > 0 else "Không nợ"
	var rep := UIKit.lbl(str(s.rep), "SideValue")
	rep.tooltip_text = "Mở GEO ở 8, Mặt Trăng ở 35"
	var two := UIKit.hbox(14)
	two.add_child(_row("NỢ", debt))
	two.add_child(_row("UY TÍN", rep))
	box.add_child(two)
	return box


func _row(key: String, value: Label) -> Control:
	var h := UIKit.hbox(6)
	var k := UIKit.lbl(key, "SideKey")
	k.size_flags_vertical = Control.SIZE_SHRINK_END
	h.add_child(k)
	h.add_child(value)
	return h


func _tabs() -> Control:
	var h := UIKit.hbox(4)
	var names := ["CÔNG TRÌNH", "BỆ PHÓNG", "TÀU"]
	for i in 3:
		var on: bool = int(_tab) == i
		var v := ("TabOn" if on else "Tab") if embedded else ("SideTabOn" if on else "SideTab")
		var b := UIKit.btn(names[i], v, set_tab.bind(i))
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	return h


# ---------------- ô cameo ----------------

func _slot_image(key: String) -> String:
	var def := BuildingCatalog.get_def(GameMap.load_map(GameData.MAP_ID).slot_building(key))
	return def.art.texture.resource_path


func _cameo(image_path: String, title: String) -> BuildCameo:
	var c := BuildCameo.new()
	c.set_image(image_path)
	c.title = title
	c.disabled = Game.launching
	_grid.add_child(c)
	return c


## Gắn hành động: nếu đang bị khoá thì bấm chỉ hiện lý do (như RA2 báo "không xây được"), không thì làm và báo kết quả.
func _bind(c: BuildCameo, reason: String, action: Callable, done_msg: String = "") -> void:
	c.tooltip_text = reason
	c.pressed.connect(func() -> void:
		if reason != "":
			Game.toast.emit(reason)
			return
		action.call()
		if done_msg != "":
			Game.toast.emit(done_msg))


func _fill_buildings() -> void:
	var money: int = int(Game.s.money)
	for key in FAC_KEYS:
		var f: Dictionary = GameData.FAC[key]
		var lv: int = int(Game.s.fac[key])
		var c := _cameo(_slot_image(key), String(f.name))
		c.level = lv
		var reason := ""
		if lv >= 3:
			c.cstate = BuildCameo.State.MAXED
			c.line = "Tối đa"
		else:
			var cost: int = int(f.cost[lv])
			c.line = ("Xây " if lv == 0 else "Cấp %d · " % (lv + 1)) + Game.fmt(cost)
			var blk := Game.land_block(lv + 1)
			if blk != "":
				reason = blk
			elif money < cost:
				reason = "Không đủ tiền"
			if reason != "":
				c.cstate = BuildCameo.State.LOCKED
				c.line_bad = true
		var info: String = String(f.fx[maxi(lv - 1, 0)]) if lv > 0 else "Chưa xây · " + String(f.fx[0])
		_bind(c, reason, Game.upgrade_facility.bind(key), ("Đã xây %s" % String(f.name).to_lower()) if lv == 0 else "Đã nâng %s lên cấp %d" % [String(f.name).to_lower(), lv + 1])
		if reason == "":
			c.tooltip_text = info
	_land_cameo()


func _land_cameo() -> void:
	var land: Dictionary = Game.s.land
	var st: int = int(land.stage)
	var c := BuildCameo.new()
	c.tex = _land_texture()
	c.title = "Mở rộng đất"
	c.disabled = Game.launching
	_grid.add_child(c)
	if int(land.left) > 0:
		var L: Dictionary = GameData.LAND[int(land.target)]
		c.cstate = BuildCameo.State.BUSY
		c.line = "%s · còn %dn" % [L.short, int(land.left)]
		c.progress = float(int(land.total) - int(land.left)) / float(maxi(1, int(land.total)))
		_bind(c, "Đang thi công " + String(L.short), Callable())
	elif st >= 2:
		c.cstate = BuildCameo.State.MAXED
		c.line = "Đã mở hết"
		_bind(c, "Đã cải tạo hết", Callable())
	else:
		var L2: Dictionary = GameData.LAND[st + 1]
		var why := Game.reclaim_blocked()
		c.line = "%s · %s" % [L2.short, Game.fmt(L2.cost)]
		if why != "":
			c.cstate = BuildCameo.State.LOCKED
			c.line_bad = true
		_bind(c, why, Game.start_reclaim)
		if why == "":
			c.tooltip_text = String(L2.fx)


func _fill_pads() -> void:
	var s: Dictionary = Game.s
	var money: int = int(s.money)
	var n: int = s.pads.size()
	for i in 3:
		if i < n:
			var p: Dictionary = s.pads[i]
			var lvl: int = int(p.lvl)
			var title := "Bệ %s" % p.name
			if int(p.busy) > 0:
				title += " · bận %dn" % int(p.busy)
			var c := _cameo(_slot_image("pad1"), title)
			c.level = lvl
			var reason := ""
			if lvl >= 3:
				c.cstate = BuildCameo.State.MAXED
				c.line = "Tối đa"
			else:
				var cost: int = int(GameData.PAD_UP[lvl])
				c.line = "Cấp %d · %s" % [lvl + 1, Game.fmt(cost)]
				var blk := Game.land_block(lvl + 1)
				if blk != "":
					reason = blk
				elif money < cost:
					reason = "Không đủ tiền"
				if reason != "":
					c.cstate = BuildCameo.State.LOCKED
					c.line_bad = true
			_bind(c, reason, Game.upgrade_pad.bind(p.id), "Đã nâng bệ %s lên cấp %d" % [p.name, lvl + 1])
			if reason == "":
				c.tooltip_text = "Bệ cấp cao hơn phóng được tàu nặng hơn"
		elif i == n:
			var c2 := _cameo(_slot_image("pad1"), "Bệ mới")
			var cost2: int = int(GameData.PAD_NEW[n])
			c2.line = "Xây " + Game.fmt(cost2)
			c2.modulate = Color(1, 1, 1, 0.85)
			var blk2 := Game.land_block(1)
			var reason2 := blk2
			if reason2 == "" and money < cost2:
				reason2 = "Không đủ tiền"
			if reason2 != "":
				c2.cstate = BuildCameo.State.LOCKED
				c2.line_bad = true
			_bind(c2, reason2, Game.build_pad, "Đã xây bệ phóng mới")
		else:
			var c3 := _cameo(_slot_image("pad1"), "Bệ %s" % "ABC"[i])
			c3.cstate = BuildCameo.State.LOCKED
			c3.line = "Cần bệ trước"
			_bind(c3, "Xây bệ trước đó trước", Callable())


func _fill_rockets() -> void:
	var s: Dictionary = Game.s
	var money: int = int(s.money)
	var biggest: float = 0.0
	for k in GameData.ROCKETS:
		biggest = maxf(biggest, float(LaunchView.ROCKET_SCALE.get(k, 1.0)))
	for k in GameData.ROCKETS:
		var R: Dictionary = GameData.ROCKETS[k]
		var owned := 0
		for r in s.rockets:
			if r.type == k:
				owned += 1
		var c := _cameo(SPRITE_DIR + "launch_pad_rocket.png", "%s%s" % [R.name, (" ×%d" % owned) if owned > 0 else ""])
		c.img_scale = float(LaunchView.ROCKET_SCALE.get(k, 1.0)) / biggest
		c.line = "%s t · %s" % [str(R.payload), Game.fmt(R.price)]
		var reason := ""
		if Game.rocket_locked(R):
			reason = "Cần uy tín %d" % int(R.rep)
		elif money < int(R.price):
			reason = "Không đủ tiền"
		if reason != "":
			c.cstate = BuildCameo.State.LOCKED
			c.line_bad = true
		_bind(c, reason, Game.buy_rocket.bind(k), "Đã mua tàu %s" % R.name)
		if reason == "":
			c.tooltip_text = "%s · tới %s · cần bệ cấp %d" % [R.name, GameData.ORB[R.reach].label, int(R.pad_lvl)]


## Biểu tượng đất: hình thoi nền bê tông có viền vàng cảnh báo, vẽ một lần bằng mã.
func _land_texture() -> Texture2D:
	if _land_icon != null:
		return _land_icon
	var w := 96
	var h := 56
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var d: float = absf(float(x) - w * 0.5) / (w * 0.5) + absf(float(y) - h * 0.5) / (h * 0.5)
			if d <= 0.78:
				img.set_pixel(x, y, Color.html("#cfd5db"))
			elif d <= 1.0:
				img.set_pixel(x, y, Color.html("#f2c518"))
	_land_icon = ImageTexture.create_from_image(img)
	return _land_icon
