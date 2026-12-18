class_name Sound
extends Node

# Âm thanh + nhạc nền, tạo bằng code (sóng vuông / tam giác / sin / nhiễu) nên không cần file.
# Có file thật thì bỏ vào res://sounds/<tên>.ogg (hoặc .wav / .mp3), ví dụ sounds/hit.ogg, sounds/music_battle.ogg:
# game sẽ dùng file đó thay cho âm tạo bằng code.
# Cách dùng: Sound.play(get_tree(), "hit")   /   Sound.music(get_tree(), "battle")

const RATE := 22050
const MUSIC_RATE := 16000
const POOL := 16

# Mỗi âm: các lớp trộn vào nhau. Lớp = {wave, notes: [[tần số đầu, tần số cuối, giây], ...], vol}
const DEFS := {
	"shoot": [{"wave": "square", "notes": [[880, 440, 0.06]], "vol": 0.12}],
	"hit": [{"wave": "noise", "notes": [[0, 0, 0.04]], "vol": 0.18}, {"wave": "square", "notes": [[220, 120, 0.05]], "vol": 0.1}],
	"crit": [{"wave": "square", "notes": [[1400, 700, 0.08]], "vol": 0.15}, {"wave": "noise", "notes": [[0, 0, 0.05]], "vol": 0.15}],
	"kill": [{"wave": "triangle", "notes": [[520, 140, 0.12]], "vol": 0.25}],
	"gem": [{"wave": "sine", "notes": [[1200, 1700, 0.06]], "vol": 0.2}],
	"coin": [{"wave": "square", "notes": [[1320, 1320, 0.05], [1980, 1980, 0.14]], "vol": 0.12}],
	"heal": [{"wave": "sine", "notes": [[523, 523, 0.08], [659, 659, 0.08], [784, 784, 0.16]], "vol": 0.3}],
	"levelup": [{"wave": "square", "notes": [[523, 523, 0.08], [659, 659, 0.08], [784, 784, 0.08], [1046, 1046, 0.22]], "vol": 0.13}],
	"chest": [{"wave": "triangle", "notes": [[392, 392, 0.07], [523, 523, 0.07], [659, 659, 0.07], [784, 784, 0.07], [1046, 1046, 0.3]], "vol": 0.3}],
	"evolve": [{"wave": "square", "notes": [[262, 262, 0.1], [392, 392, 0.1], [523, 523, 0.1], [784, 784, 0.1], [1046, 1046, 0.5]], "vol": 0.12},
		{"wave": "sine", "notes": [[131, 131, 0.9]], "vol": 0.3}],
	"hurt": [{"wave": "noise", "notes": [[0, 0, 0.1]], "vol": 0.25}, {"wave": "square", "notes": [[240, 100, 0.15]], "vol": 0.15}],
	"dodge": [{"wave": "sine", "notes": [[900, 1500, 0.08]], "vol": 0.2}],
	"death": [{"wave": "triangle", "notes": [[420, 50, 0.9]], "vol": 0.4}, {"wave": "noise", "notes": [[0, 0, 0.4]], "vol": 0.15}],
	"boss": [{"wave": "square", "notes": [[110, 55, 1.0]], "vol": 0.18}, {"wave": "noise", "notes": [[0, 0, 0.6]], "vol": 0.12},
		{"wave": "sine", "notes": [[55, 40, 1.2]], "vol": 0.5}],
	"boss_die": [{"wave": "noise", "notes": [[0, 0, 0.7]], "vol": 0.3}, {"wave": "triangle", "notes": [[300, 40, 0.9]], "vol": 0.35}],
	"skill": [{"wave": "sine", "notes": [[300, 900, 0.15]], "vol": 0.3}, {"wave": "noise", "notes": [[0, 0, 0.06]], "vol": 0.08}],
	"click": [{"wave": "square", "notes": [[1000, 900, 0.03]], "vol": 0.08}],
	"win": [{"wave": "triangle", "notes": [[523, 523, 0.12], [587, 587, 0.12], [659, 659, 0.12], [784, 784, 0.12], [880, 880, 0.12], [1046, 1046, 0.5]], "vol": 0.35}],
	"heartbeat": [{"wave": "sine", "notes": [[70, 45, 0.1], [0, 0, 0.07], [60, 40, 0.12]], "vol": 0.6}],
}
# Khoảng cách tối thiểu giữa 2 lần phát cùng một âm (tránh rè khi trăm con quái trúng đòn cùng lúc)
const MIN_GAP := {"hit": 0.05, "kill": 0.06, "gem": 0.05, "shoot": 0.08, "coin": 0.05, "crit": 0.08}

static var _host: Sound
static var disabled: bool = false   # dùng khi đo hiệu năng
static var _cache: Dictionary = {}
static var _last: Dictionary = {}
static var _music_tracks: Dictionary = {}
static var _music_wanted: String = ""
static var _music_task: int = -1

var players: Array = []
var next_player := 0
var music_a: AudioStreamPlayer
var music_b: AudioStreamPlayer
var music_now: String = ""

# ---------- Gọi từ mọi nơi ----------

static func play(tree: SceneTree, sound_name: String, pitch_jitter: float = 0.06) -> void:
	var h := _get_host(tree)
	if h == null or not h.is_inside_tree():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(sound_name, -9.0)) < float(MIN_GAP.get(sound_name, 0.0)):
		return
	_last[sound_name] = now
	var stream := _stream(sound_name)
	if stream == null:
		return
	var p: AudioStreamPlayer = h.players[h.next_player]
	h.next_player = (h.next_player + 1) % POOL
	p.stream = stream
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()

# track: "menu", "battle", "boss" hoặc "" để tắt nhạc
static func music(tree: SceneTree, track: String) -> void:
	var h := _get_host(tree)
	if h == null:
		return
	_music_wanted = track   # _process của nút quản lý sẽ đổi nhạc

static func _get_host(tree: SceneTree) -> Sound:
	if tree == null or disabled or DisplayServer.get_name() == "headless":
		return null
	if not is_instance_valid(_host):
		_host = Sound.new()
		tree.root.add_child.call_deferred(_host)   # nằm ở root nên không mất khi tải lại cảnh
	return _host

# ---------- Nút quản lý ----------

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		players.append(p)
		add_child(p)
	music_a = AudioStreamPlayer.new()
	music_b = AudioStreamPlayer.new()
	for m: AudioStreamPlayer in [music_a, music_b]:
		m.bus = "Music"
		m.volume_db = -80.0
		add_child(m)
	# Tạo 3 bản nhạc trong luồng phụ để game không bị khựng
	if _music_tracks.is_empty() and _music_task == -1:
		_music_task = WorkerThreadPool.add_task(Sound._build_all_music)

func _ready() -> void:
	# Mọi nút bấm trong game đều kêu "tách" khi bấm
	get_tree().node_added.connect(_on_node_added)

func _on_node_added(n: Node) -> void:
	if n is BaseButton:
		(n as BaseButton).pressed.connect(func() -> void: Sound.play(get_tree(), "click", 0.0))

func _process(_delta: float) -> void:
	if music_now != _music_wanted:
		_switch_music()

func _switch_music() -> void:
	if music_now == _music_wanted:
		return
	var stream: AudioStream = null
	if _music_wanted != "":
		stream = _file_stream("music_" + _music_wanted)
		if stream == null:
			if not _music_tracks.has(_music_wanted):
				return   # bài này chưa tạo xong, _process sẽ thử lại
			stream = _music_tracks[_music_wanted]
	music_now = _music_wanted
	# Chuyển nhạc mượt: bài cũ nhỏ dần, bài mới to dần
	var old := music_a
	music_a = music_b
	music_b = old
	var t := create_tween().set_parallel(true)
	t.tween_property(music_b, "volume_db", -80.0, 1.2)
	if stream != null:
		music_a.stream = stream
		music_a.volume_db = -40.0
		music_a.play()
		t.tween_property(music_a, "volume_db", -6.0, 1.2)

# ---------- Tạo âm ----------

static func _file_stream(sound_name: String) -> AudioStream:
	for ext in ["ogg", "wav", "mp3"]:
		var path := "res://sounds/%s.%s" % [sound_name, ext]
		if ResourceLoader.exists(path):
			return load(path)
	return null

static func _stream(sound_name: String) -> AudioStream:
	if _cache.has(sound_name):
		return _cache[sound_name]
	var s: AudioStream = _file_stream(sound_name)
	if s == null and DEFS.has(sound_name):
		var mix := PackedFloat32Array()
		for layer: Dictionary in DEFS[sound_name]:
			var buf := _render_layer(layer, RATE)
			if buf.size() > mix.size():
				var old_size := mix.size()
				mix.resize(buf.size())
				for i in range(old_size, mix.size()):
					mix[i] = 0.0
			for i in buf.size():
				mix[i] += buf[i]
		s = _to_wav(mix, RATE, false)
	_cache[sound_name] = s
	return s

static func _osc(wave: String, phase: float) -> float:
	match wave:
		"square":
			return 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		"triangle":
			return 4.0 * absf(fmod(phase, 1.0) - 0.5) - 1.0
		"noise":
			return randf() * 2.0 - 1.0
	return sin(phase * TAU)

# Một lớp âm: các nốt nối tiếp nhau, mỗi nốt trượt tần số và nhỏ dần về cuối
static func _render_layer(layer: Dictionary, rate: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var wave: String = layer["wave"]
	var vol: float = layer["vol"]
	var phase := 0.0
	for note: Array in layer["notes"]:
		var n := int(float(note[2]) * rate)
		var f0: float = note[0]
		var f1: float = note[1]
		var start := out.size()
		out.resize(start + n)
		for i in n:
			var k := float(i) / n
			if f0 <= 0.0 and wave != "noise":
				out[start + i] = 0.0   # nốt câm (khoảng nghỉ)
				continue
			phase += lerpf(f0, f1, k) / rate
			var env := minf(1.0, i / (0.004 * rate)) * pow(1.0 - k, 1.6)
			out[start + i] = _osc(wave, phase) * env * vol
	return out

static func _to_wav(samples: PackedFloat32Array, rate: int, looped: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = bytes
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = samples.size()
	return w

# ---------- Nhạc nền: giai điệu ngũ cung kiểu dân gian ----------

static func _build_all_music() -> void:
	# [tên, nhịp/phút, số phách, âm giai (bán cung so với nốt gốc), nốt gốc Hz, có trống, độ dày nốt, hạt giống]
	var tracks := [
		["menu", 66, 32, [0, 2, 4, 7, 9], 220.0, false, 0.45, 11],
		["battle", 112, 64, [0, 2, 4, 7, 9], 220.0, true, 0.75, 23],
		["boss", 136, 64, [0, 3, 5, 7, 10], 196.0, true, 0.9, 37],
	]
	# Tạo xong bài nào dùng được bài đó ngay (bài menu tạo trước)
	for t: Array in tracks:
		_music_tracks[t[0]] = _build_track(t[1], t[2], t[3], t[4], t[5], t[6], t[7])

static func _build_track(bpm: float, beats: int, scale: Array, root: float, drums: bool, density: float, seed_value: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var beat_len := 60.0 / bpm
	var total := int(beats * beat_len * MUSIC_RATE)
	var buf := PackedFloat32Array()
	buf.resize(total)
	buf.fill(0.0)
	# Giai điệu: mỗi nửa phách có thể có một nốt, đi từng bậc trong âm giai (nghe như sáo / đàn bầu)
	var step := 5
	var phrase: Array = []
	for i in beats * 2:
		if rng.randf() < density or i % 8 == 0:
			step = clampi(step + rng.randi_range(-2, 2), 0, 10)
			phrase.append(step)
		else:
			phrase.append(-1)
	# Lặp lại nửa đầu ở nửa sau để giai điệu dễ nhớ
	for i in range(beats, beats * 2):
		if i % 16 < 12:
			phrase[i] = phrase[i - beats]
	for i in phrase.size():
		if phrase[i] < 0:
			continue
		var s: int = phrase[i]
		var semis: int = scale[s % 5] + 12 * floori(s / 5.0)
		var freq := root * pow(2.0, semis / 12.0) * 2.0
		_add_note(buf, i * beat_len * 0.5, beat_len * 0.9, freq, "sine", 0.16, true)
		_add_note(buf, i * beat_len * 0.5, beat_len * 0.5, freq * 2.0, "triangle", 0.03, false)
	# Bè trầm: nốt gốc / quãng năm mỗi phách
	for b in beats:
		var bass_semi: int = 0 if floori(b / 4.0) % 2 == 0 else scale[3]
		_add_note(buf, b * beat_len, beat_len * 0.95, root * 0.5 * pow(2.0, bass_semi / 12.0), "triangle", 0.14, false)
		if drums:
			_add_drum(buf, b * beat_len, b % 2 == 0)
			if b % 4 == 3:
				_add_drum(buf, (b + 0.5) * beat_len, false)
	return _to_wav(buf, MUSIC_RATE, true)

static func _add_note(buf: PackedFloat32Array, start_s: float, dur: float, freq: float, wave: String, vol: float, vibrato: bool) -> void:
	var start := int(start_s * MUSIC_RATE)
	var n := mini(int(dur * MUSIC_RATE), buf.size() - start)
	var phase := 0.0
	for i in n:
		var t := float(i) / MUSIC_RATE
		var f := freq
		if vibrato:
			f *= 1.0 + sin(t * 30.0) * 0.006 * minf(t * 4.0, 1.0)   # rung nhẹ như đàn bầu
		phase += f / MUSIC_RATE
		var k := float(i) / n
		var env := minf(1.0, t / 0.015) * pow(1.0 - k, 1.2)
		buf[start + i] += _osc(wave, phase) * env * vol

# Trống: phách mạnh là tiếng "bùm" trầm, phách nhẹ là tiếng "tách" nhiễu
static func _add_drum(buf: PackedFloat32Array, start_s: float, strong: bool) -> void:
	var start := int(start_s * MUSIC_RATE)
	var n := mini(int((0.18 if strong else 0.06) * MUSIC_RATE), buf.size() - start)
	var phase := 0.0
	for i in n:
		var k := float(i) / n
		var env := pow(1.0 - k, 2.0)
		if strong:
			phase += lerpf(120.0, 45.0, k) / MUSIC_RATE
			buf[start + i] += sin(phase * TAU) * env * 0.35
		else:
			buf[start + i] += (randf() * 2.0 - 1.0) * env * 0.08
