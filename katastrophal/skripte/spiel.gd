extends Node3D
## Technik-Test: fünf Stufen, jede wird gemessen. Danach frei spielen.

const VORLAUF := 2.5
const DAUER := 10.0
## g: Größe des Sturms, stadt: Art der Umgebung
const STUFEN := [
	{name = "Kuhdorf", g = 0, stadt = 0, echt = 60, einfach = 70, watte = 400, flammen = 0},
	{name = "Kleinstadt", g = 1, stadt = 1, echt = 120, einfach = 500, watte = 600, flammen = 0},
	{name = "Großstadt", g = 2, stadt = 2, echt = 250, einfach = 1500, watte = 1000, flammen = 0},
	{name = "Feuersturm", g = 3, stadt = 2, echt = 250, einfach = 1500, watte = 1000, flammen = 200},
	{name = "Überlast", g = 3, stadt = 2, echt = 500, einfach = 3000, watte = 2000, flammen = 400},
]
const HIMMEL := [
	[Color("7cc4e8"), Color("ddf0e4"), Color("ffe9c4"), 1.25, 0.0],
	[Color("5b86ae"), Color("f3d9ae"), Color("ffe0b0"), 1.2, 0.0],
	[Color("3a3f63"), Color("d98d5f"), Color("ffc890"), 1.05, 0.6],
	[Color("1c1b3a"), Color("e8743b"), Color("ffb070"), 0.95, 1.0],
	[Color("1c1b3a"), Color("e8743b"), Color("ffb070"), 0.95, 1.0],
]

var sturm := Sturm.new()
var stadt := Stadt.new()
var truemmer := Truemmer.new()
var ton := Ton.new()
var stufe := 0
var uhr := 0.0
var misst := true
var ergebnis: Array[Dictionary] = []

var _kam := Camera3D.new()
var _sonne := DirectionalLight3D.new()
var _glut := OmniLight3D.new()
var _blitzlicht := OmniLight3D.new()
var _umwelt := Environment.new()
var _himmel: ShaderMaterial
var _blitz: MeshInstance3D
var _blitzuhr := 0.0
var _beben := 0.0
var _halt := 0.0
var _kamweit := 1.0
var _bilder := PackedFloat32Array()
var _skript := 0.0
var _physik := 0.0
var _grafik := 0.0
var _proben := 0
var _letztes := 0
var _finger := false
var _anfang := Vector2.ZERO
var _lenk := Vector2.ZERO
var _selbst := 0.0
var _wurfuhr := 0.0
var _oben := Label.new()
var _unten := Label.new()
var _wort := Label.new()
var _weiss := ColorRect.new()
var _tafel := PanelContainer.new()
var _wahl := HBoxContainer.new()
var _fps := 0.0


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	# Auf sehr scharfen Bildschirmen reicht eine 3D-Breite von 1080 Punkten
	get_viewport().scaling_3d_scale = clampf(1080.0 / get_window().size.x, 0.5, 1.0)
	DisplayServer.screen_set_keep_on(true)
	_welt()
	stadt.sturm = sturm
	stadt.truemmer = truemmer
	truemmer.sturm = sturm
	truemmer.stadt = stadt
	for n: Node in [sturm, stadt, truemmer, ton, _kam]:
		add_child(n)
	stadt.gekracht.connect(_krach)
	_oberflaeche()
	_starte(0)


func _welt() -> void:
	_umwelt.background_mode = Environment.BG_COLOR
	_umwelt.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_umwelt.fog_enabled = true
	_umwelt.fog_mode = Environment.FOG_MODE_DEPTH
	_umwelt.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = _umwelt
	add_child(we)
	_sonne.rotation = Vector3(-0.95, -0.6, 0)
	_sonne.shadow_enabled = true
	_sonne.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sonne.shadow_opacity = 0.75
	add_child(_sonne)
	for l: OmniLight3D in [_glut, _blitzlicht]:
		l.light_energy = 0.0
		l.omni_range = 60.0
		add_child(l)
	_glut.light_color = Color("ff8a2b")
	_blitzlicht.light_color = Color("bfe4ff")
	var kugel := SphereMesh.new()
	kugel.radius = 1.0
	kugel.height = 2.0
	_himmel = ShaderMaterial.new()
	_himmel.shader = load("res://shader/himmel.gdshader")
	var h := MeshInstance3D.new()
	h.mesh = kugel
	h.material_override = _himmel
	h.scale = Vector3.ONE * 420.0
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kam.add_child(h)
	h.set_as_top_level(true)
	h.name = "Himmel"
	_kam.fov = 50.0
	_kam.near = 0.5
	_kam.far = 900.0
	_blitz = MeshInstance3D.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("f4fbff")
	m.disable_fog = true
	_blitz.material_override = m
	_blitz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_blitz)


func _oberflaeche() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	_weiss.color = Color(1, 1, 1, 0)
	_weiss.set_anchors_preset(Control.PRESET_FULL_RECT)
	_weiss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_weiss)
	for l: Label in [_oben, _unten, _wort]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color("1b2233"))
		l.add_theme_constant_override("outline_size", 14)
		cl.add_child(l)
	_oben.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_oben.offset_top = 70
	_oben.add_theme_font_size_override("font_size", 38)
	_unten.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_unten.offset_top = -150
	_unten.add_theme_font_size_override("font_size", 30)
	_wort.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_wort.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_wort.offset_top = -480
	_wort.offset_bottom = -330
	_wort.add_theme_font_size_override("font_size", 96)
	_wort.add_theme_constant_override("outline_size", 28)
	_wort.add_theme_color_override("font_color", Color("ffc21f"))
	_wort.modulate.a = 0.0
	_wort.resized.connect(func() -> void: _wort.pivot_offset = _wort.size / 2)
	_wahl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_wahl.offset_top = -130
	_wahl.offset_bottom = -40
	_wahl.offset_left = 24
	_wahl.offset_right = -24
	_wahl.add_theme_constant_override("separation", 12)
	_wahl.visible = false
	cl.add_child(_wahl)
	for i in 4:
		var b := _knopf(["Dorf", "Stadt", "Groß", "Feuer"][i], 30, func() -> void: _starte(i))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_wahl.add_child(b)
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color("fff8ea")
	stil.set_corner_radius_all(36)
	stil.set_content_margin_all(32)
	_tafel.add_theme_stylebox_override("panel", stil)
	_tafel.set_anchors_preset(Control.PRESET_CENTER)
	_tafel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tafel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_tafel.visible = false
	cl.add_child(_tafel)


func _knopf(text: String, gr: int, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", gr)
	for z: String in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("ffc21f") if z != "pressed" else Color("e0a500")
		s.border_color = Color("c98a00")
		s.border_width_bottom = 8 if z != "pressed" else 2
		s.set_corner_radius_all(22)
		s.set_content_margin_all(18)
		b.add_theme_stylebox_override(z, s)
	for z: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(z, Color("1b2233"))
	b.pressed.connect(f)
	return b


func _starte(n: int) -> void:
	stufe = n
	uhr = 0.0
	var s: Dictionary = STUFEN[n]
	var hi: Array = HIMMEL[n]
	sturm.stufe(s.g, true)
	sturm.menge(s.watte, s.flammen)
	sturm.grimm = [0.0, 0.5, 0.8, 1.0, 1.0][n]
	if n >= 3:
		sturm.stimmung(Color("8c6f86"), Color("f3d2b4"), 1.0)
	elif n == 2:
		sturm.stimmung(Color("a99aa0"), Color("f7e6d2"), 0.0)
	else:
		sturm.stimmung(Color("cfc3b4"), Color("fff8ea"), 0.0)
	stadt.neu(s.stadt, hi[4])
	truemmer.grenzen(s.echt, s.einfach)
	_himmel.set_shader_parameter("oben", hi[0])
	_himmel.set_shader_parameter("unten", hi[1])
	_umwelt.background_color = hi[1]
	_umwelt.fog_light_color = hi[1]
	_umwelt.ambient_light_color = Color("c9dcff") if n < 2 else Color("c4b4cf")
	_umwelt.ambient_light_energy = 0.55 if n < 2 else 0.7
	_sonne.light_color = hi[2]
	_sonne.light_energy = hi[3]
	_kamweit = sturm.h
	_sonne.directional_shadow_max_distance = 60.0 + sturm.h * 3.2
	_umwelt.fog_depth_begin = 30.0 + sturm.h * 1.6
	_umwelt.fog_depth_end = 80.0 + sturm.h * 3.4
	_glut.omni_range = sturm.h * 1.3
	_messung_leer()
	ton.wind([0.15, 0.4, 0.8, 1.0, 1.0][n])
	_weiss.color.a = 0.8
	_rufe(["Muuuh!", "Los geht's!", "GRÖSSER!", "FEUERSTURM!", "ÜBERLAST!"][n])


func _messung_leer() -> void:
	_bilder.clear()
	_skript = 0.0
	_physik = 0.0
	_grafik = 0.0
	_proben = 0


func _rufe(t: String) -> void:
	_wort.text = t
	_wort.modulate.a = 1.0
	_wort.scale = Vector2.ONE * 0.4
	_wort.rotation = -0.06
	var tw := create_tween()
	tw.tween_property(_wort, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.8)
	tw.tween_property(_wort, "modulate:a", 0.0, 0.3)


func _krach(ort: Vector3, wucht: float) -> void:
	var nah := clampf(1.2 - ort.distance_to(sturm.position) / (sturm.h * 2.5), 0.0, 1.0)
	_beben = minf(1.5, _beben + wucht * nah)
	if wucht > 1.0:
		_halt = 0.05
		ton.spiel("wumms", 0.0)
		Input.vibrate_handheld(60)
	elif wucht > 0.4:
		ton.spiel("krach", -3.0)
		Input.vibrate_handheld(20)
	else:
		ton.spiel("klack", -6.0, 1.3 - wucht)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.index == 0 or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_finger = true
			_anfang = e.position
			_lenk = Vector2.ZERO
		elif _finger:
			_finger = false
			_selbst = 2.5
			if _lenk.length() > 0.2:
				_wirf(_lenk.normalized())
	elif e is InputEventScreenDrag and e.index == 0 or e is InputEventMouseMotion and _finger:
		var d: Vector2 = e.position - _anfang
		if d.length() > 90.0:
			_anfang = e.position - d.normalized() * 90.0
		_lenk = d.limit_length(90.0) / 90.0


func _wirf(r: Vector2) -> void:
	var n := truemmer.schleudern(r) + stadt.schleudern(r)
	if n > 3:
		ton.spiel("wusch", 2.0)
		_beben = minf(1.5, _beben + 0.3)
		Input.vibrate_handheld(30)


func _process(dt: float) -> void:
	var jetzt := Time.get_ticks_usec()
	var echt := (jetzt - _letztes) / 1000.0
	_letztes = jetzt
	uhr += echt / 1000.0 if echt < 200.0 else dt
	_fps = lerpf(_fps, 1000.0 / maxf(echt, 1.0), 0.05)
	if misst and uhr > VORLAUF:
		_bilder.append(echt)
	# Bei großen Treffern steht die Welt kurz still
	_halt -= echt / 1000.0
	Engine.time_scale = 0.08 if _halt > 0.0 else 1.0
	dt = minf(dt, 0.05)

	var wunsch := _lenk if _finger else Vector2.ZERO
	_selbst -= dt
	if misst and not _finger and _selbst <= 0.0:
		wunsch = Vector2(sin(uhr * 0.55) * 0.9, -0.75 + cos(uhr * 0.8) * 0.4)
		_wurfuhr += dt
		if _wurfuhr > 4.0:
			_wurfuhr = 0.0
			_wirf(Vector2(randf_range(-0.8, 0.8), -1).normalized())
	sturm.lauf(dt, wunsch)
	stadt.lauf(dt)
	var s: Dictionary = STUFEN[stufe]
	var fehlt := int(s.einfach * (0.92 if misst else 0.45)) - truemmer.einfach
	if fehlt > 0:
		truemmer.auffuellen(mini(fehlt, ceili(s.einfach * dt * (3.0 if uhr < 1.0 else 1.0))), uhr < 1.0)
	truemmer.bild(dt)
	_wetter(dt)
	_kamera(dt)
	_weiss.color.a = maxf(0.0, _weiss.color.a - dt * 2.5)
	var skript := (Time.get_ticks_usec() - jetzt) / 1000.0

	if misst and uhr > VORLAUF:
		_skript += skript
		_physik += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		_grafik += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		_proben += 1
	if misst:
		_oben.text = "Stufe %d von %d: %s\n%d Bilder/s" % [stufe + 1, STUFEN.size(), s.name, roundi(_fps)]
		_unten.text = "Lenke ruhig selbst: ziehen und loslassen"
		if uhr > VORLAUF + DAUER:
			_auswerten()
	elif not _tafel.visible:
		_oben.text = "%d Bilder/s, %d Häuser zerlegt" % [roundi(_fps), stadt.zerlegt]


func _wetter(dt: float) -> void:
	var feuer: bool = STUFEN[stufe].flammen > 0
	_glut.position = sturm.position + Vector3(0, sturm.h * 0.15, sturm.fuss * 2.0)
	_glut.light_energy = 5.0 + sin(uhr * 23.0) * 1.2 + sin(uhr * 37.0) if feuer else 0.0
	_blitzlicht.light_energy = maxf(0.0, _blitzlicht.light_energy - dt * 60.0)
	_blitz.visible = _blitzlicht.light_energy > 3.0
	_blitzuhr -= dt
	if stufe >= 2 and _blitzuhr <= 0.0:
		_blitzuhr = randf_range(0.7, 2.0)
		var a := randf_range(-2.6, -0.5) if randf() < 0.7 else randf() * TAU
		var o := sturm.position + Vector3(cos(a), 0, sin(a)) * sturm.sog * randf_range(0.9, 1.7)
		_male_blitz(sturm.position + Vector3(cos(a) * sturm.krone, sturm.h * 0.95, sin(a) * sturm.krone), o)
		_blitzlicht.position = o + Vector3(0, 8, 0)
		_blitzlicht.light_energy = 14.0
		_weiss.color.a = maxf(_weiss.color.a, 0.12)
		ton.spiel("donner", -2.0)
		stadt.treffer(o + Vector3(0, 1, 0), 9.0)


func _male_blitz(von: Vector3, nach: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := von
	var dick := sturm.h * 0.007
	for i in range(1, 12):
		var q := von.lerp(nach, i / 11.0)
		if i < 11:
			q += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * sturm.h * 0.05
		for x: Vector3 in [Vector3.RIGHT * dick, Vector3.BACK * dick]:
			for v: Vector3 in [p - x, p + x, q + x, p - x, q + x, q - x, p - x, q + x, p + x, p - x, q - x, q + x]:
				st.add_vertex(v)
		p = q
	_blitz.mesh = st.commit()


func _kamera(dt: float) -> void:
	_kamweit = lerpf(_kamweit, sturm.h, minf(1.0, dt * 1.5))
	var h := _kamweit
	var schief := Vector3(sturm.neigung.x * 0.35, 0, 0)
	var ziel := sturm.position + Vector3(0, h * 0.44, -h * 0.1) + schief
	_kam.position = sturm.position + Vector3(h * 0.04, h * 0.8 + 3.0, h * 1.62 + 6.0) + schief
	_kam.look_at(ziel)
	stadt.sichtfrei((_kam.position - sturm.position).length())
	_beben = maxf(0.0, _beben - dt * 2.2)
	var b := _beben * _beben * 0.035
	_kam.rotation += Vector3(sin(uhr * 71.0), sin(uhr * 83.0), sin(uhr * 59.0) * 0.6) * b
	(_kam.get_node("Himmel") as Node3D).global_position = Vector3(_kam.position.x, -20, _kam.position.z)


func _auswerten() -> void:
	var sortiert := _bilder.duplicate()
	sortiert.sort()
	var summe := 0.0
	for b in _bilder:
		summe += b
	var n := maxi(1, sortiert.size())
	ergebnis.append({
		name = STUFEN[stufe].name, fps = 1000.0 * n / maxf(summe, 0.1),
		tief = 1000.0 / maxf(sortiert[int(n * 0.99) - 1] if n > 1 else 1.0, 0.1),
		skript = _skript / maxi(1, _proben), physik = _physik / maxi(1, _proben), grafik = _grafik / maxi(1, _proben)})
	print("MESSUNG ", ergebnis[-1])
	if stufe + 1 < STUFEN.size():
		_starte(stufe + 1)
	else:
		misst = false
		_starte(3)
		_wort.modulate.a = 0.0
		_zeige_ergebnis()


func _geraet() -> String:
	var g := get_window().size
	return "%s, %s\n%d × %d, %d Hz\n3D-Schärfe %d %%, Version %s" % [OS.get_model_name(), RenderingServer.get_video_adapter_name(),
		g.x, g.y, maxi(0, roundi(DisplayServer.screen_get_refresh_rate())), roundi(get_viewport().scaling_3d_scale * 100), ProjectSettings.get_setting("application/config/version")]


func _zeige_ergebnis() -> void:
	for k in _tafel.get_children():
		k.queue_free()
	_oben.text = ""
	_unten.text = ""
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	_tafel.add_child(v)
	_zeile(v, "Ergebnis", 56)
	var gitter := GridContainer.new()
	gitter.columns = 6
	gitter.add_theme_constant_override("h_separation", 20)
	gitter.add_theme_constant_override("v_separation", 12)
	v.add_child(gitter)
	for k: String in ["Stufe", "Bilder/s", "Tief", "Skript", "Physik", "Grafik"]:
		_zeile(gitter, k, 23, Color("5a6078"))
	var kopie := "Katastrophal Technik-Test\n" + _geraet() + "\n"
	for e in ergebnis:
		var farbe := Color("2c8f3a") if e.fps >= 55 else (Color("c77700") if e.fps >= 30 else Color("d62839"))
		_zeile(gitter, e.name, 27)
		_zeile(gitter, str(roundi(e.fps)), 34, farbe)
		_zeile(gitter, str(roundi(e.tief)), 27)
		for k: String in ["skript", "physik", "grafik"]:
			_zeile(gitter, "%.1f" % e[k], 27)
		kopie += "%s: %d Bilder/s, tief %d, Skript %.1f, Physik %.1f, Grafik %.1f ms\n" % [e.name, roundi(e.fps), roundi(e.tief), e.skript, e.physik, e.grafik]
	_zeile(v, "Skript, Physik (Spitze) und Grafik in Millisekunden pro Bild.\nÜberlast ist doppelt so viel wie geplant.", 21, Color("5a6078"))
	_zeile(v, _geraet(), 21, Color("5a6078"))
	var kn := _knopf("Ergebnis kopieren", 34, func() -> void: pass)
	kn.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(kopie)
		kn.text = "Kopiert!")
	v.add_child(kn)
	v.add_child(_knopf("Frei spielen", 34, func() -> void:
		_tafel.visible = false
		_wahl.visible = true
		stadt.zerlegt = 0
		_starte(3)))
	v.add_child(_knopf("Nochmal messen", 34, func() -> void:
		_tafel.visible = false
		_wahl.visible = false
		ergebnis.clear()
		misst = true
		_starte(0)))
	_tafel.visible = true


func _zeile(eltern: Node, t: String, gr: int, c := Color("1b2233")) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", gr)
	l.add_theme_color_override("font_color", c)
	eltern.add_child(l)
