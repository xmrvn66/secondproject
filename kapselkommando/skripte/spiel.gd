extends Control
## Technik-Test: misst die Bildrate in vier Stufen, danach darf frei gespielt werden.
## Schlachtfeld und Becken sind zwei getrennte Ansichten: hochkant uebereinander, quer nebeneinander.

## Name, Sekunden, Gegner, Kapseln, Trubel, Soldaten, Panzer, Flieger, Tempo, Streuung, Durchschuss, Zaehigkeit
const STUFEN := [
	["Ruhig", 8.0, 50, 20, false, 3, 0, 0, 2, 0, 0, 1.0],
	["Voll", 12.0, 150, 50, false, 8, 1, 1, 6, 1, 2, 3.0],
	["Sehr voll", 15.0, 300, 80, false, 12, 2, 3, 10, 2, 3, 8.0],
	["Wahnsinn", 15.0, 300, 80, true, 12, 2, 3, 14, 3, 4, 16.0],
]
const EINSCHWINGEN := 2.0  # erste Sekunden jeder Stufe zaehlen nicht
const NAMEN := {
	"tempo": "Schnellfeuer", "wucht": "Wumms", "streu": "Streuschuss", "durch": "Durchschuss",
	"mann": "Soldat", "panzer": "Panzer", "flug": "Flugzeug", "eis": "Frost",
	"blitz": "Strom", "bombe": "Luftschlag", "herz": "Zaun flicken", "muenz": "Münzen",
}
const DUNKEL := Color("#1d1838")

var _feld := Feld.new()
var _becken := Becken.new()
var _halter_feld: SubViewportContainer
var _halter_becken: SubViewportContainer
var _leiste := ColorRect.new()
var _kopfzeile := Label.new()
var _hinweis := Label.new()
var _bildrate := Label.new()
var _meldung := Label.new()
var _ergebnis := PanelContainer.new()
var _ergebnis_text := Label.new()

var _stufe := -1
var _t := 0.0
var _letzte := 0
var _zeiten := PackedFloat32Array()
var _gpu := 0.0
var _cpu := 0.0
var _werte: Array[Dictionary] = []
var _kurz := PackedFloat32Array()
var _zieht := false
var _regen := 0.0


func _ready() -> void:
	Ton.start(self)
	_halter_feld = _ansicht(_feld)
	_halter_becken = _ansicht(_becken)
	_leiste.color = DUNKEL
	add_child(_leiste)
	for l: Label in [_kopfzeile, _bildrate, _hinweis, _meldung]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_color_override("font_outline_color", DUNKEL)
		l.add_theme_constant_override("outline_size", 12)
		l.add_theme_font_size_override("font_size", 34)
		add_child(l)
	_meldung.add_theme_font_size_override("font_size", 54)
	_meldung.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hinweis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bildrate.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hinweis.text = "Zieh den Kran und lass los!"
	_baue_ergebnis()
	_feld.beute.connect(_auf_beute)
	_becken.gegriffen.connect(_auf_gegriffen)
	resized.connect(_ordnen)
	_ordnen()
	for v in _fenster():
		RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	_naechste_stufe()


func _ansicht(inhalt: Node3D) -> SubViewportContainer:
	var h := SubViewportContainer.new()
	h.stretch = true
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := SubViewport.new()
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_2X
	v.handle_input_locally = false
	v.add_child(inhalt)
	h.add_child(v)
	add_child(h)
	return h


func _fenster() -> Array[SubViewport]:
	return [_halter_feld.get_child(0), _halter_becken.get_child(0)]


func _ordnen() -> void:
	var g := size
	var rand := 0.0
	if OS.has_feature("mobile"):
		rand = DisplayServer.get_display_safe_area().position.y * g.y / maxf(1.0, DisplayServer.window_get_size().y)
	if g.y > g.x:
		var h := roundf(g.y * 0.53)
		_setze(_halter_feld, Rect2(0, 0, g.x, h))
		_setze(_leiste, Rect2(0, h, g.x, 52))
		_setze(_halter_becken, Rect2(0, h + 52, g.x, g.y - h - 52))
	else:
		var b := roundf(g.x * 0.5)
		_setze(_halter_feld, Rect2(0, 0, b, g.y))
		_setze(_leiste, Rect2(b, 0, 12, g.y))
		_setze(_halter_becken, Rect2(b + 12, 0, g.x - b - 12, g.y))
	_setze(_kopfzeile, Rect2(20, rand + 12, g.x * 0.6, 90))
	_setze(_bildrate, Rect2(g.x * 0.5, rand + 12, g.x * 0.5 - 20, 90))
	_setze(_meldung, Rect2(0, _halter_feld.size.y * 0.72, _halter_feld.size.x, 80))
	_setze(_hinweis, Rect2(_halter_becken.position.x, g.y - 90, _halter_becken.size.x, 60))
	_ergebnis.position = Vector2(30, g.y * 0.14)
	_ergebnis.size = Vector2(g.x - 60, 100)


func _setze(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size


func _baue_ergebnis() -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#fff6e0")
	s.set_corner_radius_all(32)
	s.set_content_margin_all(34)
	_ergebnis.add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 22)
	_ergebnis_text.add_theme_color_override("font_color", DUNKEL)
	_ergebnis_text.add_theme_font_size_override("font_size", 29)
	_ergebnis_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_ergebnis_text)
	v.add_child(_knopf("Weiterspielen", _frei_spielen))
	v.add_child(_knopf("Nochmal messen", _von_vorn))
	_ergebnis.add_child(v)
	_ergebnis.visible = false
	add_child(_ergebnis)


func _knopf(text: String, was: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 96
	b.add_theme_font_size_override("font_size", 40)
	for z: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(z, DUNKEL)
	for z: String in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("#ffc21f")
		s.set_corner_radius_all(24)
		s.border_color = Color("#c98a00")
		s.border_width_bottom = 0 if z == "pressed" else 8
		b.add_theme_stylebox_override(z, s)
	b.pressed.connect(was)
	return b


func _von_vorn() -> void:
	_ergebnis.visible = false
	_werte.clear()
	_stufe = -1
	_feld.leeren()
	for k in _becken.kapseln:
		k.queue_free()
	_becken.kapseln.clear()
	_naechste_stufe()


func _frei_spielen() -> void:
	_ergebnis.visible = false
	_becken.selbst = false
	_kopfzeile.text = "Freies Spiel"
	_hinweis.text = "Drei gleiche Farben zählen doppelt"


func _naechste_stufe() -> void:
	_stufe += 1
	_t = 0.0
	_zeiten.clear()
	_gpu = 0.0
	_cpu = 0.0
	if _stufe >= STUFEN.size():
		_fertig()
		return
	var s: Array = STUFEN[_stufe]
	_becken.selbst = true
	_feld.ziel = s[2]
	_feld.zaeh = s[11]
	_feld.alles_an(s[4])
	_feld.ausruesten(s[5], s[6], s[7], s[8], s[9], s[10])
	_kopfzeile.text = "Messung %d von %d" % [_stufe + 1, STUFEN.size()]
	_zeige("%d Gegner" % s[2] if not s[4] else "Alles auf einmal!")


func _process(dt: float) -> void:
	var jetzt := Time.get_ticks_usec()
	var bild := (jetzt - _letzte) / 1000.0
	_letzte = jetzt
	_kurz.append(bild)
	if _kurz.size() >= 30:
		var summe := 0.0
		for b in _kurz:
			summe += b
		_bildrate.text = "%d Bilder/s\n%d Gegner" % [roundi(1000.0 * _kurz.size() / summe), _feld.anzahl]
		_kurz.clear()
	_meldung.modulate.a = maxf(0.0, _meldung.modulate.a - dt * 0.9)
	_regen -= dt
	if _regen < 0.0:
		_regen = 0.08
		var soll: int = STUFEN[mini(_stufe, STUFEN.size() - 1)][3]
		if _becken.kapseln.size() < soll:
			_becken.neu()
	if _stufe >= STUFEN.size():
		return
	_t += dt
	if _t > EINSCHWINGEN:
		_zeiten.append(bild)
		for v in _fenster():
			_gpu += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())
			_cpu += RenderingServer.viewport_get_measured_render_time_cpu(v.get_viewport_rid())
	if _t >= STUFEN[_stufe][1]:
		_auswerten()
		_naechste_stufe()


func _auswerten() -> void:
	var n := _zeiten.size()
	if n == 0:
		_werte.append({"mittel": 0.0, "langsam": 0.0, "gpu": 0.0, "cpu": 0.0})
		return
	var summe := 0.0
	for z in _zeiten:
		summe += z
	var sortiert := _zeiten.duplicate()
	sortiert.sort()
	_werte.append({
		"mittel": 1000.0 * n / summe,
		"langsam": 1000.0 / maxf(0.001, sortiert[int((n - 1) * 0.99)]),
		"gpu": _gpu / n,
		"cpu": _cpu / n,
	})


func _fertig() -> void:
	_stufe = STUFEN.size()
	_kopfzeile.text = "Messung fertig"
	var z := PackedStringArray(["Ergebnis", ""])
	for i in _werte.size():
		var w := _werte[i]
		z.append("%s, %d Gegner: %d Bilder/s (min. %d)" % [STUFEN[i][0], STUFEN[i][2], roundi(w.mittel), roundi(w.langsam)])
	var letzte := _werte[-1]
	z.append("")
	z.append("Grafikchip %.1f ms, Zeichnen %.1f ms" % [letzte.gpu, letzte.cpu])
	z.append("%s, %d x %d, %d Hz" % [OS.get_model_name(), DisplayServer.window_get_size().x, DisplayServer.window_get_size().y, maxi(0, roundi(DisplayServer.screen_get_refresh_rate()))])
	z.append(RenderingServer.get_video_adapter_name() + ", " + RenderingServer.get_current_rendering_method())
	z.append("")
	z.append("Bitte ein Bildschirmfoto davon schicken.")
	_ergebnis_text.text = "\n".join(z)
	_ergebnis.visible = true
	print(_ergebnis_text.text)


func _auf_beute(_ort: Vector3) -> void:
	# Im freien Spiel fuellen besiegte Gegner das Becken, in der Messung haelt der Regen die Menge.
	if _becken.kapseln.size() < STUFEN[mini(_stufe, STUFEN.size() - 1)][3]:
		_becken.neu()


func _auf_gegriffen(art: String, menge: int, dreifach: bool) -> void:
	# Waehrend der Messung bleiben Truppe und Waffen fest, damit die Werte vergleichbar sind.
	if _stufe >= STUFEN.size() or art in ["bombe", "eis", "flug"]:
		_feld.wirke(art, menge)
	_zeige(("DREIFACH! " if dreifach else "") + NAMEN[art])


func _zeige(text: String) -> void:
	_meldung.text = text
	_meldung.modulate.a = 1.3


func _input(e: InputEvent) -> void:
	if _ergebnis.visible:
		_zieht = false
		return
	var maus := e as InputEventMouse
	if maus == null:
		return
	var ort := maus.position - _halter_becken.position
	var knopf := e as InputEventMouseButton
	if knopf and knopf.button_index == MOUSE_BUTTON_LEFT:
		if knopf.pressed and Rect2(Vector2.ZERO, _halter_becken.size).has_point(ort):
			_zieht = true
			_becken.zeigen(_umrechnen(ort))
			_hinweis.text = ""
		elif not knopf.pressed and _zieht:
			_zieht = false
			_becken.loslassen()
	elif _zieht:
		_becken.zeigen(_umrechnen(ort))


func _umrechnen(ort: Vector2) -> Vector2:
	return ort * Vector2(_fenster()[1].size) / _halter_becken.size
