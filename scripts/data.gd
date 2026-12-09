class_name GameData
extends RefCounted
## Dữ liệu tĩnh của trò chơi. Thiết kế: docs/specs/tram-van-tai.md (TVT).
## Trạm nhận đơn chở hàng tới các hành tinh; mỗi hành tinh khó theo năm trục: năng lượng, cửa sổ phóng, thời gian bay, hạ cánh, môi trường.
## Đơn vị: xu (tiền), ngọc (tiền hiếm), ô (sức chở), ngày trạm (thời gian), kg (khối lượng mẫu vật).

## Gói bản đồ đang dùng: res://maps/<MAP_ID>/ (xem GameMap). "red_base" (đất đỏ, bộ hình MARS 2060) dựng bằng tools/gen_map_mars.gd;
## "urban_hq" (khu phố, bộ ô Kenney) dựng bằng tools/gen_map.gd và vẫn dùng được nếu đổi lại hằng này.
const MAP_ID: String = "red_base"

## TVT-R1: một ngày trạm dài bấy nhiêu giây thực.
const DAY_SECONDS: float = 30.0

## TVT-R4: hệ số tải theo bậc năng lượng 1…5 (chỉ số 0 không dùng).
const ENERGY_FACTOR: Array = [0.0, 1.0, 0.6, 0.35, 0.2, 0.1]

## Độ hiếm của mẫu vật: tên, màu, hệ số giá trị, hệ số kinh nghiệm, trọng số xuất hiện cơ bản.
const RARITY: Array = [
	{"name": "Thường", "color": "#8fa3b8", "value": 1.0, "xp": 1.0, "weight": 60.0},
	{"name": "Hiếm", "color": "#4cc26a", "value": 2.5, "xp": 1.5, "weight": 25.0},
	{"name": "Quý", "color": "#3d8bff", "value": 6.0, "xp": 2.5, "weight": 10.0},
	{"name": "Sử thi", "color": "#a25bf0", "value": 15.0, "xp": 4.0, "weight": 4.0},
	{"name": "Huyền thoại", "color": "#ff9f1c", "value": 40.0, "xp": 8.0, "weight": 1.0},
]

## Hồ sơ hành tinh (TVT mục 4).
##   level: cấp người chơi cần có. energy, landing, env: bậc 1…5. cycle / open: chu kỳ và độ mở của cửa sổ phóng, tính bằng ngày (0 = luôn mở).
##   flight: số ngày bay một chiều. pay: tiền công mỗi ô (TVT-R15). xp: kinh nghiệm mỗi ô giao được. sky: màu trời khi lên cao.
##   ready: tuyến đã chơi được ở giai đoạn hiện tại (cửa sổ phóng và thời gian bay thuộc giai đoạn 2).
##   items: mẫu vật tàu mang về: [id, tên, độ hiếm, kiểu hình vẽ, màu, kg nhỏ nhất, kg lớn nhất].
##   surface: nơi tàu đáp và xe robot đi giao (TVT mục 8.4). kind: kiểu hạ cánh (TVT-R9): dock (ghép nối), vacuum (không khí quyển),
##     thin (khí quyển mỏng, có gió giật), thick (khí quyển dày, rơi chậm). ground: hai màu nền xen kẽ. rock: màu vật cản.
##     rocks: tỉ lệ ô có vật cản. sites: tên các điểm giao. site_art: công trình của bộ hình dùng làm ảnh cho từng điểm giao (cùng thứ tự).
const PLANETS: Array = [
	{"id": "leo", "name": "Trạm quỹ đạo", "sub": "ISS · 400 km · quỹ đạo thấp", "level": 1, "energy": 1, "cycle": 0, "open": 0, "flight": 1, "landing": 1, "env": 1,
		"surface": {"kind": "dock", "ground": ["#93a0ae", "#8794a3"], "rock": "#e0a03c", "rocks": 0.06,
			"sites": ["Mô-đun nhà ở", "Phòng thí nghiệm", "Kho trạm", "Vườn thủy canh"],
			"site_art": ["control_tower", "research_lab", "cargo_hub", "greenhouse"]},
		"pay": 20, "xp": 6, "sky": "#101f4a", "ready": true,
		"items": [
			["l_bolt", "Bu lông trạm vũ trụ", 0, "part", "#b9c4d0", 0.1, 0.8],
			["l_panel", "Mảnh pin mặt trời", 0, "sat", "#4a78d8", 1.5, 7.0],
			["l_paint", "Vảy sơn vệ tinh", 0, "rock", "#e8e2d0", 0.05, 0.4],
			["l_glove", "Găng tay phi hành gia", 1, "part", "#f4f1e8", 0.3, 0.7],
			["l_cube", "CubeSat đi lạc", 1, "probe", "#ffd166", 1.0, 4.0],
			["l_bag", "Túi dụng cụ thất lạc", 2, "part", "#e26645", 8.0, 14.0],
			["l_old", "Vệ tinh cổ thập niên 60", 3, "sat", "#c9a227", 40.0, 90.0],
			["l_meteoroid", "Mảnh thiên thạch vi mô", 4, "rock", "#6b6660", 0.01, 0.2],
		]},
	{"id": "moon", "name": "Mặt Trăng", "sub": "384.400 km · bề mặt", "level": 3, "energy": 2, "cycle": 0, "open": 0, "flight": 2, "landing": 3, "env": 2,
		"surface": {"kind": "vacuum", "ground": ["#9b9da5", "#8f9199"], "rock": "#6b6e78", "rocks": 0.1,
			"sites": ["Trạm Hằng Nga", "Mỏ băng cực nam", "Đài quan sát", "Nhà kính"],
			"site_art": ["operations_center", "water_extractor", "defense_turret", "greenhouse"]},
		"pay": 65, "xp": 14, "sky": "#070b22", "ready": true,
		"items": [
			["m_basalt", "Đá bazan Mặt Trăng", 0, "rock", "#6f7480", 0.5, 6.0],
			["m_regolith", "Bụi regolith", 0, "jar", "#b8b4a8", 0.3, 2.5],
			["m_glass", "Thủy tinh núi lửa", 0, "crystal", "#f08a3c", 0.1, 1.0],
			["m_ice", "Băng hố tối vĩnh cửu", 1, "ice", "#d8f1ff", 1.0, 8.0],
			["m_he3", "Bình Helium-3", 1, "jar", "#ffe08a", 0.5, 3.0],
			["m_anorthosite", "Đá anorthosit vùng cao", 2, "rock", "#d9d6cf", 1.0, 3.0],
			["m_rover", "Xe tự hành cổ", 3, "probe", "#c9ced6", 120.0, 760.0],
			["m_breccia", "Dăm kết va chạm", 4, "rock", "#5a5560", 2.0, 6.0],
		]},
	{"id": "mars", "name": "Sao Hỏa", "sub": "225 triệu km · bề mặt", "level": 5, "energy": 3, "cycle": 20, "open": 3, "flight": 7, "landing": 4, "env": 3,
		"surface": {"kind": "thin", "ground": ["#c26a4a", "#b55f42"], "rock": "#7d3f2e", "rocks": 0.12,
			"sites": ["Khu định cư", "Trạm khoan", "Nhà máy khí", "Trạm thời tiết"],
			"site_art": ["residential_habitat", "water_extractor", "oxygen_fuel_plant", "communications_center"]},
		"pay": 370, "xp": 40, "sky": "#1a0a12", "ready": false,
		"items": [
			["r_soil", "Đất đỏ sao Hỏa", 0, "jar", "#c8553d", 0.3, 3.0],
			["r_sediment", "Đá trầm tích", 0, "rock", "#a8634a", 0.5, 8.0],
			["r_hematite", "Sỏi hematit", 0, "rock", "#5d6470", 0.1, 0.9],
			["r_dryice", "Băng khô cực nam", 1, "ice", "#eef7ff", 1.0, 10.0],
			["r_salt", "Muối perclorat", 1, "crystal", "#ffd1dc", 0.2, 2.0],
			["r_clay", "Đất sét lòng hồ cổ", 2, "rock", "#d9a066", 0.4, 2.4],
			["r_lander", "Tàu đổ bộ thất lạc", 3, "probe", "#f4f1e8", 180.0, 600.0],
			["r_meteorite", "Thiên thạch sắt", 4, "rock", "#6a5f5a", 40.0, 320.0],
		]},
	{"id": "venus", "name": "Sao Kim", "sub": "trạm lơ lửng trên mây", "level": 7, "energy": 3, "cycle": 15, "open": 3, "flight": 5, "landing": 2, "env": 4,
		"surface": {"kind": "thick", "ground": ["#c9b48a", "#bca77e"], "rock": "#8a7650", "rocks": 0.08,
			"sites": ["Khoang nghiên cứu", "Bến khí cầu", "Kho trạm mây", "Trạm lọc khí"],
			"site_art": ["research_lab", "passenger_terminal", "cargo_hub", "oxygen_fuel_plant"]},
		"pay": 270, "xp": 34, "sky": "#2a1a08", "ready": false, "items": []},
	{"id": "jupiter", "name": "Sao Mộc", "sub": "mặt trăng Europa", "level": 9, "energy": 4, "cycle": 10, "open": 2, "flight": 14, "landing": 3, "env": 5,
		"surface": {"kind": "vacuum", "ground": ["#cfe3ee", "#bfd6e4"], "rock": "#7fa3ba", "rocks": 0.14,
			"sites": ["Trạm khoan băng", "Phòng thí nghiệm biển", "Trạm tiếp năng lượng", "Hầm trú bức xạ"],
			"site_art": ["water_extractor", "research_lab", "fission_station", "residential_habitat"]},
		"pay": 1350, "xp": 90, "sky": "#0a0a1e", "ready": false, "items": []},
	{"id": "mercury", "name": "Sao Thủy", "sub": "trạm khai khoáng tự động", "level": 11, "energy": 5, "cycle": 3, "open": 1, "flight": 4, "landing": 4, "env": 4,
		"surface": {"kind": "vacuum", "ground": ["#a89886", "#9b8b7a"], "rock": "#5f5348", "rocks": 0.14,
			"sites": ["Mỏ quặng", "Lò luyện", "Trạm pin mặt trời", "Kho quặng"],
			"site_art": ["construction_factory", "oxygen_fuel_plant", "power_plant", "storage_hangar"]},
		"pay": 900, "xp": 80, "sky": "#1e1206", "ready": false, "items": []},
]

## Ảnh của mẫu vật trong bộ hình (Art.tex): id mẫu vật → tên ảnh. Mẫu vật không có ở đây thì vẽ bằng mã theo kiểu và màu.
## Cả 24 mẫu vật hiện có đều có ảnh: bộ sưu tập đi theo bộ hình, chỉ gồm mẫu địa chất và hiện vật có thật.
const ITEM_ART: Dictionary = {
	"l_bolt": "items_leo/bolt", "l_panel": "items_leo/solar_fragment", "l_paint": "items_leo/paint_flakes", "l_glove": "items_leo/astronaut_glove",
	"l_cube": "items_leo/cubesat", "l_bag": "items_leo/tool_bag", "l_old": "items_leo/vintage_satellite", "l_meteoroid": "items_leo/meteoroid_fragment",
	"m_basalt": "items_moon/basalt", "m_regolith": "items_moon/regolith_vial", "m_glass": "items_moon/volcanic_glass", "m_ice": "items_moon/ice_sample",
	"m_he3": "items_moon/gas_cylinder", "m_anorthosite": "items_moon/anorthosite", "m_rover": "items_moon/rover_model", "m_breccia": "items_moon/impact_breccia",
	"r_soil": "items_mars/regolith_vial", "r_sediment": "items_mars/sedimentary_rock", "r_hematite": "items_mars/hematite_spheres",
	"r_dryice": "items_mars/co2_frost", "r_salt": "items_mars/salt_crystals", "r_clay": "items_mars/clay_sample",
	"r_lander": "items_mars/robotic_lander", "r_meteorite": "items_mars/iron_meteorite",
}

## Mẫu vật đã đổi ngày 2026-12-06 (năm món hư cấu nhường chỗ cho năm mẫu địa chất của bộ hình): id cũ → id mới.
## File lưu cũ được chuyển khi nạp (Game.load_game): số lần tìm thấy giữ nguyên, khối lượng kỷ lục kẹp vào khoảng của mẫu mới.
const ITEM_RENAMED: Dictionary = {
	"l_hitch": "l_meteoroid", "m_flag": "m_anorthosite", "m_rabbit": "m_breccia", "r_fossil": "r_clay", "r_worm": "r_meteorite",
}

## Tàu (TVT mục 5). slots: sức chở cơ sở (ô, ở bậc năng lượng 1). service: số ngày bảo dưỡng (dùng từ giai đoạn 2). price: giá mua (xu).
## wind: giới hạn gió lúc phóng, tính bằng % (NP-R7).
const SHIPS: Array = [
	{"id": "se", "name": "Chim Sẻ", "slots": 6, "service": 1, "price": 0, "wind": 45},
	{"id": "cat", "name": "Chim Cắt", "slots": 12, "service": 2, "price": 1500, "wind": 55},
	{"id": "ung", "name": "Thần Ưng", "slots": 24, "service": 3, "price": 6000, "wind": 65},
	{"id": "bang", "name": "Đại Bàng", "slots": 48, "service": 3, "price": 20000, "wind": 75},
]

## Ngày phóng (docs/specs/ngay-phong.md, NP).
const FUEL_SECONDS: float = 5.0       # NP-R2: số giây thực để nạp xong nhiên liệu
const WIND_CALM_DAYS: int = 3         # NP-R6: bấy nhiêu ngày đầu của ván luôn lặng gió
const WIND_CALM: float = 12.0         # NP-R6: sức gió (%) của những ngày đầu đó
const WIND_RISK_SPAN: float = 30.0    # NP-R8: bề rộng vùng "phóng liều" phía trên giới hạn gió của tàu (%)
const WIND_ZONE_CUT: float = 0.4      # NP-R8: ở mép trên vùng phóng liều, vùng xanh hẹp đi bấy nhiêu
const WIND_ZONE_MIN: float = 0.05     # NP-R8: nửa bề rộng vùng xanh không hẹp hơn mức này vì gió
const WIND_DRIFT: float = 0.6         # NP-R8: ở mép trên vùng phóng liều, vùng xanh trôi nhanh thêm bấy nhiêu
const WIND_HAZE_FROM: float = 35.0    # NP-R11: gió từ mức này thì cảnh có bụi mờ
const AUTO_RATE: float = 0.15         # NP-R23: thuê lái tự động = tỉ lệ này × tiền công tối đa của một chuyến đầy trên tuyến
const AUTO_MIN: int = 15              # NP-R23: giá thuê thấp nhất (xu)
const BOOSTER_MAINT_DAYS: float = 1.0   # NP-R38: tầng 1 đáp về tháp xong cần bảo trì bấy nhiêu ngày trạm trước lần phóng tới
const FLIGHT_STRETCH: float = 2.4     # NP mục 8: chuyến bay dài gấp bấy nhiêu số giây của TVT mục 8.1, để sáu pha bay kịp chơi

## Loại hàng (TVT mục 6.1). mult: hệ số tiền công. slots: khoảng số ô [nhỏ nhất, lớn nhất]. days: khoảng hạn giao (ngày).
## max_flight: chỉ nhận cho chuyến bay không dài hơn bấy nhiêu ngày (0 = không giới hạn). Loại "Nhạy" thuộc giai đoạn 3 (cần lớp chắn).
const CARGO_TYPES: Dictionary = {
	"normal": {"name": "Thường", "mult": 1.0, "slots": [1, 3], "days": [3.0, 6.0], "max_flight": 0, "weight": 60, "color": "#c98a4a",
		"names": ["Phụ tùng trạm", "Tấm pin mặt trời", "Thiết bị thí nghiệm", "Cuộn dây cáp", "Bộ lọc khí", "Nước uống"]},
	"fresh": {"name": "Dễ hỏng", "mult": 1.3, "slots": [1, 2], "days": [2.0, 3.5], "max_flight": 5, "weight": 25, "color": "#4cc26a",
		"names": ["Rau tươi", "Mẫu sinh học", "Thuốc men", "Trái cây"]},
	"bulky": {"name": "Cồng kềnh", "mult": 1.2, "slots": [4, 4], "days": [4.0, 7.0], "max_flight": 0, "weight": 15, "color": "#3d8bff",
		"names": ["Mô-đun nhà ở", "Xe tự hành", "Kính viễn vọng", "Máy khoan"]},
}

## Nâng cấp ở Xưởng, áp cho cả đội tàu (TVT-R14). Mỗi hạng có UP_MAX cấp, giá theo UP_COST.
const UP_MAX: int = 5
const UP_COST: Array = [80, 250, 700, 1800, 4500]
const UP: Array = [
	{"key": "engine", "name": "Động cơ", "icon": "flame", "fx": "Chở thêm 5% và lên tới nơi nhanh hơn 12% mỗi cấp"},
	{"key": "hull", "name": "Thân vỏ", "icon": "shield", "fx": "Chịu lệch khỏi vùng xanh lâu hơn 25% mỗi cấp"},
	{"key": "nav", "name": "Dẫn đường", "icon": "chip", "fx": "Vùng xanh rộng hơn, mẫu vật hiếm dễ gặp hơn"},
	{"key": "cargo", "name": "Thùng xe", "icon": "box", "fx": "Xe chở thêm 1 kiện mỗi chuyến"},
]

const CARGO_BASE: int = 3         # TVT-R25: số kiện xe chở được mỗi chuyến khi chưa nâng cấp
const BOARD_MAX: int = 8          # TVT-R22: số đơn tối đa trên bảng
const ACCEPT_MAX: int = 8         # số đơn đã nhận tối đa cùng lúc
const FULL_RATIO: float = 0.9     # TVT-R16: chất từ mức này trở lên là "đầy tàu"
const FULL_BONUS: float = 0.25    # TVT-R16: thưởng đầy tàu
const DROP_FEE: float = 0.2       # TVT-R24: tiền cọc mất khi bỏ đơn đã nhận, hoặc để đơn quá hạn
const FAIL_FEE: float = 0.5       # TVT-R28: tiền đền khi phóng hỏng
const FUEL_RATE: float = 0.1      # TVT-R34: nhiên liệu = tỉ lệ này × tiền công tối đa của một chuyến đầy
const MAX_DROPS: int = 3          # số khoang hồi về nằm chờ ngoài bãi tối đa
const BOOST_GEMS: int = 3         # giá một chip dẫn đường (lần phóng tới có vùng xanh rộng gấp rưỡi)
const QUEST_SLOTS: int = 3

## Bãi phế liệu (docs/specs/bai-phe-lieu.md, BPL mục 4). Khu bãi nằm trong gói bản đồ (actor "salvage_zone"), không nằm ở đây.
const HEAP_SIZE_WEIGHTS: Array = [50.0, 35.0, 15.0]   # BPL-R10: tỉ lệ đống cỡ 1, 2, 3 tải lúc dựng ván
const GATHER_SECONDS: float = 1.2                     # BPL-R11: thời gian gom một tải
const HEAP_DAILY_CAP: int = 6                         # BPL-R13: khu đang có từ bấy nhiêu đống thì không sinh thêm

## BPL mục 4.5: bảy công trình cũ quanh căn cứ, khôi phục bằng khối ép và xu, mỗi cái một lợi ích vĩnh viễn.
##   id: công trình trong danh mục (và là actor "building" của bản đồ). zone: khu bãi chứa nó. fx: dòng mô tả lợi ích.
## Tổng khối ép của cả bảy là 124 (BPL-R18). Hiệu lực của từng lợi ích nằm ở các hằng bên dưới và trong Game.
const RESTORE: Array = [
	{"id": "power_plant", "name": "Nhà máy điện", "zone": "z1", "cubes": 10, "coins": 100, "fx": "Xe chạy nhanh hơn 15% ở căn cứ"},
	{"id": "cargo_hub", "name": "Trung tâm hàng hóa", "zone": "z1", "cubes": 14, "coins": 250, "fx": "Thùng xe thêm 1 chỗ"},
	{"id": "operations_center", "name": "Trung tâm vận hành", "zone": "z2", "cubes": 16, "coins": 400, "fx": "Bảng đơn chứa thêm 2 đơn, đơn mới về nhanh hơn 20%"},
	{"id": "research_lab", "name": "Phòng thí nghiệm", "zone": "z2", "cubes": 20, "coins": 700, "fx": "Mẫu vật cho gấp rưỡi kinh nghiệm"},
	{"id": "defense_turret", "name": "Trạm quan trắc", "zone": "z2", "cubes": 16, "coins": 400, "fx": "Vùng xanh lúc phóng rộng thêm bằng một cấp Dẫn đường"},
	{"id": "space_shuttle", "name": "Tàu con thoi", "zone": "z3", "cubes": 30, "coins": 1500, "fx": "Cứ 3 ngày thả về một khoang có 3 khối ép"},
	{"id": "communications_satellite", "name": "Vệ tinh thông tin", "zone": "z4", "cubes": 18, "coins": 600, "fx": "Đơn mới có hạn giao dài thêm nửa ngày"},
]
const POWER_SPEED: float = 1.15       # Nhà máy điện: hệ số tốc độ xe ở căn cứ
const HUB_CARGO: int = 1              # Trung tâm hàng hóa: số chỗ thêm trên thùng xe
const OPS_BOARD_EXTRA: int = 2        # Trung tâm vận hành: số đơn thêm trên bảng
const OPS_SPAWN_MULT: float = 0.8     # Trung tâm vận hành: khoảng cách giữa hai đơn mới nhân với hệ số này
const LAB_XP: float = 1.5             # Phòng thí nghiệm: hệ số kinh nghiệm của mẫu vật
const WATCH_ZONE: float = 0.012       # Trạm quan trắc: nửa bề rộng vùng xanh cộng thêm (bằng một cấp Dẫn đường)
const SHUTTLE_DAYS: float = 3.0       # Tàu con thoi: số ngày giữa hai lần thả khoang
const SHUTTLE_CUBES: int = 3          # Tàu con thoi: số khối ép trong mỗi khoang
const SAT_DUE_BONUS: float = 0.5      # Vệ tinh thông tin: số ngày cộng thêm vào hạn giao của đơn mới
const ZONE_CLEAR_GEMS: int = 2        # BPL-R20: ngọc thưởng khi dọn sạch một khu
const ZONE_CLEAR_XP: int = 30         # BPL-R20: kinh nghiệm thưởng = số này × số thứ tự của khu

## Màn giao hàng (TVT mục 8.4).
const SITE_MAX: int = 4            # TVT-R36: số điểm giao tối đa trong một chuyến
const SOFT_BONUS: float = 0.1      # TVT-R35: thưởng hạ cánh êm (tự tay), tính trên tiền công các đơn giao được
const HARD_BATTERY: float = 0.7    # TVT-R35: hạ cánh mạnh thì xe robot chỉ còn bấy nhiêu pin
const LAND_CRASH_GAP: float = 0.16 # tốc độ chạm đất vượt ngưỡng êm bấy nhiêu thì vỡ tàu


static func planet_index(id: String) -> int:
	for i in PLANETS.size():
		if PLANETS[i].id == id:
			return i
	return 0


static func planet(id: String) -> Dictionary:
	return PLANETS[planet_index(id)]


static func ship(id: String) -> Dictionary:
	for sh in SHIPS:
		if sh.id == id:
			return sh
	return SHIPS[0]


static func item_count() -> int:
	var n := 0
	for p in PLANETS:
		n += (p.items as Array).size()
	return n


## Một mẫu vật theo id → {id, name, rarity, kind, color, min, max, dest, art}. art = tên ảnh trong bộ hình, "" nếu chưa có.
static func item(id: String) -> Dictionary:
	for p in PLANETS:
		for it in p.items:
			if it[0] == id:
				return {"id": it[0], "name": it[1], "rarity": int(it[2]), "kind": it[3], "color": Color.html(it[4]), "min": float(it[5]), "max": float(it[6]), "dest": p.id,
					"art": String(ITEM_ART.get(it[0], ""))}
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


## "còn 2,5 ngày", "còn nửa ngày"…
static func fmt_days(d: float) -> String:
	if d < 0.75:
		return "nửa ngày"
	return ("%.1f ngày" % (roundf(d * 2.0) / 2.0)).replace(".0", "").replace(".", ",")
