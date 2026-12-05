class_name GameData
extends RefCounted
## Dữ liệu tĩnh của trò chơi (vòng chơi kiểu "Creatures of the Deep"):
## chọn điểm đến → phóng bằng tay → khoang hàng rơi về căn cứ → lái xe ra nhặt → vào bộ sưu tập → bán lấy xu → nâng cấp → mở điểm đến mới.
## Đơn vị: xu (tiền), ngọc (tiền hiếm), kg (khối lượng một khám phá), điểm kinh nghiệm (XP).

## Gói bản đồ đang dùng: res://maps/<MAP_ID>/ (xem GameMap). Dựng lại bằng tools/gen_map.gd.
const MAP_ID: String = "urban_hq"

## Độ hiếm của khám phá: tên, màu, hệ số giá trị, hệ số kinh nghiệm, trọng số xuất hiện cơ bản.
const RARITY: Array = [
	{"name": "Thường", "color": "#8fa3b8", "value": 1.0, "xp": 1.0, "weight": 60.0},
	{"name": "Hiếm", "color": "#4cc26a", "value": 2.5, "xp": 1.5, "weight": 25.0},
	{"name": "Quý", "color": "#3d8bff", "value": 6.0, "xp": 2.5, "weight": 10.0},
	{"name": "Sử thi", "color": "#a25bf0", "value": 15.0, "xp": 4.0, "weight": 4.0},
	{"name": "Huyền thoại", "color": "#ff9f1c", "value": 40.0, "xp": 8.0, "weight": 1.0},
]

## Điểm đến. level: cấp cần có để mở. fuel: xu nhiên liệu mỗi lần phóng. value: giá trị cơ bản của một khám phá thường.
## xp: kinh nghiệm cơ bản mỗi khám phá. sky: màu trời khi lên tới nơi.
## items: [id, tên, độ hiếm, kiểu hình vẽ, màu, kg nhỏ nhất, kg lớn nhất].
const DEST: Array = [
	{"id": "karman", "name": "Rìa khí quyển", "sub": "100 km · đường Kármán", "level": 1, "fuel": 0, "value": 20, "xp": 12, "sky": "#1b3a6b",
		"items": [
			["k_air", "Mẫu khí tầng bình lưu", 0, "jar", "#9fd3ff", 0.2, 1.5],
			["k_dust", "Bụi thiên thạch", 0, "rock", "#8a8f98", 0.1, 0.9],
			["k_balloon", "Bóng thám không lạc", 0, "probe", "#f2f2f2", 1.0, 4.5],
			["k_ice", "Tinh thể băng tầng cao", 1, "ice", "#bfe9ff", 0.3, 2.0],
			["k_meteor", "Hạt sao băng", 1, "crystal", "#ffb347", 0.2, 1.2],
			["k_aurora", "Cực quang đóng lọ", 2, "jar", "#7dffb0", 0.4, 1.0],
			["k_comet", "Mảnh sao chổi", 3, "ice", "#8ec8ff", 2.0, 9.0],
			["k_bird", "Chim sắt tầng bình lưu", 4, "alien", "#ff9f1c", 6.0, 18.0],
		]},
	{"id": "leo", "name": "Quỹ đạo thấp", "sub": "400 km · LEO", "level": 3, "fuel": 15, "value": 45, "xp": 30, "sky": "#101f4a",
		"items": [
			["l_bolt", "Bu lông trạm vũ trụ", 0, "part", "#b9c4d0", 0.1, 0.8],
			["l_panel", "Mảnh pin mặt trời", 0, "sat", "#4a78d8", 1.5, 7.0],
			["l_paint", "Vảy sơn vệ tinh", 0, "rock", "#e8e2d0", 0.05, 0.4],
			["l_glove", "Găng tay phi hành gia", 1, "part", "#f4f1e8", 0.3, 0.7],
			["l_cube", "CubeSat đi lạc", 1, "probe", "#ffd166", 1.0, 4.0],
			["l_bag", "Túi dụng cụ thất lạc", 2, "part", "#e26645", 8.0, 14.0],
			["l_old", "Vệ tinh cổ thập niên 60", 3, "sat", "#c9a227", 40.0, 90.0],
			["l_hitch", "Kẻ quá giang quỹ đạo", 4, "alien", "#7dffb0", 20.0, 60.0],
		]},
	{"id": "geo", "name": "Quỹ đạo địa tĩnh", "sub": "35.786 km · GEO", "level": 5, "fuel": 40, "value": 100, "xp": 60, "sky": "#0b1438",
		"items": [
			["g_antenna", "Ăng-ten gãy", 0, "sat", "#d7dde6", 2.0, 12.0],
			["g_dust", "Bụi vành đai", 0, "rock", "#a08c7a", 0.2, 1.6],
			["g_shield", "Tấm chắn nhiệt cũ", 0, "part", "#8c5a3c", 3.0, 15.0],
			["g_relay", "Bộ phát đáp còn chạy", 1, "part", "#4fd1c5", 5.0, 20.0],
			["g_mirror", "Gương viễn vọng vỡ", 1, "crystal", "#cfe8ff", 4.0, 25.0],
			["g_ghost", "Vệ tinh truyền hình ma", 2, "sat", "#9b8cff", 300.0, 900.0],
			["g_gold", "Thiên thạch kim loại", 3, "rock", "#e8c14a", 30.0, 160.0],
			["g_eye", "Con mắt địa tĩnh", 4, "alien", "#a25bf0", 80.0, 240.0],
		]},
	{"id": "moon", "name": "Mặt Trăng", "sub": "384.400 km · bề mặt", "level": 8, "fuel": 100, "value": 220, "xp": 120, "sky": "#070b22",
		"items": [
			["m_basalt", "Đá bazan Mặt Trăng", 0, "rock", "#6f7480", 0.5, 6.0],
			["m_regolith", "Bụi regolith", 0, "jar", "#b8b4a8", 0.3, 2.5],
			["m_glass", "Thủy tinh núi lửa", 0, "crystal", "#f08a3c", 0.1, 1.0],
			["m_ice", "Băng hố tối vĩnh cửu", 1, "ice", "#d8f1ff", 1.0, 8.0],
			["m_he3", "Bình Helium-3", 1, "jar", "#ffe08a", 0.5, 3.0],
			["m_flag", "Lá cờ bạc màu", 2, "flag", "#f2f2f2", 1.0, 3.0],
			["m_rover", "Xe tự hành cổ", 3, "probe", "#c9ced6", 120.0, 760.0],
			["m_rabbit", "Thỏ ngọc", 4, "alien", "#e8fff4", 2.0, 6.0],
		]},
	{"id": "mars", "name": "Sao Hỏa", "sub": "225 triệu km · bề mặt", "level": 11, "fuel": 240, "value": 500, "xp": 240, "sky": "#1a0a12",
		"items": [
			["r_soil", "Đất đỏ sao Hỏa", 0, "jar", "#c8553d", 0.3, 3.0],
			["r_sediment", "Đá trầm tích", 0, "rock", "#a8634a", 0.5, 8.0],
			["r_hematite", "Sỏi hematit", 0, "rock", "#5d6470", 0.1, 0.9],
			["r_dryice", "Băng khô cực nam", 1, "ice", "#eef7ff", 1.0, 10.0],
			["r_salt", "Muối perclorat", 1, "crystal", "#ffd1dc", 0.2, 2.0],
			["r_fossil", "Hóa thạch vi khuẩn (?)", 2, "rock", "#d9b38c", 0.4, 2.4],
			["r_lander", "Tàu đổ bộ thất lạc", 3, "probe", "#f4f1e8", 180.0, 600.0],
			["r_worm", "Sâu cát đỏ", 4, "alien", "#e26645", 40.0, 320.0],
		]},
]

## Nâng cấp tên lửa và xe (làm ở Xưởng). Mỗi hạng có UP_MAX cấp, giá theo UP_COST.
const UP_MAX: int = 5
const UP_COST: Array = [80, 250, 700, 1800, 4500]
const UP: Array = [
	{"key": "engine", "name": "Động cơ", "icon": "flame", "fx": "Lên tới nơi nhanh hơn 12% mỗi cấp"},
	{"key": "hull", "name": "Thân vỏ", "icon": "shield", "fx": "Chịu lệch khỏi vùng xanh lâu hơn 25% mỗi cấp"},
	{"key": "nav", "name": "Dẫn đường", "icon": "chip", "fx": "Vùng xanh rộng hơn, dễ gặp khám phá hiếm hơn"},
	{"key": "cargo", "name": "Thùng xe", "icon": "box", "fx": "Xe chở thêm 1 khám phá mỗi cấp"},
]

const CARGO_BASE: int = 3
const MAX_DROPS: int = 3          # số khoang hàng nằm chờ ngoài bãi tối đa
const BOOST_GEMS: int = 3         # giá một chip dẫn đường (lần phóng tới chắc chắn gặp hạng Hiếm trở lên)
const QUEST_SLOTS: int = 3


static func dest_index(id: String) -> int:
	for i in DEST.size():
		if DEST[i].id == id:
			return i
	return 0


static func dest(id: String) -> Dictionary:
	return DEST[dest_index(id)]


static func item_count() -> int:
	var n := 0
	for d in DEST:
		n += (d.items as Array).size()
	return n


## Một khám phá theo id → {id, name, rarity, kind, color, min, max, dest}.
static func item(id: String) -> Dictionary:
	for d in DEST:
		for it in d.items:
			if it[0] == id:
				return {"id": it[0], "name": it[1], "rarity": int(it[2]), "kind": it[3], "color": Color.html(it[4]), "min": float(it[5]), "max": float(it[6]), "dest": d.id}
	return {}


static func rarity_color(r: int) -> Color:
	return Color.html(RARITY[clampi(r, 0, RARITY.size() - 1)].color)


static func rarity_name(r: int) -> String:
	return RARITY[clampi(r, 0, RARITY.size() - 1)].name


## Kinh nghiệm cần để từ cấp `level` lên cấp kế tiếp.
static func xp_need(level: int) -> int:
	return roundi(50.0 * pow(float(level), 1.6))


static func fmt_mass(kg: float) -> String:
	if kg >= 100.0:
		return "%d kg" % roundi(kg)
	if kg >= 10.0:
		return "%.1f kg" % kg
	return "%.2f kg" % kg
