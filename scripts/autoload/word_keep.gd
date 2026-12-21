extends Node

const WJ := "⁠"

var _labels: Array[Label] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is Label:
			_labels.append(n))


func _process(_delta: float) -> void:
	var keep: Array[Label] = []
	for l in _labels:
		if not is_instance_valid(l):
			continue
		keep.append(l)
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF or not l.is_inside_tree():
			continue
		var t := l.text
		if t == String(l.get_meta(&"wk", "")):
			continue
		var fixed := join(t)
		l.set_meta(&"wk", fixed)
		if fixed != t:
			l.text = fixed
	_labels = keep


static func join(text: String) -> String:
	if text.contains(WJ):
		return text
	var out := ""
	var n := text.length()
	for i in n:
		var c := text[i]
		out += c
		if i + 1 < n:
			var d := text[i + 1]
			if _glue(c) and _glue(d) and (_hangul(c) or _hangul(d)):
				out += WJ
	return out


static func plain(text: String) -> String:
	return text.replace(WJ, "")


static func _hangul(c: String) -> bool:
	var u := c.unicode_at(0)
	return u >= 0xAC00 and u <= 0xD7A3


static func _glue(c: String) -> bool:
	return c != " " and c != "\n" and c != "\t" and c != "·" and c != "/"
