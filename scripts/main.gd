extends Control
## Màn hình chính kiểu "Creatures of the Deep": cảnh (WorldView) chiếm trọn màn hình, HUD gần như trống:
## góc trái trên là ảnh đại diện + cấp + thanh kinh nghiệm, góc phải trên là ô ngọc và ô xu,
## góc phải dưới là hai nút tròn (thùng xe, điện thoại), giữa dưới là nút hành động chỉ hiện khi xe đứng cạnh một trạm.
## Mọi bảng chi tiết là thẻ nổi giữa màn hình, mở khi xe tới trạm hoặc từ điện thoại.

const PANEL_TITLE := {
	"launch": "Bệ phóng", "sell": "Kho hàng", "cargo_view": "Thùng xe", "shop": "Xưởng nâng cấp",
	"quests": "Đài chỉ huy · Nhiệm vụ", "quests_view": "Nhiệm vụ", "album": "Bộ sưu tập", "phone": "Điện thoại",
}
## Trạm → thẻ mở ra, và chữ trên nút hành động.
const STATION_PANEL := {"pad": "launch", "quest": "quests", "shop": "shop", "sell": "sell"}
const STATION_ACTION := {"pad": "Phóng", "quest": "Nhiệm vụ", "shop": "Nâng cấp", "sell": "Bán hàng"}

var view: WorldView

var _hud: Control
var _lvl_lbl: Label
var _xp_lbl: Label
var _xp_bar: ProgressBar
var _coin_lbl: Label
var _gem_lbl: Label
var _quest_btn: RoundButton
var _top_left: HBoxContainer
var _cargo_btn: RoundButton
var _phone_btn: RoundButton
var _action: RoundButton
var _modal: Control
var _card: PanelContainer
var _card_title: Label
var _scroll: ScrollContainer
var _body: VBoxContainer
var _open := ""
var _album_tab := "karman"
var _confirm_reset := false
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_tween: Tween
var _catch_queue: Array = []
var _catch_open := false
var _dirty := false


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
	view.near_changed.connect(func(_k: String) -> void: _dirty = true)
	view.arrived.connect(_on_arrived)
	view.drop_reached.connect(func(id: int) -> void: Game.pickup(id))
	view.launch_finished.connect(_on_launch_finished)
	_refresh()
	if int(Game.s.launches) == 0 and (Game.s.cargo as Array).is_empty():
		_show_toast("Chạm vào Bệ phóng để lái xe tới đó, rồi bấm Phóng.", 6.0)


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_F9:
			get_tree().change_scene_to_file("res://scenes/building_sandbox.tscn")
		KEY_F8:
			# Bản debug: bật / tắt tự giữ lực đẩy, để thử nhanh cả vòng chơi.
			if OS.is_debug_build():
				view.auto_pilot = not view.auto_pilot
				_show_toast("Tự giữ lực đẩy: %s" % ("bật" if view.auto_pilot else "tắt"))
		KEY_ESCAPE:
			close_panel()
		KEY_E, KEY_ENTER:
			if _open == "" and not view.running:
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
	view = WorldView.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(view)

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
	_xp_bar.custom_minimum_size = Vector2(108, 8)
	_xp_bar.add_theme_stylebox_override("background", UIKit.flat(Color(1, 1, 1, 0.2), Color(0, 0, 0, 0), 0, 8))
	xv.add_child(_xp_bar)
	tl.add_child(xpp)
	_top_left = tl
	_quest_btn = RoundButton.make("flag", 38.0)
	_quest_btn.pressed.connect(open_panel.bind("quests_view"))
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
	var gp := UIKit.pill("gem", "0")
	_gem_lbl = gp[1]
	tr.add_child(gp[0])
	var cp := UIKit.pill("coin", "0")
	_coin_lbl = cp[1]
	tr.add_child(cp[0])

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
	_cargo_btn.pressed.connect(open_panel.bind("cargo_view"))
	br.add_child(_cargo_btn)
	_phone_btn = RoundButton.make("phone", 54.0)
	_phone_btn.pressed.connect(open_panel.bind("phone"))
	br.add_child(_phone_btn)

	# --- Giữa dưới: nút hành động theo trạm đang đứng cạnh ---
	_action = RoundButton.make("rocket", 76.0, UIKit.IGNITE)
	_action.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_action.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_action.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_action.offset_bottom = -10
	_action.visible = false
	_action.pressed.connect(_do_action)
	_hud.add_child(_action)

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


func _process(_delta: float) -> void:
	if _dirty:
		_dirty = false
		_refresh()


# ======================= Cập nhật =======================

## Nút nhiệm vụ nằm cạnh thanh kinh nghiệm; màn hẹp (điện thoại dọc) thì xuống dưới ảnh đại diện để khỏi đè ô ngọc.
func _place_quest_btn() -> void:
	if size.x >= 560.0:
		_quest_btn.position = Vector2(_top_left.position.x + _top_left.size.x + 8.0, 8.0)
	else:
		_quest_btn.position = Vector2(10.0, 84.0)


func _refresh() -> void:
	var s: Dictionary = Game.s
	var need := GameData.xp_need(int(s.level))
	_lvl_lbl.text = str(int(s.level))
	_xp_lbl.text = "%d/%d" % [int(s.xp), need]
	_xp_bar.value = float(s.xp) / float(need)
	_coin_lbl.text = _thousands(int(s.coins))
	_gem_lbl.text = _thousands(int(s.gems))
	var ready := Game.quests_ready()
	_quest_btn.caption = "%d/%d" % [ready, (s.quests as Array).size()]
	_quest_btn.badge = ready > 0
	_place_quest_btn.call_deferred()
	_cargo_btn.caption = "%d/%d" % [(s.cargo as Array).size(), Game.cargo_cap()]
	_cargo_btn.badge = (s.cargo as Array).size() >= Game.cargo_cap()

	var near := view.near_station()
	var busy := view.running or _open != "" or _catch_open
	_hud.visible = not view.running
	_action.visible = near != "" and not busy
	if near != "":
		_action.icon = String(WorldView.STATION_ICON[near])
		_action.caption = String(STATION_ACTION[near])
		_action.badge = (near == "quest" and ready > 0) or (near == "sell" and not (s.cargo as Array).is_empty())
	if _open != "":
		_fill_panel()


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
	if view.running:
		return
	_open = id
	_confirm_reset = false
	_card_title.text = String(PANEL_TITLE.get(id, ""))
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
	_show_toast("Ván mới. Chạm vào Bệ phóng để bắt đầu.", 5.0)


func _fill_panel() -> void:
	UIKit.clear(_body)
	var near := view.near_station()
	match _open:
		"launch":
			Panels.launch(_body, self)
		"sell":
			Panels.cargo(_body, self, true)
		"cargo_view":
			Panels.cargo(_body, self, near == "sell")
		"shop":
			Panels.shop(_body, self)
		"quests":
			Panels.quests(_body, self, true)
		"quests_view":
			Panels.quests(_body, self, near == "quest")
		"album":
			Panels.album(_body, self, _album_tab)
		"phone":
			Panels.phone(_body, self, _confirm_reset)
	_fit_card.call_deferred()


## Thẻ rộng tối đa 460 px, cao vừa nội dung nhưng không vượt màn hình (phần thừa thì cuộn).
func _fit_card() -> void:
	if _card == null or _open == "":
		return
	var vp := get_viewport_rect().size
	var w := minf(460.0, vp.x - 20.0)
	_body.custom_minimum_size.x = w - 40.0
	_scroll.custom_minimum_size.x = w - 36.0
	# Nhãn tự xuống dòng chỉ biết chiều cao thật sau khi đã có bề rộng: chờ hai khung rồi mới chốt chiều cao.
	await get_tree().process_frame
	await get_tree().process_frame
	if _open == "":
		return
	var h := _body.get_combined_minimum_size().y
	_scroll.custom_minimum_size = Vector2(w - 36.0, minf(h, vp.y - 130.0))


# ======================= Sự kiện =======================

func _do_action() -> void:
	var near := view.near_station()
	if near != "":
		open_panel(String(STATION_PANEL[near]))


func _on_arrived(key: String) -> void:
	if _open == "" and not _catch_open:
		open_panel(String(STATION_PANEL[key]))


func _on_launch_started(d: Dictionary) -> void:
	close_panel()
	_toast_panel.visible = false
	view.begin_launch(d)
	_dirty = true


func _on_launch_finished(d: Dictionary, ok: bool) -> void:
	Game.finish_launch(d, ok, view.pick_drop_cell())
	_dirty = true


func _on_caught(entry: Dictionary) -> void:
	_catch_queue.append(entry)
	_next_catch()


func _next_catch() -> void:
	if _catch_open or _catch_queue.is_empty():
		return
	_catch_open = true
	var card := CatchCard.new()
	card.entry = _catch_queue.pop_front()
	card.closed.connect(func() -> void:
		_catch_open = false
		_dirty = true
		_next_catch())
	add_child(card)
	_dirty = true


func _on_leveled(level: int) -> void:
	var opened := Game.unlocked_at(level)
	var msg := "LÊN CẤP %d! +1 ngọc" % level
	if opened != "":
		msg += " · mở điểm đến %s" % opened
	_show_toast(msg, 5.0)


func _show_toast(msg: String, secs: float = 3.2) -> void:
	var limit := get_viewport_rect().size.x - 56.0
	var wide: bool = UIKit.bold().get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > limit
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
	_toast_label.custom_minimum_size.x = limit if wide else 0.0
	_toast_label.text = msg
	move_child(_toast_panel, get_child_count() - 1)
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_panel.reset_size()
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(secs)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.4)
	_toast_tween.tween_callback(func() -> void: _toast_panel.visible = false)
