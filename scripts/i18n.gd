class_name I18n
extends Translation
# Đa ngôn ngữ: chữ gốc trong code là tiếng Việt, bản dịch nằm ở assets/lang/<mã>.json dạng {"tiếng Việt": "bản dịch"}.
# Label/Button tự dịch chữ khi hiện (auto translate của Godot), lớp này tra:
#  1) đúng nguyên câu, 2) câu có số/tên chèn vào (khớp mẫu "%d", "%s"...), 3) tách theo "  •  " hay xuống dòng rồi dịch từng đoạn.
# Thêm ngôn ngữ mới: tạo assets/lang/<mã>.json và thêm vào LANGS.

const LANGS := [["vi", "Tiếng Việt"], ["en", "English"], ["zh", "简体中文"], ["ja", "日本語"], ["ko", "한국어"], ["es", "Español"], ["ru", "Русский"]]

static var _inst: I18n
var table := {}
var prefixes: Array = []   # khóa kết thúc bằng ": " hoặc dấu cách, ghép trước chữ khác
var templates: Array = []
var words: Array = []   # [RegEx, bản dịch mẫu, danh sách kiểu]
var cache := {}
var _lead := RegEx.create_from_string("^([›‹✦●·★✓✔◆◇?\\s\\-]+)(.+?)([\\s✦!]*)$")
var _spec := RegEx.create_from_string("%[-+0-9.]*[dsf%]")

static func apply_saved() -> void:
	set_lang(String(SaveData.get_setting("lang", "en")))

static func set_lang(code: String) -> void:
	if _inst != null:
		TranslationServer.remove_translation(_inst)
		_inst = null
	if code != "vi":
		var path := "res://assets/lang/%s.json" % code
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var data: Variant = JSON.parse_string(f.get_as_text())
			if data is Dictionary:
				_inst = I18n.new()
				_inst.locale = code
				_inst._load(data)
				TranslationServer.add_translation(_inst)
	TranslationServer.set_locale(code)

# Dịch thẳng một chuỗi (dùng ở chỗ không phải Label, vd. hàm static)
static func t(s: String) -> String:
	return _inst._translate(s) if _inst != null else s

func _load(data: Dictionary) -> void:
	table = data
	for k: String in data:
		if k.ends_with(": ") or k.ends_with(" "):
			prefixes.append(k)
	prefixes.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	for k: String in data:
		if not k.contains("%") and k.length() <= 30 and not k.ends_with(" "):
			words.append(k)
	words.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var spec := RegEx.create_from_string("%[-+0-9.]*[dsf%]")
	for k: String in data:
		if not k.contains("%"):
			continue
		var parts := spec.search_all(k)
		if parts.is_empty():
			continue
		var pat := "^"
		var last := 0
		var kinds: Array = []
		for m in parts:
			pat += _esc(k.substr(last, m.get_start() - last))
			var s := m.get_string()
			if s == "%%":
				pat += "%"
			else:
				pat += "(.+?)" if s.ends_with("s") else "([-+]?[0-9][0-9.,]*)"   # số chỉ khớp số
				kinds.append(s)
			last = m.get_end()
		pat += _esc(k.substr(last)) + "$"
		var re := RegEx.create_from_string(pat)
		if re.is_valid():
			templates.append([re, String(data[k]), kinds])
	templates.sort_custom(func(a: Array, b: Array) -> bool: return a[1].length() > b[1].length())

func _esc(s: String) -> String:
	var out := ""
	for ch in s:
		out += ("\\" + ch) if "\\^$.|?*+()[]{}".contains(ch) else ch
	return out

func _get_message(src_message: StringName, _context: StringName) -> StringName:
	var s := String(src_message)
	if s.is_empty():
		return src_message
	return StringName(_translate(s))

func _translate(s: String) -> String:
	if s.to_utf8_buffer().size() == s.length():
		return s   # toàn chữ ASCII (số, giờ...): không có gì để dịch
	if cache.has(s):
		return cache[s]
	var r := _one(s)
	if r == s:
		for sep: String in ["\n", "  •  ", "   •   ", " • ", "  ›   ", "   "]:
			if s.contains(sep):
				var bits := s.split(sep)
				var hit_any := false
				for i in bits.size():
					var b := _one(bits[i])
					if b != bits[i]:
						bits[i] = b
						hit_any = true
				if hit_any:
					r = sep.join(bits)
					break
	if cache.size() > 5000:
		cache.clear()
	cache[s] = r
	return r

func _one(s: String) -> String:
	if table.has(s):
		return table[s]
	var lead := s.length() - s.strip_edges(true, false).length()   # giữ khoảng trắng hai đầu
	var core := s.strip_edges()
	if core != s and table.has(core):
		return s.substr(0, lead) + String(table[core]) + s.substr(lead + core.length())
	for tp: Array in templates:
		var m: RegExMatch = (tp[0] as RegEx).search(s)
		if m == null:
			continue
		var out: String = tp[1]
		var res := ""
		var gi := 1
		var last := 0
		for mm in _spec.search_all(out):
			res += out.substr(last, mm.get_start() - last)
			if mm.get_string() == "%%":
				res += "%"
			else:
				var v := m.get_string(gi) if gi <= m.get_group_count() else ""
				gi += 1
				res += String(table.get(v, v))   # tên chèn vào (vũ khí, bản đồ) cũng dịch luôn
			last = mm.get_end()
		res += out.substr(last)
		return res
	var lm := _lead.search(s)   # ký hiệu đầu câu ("›  Chơi", "✦ ...")
	if lm != null:
		var mid := _one(lm.get_string(2))
		if mid != lm.get_string(2):
			return lm.get_string(1) + mid + lm.get_string(3)
	for p: String in prefixes:
		if s.begins_with(p) and s.length() > p.length():
			return String(table[p]) + _translate(s.substr(p.length()))
	for w: String in words:   # cụm từ đứng đầu + số ("Tốc chạy +10%", "Có sẵn Tù và")
		if s.begins_with(w + " ") and s.length() > w.length() + 1:
			return String(table[w]) + " " + _translate(s.substr(w.length() + 1))
	return s
