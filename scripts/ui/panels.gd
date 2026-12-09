class_name Panels
extends RefCounted
## Nội dung các thẻ nổi (mở khi xe tới một trạm, hoặc từ điện thoại). Mỗi hàm dựng lại toàn bộ nội dung vào `box`
## từ trạng thái hiện tại của Game; main.gd gọi lại mỗi khi Game.changed. Thiết kế: docs/specs/tram-van-tai.md mục 10.

static func _row(left: Control, title: String, sub: String, right: Control = null, dim: bool = false) -> PanelContainer:
	var p := UIKit.panel("RowDim" if dim else "Row")
	var h := UIKit.hbox(12)
	p.add_child(h)
	if left != null:
		h.add_child(left)
	var v := UIKit.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(UIKit.lbl(title, "Head", true))
	if sub != "":
		v.add_child(UIKit.lbl(sub, "Muted", true))
	if right != null:
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(right)
	return p


## Nút có giá: "120" + biểu tượng xu / ngọc.
static func _price_btn(amount: int, icon: String, variation: String, cb: Callable, disabled: bool = false) -> Button:
	var b := UIKit.btn(str(amount) + "  ", variation, cb, disabled)
	b.custom_minimum_size = Vector2(96, 0)
	var ic := IconView.make(icon, 18)
	ic.anchor_left = 1.0
	ic.anchor_right = 1.0
	ic.anchor_top = 0.5
	ic.anchor_bottom = 0.5
	ic.offset_left = -34.0
	ic.offset_right = -16.0
	ic.offset_top = -12.0
	ic.offset_bottom = 6.0
	b.add_child(ic)
	return b


## Đánh dấu một ô để main.gd đưa nó xuống đáy thẻ, ngoài vùng cuộn: nút chính của thẻ phải luôn thấy được.
static func _pin(c: Control) -> Control:
	c.set_meta("pin", true)
	return c


static func _pips(level: int, total: int, on: Color = UIKit.IGNITE, w: int = 14) -> Control:
	var h := UIKit.hbox(3)
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in total:
		var d := Panel.new()
		d.custom_minimum_size = Vector2(w, 8)
		d.add_theme_stylebox_override("panel", UIKit.flat(on if i < level else UIKit.LINE, Color(0, 0, 0, 0), 0, 4))
		h.add_child(d)
	return h


static func _section(box: VBoxContainer, text: String, right: String = "") -> void:
	var h := UIKit.hbox(6)
	h.add_child(UIKit.lbl(text, "Small"))
	h.add_child(UIKit.spacer())
	if right != "":
		h.add_child(UIKit.lbl(right, "Num"))
	box.add_child(h)


static func _hint(box: VBoxContainer, text: String, color: Color = Color(0, 0, 0, 0)) -> void:
	var l := UIKit.lbl(text, "Muted", true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if color.a > 0.0:
		l.add_theme_color_override("font_color", color)
	box.add_child(l)


static func _coins(amount: int) -> Control:
	var h := UIKit.hbox(4)
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_child(UIKit.lbl(str(amount), "Num"))
	h.add_child(IconView.make("coin", 18))
	return h


## Biểu tượng kiện hàng: ảnh kiện theo loại hàng trên đĩa nhạt mang màu của loại đó.
static func _crate(o: Dictionary, px: float = 40.0) -> IconView:
	var t: Dictionary = GameData.CARGO_TYPES[String(o.type)]
	var v := IconView.make_tex(Art.crate(String(o.type)), Vector2(px, px))
	var col := Color.html(String(t.color))
	v.disc = Color(col.r, col.g, col.b, 0.34)
	return v


## Một dòng đơn hàng: "Rau tươi" / "Tới Mặt Trăng · 2 ô · Dễ hỏng · còn 2,5 ngày" / tiền công + nút.
## (Không dùng ký tự mũi tên hay dấu trừ toán học: phông mặc định của Godot không có.)
static func _order_row(o: Dictionary, button: Control = null, extra: String = "", dim: bool = false) -> PanelContainer:
	var t: Dictionary = GameData.CARGO_TYPES[String(o.type)]
	var left := Game.days_left(o)
	var sub := "Tới %s · %d ô · %s · còn %s" % [GameData.planet(String(o.dest)).name, int(o.slots), t.name, GameData.fmt_days(left)]
	if extra != "":
		sub += " · " + extra
	var right := UIKit.vbox(4)
	right.add_child(_coins(int(o.pay)))
	if button != null:
		right.add_child(button)
	var p := _row(_crate(o), String(o.name), sub, right, dim)
	if left < 1.0:
		var v: VBoxContainer = p.get_child(0).get_child(1)
		(v.get_child(1) as Label).add_theme_color_override("font_color", UIKit.BAD)
	return p


static func _small_btn(text: String, variation: String, cb: Callable, disabled: bool = false) -> Button:
	var b := UIKit.btn(text, variation, cb, disabled)
	b.add_theme_font_size_override("font_size", 13)
	return b


# ======================= Đài chỉ huy: bảng đơn và nhiệm vụ =======================

static func orders(box: VBoxContainer, main: Control, can_act: bool, tab: String) -> void:
	var tabs := UIKit.hbox(6)
	var ready := Game.quests_ready()
	tabs.add_child(UIKit.btn("Bảng đơn", "TabOn" if tab == "board" else "Tab", Callable(main, "set_orders_tab").bind("board")))
	tabs.add_child(UIKit.btn("Nhiệm vụ" + (" (%d)" % ready if ready > 0 else ""), "TabOn" if tab == "quests" else "Tab", Callable(main, "set_orders_tab").bind("quests")))
	box.add_child(tabs)
	if tab == "quests":
		quests(box, main, can_act)
		return

	var board: Array = Game.s.board
	_section(box, "Đơn mới", "%d/%d" % [board.size(), Game.board_max()])
	if board.is_empty():
		_hint(box, "Chưa có đơn mới. Mỗi ngày trạm có thêm một hai đơn.")
	for o in board:
		var b: Control = null
		if can_act:
			b = _small_btn("Nhận", "Primary", Game.accept_order.bind(int(o.id)))
		box.add_child(_order_row(o, b))
	if not can_act and not board.is_empty():
		_hint(box, "Lái xe tới Đài chỉ huy để nhận đơn.")

	var acc: Array = Game.s.accepted
	if not acc.is_empty():
		_section(box, "Đã nhận", "%d/%d" % [acc.size(), GameData.ACCEPT_MAX])
		var where := {"depot": "ở Kho hàng", "rover": "trên xe", "ship": "trên tàu"}
		for o in acc:
			var b: Control = null
			if can_act and String(o.at) != "ship":
				b = _small_btn("Bỏ", "Ghost", Game.drop_order.bind(int(o.id)))
			box.add_child(_order_row(o, b, String(where[String(o.at)]), true))
		if can_act:
			_hint(box, "Bỏ đơn đã nhận, hoặc để quá hạn, thì mất %d%% tiền công làm tiền cọc." % roundi(GameData.DROP_FEE * 100.0))


static func quests(box: VBoxContainer, _main: Control, can_claim: bool) -> void:
	var qs: Array = Game.s.quests
	for i in qs.size():
		var q: Dictionary = qs[i]
		var done := Game.quest_done(q)
		var right: Control
		if done and can_claim:
			right = UIKit.btn("Nhận", "Primary", Game.claim_quest.bind(i))
		elif done:
			right = UIKit.tag("Xong", UIKit.GOOD)
		else:
			right = UIKit.lbl("%d/%d" % [int(q.have), int(q.need)], "Num")
		var reward := "Thưởng: %d ngọc · %d xu" % [int(q.gems), int(q.coins)]
		var p := _row(IconView.make("flag", 34, UIKit.IGNITE), String(q.text), reward, right)
		var v: VBoxContainer = p.get_child(0).get_child(1)
		v.add_child(UIKit.bar(float(q.have) / maxf(1.0, float(q.need)), 8, UIKit.GOOD if done else UIKit.ACCENT))
		box.add_child(p)
	if not can_claim and Game.quests_ready() > 0:
		_hint(box, "Lái xe tới Đài chỉ huy để nhận thưởng.")


# ======================= Kho hàng, thùng xe =======================

static func depot(box: VBoxContainer, _main: Control, can_act: bool) -> void:
	var wait := Game.at_depot()
	var rover := Game.on_rover()
	var cap := Game.cargo_cap()
	_section(box, "Kiện chờ ở kho", str(wait.size()))
	if wait.is_empty():
		_hint(box, "Kho đang trống. Nhận đơn ở Đài chỉ huy thì kiện hàng sẽ về đây.")
	for o in wait:
		var b: Control = null
		if can_act:
			b = _small_btn("Lấy", "Primary", Game.rover_load.bind(int(o.id)), rover.size() >= cap)
		box.add_child(_order_row(o, b))
	if can_act and wait.size() > 1 and rover.size() < cap:
		box.add_child(UIKit.btn("Lấy các kiện gấp nhất cho đầy xe", "Primary", Game.rover_load_all))
	_section(box, "Trên xe", "%d/%d kiện" % [rover.size(), cap])
	for o in rover:
		var b: Control = null
		if can_act:
			b = _small_btn("Trả kho", "Ghost", Game.rover_unload.bind(int(o.id)))
		box.add_child(_order_row(o, b, "", true))
	if not rover.is_empty():
		_hint(box, "Lái xe ra Bệ phóng để chất các kiện này lên tàu.")
	elif not can_act and not wait.is_empty():
		_hint(box, "Lái xe tới Kho hàng để lấy kiện.")


static func rover(box: VBoxContainer, _main: Control) -> void:
	var list := Game.on_rover()
	var scrap := int(Game.s.get("load", 0))
	_section(box, "Trên xe", "%d/%d chỗ" % [Game.rover_used(), Game.cargo_cap()])
	if list.is_empty() and scrap == 0:
		_hint(box, "Xe đang trống. Lấy kiện ở Kho hàng rồi chở ra Bệ phóng, hoặc ra bãi gom phế liệu.")
	for o in list:
		box.add_child(_order_row(o))
	if scrap > 0:
		box.add_child(_row(IconView.make("cube", 40), "Phế liệu", "%d tải · chở ra Trạm ép để ép thành khối" % scrap))
	var wait := Game.at_depot().size()
	if wait > 0:
		_hint(box, "Còn %d kiện chờ ở Kho hàng." % wait)


# ======================= Trạm ép (BPL mục 4) =======================

static func press(box: VBoxContainer, _main: Control) -> void:
	var cubes := UIKit.lbl(str(int(Game.s.get("cubes", 0))), "Title")
	box.add_child(_row(IconView.make("cube", 44), "Khối ép", "Mỗi tải phế liệu xe chở tới đây ép thành một khối.", cubes))
	var scrap := int(Game.s.get("load", 0))
	if scrap > 0:
		_hint(box, "Trên xe còn %d tải chưa ép." % scrap)
	# Bảy công trình cũ (BPL mục 4.5): giá, lợi ích và nút Khôi phục.
	var done := (Game.s.get("restored", []) as Array).size()
	_section(box, "Công trình cũ", "%d/%d" % [done, GameData.RESTORE.size()])
	for e in GameData.RESTORE:
		var id := String(e.id)
		var why := Game.restore_block(id)
		var right := UIKit.vbox(4)
		if Game.restored(id):
			right.add_child(UIKit.tag("Đã khôi phục", UIKit.GOOD))
		else:
			var cost := UIKit.hbox(4)
			cost.alignment = BoxContainer.ALIGNMENT_END
			cost.add_child(UIKit.lbl(str(int(e.cubes)), "Num"))
			cost.add_child(IconView.make("cube", 18))
			cost.add_child(UIKit.lbl(" %d" % int(e.coins), "Num"))
			cost.add_child(IconView.make("coin", 18))
			right.add_child(cost)
			var z := Game.salvage_zone(String(e.zone))
			if not z.is_empty() and not Game.zone_open(z):
				right.add_child(UIKit.tag("Cấp %d" % int(z.level), UIKit.MUTE))
			else:
				right.add_child(_small_btn("Khôi phục", "Primary", Game.restore.bind(id), why != ""))
		var def := BuildingCatalog.get_def(StringName(id))
		var pic: Control = IconView.make_tex(def.art.texture, Vector2(64, 46)) if def != null and def.art != null else IconView.make("cube", 40)
		var sub := String(e.fx)
		if why != "" and not Game.restored(id) and why.begins_with("Thiếu"):
			sub += " · " + why
		box.add_child(_row(pic, String(e.name), sub, right, not Game.restored(id)))
	_section(box, "Dọn bãi")
	for z in Game.salvage_zones():
		var open := Game.zone_open(z)
		var prog := Game.zone_progress(String(z.key))
		var sub := "Mở ở cấp %d" % int(z.level)
		if open:
			sub = "Đã dọn sạch" if prog.x >= prog.y and prog.y > 0 else "Đã dọn %d trên %d đống" % [prog.x, prog.y]
		var p := _row(null, String(z.name), sub, null, not open)
		var v: VBoxContainer = p.get_child(0).get_child(0)
		v.add_child(UIKit.bar(float(prog.x) / maxf(1.0, float(prog.y)) if open else 0.0, 8, UIKit.GOOD if prog.x >= prog.y else UIKit.ACCENT))
		box.add_child(p)
	_hint(box, "Chạm vào một đống phế liệu ngoài bãi để xe ra gom. Mỗi tải chiếm một chỗ trên thùng xe, chung với kiện hàng.")


# ======================= Bệ phóng =======================

## `image` khác null thì hiện ảnh đó phía trên tên (ảnh hành tinh ở thẻ Bệ phóng).
static func _picker(box: VBoxContainer, title: String, sub: String, prev: Callable, next: Callable, arrows: bool = true, image: Texture2D = null) -> void:
	var pick := UIKit.hbox(8)
	if arrows:
		var a := RoundButton.make("left", 38.0, UIKit.CARD2)
		a.icon_color = UIKit.INK
		a.custom_minimum_size = Vector2(46, 46)
		a.pressed.connect(prev)
		pick.add_child(a)
	var mid := UIKit.vbox(0)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if image != null:
		mid.add_child(IconView.make_tex(image, Vector2(84, 84)))
	var name := UIKit.lbl(title, "Title")
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(name)
	var s := UIKit.lbl(sub, "Muted")
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(s)
	pick.add_child(mid)
	if arrows:
		var b := RoundButton.make("right", 38.0, UIKit.CARD2)
		b.icon_color = UIKit.INK
		b.custom_minimum_size = Vector2(46, 46)
		b.pressed.connect(next)
		pick.add_child(b)
	box.add_child(pick)


## Hồ sơ hành tinh: năm chỉ số (TVT mục 4), xếp hai cột cho gọn.
static func _profile(p: Dictionary) -> PanelContainer:
	var panel := UIKit.panel("RowDim")
	var v := UIKit.vbox(5)
	panel.add_child(v)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 5)
	v.add_child(g)
	for row in [["Năng lượng", int(p.energy)], ["Hạ cánh", int(p.landing)], ["Môi trường", int(p.env)]]:
		var cell := UIKit.hbox(6)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := UIKit.lbl(String(row[0]), "Small")
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(l)
		cell.add_child(_pips(int(row[1]), 5, UIKit.IGNITE, 10))
		g.add_child(cell)
	var fl := UIKit.hbox(6)
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fll := UIKit.lbl("Bay một chiều", "Small")
	fll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl.add_child(fll)
	fl.add_child(UIKit.lbl("%d ngày" % int(p.flight), "Num"))
	g.add_child(fl)
	v.add_child(UIKit.lbl("Cửa sổ phóng: " + ("luôn mở" if int(p.cycle) == 0 else "%d ngày một lần, mở %d ngày" % [int(p.cycle), int(p.open)]), "Muted"))
	return panel


static func launch(box: VBoxContainer, _main: Control) -> void:
	var p := Game.planet()
	var sh := Game.ship()
	var cap := Game.cap_now()
	var used := Game.ship_used()
	var loaded := Game.on_ship()
	var rover := Game.on_rover()

	_picker(box, String(p.name), String(p.sub), Game.cycle_dest.bind(-1), Game.cycle_dest.bind(1), true, Art.planet(String(p.id)))
	# NP-R19: bản đồ tuyến bay tới điểm đến đang chọn (kể cả tuyến chưa mở), lặp lại liên tục.
	var route := RouteMap.new()
	route.dest = String(p.id)
	route.custom_minimum_size = Vector2(0, 190)
	box.add_child(route)
	# NP-R30: vài dòng tính toán quỹ đạo thật của tuyến (vis-viva, Hohmann).
	var calc := UIKit.panel("RowDim")
	var calc_v := UIKit.vbox(2)
	calc.add_child(calc_v)
	for line in OrbitMath.summary(String(p.id)):
		calc_v.add_child(UIKit.lbl(String(line), "Muted", true))
	box.add_child(calc)
	box.add_child(_profile(p))

	# Tàu và sức chở tới điểm đến này.
	var many: bool = (Game.s.ships as Array).size() > 1
	var cap_row := UIKit.panel("Row")
	var cv := UIKit.vbox(6)
	cap_row.add_child(cv)
	var ch := UIKit.hbox(6)
	if many:
		ch.add_child(_small_btn("Đổi tàu", "Ghost", Game.cycle_ship.bind(1)))
	ch.add_child(IconView.make_tex(Art.ship(String(sh.id)), Vector2(22, 44)))
	ch.add_child(UIKit.lbl("Tàu %s" % sh.name, "Head"))
	ch.add_child(UIKit.spacer())
	ch.add_child(UIKit.lbl("%d/%d ô" % [used, cap], "Num"))
	cv.add_child(ch)
	var full := cap > 0 and float(used) / float(cap) >= GameData.FULL_RATIO
	cv.add_child(UIKit.bar(float(used) / float(maxi(1, cap)), 12, UIKit.GOOD if full else UIKit.ACCENT))
	var cap_note := "Sức chở %d ô × %d%% (năng lượng bậc %d)" % [int(sh.slots), roundi(float(GameData.ENERGY_FACTOR[int(p.energy)]) * 100.0), int(p.energy)]
	if full:
		cap_note = "Đầy tàu: thưởng thêm %d%% tiền công" % roundi(GameData.FULL_BONUS * 100.0)
	cv.add_child(UIKit.lbl(cap_note, "Muted", true))
	box.add_child(cap_row)

	# Phiếu phóng nằm ngay dưới tàu, trước các danh sách kiện (dài ngắn tùy lúc), để luôn thấy còn thiếu việc gì.
	_checklist(box)

	if not loaded.is_empty():
		_section(box, "Trên tàu", "%d kiện" % loaded.size())
		for o in loaded:
			box.add_child(_order_row(o, _small_btn("Dỡ", "Ghost", Game.ship_unload.bind(int(o.id)))))
	if not rover.is_empty():
		_section(box, "Trên xe", "%d kiện" % rover.size())
		var any := false
		for o in rover:
			var why := Game.load_block(o)
			var b: Control
			if why == "":
				any = true
				b = _small_btn("Chất", "Primary", Game.ship_load.bind(int(o.id)))
			else:
				b = UIKit.tag(why, UIKit.MUTE)
			box.add_child(_order_row(o, b, "", true))
		if any and rover.size() > 1:
			box.add_child(UIKit.btn("Chất hết lên tàu", "Primary", Game.ship_load_all))
	elif loaded.is_empty():
		_hint(box, "Chưa có kiện nào. Nhận đơn ở Đài chỉ huy, lấy kiện ở Kho hàng rồi chở ra đây.")

	# Lái tự động (thuê bằng xu, NP-R23).
	var auto_btn: Control
	if bool(Game.s.get("auto", false)):
		auto_btn = UIKit.tag("Đã thuê", UIKit.GOOD)
	else:
		auto_btn = _price_btn(Game.auto_cost(), "coin", "Primary", Game.buy_auto, int(Game.s.coins) < Game.auto_cost())
	box.add_child(_row(IconView.make("rocket", 38), "Lái tự động", "Máy tính bay tự giữ ga qua cả sáu pha của lần phóng tới. Gió vượt giới hạn thì vẫn có thể hỏng.", auto_btn))

	# Chip dẫn đường (mua bằng ngọc).
	var chip_btn: Control
	if bool(Game.s.boost):
		chip_btn = UIKit.tag("Đã gắn", UIKit.GOOD)
	else:
		chip_btn = _price_btn(GameData.BOOST_GEMS, "gem", "Blue", Game.buy_boost)
	box.add_child(_row(IconView.make("chip", 38), "Chip dẫn đường", "Lần phóng tới có vùng xanh rộng gấp rưỡi.", chip_btn))

	var why := Game.launch_block()
	var risky := why == "" and Game.wind_band() == 1
	box.add_child(_pin(UIKit.btn("PHÓNG TRONG GIÓ" if risky else "PHÓNG", "Ignite", Game.start_launch, why != "")))
	if why != "":
		_hint(box, why, UIKit.BAD)
	elif risky:
		# NP-R9: phóng liều hay chờ là quyết định của người chơi; nói rõ cái giá của phóng liều.
		_hint(box, "Gió vượt giới hạn: vùng xanh hẹp đi %d%% và trôi nhanh hơn. Chờ gió lặng thì an toàn." % roundi(GameData.WIND_ZONE_CUT * Game.wind_over() * 100.0), UIKit.IGNITE_DARK)
	else:
		_hint(box, "Phiếu phóng đủ ba dòng: sẵn sàng.")
	_pin(box.get_child(box.get_child_count() - 1))


## Một dòng của phiếu phóng: chấm màu + tên việc + tình trạng.
static func _check_line(v: VBoxContainer, color: Color, title: String, state: String) -> void:
	var h := UIKit.hbox(8)
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(12, 12)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", UIKit.flat(color, Color(0, 0, 0, 0), 0, 6))
	h.add_child(dot)
	var t := UIKit.lbl(title, "Head")
	t.custom_minimum_size.x = 92
	h.add_child(t)
	var st := UIKit.lbl(state, "Muted", true)
	st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(st)
	v.add_child(h)


## Câu tóm tắt gió hiện tại so với giới hạn của tàu đang dùng (dùng ở phiếu phóng và thẻ Trạm thông tin).
static func _wind_line() -> String:
	var w := roundi(Game.wind_now())
	var lim := roundi(Game.wind_limit())
	var out := Game.wind_outlook()
	var soon := "" if float(out.days) < 0.0 else GameData.fmt_days(float(out.days))
	match Game.wind_band():
		0:
			return "Gió %d%%, giới hạn %d%%" % [w, lim] + ("" if soon == "" else " · vượt giới hạn sau khoảng %s" % soon)
		1:
			return "Gió %d%% vượt giới hạn %d%%: phóng liều được" % [w, lim] + ("" if soon == "" else " · lặng sau khoảng %s" % soon)
	return "Bão bụi %d%%: bãi phóng đóng" % w + ("" if soon == "" else " · lặng sau khoảng %s" % soon)


static func _band_color(band: int) -> Color:
	return UIKit.GOOD if band == 0 else (UIKit.IGNITE if band == 1 else UIKit.BAD)


## Phiếu phóng (NP mục 1): hàng, nhiên liệu, thời tiết.
static func _checklist(box: VBoxContainer) -> void:
	_section(box, "Phiếu phóng")
	var panel := UIKit.panel("Row")
	var v := UIKit.vbox(6)
	panel.add_child(v)
	var n := Game.on_ship().size()
	_check_line(v, UIKit.GOOD if n > 0 else UIKit.LINE, "Hàng", "%d kiện trên tàu" % n if n > 0 else "Chưa chất hàng")
	var cost := Game.fuel_cost()
	match Game.fuel_state():
		"ready":
			_check_line(v, UIKit.GOOD, "Nhiên liệu", "Đã nạp")
		"pumping":
			_check_line(v, UIKit.ACCENT, "Nhiên liệu", "Đang nạp")
		_:
			_check_line(v, UIKit.LINE, "Nhiên liệu", "Chưa nạp · ra Kho nhiên liệu (%s)" % ("miễn phí" if cost == 0 else "%d xu" % cost))
	_check_line(v, _band_color(Game.wind_band()), "Thời tiết", _wind_line())
	box.add_child(panel)


# ======================= Kho nhiên liệu, Trạm thông tin (docs/specs/ngay-phong.md) =======================

static func fuel(box: VBoxContainer, _main: Control, can_act: bool) -> void:
	var p := Game.planet()
	var sh := Game.ship()
	var cost := Game.fuel_cost()
	var state := Game.fuel_state()
	var why := Game.fuel_block()
	var right: Control
	match state:
		"ready":
			right = UIKit.tag("Đã nạp", UIKit.GOOD)
		"pumping":
			right = UIKit.tag("Đang nạp", UIKit.ACCENT)
		_:
			if not can_act:
				right = UIKit.tag("Chưa nạp", UIKit.MUTE)
			elif cost == 0:
				right = UIKit.btn("Nạp", "Primary", Game.buy_fuel, why != "")
			else:
				right = _price_btn(cost, "coin", "Primary", Game.buy_fuel, why != "")
	var row := _row(IconView.make_tex(Art.ship(String(sh.id)), Vector2(30, 56)), "Tàu %s đi %s" % [sh.name, p.name],
		"Nhiên liệu cho một chuyến: %s" % ("miễn phí" if cost == 0 else "%d xu" % cost), right)
	var v: VBoxContainer = row.get_child(0).get_child(1)
	v.add_child(UIKit.bar(Game.fuel_progress(), 8, UIKit.GOOD if state == "ready" else UIKit.ACCENT))
	box.add_child(row)
	if state == "none" and why != "":
		_hint(box, why, UIKit.BAD)
	elif state == "none" and not can_act:
		_hint(box, "Lái xe tới Kho nhiên liệu để nạp.")
	elif state == "pumping":
		_hint(box, "Xe bồn đang bơm sang bệ: mất khoảng %d giây." % roundi(GameData.FUEL_SECONDS))
	elif state == "ready":
		_hint(box, "Tàu đã đầy nhiên liệu. Ra Bệ phóng khi đủ hàng và gió thuận.")
	_hint(box, "Đổi tàu hoặc đổi điểm đến thì nhiên liệu được xả và hoàn đủ tiền.")


static func weather(box: VBoxContainer, _main: Control) -> void:
	var sh := Game.ship()
	var band := Game.wind_band()
	var names := ["Gió thuận", "Phóng liều", "Đóng bãi"]
	var big := UIKit.lbl("%d%%" % roundi(Game.wind_now()), "Title")
	box.add_child(_row(IconView.make("wind", 40, UIKit.INK), "Sức gió hiện tại", "Tàu %s chịu được tới %d%%" % [sh.name, roundi(Game.wind_limit())], big))
	var tagrow := UIKit.hbox(8)
	tagrow.add_child(UIKit.tag(String(names[band]), _band_color(band)))
	var line := UIKit.lbl(_wind_line(), "Muted", true)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tagrow.add_child(line)
	box.add_child(tagrow)

	# NP-R10: dải dự báo 3 ngày, mỗi cột một phần tư ngày, cao theo sức gió, màu theo vùng của tàu đang dùng.
	_section(box, "Dự báo 3 ngày tới")
	var now := float(Game.s.day)
	var strip := UIKit.panel("RowDim")
	var sv := UIKit.vbox(4)
	strip.add_child(sv)
	var bars := UIKit.hbox(4)
	bars.custom_minimum_size.y = 72
	sv.add_child(bars)
	for i in 12:
		var w := Game.wind_at(now + (float(i) + 0.5) * 0.25)
		var col := UIKit.vbox(0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_END
		var bar := Panel.new()
		bar.custom_minimum_size = Vector2(0, 6.0 + 62.0 * clampf(w / 100.0, 0.0, 1.0))
		bar.add_theme_stylebox_override("panel", UIKit.flat(_band_color(Game.wind_band_of(w)), Color(0, 0, 0, 0), 0, 4))
		col.add_child(bar)
		bars.add_child(col)
	var days := UIKit.hbox(4)
	for d in 3:
		var dl := UIKit.lbl(["Trong 1 ngày tới", "Ngày thứ 2", "Ngày thứ 3"][d], "Small")
		dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		days.add_child(dl)
	sv.add_child(days)
	box.add_child(strip)
	_hint(box, "Xanh: phóng bình thường. Cam: phóng được nhưng vùng xanh hẹp và trôi nhanh. Đỏ: bãi phóng đóng.")
	_section(box, "Giới hạn gió của từng tàu")
	for s2 in GameData.SHIPS:
		var owned := Game.owns_ship(String(s2.id))
		box.add_child(_row(IconView.make_tex(Art.ship(String(s2.id)), Vector2(22, 40)), String(s2.name), "Đang dùng" if String(s2.id) == String(Game.s.ship) else ("Đã có" if owned else "Chưa mua"),
			UIKit.lbl("%d%%" % int(s2.wind), "Num"), not owned))


# ======================= Kết quả chuyến bay =======================

## Thẻ kết quả chuyến: đơn đã giao (tiền công), đơn mất (phóng hỏng hoặc vỡ tàu), đơn theo tàu về Kho (xe robot chưa giao kịp).
static func result(box: VBoxContainer, main: Control, res: Dictionary) -> void:
	var p := GameData.planet(String(res.dest))
	var done: Array = res.orders
	var lost: Array = res.get("lost", [])
	var back: Array = res.get("returned", [])
	var landing := String(res.get("landing", ""))
	var title := "Đã giao %d đơn tới %s" % [done.size(), p.name]
	var good := true
	if not lost.is_empty():
		good = false
		title = ("Vỡ tàu khi hạ cánh xuống %s" if landing == "crash" else "Mất tín hiệu trên đường tới %s") % p.name
	elif done.is_empty():
		good = false
		title = "Chưa giao được đơn nào ở %s" % p.name
	elif not back.is_empty():
		title = "Giao %d trên %d đơn ở %s" % [done.size(), done.size() + back.size(), p.name]
	var head := UIKit.lbl(title, "Head", true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_color_override("font_color", UIKit.GOOD_DARK if good else UIKit.BAD)
	box.add_child(head)
	for o in done:
		var t: Dictionary = GameData.CARGO_TYPES[String(o.type)]
		box.add_child(_row(_crate(o, 34.0), String(o.name), "%d ô · %s" % [int(o.slots), t.name], _coins(int(o.pay))))
	for o in lost:
		var t: Dictionary = GameData.CARGO_TYPES[String(o.type)]
		box.add_child(_row(_crate(o, 34.0), String(o.name), "%d ô · %s" % [int(o.slots), t.name], UIKit.tag("Mất", UIKit.BAD), true))
	for o in back:
		var t: Dictionary = GameData.CARGO_TYPES[String(o.type)]
		box.add_child(_row(_crate(o, 34.0), String(o.name), "%d ô · %s · còn %s" % [int(o.slots), t.name, GameData.fmt_days(Game.days_left(o))], UIKit.tag("Về Kho", UIKit.MUTE), true))
	var sum := UIKit.panel("RowDim")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 4)
	sum.add_child(g)
	var lines: Array = []
	match landing:
		"soft":
			lines.append(["Hạ cánh", "êm"])
		"auto":
			lines.append(["Hạ cánh", "tàu tự đáp"])
		"orbit":
			lines.append(["Giao hàng", "thả trên quỹ đạo, trạm ISS bắt lấy"])
		"hard":
			lines.append(["Hạ cánh", "chạm mạnh, xe còn %d%% pin" % roundi(GameData.HARD_BATTERY * 100.0)])
	if not done.is_empty():
		lines.append(["Tiền công", "+%d xu" % int(res.pay)])
		if int(res.bonus) > 0:
			lines.append(["Thưởng đầy tàu", "+%d xu" % int(res.bonus)])
		if int(res.get("soft", 0)) > 0:
			lines.append(["Thưởng hạ cánh êm", "+%d xu" % int(res.soft)])
	if not lost.is_empty():
		lines.append(["Tiền đền (%d%% tiền công)" % roundi(GameData.FAIL_FEE * 100.0), "-%d xu" % int(res.fee)])
	if int(res.fuel) > 0:
		lines.append(["Nhiên liệu", "-%d xu" % int(res.fuel)])
	lines.append(["Kinh nghiệm", "+%d" % int(res.xp)])
	for ln in lines:
		var l := UIKit.lbl(String(ln[0]), "Small")
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(l)
		g.add_child(UIKit.lbl(String(ln[1]), "Num"))
	box.add_child(sum)
	if not lost.is_empty():
		if landing == "crash":
			_hint(box, "Giữ hãm sớm hơn: tốc độ rơi phải nằm dưới vạch trắng, và ở vùng xanh lúc chạm đất.")
		else:
			_hint(box, "Giữ tên lửa trong vùng xanh lâu hơn. Tàu chất đầy thì vùng xanh hẹp hơn.")
	else:
		if not back.is_empty():
			_hint(box, "Kiện chưa giao đã về Kho hàng, hạn giao vẫn chạy. Mỗi ô xe robot đi được đều tốn pin.")
		if not done.is_empty() and not (p.items as Array).is_empty():
			_hint(box, "Tàu gửi về một khoang mẫu vật. Lái xe ra nhặt.")
	box.add_child(_pin(UIKit.btn("Xong", "Primary", Callable(main, "close_panel"))))


# ======================= Xưởng =======================

static func shop(box: VBoxContainer, _main: Control) -> void:
	_section(box, "Nâng cấp (áp cho mọi tàu)")
	for u in GameData.UP:
		var key := String(u.key)
		var lv := Game.up(key)
		var cost := Game.up_cost(key)
		var right: Control
		if cost < 0:
			right = UIKit.tag("Tối đa", UIKit.GOOD)
		else:
			right = _price_btn(cost, "coin", "Primary", Game.upgrade.bind(key), int(Game.s.coins) < cost)
		var p := _row(IconView.make(String(u.icon), 40, UIKit.INK), "%s · cấp %d" % [u.name, lv], String(u.fx), right)
		var v: VBoxContainer = p.get_child(0).get_child(1)
		v.add_child(_pips(lv, GameData.UP_MAX))
		box.add_child(p)
	_section(box, "Tàu")
	for sh in GameData.SHIPS:
		var id := String(sh.id)
		var right: Control
		if Game.owns_ship(id):
			right = UIKit.tag("Đang dùng" if id == String(Game.s.ship) else "Đã có", UIKit.GOOD if id == String(Game.s.ship) else UIKit.MUTE)
		else:
			right = _price_btn(int(sh.price), "coin", "Primary", Game.buy_ship.bind(id), int(Game.s.coins) < int(sh.price))
		var caps: Array = []
		for pl in GameData.PLANETS:
			if bool(pl.ready):
				caps.append("%s %d ô" % [pl.name, Game.capacity(id, String(pl.id))])
		box.add_child(_row(IconView.make_tex(Art.ship(id), Vector2(38, 62)), "%s · %d ô" % [sh.name, int(sh.slots)], " · ".join(caps), right, not Game.owns_ship(id)))


# ======================= Bộ sưu tập mẫu vật =======================

static func album(box: VBoxContainer, main: Control, tab: String) -> void:
	_hint(box, "Đã ghi nhận %d/%d mẫu vật. Mỗi chuyến giao xong, tàu gửi về một khoang mẫu vật." % [Game.found_total(), GameData.item_count()])
	var tabs := UIKit.flow(6, 6)
	for d in GameData.PLANETS:
		if (d.items as Array).is_empty():
			continue
		tabs.add_child(UIKit.btn("%s %d/%d" % [d.name, Game.found_in(d), (d.items as Array).size()], "TabOn" if d.id == tab else "Tab", Callable(main, "set_album_tab").bind(String(d.id))))
	box.add_child(tabs)
	var d := GameData.planet(tab)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for raw in d.items:
		var it := GameData.item(String(raw[0]))
		var rec: Dictionary = (Game.s.album as Dictionary).get(it.id, {})
		var found := not rec.is_empty()
		var cell := UIKit.panel("Row" if found else "RowDim")
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := UIKit.vbox(4)
		cell.add_child(v)
		v.add_child(IconView.make_item(it, 64.0, not found))
		var nm := UIKit.lbl(String(it.name) if found else "? ? ?", "Small", true)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nm)
		var tg := UIKit.tag(GameData.rarity_name(int(it.rarity)), GameData.rarity_color(int(it.rarity)))
		tg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(tg)
		var info := UIKit.lbl(("×%d · kỷ lục %s" % [int(rec.n), GameData.fmt_mass(float(rec.best))]) if found else "chưa tìm thấy", "Muted")
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(info)
		grid.add_child(cell)
	box.add_child(grid)


# ======================= Điện thoại =======================

static func phone(box: VBoxContainer, main: Control, confirm_reset: bool) -> void:
	box.add_child(UIKit.btn("Bảng đơn và nhiệm vụ", "Blue", Callable(main, "open_panel").bind("orders_view")))
	box.add_child(UIKit.btn("Thùng xe · %d/%d kiện" % [Game.on_rover().size(), Game.cargo_cap()], "Ghost", Callable(main, "open_panel").bind("rover")))
	box.add_child(UIKit.btn("Bộ sưu tập · %d/%d" % [Game.found_total(), GameData.item_count()], "Ghost", Callable(main, "open_panel").bind("album")))
	box.add_child(HSeparator.new())
	box.add_child(UIKit.lbl("Cách chơi: chạm mặt đất để lái xe. Nhận đơn ở Đài chỉ huy, lấy kiện ở Kho hàng, chở ra Bệ phóng và chất lên tàu. Bấm PHÓNG, giữ để tăng lực đẩy và giữ tên lửa trong vùng xanh. Tới nơi là giao xong, nhận tiền công. Đơn có hạn giao: đồng hồ trạm chạy khi bạn đang ở căn cứ.", "Muted", true))
	box.add_child(UIKit.lbl("Ngày %d · đã giao %d đơn · đã phóng %d lần" % [Game.day_number(), int(Game.s.delivered), int(Game.s.launches)], "Muted"))
	var snd := CheckButton.new()
	snd.text = "Âm thanh"
	snd.button_pressed = not Sfx.muted
	snd.focus_mode = Control.FOCUS_NONE
	for c in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
		snd.add_theme_color_override(c, UIKit.INK)
	snd.toggled.connect(func(on: bool) -> void:
		Sfx.set_muted(not on)
		Sfx.play("tap"))
	box.add_child(snd)
	if OS.is_debug_build():
		var dbg := CheckButton.new()
		dbg.text = "Chế độ thử: xu, ngọc không giới hạn, bỏ khoá cấp"
		dbg.button_pressed = Game.cheat
		dbg.focus_mode = Control.FOCUS_NONE
		for c in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
			dbg.add_theme_color_override(c, UIKit.INK)
		dbg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dbg.toggled.connect(Game.set_cheat)
		box.add_child(dbg)
	box.add_child(UIKit.btn("Bấm lần nữa để xoá ván này" if confirm_reset else "Chơi ván mới", "Ghost", Callable(main, "ask_reset")))
