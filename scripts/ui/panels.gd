class_name Panels
extends RefCounted
## Nội dung các thẻ nổi (mở khi xe tới một trạm, hoặc từ điện thoại). Mỗi hàm dựng lại toàn bộ nội dung vào `box`
## từ trạng thái hiện tại của Game; main.gd gọi lại mỗi khi Game.changed.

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


static func _pips(level: int, total: int) -> Control:
	var h := UIKit.hbox(4)
	for i in total:
		var d := Panel.new()
		d.custom_minimum_size = Vector2(16, 8)
		d.add_theme_stylebox_override("panel", UIKit.flat(UIKit.IGNITE if i < level else UIKit.LINE, Color(0, 0, 0, 0), 0, 4))
		h.add_child(d)
	return h


static func _item_tile(it: Dictionary, px: float, found: bool) -> IconView:
	var v := IconView.make_item(it, px, not found)
	return v


# ======================= Bệ phóng =======================

static func launch(box: VBoxContainer, _main: Control) -> void:
	var d := Game.dest()
	var open := Game.dest_unlocked(d)

	# Chọn điểm đến: ◀ tên ▶
	var pick := UIKit.hbox(8)
	var prev := RoundButton.make("left", 40.0, UIKit.CARD2)
	prev.icon_color = UIKit.INK
	prev.custom_minimum_size = Vector2(48, 48)
	prev.pressed.connect(Game.cycle_dest.bind(-1))
	pick.add_child(prev)
	var mid := UIKit.vbox(0)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name := UIKit.lbl(String(d.name), "Title")
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(name)
	var sub := UIKit.lbl(String(d.sub), "Muted")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(sub)
	pick.add_child(mid)
	var next := RoundButton.make("right", 40.0, UIKit.CARD2)
	next.icon_color = UIKit.INK
	next.custom_minimum_size = Vector2(48, 48)
	next.pressed.connect(Game.cycle_dest.bind(1))
	pick.add_child(next)
	box.add_child(pick)

	# Những gì có thể mang về từ đây.
	var strip := UIKit.panel("RowDim")
	var sv := UIKit.vbox(6)
	strip.add_child(sv)
	var head := UIKit.hbox(6)
	head.add_child(UIKit.lbl("Có thể mang về", "Small"))
	head.add_child(UIKit.spacer())
	head.add_child(UIKit.lbl("Đã tìm %d/%d" % [Game.found_in(d), (d.items as Array).size()], "Num"))
	sv.add_child(head)
	var icons := UIKit.flow(4, 4)
	icons.alignment = FlowContainer.ALIGNMENT_CENTER
	for raw in d.items:
		var it := GameData.item(String(raw[0]))
		icons.add_child(_item_tile(it, 40.0, (Game.s.album as Dictionary).has(it.id)))
	sv.add_child(icons)
	box.add_child(strip)

	# Chip dẫn đường (mua bằng ngọc).
	var boosted: bool = Game.s.boost
	var chip_btn: Control
	if boosted:
		chip_btn = UIKit.tag("Đã gắn", UIKit.GOOD)
	else:
		chip_btn = _price_btn(GameData.BOOST_GEMS, "gem", "Blue", Game.buy_boost, not open)
	box.add_child(_row(IconView.make("chip", 38), "Chip dẫn đường", "Lần phóng tới chắc chắn gặp hạng Hiếm trở lên.", chip_btn))

	var why := Game.launch_block()
	var fuel := int(d.fuel)
	var go := UIKit.btn("PHÓNG", "Ignite", Game.start_launch, why != "")
	box.add_child(go)
	var note := "Nhiên liệu: miễn phí" if fuel == 0 else "Nhiên liệu: %d xu" % fuel
	if why != "":
		note = why
	var nl := UIKit.lbl(note, "Muted")
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if why != "":
		nl.add_theme_color_override("font_color", UIKit.BAD)
	box.add_child(nl)


# ======================= Thùng xe / Kho hàng =======================

static func cargo(box: VBoxContainer, _main: Control, can_sell: bool) -> void:
	var c: Array = Game.s.cargo
	var cap := UIKit.lbl("Thùng xe: %d/%d" % [c.size(), Game.cargo_cap()], "Muted")
	box.add_child(cap)
	if c.is_empty():
		box.add_child(UIKit.lbl("Thùng xe đang trống. Phóng tên lửa, rồi lái xe ra nhặt khoang hàng rơi về căn cứ.", "", true))
		return
	for i in c.size():
		var e: Dictionary = c[i]
		var it := GameData.item(String(e.item))
		var right := UIKit.hbox(4)
		right.add_child(UIKit.lbl(str(int(e.value)), "Num"))
		right.add_child(IconView.make("coin", 18))
		var left := UIKit.hbox(0)
		left.add_child(IconView.make_item(it, 46.0))
		var p := _row(left, String(it.name), "%s · %s" % [GameData.rarity_name(int(it.rarity)), GameData.fmt_mass(float(e.mass))], right)
		box.add_child(p)
	if can_sell:
		var b := UIKit.btn("Bán hết · %d xu" % Game.cargo_value(), "Primary", Game.sell_all)
		box.add_child(b)
	else:
		var hint := UIKit.lbl("Lái xe về Kho hàng để bán.", "Muted")
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(hint)


# ======================= Xưởng =======================

static func shop(box: VBoxContainer, _main: Control) -> void:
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


# ======================= Nhiệm vụ =======================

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
		var hint := UIKit.lbl("Lái xe tới Đài chỉ huy để nhận thưởng.", "Muted")
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(hint)


# ======================= Bộ sưu tập =======================

static func album(box: VBoxContainer, main: Control, tab: String) -> void:
	var total := UIKit.lbl("Đã ghi nhận %d/%d khám phá" % [Game.found_total(), GameData.item_count()], "Muted")
	box.add_child(total)
	var tabs := UIKit.flow(6, 6)
	for d in GameData.DEST:
		var b := UIKit.btn("%s %d/%d" % [d.name, Game.found_in(d), (d.items as Array).size()], "TabOn" if d.id == tab else "Tab", main.call.bind("set_album_tab", String(d.id)))
		tabs.add_child(b)
	box.add_child(tabs)
	var d := GameData.dest(tab)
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
	box.add_child(UIKit.btn("Bộ sưu tập · %d/%d" % [Game.found_total(), GameData.item_count()], "Blue", main.call.bind("open_panel", "album")))
	box.add_child(UIKit.btn("Nhiệm vụ", "Ghost", main.call.bind("open_panel", "quests_view")))
	box.add_child(UIKit.btn("Thùng xe · %d/%d" % [(Game.s.cargo as Array).size(), Game.cargo_cap()], "Ghost", main.call.bind("open_panel", "cargo_view")))
	box.add_child(HSeparator.new())
	box.add_child(UIKit.lbl("Cách chơi: chạm mặt đất để lái xe. Tới Bệ phóng để phóng, giữ để tăng lực đẩy và giữ tên lửa trong vùng xanh. Khoang hàng rơi về thì lái ra nhặt, mang về Kho hàng bán lấy xu, rồi nâng cấp ở Xưởng.", "Muted", true))
	box.add_child(UIKit.lbl("Đã phóng %d lần · cấp %d" % [int(Game.s.launches), int(Game.s.level)], "Muted"))
	if OS.is_debug_build():
		var dbg := CheckButton.new()
		dbg.text = "Chế độ thử: xu, ngọc không giới hạn, mở mọi điểm đến"
		dbg.button_pressed = Game.cheat
		dbg.focus_mode = Control.FOCUS_NONE
		dbg.add_theme_color_override("font_color", UIKit.INK)
		dbg.add_theme_color_override("font_pressed_color", UIKit.INK)
		dbg.add_theme_color_override("font_hover_color", UIKit.INK)
		dbg.add_theme_color_override("font_hover_pressed_color", UIKit.INK)
		dbg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dbg.toggled.connect(Game.set_cheat)
		box.add_child(dbg)
	box.add_child(UIKit.btn("Bấm lần nữa để xoá ván này" if confirm_reset else "Chơi ván mới", "Ghost", main.call.bind("ask_reset")))
