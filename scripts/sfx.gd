class_name Sfx
extends Node
## Âm thanh giao diện, tổng hợp bằng mã lúc khởi động (không cần file âm thanh): vài nốt sin ngắn có đường bao tắt dần.
## Dùng: Sfx.play("tap"). Không có nút Sfx trong cây (công cụ, test không dựng màn chính) thì lời gọi không làm gì.
## Bật / tắt lưu ở user://settings.cfg, tách khỏi file lưu ván chơi để "Chơi ván mới" không đổi lựa chọn này.

const RATE := 22050
const SETTINGS := "user://settings.cfg"
const VOICES := 4
## Tên âm → các nốt [tần số đầu (Hz), tần số cuối (Hz), độ dài (giây)] phát nối nhau, và âm lượng 0…1.
const SOUNDS := {
	"tap": {"notes": [[760.0, 620.0, 0.045]], "vol": 0.3},                                             # bấm một nút
	"open": {"notes": [[520.0, 700.0, 0.07]], "vol": 0.26},                                            # mở một thẻ
	"ok": {"notes": [[660.0, 660.0, 0.06], [880.0, 880.0, 0.09]], "vol": 0.3},                         # nhận đơn, chất hàng
	"coin": {"notes": [[988.0, 988.0, 0.07], [1319.0, 1319.0, 0.2]], "vol": 0.3},                      # nhận tiền công
	"bad": {"notes": [[220.0, 150.0, 0.22]], "vol": 0.34},                                             # mất hàng, không đủ tiền
	"find": {"notes": [[523.0, 523.0, 0.07], [659.0, 659.0, 0.07], [784.0, 784.0, 0.07], [1047.0, 1047.0, 0.22]], "vol": 0.3},    # mẫu vật mới
	"level": {"notes": [[523.0, 523.0, 0.09], [659.0, 659.0, 0.09], [784.0, 784.0, 0.09], [1047.0, 1047.0, 0.12], [1319.0, 1319.0, 0.34]], "vol": 0.32},    # lên cấp
}

static var _inst: Sfx
static var muted := false

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	_inst = self
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		muted = bool(cfg.get_value("audio", "muted", false))
	for key in SOUNDS:
		_streams[key] = _build(SOUNDS[key])
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_players.append(p)


func _exit_tree() -> void:
	if _inst == self:
		_inst = null


static func play(key: String) -> void:
	if _inst == null or muted or not _inst._streams.has(key):
		return
	var p: AudioStreamPlayer = _inst._players[_inst._next]
	_inst._next = (_inst._next + 1) % VOICES
	p.stream = _inst._streams[key]
	p.play()


static func set_muted(on: bool) -> void:
	muted = on
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("audio", "muted", on)
	cfg.save(SETTINGS)


## Một chuỗi nốt sin (thêm chút hoạ âm bậc hai cho đỡ khô), mỗi nốt vào nhanh rồi tắt dần; 16 bit, một kênh.
func _build(def: Dictionary) -> AudioStreamWAV:
	var data := PackedByteArray()
	var vol: float = def.vol
	var phase := 0.0
	for note in def.notes:
		var f0: float = note[0]
		var f1: float = note[1]
		var n := int(float(note[2]) * RATE)
		for i in n:
			var t := float(i) / float(n)
			phase += TAU * lerpf(f0, f1, t) / float(RATE)
			var env := minf(1.0, float(i) / 60.0) * pow(1.0 - t, 1.6)
			var v := (sin(phase) + 0.25 * sin(phase * 2.0)) * env * vol
			var sample := clampi(int(v * 32767.0 / 1.25), -32768, 32767)
			data.append(sample & 0xff)
			data.append((sample >> 8) & 0xff)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
