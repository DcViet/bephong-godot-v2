extends Control
## Màn hình chính kiểu "Creatures of the Deep": cảnh (WorldView) chiếm trọn màn hình, HUD gần như trống:
## góc trái trên là ảnh đại diện + cấp + thanh kinh nghiệm, góc phải trên là ô ngọc và ô xu,
## góc phải dưới là hai nút tròn (thùng xe, điện thoại), giữa dưới là nút hành động chỉ hiện khi xe đứng cạnh một trạm,
## góc trái dưới là cần lái ảo (Joystick); máy có bàn phím thì lái bằng phím mũi tên hoặc W A S D.
## Mọi bảng chi tiết là thẻ nổi giữa màn hình, mở khi xe tới trạm hoặc từ điện thoại.
## Phóng lên tới nơi thì cảnh căn cứ nhường chỗ cho màn giao hàng (SurfaceView, TVT mục 8.4); tàu rời hành tinh thì quay lại căn cứ.

const PANEL_TITLE := {
	"launch": "Bệ phóng", "depot": "Kho hàng", "rover": "Thùng xe", "shop": "Xưởng",
	"orders": "Đài chỉ huy", "orders_view": "Đài chỉ huy", "album": "Bộ sưu tập", "phone": "Điện thoại", "result": "Chuyến bay",
	"press": "Trạm ép", "fuel": "Kho nhiên liệu", "weather": "Trạm thông tin",
}
## Trạm → thẻ mở ra, và chữ trên nút hành động.
const STATION_PANEL := {"pad": "launch", "quest": "orders", "shop": "shop", "sell": "depot", "press": "press", "fuel": "fuel", "wx": "weather"}
const XP_BAR_W := 108.0          # bề rộng thanh kinh nghiệm khi hàng trên còn chỗ
const STATION_ACTION := {"pad": "Bệ phóng", "quest": "Nhận đơn", "shop": "Xưởng", "sell": "Lấy hàng", "press": "Trạm ép",
	"fuel": "Nhiên liệu", "wx": "Thời tiết"}

var view: WorldView
var surface: SurfaceView

var _hud: Control
var _lvl_lbl: Label
var _xp_lbl: Label
var _xp_bar: ProgressBar
var _coin_lbl: Label
var _gem_lbl: Label
var _cube_lbl: Label
var _cube_pill: Control
var _quest_btn: RoundButton
var _top_left: HBoxContainer
var _top_right: HBoxContainer
var _joy: Joystick
var _cargo_btn: RoundButton
var _phone_btn: RoundButton
var _action: RoundButton
var _modal: Control
var _card: PanelContainer
var _card_title: Label
var _scroll: ScrollContainer
var _body: VBoxContainer
var _footer: VBoxContainer
var _goal: PanelContainer
var _goal_icon: IconView
var _goal_lbl: Label
var _goal_step: Dictionary = {}
var _goal_acc := 0.0
var _arrive_tab := ""                  # thẻ con cần mở khi xe tới Đài chỉ huy theo lời nhắc việc
var _open := ""
var _album_tab := "leo"
var _orders_tab := "board"
var _result: Dictionary = {}
var _day_pill: PanelContainer
var _day_lbl: Label
var _day_bar: ProgressBar
var _day_shown := -1
var _confirm_reset := false
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_tween: Tween
var _catch_queue: Array = []
var _catch_open := false
var _dirty := false
var orbit: OrbitView
var _pending: Dictionary = {}          # mô tả lần phóng đang ở chặng bay, chờ tới nơi để hạ cánh


func _ready() -> void:
	theme = UIKit.build_theme()
	_build()
	_apply_ui_scale()
	get_window().size_changed.connect(_apply_ui_scale)
	Game.changed.connect(func() -> void: _dirty = true)
	Game.toast.connect(_show_toast)
	Game.launch_started.connect(_on_launch_started)
	Game.caught.connect(_on_caught)
	Game.leveled.connect(_on_leveled)
	Game.shuttle_ready.connect(func() -> void: Game.shuttle_drop(view.pick_drop_cell()))
	Game.building_restored.connect(func(_id: String) -> void: Sfx.play("find"))
	Game.flight_done.connect(_on_flight_done)
	view.near_changed.connect(_on_near_changed)
	view.gather_tick.connect(_on_gather_tick)
	view.blocked.connect(_on_blocked)
	view.arrived.connect(_on_arrived)
	view.drop_reached.connect(func(id: int) -> void: Game.pickup(id))
	view.launch_finished.connect(_on_launch_finished)
	view.booster_done.connect(Game.booster_landed)
	surface.finished.connect(_on_mission_finished)
	orbit.arrived.connect(_on_orbit_arrived)
	orbit.finished.connect(_on_orbit_finished)
	_refresh()
	if int(Game.s.launches) == 0 and (Game.s.accepted as Array).is_empty():
		_show_toast("Chạm vào Đài chỉ huy để nhận đơn, lấy kiện ở Kho hàng, rồi chở ra Bệ phóng.", 7.0)


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_F9:
			get_tree().change_scene_to_file("res://scenes/building_sandbox.tscn")
		KEY_F7:
			# Bản debug: xem thử băng lên cấp (không đổi trạng thái ván chơi).
			if OS.is_debug_build():
				_on_leveled(3)
		KEY_F8:
			# Bản debug: bật / tắt tự giữ lực đẩy, để thử nhanh cả vòng chơi.
			if OS.is_debug_build():
				view.auto_pilot = not view.auto_pilot
				surface.auto_pilot = view.auto_pilot
				orbit.auto_pilot = view.auto_pilot
				_show_toast("Tự lái (phóng, hạ cánh, giao hàng): %s" % ("bật" if view.auto_pilot else "tắt"))
		KEY_ESCAPE:
			close_panel()
		KEY_E, KEY_ENTER:
			if _open == "" and not _away():
				_do_action()


## Chọn hệ số phóng UI theo kích thước thật (tính cả devicePixelRatio của điện thoại)
## để chữ luôn đọc được: màn nhỏ giữ 1 px logic = 1 px CSS, màn lớn phóng tới 1,5×.
func _apply_ui_scale() -> void:
	var w := get_window()
	if w == null:
		return
	var phys := Vector2(w.size)
	if phys.x < 16.0 or phys.y < 16.0:
		return
	var dpr: float = maxf(1.0, DisplayServer.screen_get_scale())
	var css_min: float = minf(phys.x, phys.y) / dpr
	var k: float = dpr * clampf(css_min / 800.0, 1.0, 1.5)
	var target := Vector2i(roundi(phys.x / k), roundi(phys.y / k))
	if w.content_scale_size != target:
		w.content_scale_size = target
	_fit_card.call_deferred()


func _ignore(c: Control) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


# ======================= Dựng giao diện =======================

func _build() -> void:
	add_child(Sfx.new())
	view = WorldView.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(view)
	surface = SurfaceView.new()
	surface.set_anchors_preset(Control.PRESET_FULL_RECT)
	surface.visible = false
	add_child(surface)
	orbit = OrbitView.new()
	orbit.set_anchors_preset(Control.PRESET_FULL_RECT)
	orbit.visible = false
	add_child(orbit)

	_hud = _ignore(Control.new())
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_hud)

	# --- Góc trái trên: ảnh đại diện + cấp, thanh kinh nghiệm, nhiệm vụ ---
	var tl := UIKit.hbox(8)
	_ignore(tl)
	tl.position = Vector2(12, 10)
	_hud.add_child(tl)
	var av := UIKit.vbox(0)
	_ignore(av)
	var face := IconView.make("avatar", 46)
	face.disc = Color(0, 0, 0, 0)
	av.add_child(face)
	var lvp := UIKit.panel("Glass")
	_ignore(lvp)
	lvp.add_theme_stylebox_override("panel", UIKit.flat(UIKit.INK, Color.WHITE, 2, 9, 8, 0))
	lvp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_lvl_lbl = UIKit.lbl("1", "GlassSmall")
	lvp.add_child(_lvl_lbl)
	av.add_child(lvp)
	tl.add_child(av)
	var xpp := UIKit.panel("Glass")
	_ignore(xpp)
	xpp.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var xv := UIKit.vbox(3)
	_ignore(xv)
	xpp.add_child(xv)
	_xp_lbl = UIKit.lbl("0/50", "GlassSmall")
	xv.add_child(_xp_lbl)
	_xp_bar = UIKit.bar(0.0, 8, Color.html("#5ad1ff"))
	_xp_bar.custom_minimum_size = Vector2(XP_BAR_W, 8)
	_xp_bar.add_theme_stylebox_override("background", UIKit.flat(Color(1, 1, 1, 0.2), Color(0, 0, 0, 0), 0, 8))
	xv.add_child(_xp_bar)
	tl.add_child(xpp)
	_top_left = tl
	_quest_btn = RoundButton.make("flag", 38.0)
	_quest_btn.pressed.connect(func() -> void:
		_orders_tab = "quests"
		open_panel("orders_view"))
	_hud.add_child(_quest_btn)
	resized.connect(_place_quest_btn)

	# --- Góc phải trên: ngọc, xu ---
	var tr := UIKit.hbox(8)
	_ignore(tr)
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tr.offset_right = -12
	tr.offset_top = 12
	_hud.add_child(tr)
	_top_right = tr
	# Ô khối ép (BPL-R15) chỉ hiện từ khi người chơi gom được tải phế liệu đầu tiên.
	# Nằm ngoài hàng ngọc / xu và tự đặt chỗ (_place_quest_btn): màn hẹp thì xuống hàng dưới, khỏi đè thanh kinh nghiệm.
	var kp := UIKit.pill("cube", "0")
	_cube_lbl = kp[1]
	_cube_pill = kp[0]
	_cube_pill.visible = false
	_hud.add_child(_cube_pill)
	var gp := UIKit.pill("gem", "0")
	_gem_lbl = gp[1]
	tr.add_child(gp[0])
	var cp := UIKit.pill("coin", "0")
	_coin_lbl = cp[1]
	tr.add_child(cp[0])

	# --- Ô ngày trạm (TVT-R3): giữa trên ở màn rộng, dưới ô xu ở màn hẹp ---
	_day_pill = UIKit.panel("Glass")
	_ignore(_day_pill)
	var dh := UIKit.hbox(7)
	_ignore(dh)
	_day_pill.add_child(dh)
	dh.add_child(IconView.make("calendar", 26))
	var dv := UIKit.vbox(3)
	_ignore(dv)
	dh.add_child(dv)
	_day_lbl = UIKit.lbl("Ngày 1", "GlassSmall")
	_day_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dv.add_child(_day_lbl)
	_day_bar = UIKit.bar(0.0, 6, Color.html("#ffd84a"))
	_day_bar.custom_minimum_size = Vector2(70, 6)
	_day_bar.add_theme_stylebox_override("background", UIKit.flat(Color(1, 1, 1, 0.2), Color(0, 0, 0, 0), 0, 6))
	dv.add_child(_day_bar)
	_hud.add_child(_day_pill)

	# --- Góc phải dưới: thùng xe, điện thoại ---
	var br := UIKit.hbox(6)
	_ignore(br)
	br.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	br.grow_vertical = Control.GROW_DIRECTION_BEGIN
	br.offset_right = -10
	br.offset_bottom = -8
	_hud.add_child(br)
	_cargo_btn = RoundButton.make("box", 54.0)
	_cargo_btn.pressed.connect(open_panel.bind("rover"))
	br.add_child(_cargo_btn)
	_phone_btn = RoundButton.make("phone", 54.0)
	_phone_btn.pressed.connect(open_panel.bind("phone"))
	br.add_child(_phone_btn)

	# --- Góc trái dưới: việc nên làm kế tiếp (Game.next_step); chạm vào thì xe chạy tới chỗ đó ---
	_goal = UIKit.panel("Glass")
	_goal.mouse_filter = Control.MOUSE_FILTER_STOP
	_goal.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_goal.gui_input.connect(_on_goal_input)
	var gh := UIKit.hbox(8)
	_ignore(gh)
	_goal.add_child(gh)
	_goal_icon = IconView.make("flag", 26)
	gh.add_child(_goal_icon)
	_goal_lbl = UIKit.lbl("", "GlassSmall")
	_goal_lbl.add_theme_font_size_override("font_size", 13)
	_goal_lbl.clip_text = true
	_goal_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_goal_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ignore(_goal_lbl)
	gh.add_child(_goal_lbl)
	_hud.add_child(_goal)

	# --- Giữa dưới: nút hành động theo trạm đang đứng cạnh ---
	_action = RoundButton.make("rocket", 76.0, UIKit.IGNITE)
	_action.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_action.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_action.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_action.offset_bottom = -10
	_action.visible = false
	_action.pressed.connect(_do_action)
	_hud.add_child(_action)

	# --- Góc trái dưới: cần lái ảo. Nằm ngoài _hud vì màn giao hàng trên hành tinh cũng dùng (lúc đó _hud ẩn). ---
	_joy = Joystick.new()
	_joy.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_joy.offset_left = 6
	_joy.offset_bottom = -6
	add_child(_joy)

	# --- Thẻ nổi ---
	_modal = Control.new()
	_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.visible = false
	add_child(_modal)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.1, 0.18, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed:
			close_panel())
	_modal.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ignore(center)
	_modal.add_child(center)
	_card = UIKit.panel()
	center.add_child(_card)
	var cv := UIKit.vbox(10)
	_card.add_child(cv)
	var head := UIKit.hbox(8)
	_card_title = UIKit.lbl("", "Title")
	_card_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_card_title)
	var x := RoundButton.make("close", 34.0, UIKit.CARD2)
	x.icon_color = UIKit.INK
	x.custom_minimum_size = Vector2(40, 40)
	x.pressed.connect(close_panel)
	head.add_child(x)
	cv.add_child(head)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cv.add_child(_scroll)
	_body = UIKit.vbox(10)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	# Nút chính của thẻ (PHÓNG, Xong…) nằm ngoài vùng cuộn để luôn thấy, kể cả khi nội dung dài hơn màn hình.
	_footer = UIKit.vbox(6)
	_footer.visible = false
	cv.add_child(_footer)

	# --- Thông báo ngắn ---
	_toast_panel = UIKit.panel("Glass")
	_ignore(_toast_panel)
	_toast_panel.add_theme_stylebox_override("panel", UIKit.flat(UIKit.GLASS_HI, Color(0, 0, 0, 0), 0, 16, 16, 9))
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_panel.offset_top = 78
	_toast_panel.visible = false
	_toast_label = UIKit.lbl("", "Glass")
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_label)
	add_child(_toast_panel)


func _process(delta: float) -> void:
	# TVT-R2: đồng hồ trạm chỉ chạy khi người chơi đang ở cảnh căn cứ.
	if not _away() and _open == "" and not _catch_open:
		Game.tick(delta)
	# NP-R2: nhiên liệu nạp theo giây thực, kể cả lúc đang mở thẻ (nếu không thì mở thẻ Bệ phóng ra chờ sẽ không bao giờ xong).
	if not _away():
		Game.pump(delta)
	var day := float(Game.s.day)
	if int(day) != _day_shown:
		_day_shown = int(day)
		_day_lbl.text = "Ngày %d" % _day_shown
	_day_bar.value = day - floorf(day)
	_steer()
	# Hạn giao trôi theo đồng hồ chứ không theo tín hiệu changed: nhắc việc được xem lại mỗi giây.
	_goal_acc += delta
	if _goal_acc >= 1.0:
		_goal_acc = 0.0
		_update_goal()
	if _dirty:
		_dirty = false
		_refresh()


# ======================= Cập nhật =======================

## Lái tay: cần lái ảo (hoặc phím mũi tên, W A S D) điều khiển xe ở căn cứ, và xe robot lúc giao hàng trên hành tinh.
## Đang mở thẻ, đang xem mẫu vật, đang phóng hay đang hạ cánh thì cần lái ẩn và xe không nhận lệnh lái.
func _steer() -> void:
	var on_surface := surface.visible
	var can := (surface.stage() == "drive") if on_surface else (not view.running and not orbit.visible and _open == "" and not _catch_open)
	_joy.visible = can
	var v := Vector2.ZERO
	if can:
		v = _joy.vector
		if v == Vector2.ZERO:
			v = _key_vector()
	view.stick = Vector2.ZERO if on_surface else v
	surface.stick = v if on_surface else Vector2.ZERO


func _key_vector() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S):
		v.y += 1.0
	return v.limit_length(1.0)


## Người chơi đang không ở cảnh căn cứ: đang phóng, hoặc đang ở màn giao hàng trên hành tinh.
func _away() -> bool:
	return view.running or surface.visible or orbit.visible


## Xếp các ô ở hàng trên sao cho không ô nào đè ô nào, ở mọi bề rộng màn hình.
## Nút nhiệm vụ nằm cạnh thanh kinh nghiệm; màn hẹp (điện thoại dọc) thì xuống dưới ảnh đại diện.
## Ô khối ép nằm trước ô ngọc nếu còn chỗ, không thì xuống hàng dưới. Ô ngày nằm giữa nếu còn chỗ, không thì xuống hàng dưới.
func _place_quest_btn() -> void:
	var wide := size.x >= 560.0
	# Hàng trên chật (màn hẹp, số xu dài) thì thu ngắn thanh kinh nghiệm cho vừa khoảng trống trước ô ngọc.
	var fixed := _top_left.get_combined_minimum_size().x - _xp_bar.custom_minimum_size.x
	var bar_w := clampf(_top_right.position.x - 8.0 - _top_left.position.x - fixed, 44.0, XP_BAR_W)
	if not is_equal_approx(_xp_bar.custom_minimum_size.x, bar_w):
		_xp_bar.custom_minimum_size.x = bar_w
	_top_left.reset_size()
	var left_end := _top_left.position.x + _top_left.size.x      # mép phải của cụm bên trái ở hàng trên
	if wide:
		_quest_btn.position = Vector2(left_end + 8.0, 8.0)
		left_end = _quest_btn.position.x + _quest_btn.size.x
	else:
		_quest_btn.position = Vector2(10.0, 84.0)
	var right_start := _top_right.position.x                      # mép trái của cụm bên phải ở hàng trên
	_cube_pill.reset_size()
	var cube_top := _cube_pill.visible and right_start - 8.0 - _cube_pill.size.x >= left_end + 8.0
	if cube_top:
		right_start -= 8.0 + _cube_pill.size.x
		_cube_pill.position = Vector2(right_start, 12.0)
	var day_x := (size.x - _day_pill.size.x) * 0.5
	var day_top := day_x >= left_end + 8.0 and day_x + _day_pill.size.x + 8.0 <= right_start
	var row2 := size.x - 12.0                                     # mép phải còn trống ở hàng dưới
	if day_top:
		_day_pill.position = Vector2(day_x, 12.0)
	else:
		row2 -= _day_pill.size.x
		_day_pill.position = Vector2(row2, 56.0)
		row2 -= 8.0
	if _cube_pill.visible and not cube_top:
		_cube_pill.position = Vector2(row2 - _cube_pill.size.x, 56.0)


func _refresh() -> void:
	var s: Dictionary = Game.s
	var need := GameData.xp_need(int(s.level))
	_lvl_lbl.text = str(int(s.level))
	_xp_lbl.text = "%d/%d" % [int(s.xp), need]
	_xp_bar.value = float(s.xp) / float(need)
	_coin_lbl.text = _thousands(int(s.coins))
	_gem_lbl.text = _thousands(int(s.gems))
	_cube_lbl.text = _thousands(int(s.get("cubes", 0)))
	_cube_pill.visible = int(s.get("salvaged", 0)) > 0
	var ready := Game.quests_ready()
	_quest_btn.caption = "%d/%d" % [ready, (s.quests as Array).size()]
	_quest_btn.badge = ready > 0
	_place_quest_btn.call_deferred()
	var carried := Game.on_rover().size()
	var scrap := int(s.get("load", 0))
	_cargo_btn.caption = "%d/%d" % [carried + scrap, Game.cargo_cap()]
	_cargo_btn.badge = carried + scrap > 0

	var near := view.near_station()
	var busy := _away() or _open != "" or _catch_open
	_hud.visible = not _away()
	_action.visible = near != "" and not busy
	if near != "":
		_action.icon = String(WorldView.STATION_ICON[near])
		_action.caption = String(STATION_ACTION[near])
		_action.badge = (near == "quest" and ready > 0) or (near == "sell" and not Game.at_depot().is_empty()) or (near == "pad" and carried > 0) or (near == "press" and scrap > 0) \
			or (near == "fuel" and Game.fuel_state() == "none" and not Game.on_ship().is_empty())
	_update_goal()
	if _open != "":
		_fill_panel()


## Ô "việc kế tiếp": nằm cạnh cần lái nếu khoảng giữa cần lái và nút hành động đủ rộng, không thì nằm ngay trên cần lái.
func _update_goal() -> void:
	_goal_step = Game.next_step()
	var text := String(_goal_step.text)
	var urgent := bool(_goal_step.urgent)
	_goal_icon.kind = String(_goal_step.icon)
	_goal_lbl.text = text
	_goal.add_theme_stylebox_override("panel", UIKit.flat(UIKit.URGENT if urgent else UIKit.GLASS, Color(0, 0, 0, 0), 0, 18, 12, 7))
	var beside_room := size.x * 0.5 - 70.0 - Joystick.SPAN - 14.0
	var beside := beside_room >= 250.0
	var room := beside_room if beside else (size.x - 24.0)
	var want := UIKit.bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 4.0
	_goal_lbl.custom_minimum_size.x = clampf(want, 40.0, maxf(40.0, minf(room, 380.0) - 62.0))
	_goal.reset_size()
	if beside:
		_goal.position = Vector2(Joystick.SPAN + 14.0, size.y - _goal.size.y - 12.0)
	else:
		_goal.position = Vector2(12.0, size.y - _goal.size.y - Joystick.SPAN - 12.0)


func _on_goal_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or _open != "" or _away():
		return
	Sfx.play("tap")
	if String(_goal_step.get("station", "")) != "":
		_arrive_tab = String(_goal_step.get("tab", ""))
		view.go_station(String(_goal_step.station))
	elif int(_goal_step.get("drop", -1)) >= 0:
		view.go_drop(int(_goal_step.drop))
	elif int(_goal_step.get("heap", -1)) >= 0:
		view.go_heap(int(_goal_step.heap))
	accept_event()


func _thousands(v: int) -> String:
	var t := str(absi(v))
	var out := ""
	var cnt := 0
	for i in range(t.length() - 1, -1, -1):
		out = t[i] + out
		cnt += 1
		if cnt % 3 == 0 and i > 0:
			out = "." + out
	return ("-" if v < 0 else "") + out


# ======================= Thẻ nổi =======================

func open_panel(id: String) -> void:
	if _away():
		return
	_open = id
	_confirm_reset = false
	_toast_panel.visible = false
	_card_title.text = String(PANEL_TITLE.get(id, ""))
	if not _modal.visible:
		Sfx.play("open")
	_modal.visible = true
	_scroll.scroll_vertical = 0
	_fill_panel()
	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2(0.9, 0.9)
	create_tween().tween_property(_card, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_dirty = true


func close_panel() -> void:
	if _open == "":
		return
	_open = ""
	_modal.visible = false
	_dirty = true


func set_orders_tab(id: String) -> void:
	_orders_tab = id
	_scroll.scroll_vertical = 0
	_fill_panel()


func set_album_tab(id: String) -> void:
	_album_tab = id
	_fill_panel()


func ask_reset() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		_fill_panel()
		return
	close_panel()
	Game.new_game()
	_show_toast("Ván mới. Chạm vào Đài chỉ huy để nhận đơn đầu tiên.", 5.0)


func _fill_panel() -> void:
	UIKit.clear(_body)
	UIKit.clear(_footer)
	var near := view.near_station()
	match _open:
		"launch":
			Panels.launch(_body, self)
		"depot":
			Panels.depot(_body, self, near == "sell")
		"rover":
			Panels.rover(_body, self)
		"shop":
			Panels.shop(_body, self)
		"orders", "orders_view":
			Panels.orders(_body, self, near == "quest", _orders_tab)
		"result":
			Panels.result(_body, self, _result)
		"album":
			Panels.album(_body, self, _album_tab)
		"phone":
			Panels.phone(_body, self, _confirm_reset)
		"press":
			Panels.press(_body, self)
		"fuel":
			Panels.fuel(_body, self, near == "fuel")
		"weather":
			Panels.weather(_body, self)
	# Ô nào được đánh dấu "pin" (Panels._pin) thì xuống đáy thẻ, ngoài vùng cuộn.
	for c in _body.get_children():
		if c.has_meta("pin"):
			_body.remove_child(c)
			_footer.add_child(c)
	_footer.visible = _footer.get_child_count() > 0
	_fit_card.call_deferred()


## Thẻ rộng tối đa 460 px, cao vừa nội dung nhưng không vượt màn hình (phần thừa thì cuộn).
func _fit_card() -> void:
	if _card == null or _open == "":
		return
	var vp := get_viewport_rect().size
	var w := minf(460.0, vp.x - 20.0)
	_body.custom_minimum_size.x = w - 40.0
	_scroll.custom_minimum_size.x = w - 36.0
	_footer.custom_minimum_size.x = w - 36.0
	# Nhãn tự xuống dòng chỉ biết chiều cao thật sau khi đã có bề rộng: chờ hai khung rồi mới chốt chiều cao.
	await get_tree().process_frame
	await get_tree().process_frame
	if _open == "":
		return
	var h := _body.get_combined_minimum_size().y
	var foot := (_footer.get_combined_minimum_size().y + 10.0) if _footer.visible else 0.0
	_scroll.custom_minimum_size = Vector2(w - 36.0, minf(h, maxf(80.0, vp.y - 130.0 - foot)))


# ======================= Sự kiện =======================

## Xe vừa tới cạnh (hoặc rời khỏi) một trạm. Tới Trạm ép thì phế liệu trên thùng được ép ngay (BPL-R14).
func _on_near_changed(key: String) -> void:
	_dirty = true
	if key == "press":
		var n := Game.compact()
		if n > 0:
			Sfx.play("coin")
			_show_toast("Ép xong: +%d khối ép." % n)


## Xe gom xong một tải (BPL-R11).
func _on_gather_tick(id: int) -> void:
	if Game.gather(id):
		Sfx.play("ok")
		# Đống nằm sát cửa Trạm ép: xe vẫn đang đứng ở cửa, nên tải vừa gom được ép ngay.
		if view.near_station() == "press":
			_on_near_changed("press")


func _on_blocked(msg: String) -> void:
	Sfx.play("bad")
	_show_toast(msg + ".")


func _do_action() -> void:
	var near := view.near_station()
	if near != "":
		open_panel(String(STATION_PANEL[near]))


func _on_arrived(key: String) -> void:
	if _open == "" and not _catch_open:
		if key == "quest":
			_orders_tab = _arrive_tab if _arrive_tab != "" else "board"
		_arrive_tab = ""
		open_panel(String(STATION_PANEL[key]))


func _on_launch_started(d: Dictionary) -> void:
	close_panel()
	_toast_panel.visible = false
	view.begin_launch(d)
	_dirty = true


## Phóng hỏng thì chốt sổ ngay ở căn cứ. Lên tới nơi thì sang màn giao hàng: hạ cánh rồi thả xe robot đi giao.
func _on_launch_finished(d: Dictionary, ok: bool) -> void:
	if not ok:
		Game.finish_launch(d, false, view.pick_drop_cell())
		_dirty = true
		return
	Game.booster_sent()
	# NP-R24: lên tới quỹ đạo thì sang cảnh quỹ đạo, tàu vẫn hiện đang bay, bản đồ tuyến nằm ở góc.
	_toast_panel.visible = false
	view.visible = false
	orbit.time_scale = view.time_scale
	orbit.hired = bool(d.get("auto", false))
	orbit.sync_clock(view.clock())
	if Game.docks(String(d.dest)):
		# Trạm trên quỹ đạo: không đáp, thả hàng ra không trung cho trạm bắt.
		Game.begin_mission(d)
		Game.mission_landed("orbit")
		orbit.begin_dock(String(d.dest))
	else:
		_pending = d
		orbit.begin_cruise(String(d.dest))
	_dirty = true


## Hết chặng bay tới Mặt Trăng hoặc hành tinh: sang pha hạ cánh.
func _on_orbit_arrived() -> void:
	orbit.visible = false
	Game.begin_mission(_pending)
	_pending = {}
	surface.begin()
	_dirty = true


## Trạm đã nhận hết kiện (hoặc kiện đã trượt hết): tàu về căn cứ, chốt sổ chuyến.
func _on_orbit_finished() -> void:
	orbit.visible = false
	view.visible = true
	Game.finish_mission(view.pick_drop_cell())
	view.play_booster_return()
	_dirty = true


## Tàu rời hành tinh: về lại căn cứ và chốt sổ chuyến (thẻ kết quả mở qua tín hiệu flight_done).
func _on_mission_finished() -> void:
	surface.visible = false
	view.visible = true
	Game.finish_mission(view.pick_drop_cell())
	view.play_booster_return()
	_dirty = true


## Lần phóng xong: hiện thẻ kết quả chuyến (tiền công, thưởng đầy tàu hoặc tiền đền).
func _on_flight_done(res: Dictionary) -> void:
	Sfx.play("coin" if int(res.get("pay", 0)) > 0 else "bad")
	_result = res
	open_panel("result")


func _on_caught(entry: Dictionary) -> void:
	_catch_queue.append(entry)
	_next_catch()


func _next_catch() -> void:
	if _catch_open or _catch_queue.is_empty():
		return
	_catch_open = true
	Sfx.play("find")
	var card := CatchCard.new()
	card.entry = _catch_queue.pop_front()
	card.closed.connect(func() -> void:
		_catch_open = false
		_dirty = true
		_next_catch())
	add_child(card)
	_dirty = true


## Lên cấp: băng nổi giữa màn hình vài giây (không chặn thao tác), kèm ảnh điểm đến vừa mở nếu có.
func _on_leveled(level: int) -> void:
	var banner := LevelBanner.new()
	banner.level = level
	banner.unlocked_name = Game.unlocked_at(level)
	for p in GameData.PLANETS:
		if int(p.level) == level and bool(p.ready):
			banner.unlocked_id = String(p.id)
	add_child(banner)
	Sfx.play("level")


func _show_toast(msg: String, secs: float = 3.2) -> void:
	var limit := get_viewport_rect().size.x - 56.0
	var wide: bool = UIKit.bold().get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > limit
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
	_toast_label.custom_minimum_size.x = limit if wide else 0.0
	_toast_label.text = msg
	move_child(_toast_panel, get_child_count() - 1)
	# Đang mở thẻ thì thông báo xuống sát đáy màn hình, khỏi đè lên tiêu đề thẻ.
	# Ở màn giao hàng thì thông báo nằm dưới bảng pin của cảnh.
	_toast_panel.offset_top = (size.y - 64.0) if _open != "" else (112.0 if surface.visible else 78.0)
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_panel.reset_size()
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(secs)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.4)
	_toast_tween.tween_callback(func() -> void: _toast_panel.visible = false)
