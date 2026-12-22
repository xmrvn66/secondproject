class_name Feld
extends Node3D
## Schlachtfeld. Gegner und Schuesse sind reine Zahlenlisten ohne Physik-Knoten,
## Treffer laufen ueber ein Raster, gezeichnet wird je Sorte in einem Aufruf.

signal beute(ort: Vector3)

const MAX_GEGNER := 400
const MAX_SCHUSS := 450
const MAX_KNALL := 60
const MAX_TRUEMMER := 480
const BREIT := 12  # Rasterfelder in x, je 1 m
const TIEF := 25  # Rasterfelder in z, je 1 m
const START_Z := -20.0
const ENTE := ["#ffb30a", "#ffc21f", "#f7a600"]
const ROBO := ["#7f8fb8", "#9a7fc0"]

var ziel := 0  # so viele Gegner sollen gleichzeitig leben
var zaeh := 1.0  # Lebensfaktor neuer Gegner
var trubel := false  # Dauerexplosionen, Laser und Katze
var soldaten := 1
var stufe := {"tempo": 0, "wucht": 0, "streu": 0, "durch": 0, "blitz": 0}
var frost := 0.0
var besiegt := 0
var anzahl := 0

var _x := PackedFloat32Array()
var _z := PackedFloat32Array()
var _leben := PackedFloat32Array()
var _tempo := PackedFloat32Array()
var _treffer := PackedFloat32Array()
var _robo := PackedByteArray()
var _farbe := PackedColorArray()
var _kopf := PackedInt32Array()
var _folge := PackedInt32Array()

var _schuesse := 0
var _sx := PackedFloat32Array()
var _sz := PackedFloat32Array()
var _svx := PackedFloat32Array()
var _svz := PackedFloat32Array()
var _sdurch := PackedInt32Array()
var _szuletzt := PackedInt32Array()

var _knalle: Array[Vector4] = []  # x, z, Radius, Alter
var _truemmer_nr := 0
var _zeit := 0.0
var _bild := 0
var _nachschub := 0.0

var _mm_ente: MultiMesh
var _mm_robo: MultiMesh
var _mm_schuss: MultiMesh
var _mm_knall: MultiMesh
var _mm_truemmer: MultiMesh
var _mm_soldat: MultiMesh
var _mat_truemmer: ShaderMaterial
var _puffer_ente := PackedFloat32Array()
var _puffer_robo := PackedFloat32Array()
var _puffer_schuss := PackedFloat32Array()

var _pause := PackedFloat32Array()
var _panzer: Array[Node3D] = []
var _flieger: Array[Node3D] = []
var _heli: Node3D
var _rotor: Node3D
var _katze: Node3D
var _katze_treffer := 0.0
var _saegen: Array[Node3D] = []
var _laser: Node3D
var _orbital: Node3D
var _panzer_da := 0
var _flieger_da := 0
var _uhr_panzer := 0.0
var _uhr_flug := 0.0
var _kamera: Camera3D
var _wackeln := 0.0


func _ready() -> void:
	_x.resize(MAX_GEGNER)
	_z.resize(MAX_GEGNER)
	_leben.resize(MAX_GEGNER)
	_tempo.resize(MAX_GEGNER)
	_treffer.resize(MAX_GEGNER)
	_robo.resize(MAX_GEGNER)
	_farbe.resize(MAX_GEGNER)
	_folge.resize(MAX_GEGNER)
	_kopf.resize(BREIT * TIEF)
	_sx.resize(MAX_SCHUSS)
	_sz.resize(MAX_SCHUSS)
	_svx.resize(MAX_SCHUSS)
	_svz.resize(MAX_SCHUSS)
	_sdurch.resize(MAX_SCHUSS)
	_szuletzt.resize(MAX_SCHUSS)
	_puffer_ente.resize(MAX_GEGNER * 16)
	_puffer_robo.resize(MAX_GEGNER * 16)
	_puffer_schuss.resize(MAX_SCHUSS * 12)
	_pause.resize(12)
	_buehne()
	_vielfache()
	_fahrzeuge()


func _buehne() -> void:
	var u := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#232a5c")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#aab4ff")
	e.ambient_light_energy = 0.75
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("#232a5c")
	e.fog_depth_begin = 24.0
	e.fog_depth_end = 46.0
	u.environment = e
	add_child(u)
	var l := DirectionalLight3D.new()
	l.light_color = Color("#ffd9a0")
	l.light_energy = 1.25
	l.rotation_degrees = Vector3(-58, 38, 0)
	add_child(l)
	_kamera = Camera3D.new()
	_kamera.keep_aspect = Camera3D.KEEP_WIDTH
	_kamera.fov = 42.0
	add_child(_kamera)
	_kamera.position = Vector3(0, 15.6, 8.4)
	_kamera.look_at(Vector3(0, 0, -6.4))
	var t := []
	for i in 9:
		t.append(["box", "#3a4a92" if i % 2 else "#4354a2", Vector3((i - 4) * 2.24, -0.2, -12), Vector3(2.2, 0.4, 44)])
	var bunt := ["#c23a34", "#e09a1c", "#2787c4", "#43a04c", "#8250c0"]
	for i in 10:
		for s: int in [-1, 1]:
			t.append(["box", bunt[(i * 3 + (1 if s > 0 else 0)) % 5], Vector3(s * (7.0 + (i * 37 % 17) * 0.04), 0.7, 1.6 - i * 3.3), Vector3(1.8, 1.8, 2.6)])
	for i in 13:
		t.append(["box", "#f4e6c8", Vector3((i - 6) * 0.8, 0.44, 0.4), Vector3(0.66, 0.95, 0.2)])
		t.append(["rolle", "#f4e6c8", Vector3((i - 6) * 0.8, 1.08, 0.4), Vector3(0.02, 0.36, 0.34)])
	Bau.figur(self, t)


func _vielfache() -> void:
	var figur := ShaderMaterial.new()
	figur.shader = preload("res://shader/figur.gdshader")
	figur.set_shader_parameter("watscheln", 1.0)
	var steif := ShaderMaterial.new()
	steif.shader = figur.shader
	var schatten := ["rolle", "#28346e", Vector3(0.08, 0.012, 0.05), Vector3(0.46, 0.46, 0.01)]
	_mm_ente = Bau.vielfach(self, Bau.mesh([schatten,
		["kugel", null, Vector3(0, 0.4, 0), Vector3(0.44, 0, 0)],
		["kugel", null, Vector3(0, 0.92, 0.16), Vector3(0.3, 0, 0)],
		["box", "#ff7a1a", Vector3(0, 0.88, 0.5), Vector3(0.28, 0.13, 0.3)],
		["box", "#1c1626", Vector3(-0.15, 1.0, 0.4), Vector3(0.1, 0.14, 0.1)],
		["box", "#1c1626", Vector3(0.15, 1.0, 0.4), Vector3(0.1, 0.14, 0.1)],
	]), MAX_GEGNER, figur, true)
	_mm_robo = Bau.vielfach(self, Bau.mesh([schatten,
		["box", null, Vector3(0, 0.68, 0), Vector3(0.96, 0.88, 0.64)],
		["box", "#d8dde8", Vector3(0, 1.36, 0), Vector3(0.68, 0.52, 0.52)],
		["box", "#ff3b3b", Vector3(-0.16, 1.4, 0.28), Vector3(0.16, 0.16, 0.08)],
		["box", "#ff3b3b", Vector3(0.16, 1.4, 0.28), Vector3(0.16, 0.16, 0.08)],
		["box", "#5a6070", Vector3(-0.28, 0.16, 0), Vector3(0.28, 0.36, 0.48)],
		["box", "#5a6070", Vector3(0.28, 0.16, 0), Vector3(0.28, 0.36, 0.48)],
		["box", "#8a90a0", Vector3(-0.6, 0.76, 0.16), Vector3(0.2, 0.24, 0.72)],
		["box", "#8a90a0", Vector3(0.6, 0.76, 0.16), Vector3(0.2, 0.24, 0.72)],
	]), MAX_GEGNER, figur, true)
	var g := "#46a848"
	var d := "#347a38"
	_mm_soldat = Bau.vielfach(self, Bau.mesh([
		["rolle", d, Vector3(0, 0.08, 0), Vector3(0.44, 0.48, 0.16)],
		["box", g, Vector3(-0.16, 0.42, 0), Vector3(0.2, 0.52, 0.24)],
		["box", g, Vector3(0.16, 0.42, 0), Vector3(0.2, 0.52, 0.24)],
		["box", g, Vector3(0, 0.9, 0), Vector3(0.56, 0.52, 0.32)],
		["kugel", g, Vector3(0, 1.34, 0), Vector3(0.24, 0, 0)],
		["kugel", d, Vector3(0, 1.44, 0), Vector3(0.28, 0, 0)],
		["box", d, Vector3(0.24, 1.0, -0.4), Vector3(0.16, 0.16, 0.9)],
	]), 12, steif, true)
	var strich := BoxMesh.new()
	strich.size = Vector3(0.13, 0.13, 0.6)
	_mm_schuss = Bau.vielfach(self, strich, MAX_SCHUSS, Bau.leucht(Color("#fff6b0")), false)
	for i in MAX_SCHUSS:
		_puffer_schuss[i * 12 + 5] = 1.0
		_puffer_schuss[i * 12 + 7] = 0.95
	var kugel := SphereMesh.new()
	kugel.radial_segments = 14
	kugel.rings = 7
	kugel.radius = 1.0
	kugel.height = 2.0
	var knall := Bau.leucht(Color.WHITE)
	knall.vertex_color_use_as_albedo = true
	knall.vertex_color_is_srgb = true
	_mm_knall = Bau.vielfach(self, kugel, MAX_KNALL, knall, false, true)
	var stein := BoxMesh.new()
	stein.size = Vector3.ONE * 0.27
	_mat_truemmer = ShaderMaterial.new()
	_mat_truemmer.shader = preload("res://shader/truemmer.gdshader")
	_mm_truemmer = Bau.vielfach(self, stein, MAX_TRUEMMER, _mat_truemmer, true, true)
	for i in MAX_TRUEMMER:
		_mm_truemmer.set_instance_custom_data(i, Color(-99, 0, 0, 0))
	_mm_truemmer.visible_instance_count = MAX_TRUEMMER


func _fahrzeuge() -> void:
	var g := "#46a848"
	var d := "#347a38"
	for s: int in [-1, 1]:
		var p := Bau.figur(self, [
			["box", g, Vector3(0, 0.56, 0), Vector3(1.84, 0.64, 2.4)],
			["box", d, Vector3(-0.96, 0.36, 0), Vector3(0.48, 0.72, 2.64)],
			["box", d, Vector3(0.96, 0.36, 0), Vector3(0.48, 0.72, 2.64)],
			["rolle", g, Vector3(0, 1.12, 0.16), Vector3(0.64, 0.76, 0.56)],
			["box", d, Vector3(0, 1.16, -1.28), Vector3(0.28, 0.28, 1.84)],
			["box", "#ffc21f", Vector3(0, 1.75, 0.4), Vector3(0.56, 0.32, 0.12)],
		])
		p.position = Vector3(s * 5.0, 0, 1.7)
		p.visible = false
		_panzer.append(p)
	for i in 3:
		var f := Bau.figur(self, [
			["box", g, Vector3.ZERO, Vector3(0.4, 0.36, 1.8)],
			["box", "#5cc05a", Vector3(0, 0.05, -0.15), Vector3(3.1, 0.1, 0.56)],
			["box", d, Vector3(0, 0.1, 0.82), Vector3(1.2, 0.1, 0.3)],
			["box", d, Vector3(0, 0.33, 0.85), Vector3(0.1, 0.5, 0.3)],
			["kugel", "#8fe0ff", Vector3(0, 0.2, -0.36), Vector3(0.2, 0, 0)],
			["rolle", "#ff4d4d", Vector3(-1.1, 0.12, -0.15), Vector3(0.2, 0.2, 0.04)],
			["rolle", "#ff4d4d", Vector3(1.1, 0.12, -0.15), Vector3(0.2, 0.2, 0.04)],
		])
		f.visible = false
		_flieger.append(f)
	_heli = Bau.figur(self, [
		["kugel", g, Vector3.ZERO, Vector3(0.6, 0, 0)],
		["box", d, Vector3(0, 0.14, 1.1), Vector3(0.24, 0.24, 1.6)],
		["box", d, Vector3(0, 0.5, 1.85), Vector3(0.14, 0.7, 0.36)],
		["kugel", "#8fe0ff", Vector3(0, 0.1, -0.38), Vector3(0.4, 0, 0)],
		["box", "#2a2f40", Vector3(-0.48, -0.58, 0), Vector3(0.14, 0.14, 1.5)],
		["box", "#2a2f40", Vector3(0.48, -0.58, 0), Vector3(0.14, 0.14, 1.5)],
	])
	_rotor = Bau.figur(_heli, [
		["box", "#dfe6f2", Vector3(0, 0.76, 0), Vector3(3.6, 0.06, 0.24)],
		["box", "#dfe6f2", Vector3(0, 0.76, 0), Vector3(0.24, 0.06, 3.6)],
	])
	_heli.visible = false
	for i in 4:
		var t := [["rolle", "#dfe6f2", Vector3.ZERO, Vector3(0.62, 0.62, 0.12)], ["rolle", "#ff4d4d", Vector3(0, 0.05, 0), Vector3(0.24, 0.24, 0.14)]]
		for k in 10:
			t.append(["box", "#b9c6d8", Vector3(cos(k * TAU / 10), 0, sin(k * TAU / 10)) * 0.66, Vector3(0.24, 0.1, 0.24), Vector3(0, -k * TAU / 10, 0)])
		var s := Bau.figur(self, t)
		s.visible = false
		_saegen.append(s)
	var o := "#f08a2c"
	var c := "#fff1dc"
	var k := [
		["kugel", o, Vector3(0, 2.1, 0), Vector3(2.5, 0, 0)],
		["rolle", o, Vector3(-1.5, 4.4, 0), Vector3(0.02, 0.9, 1.5)],
		["rolle", o, Vector3(1.5, 4.4, 0), Vector3(0.02, 0.9, 1.5)],
		["kugel", c, Vector3(-0.62, 1.35, 1.95), Vector3(0.85, 0, 0)],
		["kugel", c, Vector3(0.62, 1.35, 1.95), Vector3(0.85, 0, 0)],
		["kugel", "#ff7a90", Vector3(0, 1.9, 2.6), Vector3(0.26, 0, 0)],
	]
	for s: int in [-1, 1]:
		k.append(["kugel", "#c8f04a", Vector3(s * 0.96, 2.75, 1.85), Vector3(0.55, 0, 0)])
		k.append(["box", "#1c1626", Vector3(s * 0.98, 2.78, 2.36), Vector3(0.18, 0.8, 0.12)])
		k.append(["box", "#c9631a", Vector3(s * 0.65, 4.2, 1.1), Vector3(0.25, 0.7, 0.6)])
		k.append(["rolle", o, Vector3(s * 3.1, 1.2, 1.2), Vector3(0.75, 0.85, 3.2)])
		for j in 3:
			k.append(["kugel", c, Vector3(s * 3.1 + (j - 1) * 0.55, 0.35, 2.0), Vector3(0.42, 0, 0)])
	_katze = Bau.figur(self, k)
	_katze.position = Vector3(0, 0, -11)
	_katze.rotation.x = -0.35
	_katze.visible = false
	_laser = _strahl(Color("#ff2a6a"), 13.0)
	_laser.rotation.z = PI / 2
	_orbital = _strahl(Color("#3fd8ff"), 22.0)


func _strahl(farbe: Color, lang: float) -> Node3D:
	var n := Node3D.new()
	for q: Array in [[0.55, farbe, 0.3], [0.28, farbe.lightened(0.4), 0.55], [0.12, Color.WHITE, 1.0]]:
		var m := CylinderMesh.new()
		m.top_radius = q[0]
		m.bottom_radius = q[0]
		m.height = lang
		m.radial_segments = 10
		m.rings = 0
		var i := MeshInstance3D.new()
		i.mesh = m
		i.material_override = Bau.leucht(q[1], q[2])
		n.add_child(i)
	n.visible = false
	add_child(n)
	return n


func leeren() -> void:
	anzahl = 0
	_schuesse = 0
	_knalle.clear()
	_nachschub = 0.0


## Voller Ausbau fuer die Messung und das freie Spiel danach.
func alles_an(an: bool) -> void:
	trubel = an
	_katze.visible = an
	_heli.visible = an
	for s in _saegen:
		s.visible = an
	if not an:
		_laser.visible = false
		_orbital.visible = false


func wirke(art: String, n: int) -> void:
	match art:
		"mann":
			soldaten = mini(12, soldaten + n)
		"panzer":
			_panzer_da = mini(2, _panzer_da + 1)
			for i in _panzer_da:
				_panzer[i].visible = true
		"flug":
			_flieger_da = mini(3, _flieger_da + n)
			_uhr_flug = 0.0
		"eis":
			frost = minf(9.0, maxf(0.0, frost) + 3.0 * n)
		"bombe":
			for i in mini(9, 3 * n):
				knall(randf_range(-4, 4), randf_range(-13, -3), 2.4, 9.0, -i * 0.09)
		"tempo", "wucht", "streu", "durch", "blitz":
			var grenze: int = {"tempo": 20, "wucht": 99, "streu": 4, "durch": 8, "blitz": 5}[art]
			stufe[art] = mini(grenze, stufe[art] + n)


func ausruesten(mann: int, panzer: int, flieger: int, tempo: int, streu: int, durch: int) -> void:
	soldaten = mann
	_panzer_da = panzer
	_flieger_da = flieger
	for i in 2:
		_panzer[i].visible = i < panzer
	for f in _flieger:
		f.visible = false
	stufe.tempo = tempo
	stufe.streu = streu
	stufe.durch = durch
	stufe.wucht = 0


func _neuer_gegner(verteilt: bool) -> void:
	var i := anzahl
	anzahl += 1
	var r := randf() < 0.22
	_x[i] = randf_range(-4.7, 4.7)
	_z[i] = randf_range(START_Z, -3.0) if verteilt else START_Z - randf() * 2.0
	_leben[i] = (9.0 if r else 3.0) * zaeh
	_tempo[i] = randf_range(0.9, 1.2) if r else randf_range(1.4, 2.4)
	_treffer[i] = 0.0
	_robo[i] = 1 if r else 0
	_farbe[i] = Color(ROBO.pick_random() if r else ENTE.pick_random()).srgb_to_linear()


func _weg(i: int) -> void:
	anzahl -= 1
	var l := anzahl
	if i == l:
		return
	_x[i] = _x[l]
	_z[i] = _z[l]
	_leben[i] = _leben[l]
	_tempo[i] = _tempo[l]
	_treffer[i] = _treffer[l]
	_robo[i] = _robo[l]
	_farbe[i] = _farbe[l]


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_zeit += dt
	_bild += 1
	_mat_truemmer.set_shader_parameter("zeit", _zeit)
	frost -= dt
	# Nachschub haelt die Zielzahl, damit jede Messstufe wirklich ihre Gegnerzahl hat.
	if anzahl < ziel:
		_nachschub += dt * maxf(20.0, (ziel - anzahl) * 3.0)
		while _nachschub >= 1.0 and anzahl < ziel:
			_nachschub -= 1.0
			_neuer_gegner(anzahl < ziel * 0.8)
	_bewege_gegner(dt)
	_schiessen(dt)
	_bewege_schuesse(dt)
	_bewege_knalle(dt)
	_bewege_fahrzeuge(dt)
	_tote_weg()
	_zeichne()


func _bewege_gegner(dt: float) -> void:
	_kopf.fill(-1)
	var v := dt * (0.35 if frost > 0.0 else 1.0)
	var i := 0
	while i < anzahl:
		_z[i] += _tempo[i] * v
		_treffer[i] = maxf(0.0, _treffer[i] - dt * 8.0)
		if _z[i] > -0.3:
			_splitter(_x[i], _z[i], 3, Color("#f4e6c8"))
			_weg(i)
			continue
		var f := clampi(int(_x[i] + 6.0), 0, BREIT - 1) + clampi(int(_z[i] + 23.0), 0, TIEF - 1) * BREIT
		_folge[i] = _kopf[f]
		_kopf[f] = i
		i += 1


func platz(i: int) -> Vector3:
	var reihe := i / 6
	var drin := mini(6, soldaten - reihe * 6)
	return Vector3((i % 6 - (drin - 1) / 2.0) * 1.35, 0, 1.35 + reihe * 1.2)


func _schiessen(dt: float) -> void:
	var takt: float = 1.0 / (2.2 * (1.0 + 0.12 * stufe.tempo))
	var strahlen: int = 1 + stufe.streu
	for i in soldaten:
		_pause[i] -= dt
		if _pause[i] > 0.0 or anzahl == 0:
			continue
		_pause[i] = takt * randf_range(0.9, 1.1)
		var p := platz(i)
		var z := randi() % anzahl
		for versuch in 3:
			var q := randi() % anzahl
			if _z[q] > _z[z]:
				z = q
		var w := atan2(_x[z] - p.x, p.z - _z[z])
		for j in strahlen:
			_schuss(p.x + 0.24, p.z - 0.8, w + (j - (strahlen - 1) / 2.0) * 0.085)


func _schuss(x: float, z: float, w: float) -> void:
	if _schuesse >= MAX_SCHUSS:
		return
	var i := _schuesse
	_schuesse += 1
	_sx[i] = x
	_sz[i] = z
	_svx[i] = sin(w) * 24.0
	_svz[i] = -cos(w) * 24.0
	_sdurch[i] = stufe.durch
	_szuletzt[i] = -1


func _bewege_schuesse(dt: float) -> void:
	var schaden: float = 1.0 + 0.2 * stufe.wucht
	var katze := _katze.visible
	var i := 0
	while i < _schuesse:
		_sx[i] += _svx[i] * dt
		_sz[i] += _svz[i] * dt
		var x := _sx[i]
		var z := _sz[i]
		var weg := z < -21.0 or absf(x) > 6.0
		if katze and not weg and absf(z + 10.0) < 1.2 and absf(x) < 2.3:
			_katze_treffer = 1.0
			weg = true
		# Abwechselnd pruefen: halbe Arbeit, bei 24 m/s faellt es nicht auf.
		if not weg and (i + _bild) & 1 == 0:
			var fx := int(x + 6.0)
			var fz := int(z + 23.0)
			for zz in range(maxi(0, fz - 1), mini(TIEF, fz + 2)):
				for xx in range(maxi(0, fx - 1), mini(BREIT, fx + 2)):
					var e := _kopf[xx + zz * BREIT]
					while e >= 0:
						var dx := _x[e] - x
						var dz := _z[e] - z
						if dx * dx + dz * dz < 0.36 and _leben[e] > 0.0 and _szuletzt[i] != e:
							_leben[e] -= schaden
							_treffer[e] = 1.0
							_szuletzt[i] = e
							_sdurch[i] -= 1
							if _sdurch[i] < 0:
								weg = true
								break
						e = _folge[e]
					if weg:
						break
				if weg:
					break
		if weg:
			_schuesse -= 1
			var l := _schuesse
			_sx[i] = _sx[l]
			_sz[i] = _sz[l]
			_svx[i] = _svx[l]
			_svz[i] = _svz[l]
			_sdurch[i] = _sdurch[l]
			_szuletzt[i] = _szuletzt[l]
		else:
			i += 1


func knall(x: float, z: float, r: float, schaden: float, alter := 0.0) -> void:
	if _knalle.size() >= MAX_KNALL:
		return
	_knalle.append(Vector4(x, z, r, alter))
	if alter >= 0.0:
		_zuenden(x, z, r, schaden)


func _zuenden(x: float, z: float, r: float, schaden: float) -> void:
	_wackeln = maxf(_wackeln, r * 0.05)
	Ton.spiel("wumms", 0.09)
	var r2 := (r + 0.4) * (r + 0.4)
	for zz in range(maxi(0, int(z - r + 22.5)), mini(TIEF, int(z + r + 24.5))):
		for xx in range(maxi(0, int(x - r + 5.5)), mini(BREIT, int(x + r + 7.5))):
			var e := _kopf[xx + zz * BREIT]
			while e >= 0:
				var dx := _x[e] - x
				var dz := _z[e] - z
				if dx * dx + dz * dz < r2:
					_leben[e] -= schaden
					_treffer[e] = 1.0
				e = _folge[e]


func _bewege_knalle(dt: float) -> void:
	var i := 0
	while i < _knalle.size():
		var k := _knalle[i]
		var vorher := k.w
		k.w += dt
		if vorher < 0.0 and k.w >= 0.0:
			_zuenden(k.x, k.y, k.z, 9.0)
		if k.w > 0.4:
			_knalle[i] = _knalle[-1]
			_knalle.pop_back()
			continue
		_knalle[i] = k
		i += 1


func _splitter(x: float, z: float, n: int, farbe: Color) -> void:
	for i in n:
		_truemmer_nr = (_truemmer_nr + 1) % MAX_TRUEMMER
		_mm_truemmer.set_instance_transform(_truemmer_nr, Transform3D(Basis.IDENTITY, Vector3(x, 0.5, z)))
		_mm_truemmer.set_instance_color(_truemmer_nr, farbe)
		_mm_truemmer.set_instance_custom_data(_truemmer_nr, Color(_zeit, randf_range(-3.5, 3.5), randf_range(3, 8), randf_range(-4, 1.5)))


func _tote_weg() -> void:
	var i := 0
	while i < anzahl:
		if _leben[i] <= 0.0:
			besiegt += 1
			_splitter(_x[i], _z[i], 4, _farbe[i])
			if besiegt % 3 == 0:
				Ton.spiel("quietsch", 0.1)
			if randf() < (0.35 if _robo[i] else 0.14):
				beute.emit(Vector3(_x[i], 0.6, _z[i]))
			_weg(i)
		else:
			i += 1


func _bewege_fahrzeuge(dt: float) -> void:
	_uhr_panzer -= dt
	if _panzer_da > 0 and _uhr_panzer < 0.0:
		_uhr_panzer = 1.4 / _panzer_da
		knall(randf_range(-4.2, 4.2), randf_range(-13, -4), 1.7, 6.0)
	_uhr_flug += dt
	if _flieger_da > 0:
		var p := fposmod(_uhr_flug, 6.0) / 3.0
		for i in 3:
			var f := _flieger[i]
			f.visible = i < _flieger_da and p < 1.0
			var vorher := f.position.z
			f.position = Vector3((i - 1) * 2.9, 4.0 + (i % 2) * 0.5, lerpf(5.0, -24.0, p) + absf(i - 1) * 1.6)
			f.rotation.z = sin(_zeit * 3.0 + i) * 0.12
			if f.visible and floorf(vorher / 2.2) != floorf(f.position.z / 2.2) and f.position.z < -2.0:
				knall(f.position.x, f.position.z, 1.3, 5.0)
	if not trubel:
		return
	_heli.position = Vector3(sin(_zeit * 0.9) * 3.8, 3.6, -3.5 + cos(_zeit * 1.3) * 1.2)
	_heli.rotation = Vector3(-0.15, sin(_zeit * 0.9) * 0.3, cos(_zeit * 0.9) * 0.2)
	_rotor.rotation.y = _zeit * 26.0
	if _bild % 4 == 0:
		_schuss(_heli.position.x, _heli.position.z - 1.0, randf_range(-0.35, 0.35))
	for i in 4:
		var w := _zeit * 1.1 + i * PI / 2
		_saegen[i].position = Vector3(sin(w) * 4.2, 0.55, -3.4 + cos(w) * 1.0)
		_saegen[i].rotation.y = -_zeit * 14.0
		if (_bild + i) % 8 == 0:
			_schneide(_saegen[i].position.x, _saegen[i].position.z, 0.9)
	_katze_treffer = maxf(0.0, _katze_treffer - dt * 9.0)
	_katze.position = Vector3(sin(_zeit * 0.6) * 1.2, absf(sin(_zeit * 1.7)) * 0.35, -11.0)
	_katze.scale = Vector3.ONE * (1.0 + _katze_treffer * 0.025)
	# Laser fegt fuenf von acht Sekunden ueber das Feld, Orbitallaser verfolgt die Menge.
	var t := fposmod(_zeit, 8.0)
	_laser.visible = t < 5.0
	_laser.position = Vector3(0, 0.6, lerpf(-3.0, -17.0, pingpong(t, 2.5) / 2.5))
	_laser.rotation.y = sin(_zeit * 0.8) * 0.35
	_orbital.visible = true
	_orbital.position = Vector3(sin(_zeit * 0.8) * 3.6, 11.0, -8.0 + cos(_zeit * 0.55) * 4.0)
	if _bild % 6 == 0:
		_schneide(_orbital.position.x, _orbital.position.z, 1.2)
		if _laser.visible:
			for i in anzahl:
				if absf(_z[i] - _laser.position.z + _x[i] * tan(_laser.rotation.y)) < 0.5:
					_leben[i] -= 1.2
					_treffer[i] = 1.0
	if _bild % 5 == 0:
		knall(randf_range(-4.6, 4.6), randf_range(-16, -3), randf_range(1.0, 2.2), 2.0)


func _schneide(x: float, z: float, r: float) -> void:
	for zz in range(maxi(0, int(z - r + 23.0)), mini(TIEF, int(z + r + 24.0))):
		for xx in range(maxi(0, int(x - r + 6.0)), mini(BREIT, int(x + r + 7.0))):
			var e := _kopf[xx + zz * BREIT]
			while e >= 0:
				if absf(_x[e] - x) < r and absf(_z[e] - z) < r:
					_leben[e] -= 2.0
					_treffer[e] = 1.0
				e = _folge[e]


func _zeichne() -> void:
	var ne := 0
	var nr := 0
	var eis := frost > 0.0
	for i in anzahl:
		var f := _farbe[i]
		if eis:
			f = f.lerp(Color(0.08, 0.4, 1.0), 0.8)
		if _robo[i]:
			_schreibe(_puffer_robo, nr * 16, i, f)
			nr += 1
		else:
			_schreibe(_puffer_ente, ne * 16, i, f)
			ne += 1
	_mm_ente.visible_instance_count = ne
	_mm_robo.visible_instance_count = nr
	_mm_ente.buffer = _puffer_ente
	_mm_robo.buffer = _puffer_robo
	for i in _schuesse:
		var o := i * 12
		var c := _svz[i] / -24.0
		var s := _svx[i] / 24.0
		_puffer_schuss[o] = c
		_puffer_schuss[o + 2] = -s
		_puffer_schuss[o + 3] = _sx[i]
		_puffer_schuss[o + 8] = s
		_puffer_schuss[o + 10] = c
		_puffer_schuss[o + 11] = _sz[i]
	_mm_schuss.visible_instance_count = _schuesse
	_mm_schuss.buffer = _puffer_schuss
	var n := 0
	for k in _knalle:
		if k.w < 0.0:
			continue
		var p := k.w / 0.4
		var r := k.z * 0.8 * (0.35 + p * 0.65) * (1.0 - p * p * 0.85)
		_mm_knall.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3(k.x, 0.4, k.y)))
		_mm_knall.set_instance_color(n, Color("#fff6c0") if p < 0.3 else Color("#ffb02e") if p < 0.6 else Color("#ff6a2d"))
		n += 1
	_mm_knall.visible_instance_count = n
	for i in soldaten:
		var ruck := maxf(0.0, _pause[i] * (2.2 + 0.26 * stufe.tempo) - 0.7) * 0.5
		_mm_soldat.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(ruck * 0.6, 0, 0)), platz(i) + Vector3(0, 0, ruck)))
	_mm_soldat.visible_instance_count = soldaten
	_wackeln = maxf(0.0, _wackeln - get_process_delta_time() * 0.5)
	_kamera.h_offset = randf_range(-1, 1) * _wackeln
	_kamera.v_offset = randf_range(-1, 1) * _wackeln


func _schreibe(p: PackedFloat32Array, o: int, i: int, f: Color) -> void:
	p[o] = 1.0
	p[o + 3] = _x[i]
	p[o + 5] = 1.0
	p[o + 10] = 1.0
	p[o + 11] = _z[i]
	p[o + 12] = f.r
	p[o + 13] = f.g
	p[o + 14] = f.b
	p[o + 15] = _treffer[i]


func bildort(ort: Vector3) -> Vector2:
	return _kamera.unproject_position(ort)
