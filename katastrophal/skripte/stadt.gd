class_name Stadt
extends Node3D
## Endlose Klotzstadt: ein Raster, das mit dem Sturm mitwandert und sich vorn neu aufbaut.

signal gekracht(ort: Vector3, wucht: float)

const N := 17
const FELD := 13.0
const GROSS := N * FELD
enum { STEHT, BROECKELT, KIPPT, WEG, KREIST, FLIEGT, SCHWEBT }
enum { AUTO, KUH, BAUM, TANNE, PUPPE, DACH }
const PLATZ := [580, 200, 600, 600, 300, 300]
const FLIEGEND_MAX := 170

var sturm: Sturm
var truemmer: Truemmer
var art := 0 ## 0 Dorf, 1 Kleinstadt, 2 Großstadt
var fliegend: Array[Ding] = []
var zerlegt := 0

var _zellen: Array[Zelle] = []
var _hausbild: Bau.Haufen
var _bild: Array[Bau.Haufen] = []
var _schirme: Bau.Haufen
var _frei: Array[Array] = [[], [], [], [], [], []]
var _boden: MeshInstance3D
var _bodenmat: ShaderMaterial
var _hausmat: ShaderMaterial
var _holz: ShaderMaterial
var _spur: Image
var _spurbild: ImageTexture
var _spuruhr := 0.0
var _letzte := Vector2i(99999, 0)


class Ding:
	var art: int
	var nr: int
	var ort: Vector3
	var ry := 0.0
	var farbe: Color
	var stand := 0
	var v := Vector3.ZERO
	var w := 0.0
	var k := 1.0
	var uhr := 0.0
	var mass := 1.0


class Haus:
	var nr: int
	var ort: Vector3
	var b := 4
	var h := 3
	var h0 := 3
	var farbe := 0
	var dach: Ding
	var stand := 0
	var uhr := 0.0
	var takt := 0.0
	var winkel := 0.0
	var tempo := 0.0
	var kipp := Vector3.RIGHT
	var schaden := 0.0


class Zelle:
	var i: int
	var j: int
	var feld := Vector2i(99999, 99999)
	var haus: Haus
	var dinge: Array[Ding] = []


func _ready() -> void:
	var holz := ShaderMaterial.new()
	holz.shader = load("res://shader/holz.gdshader")
	_holz = holz
	_hausmat = ShaderMaterial.new()
	_hausmat.shader = load("res://shader/haus.gdshader")
	_hausbild = Bau.Haufen.new(Bau.netz([["box", Color.WHITE, Vector3(0, 0.5, 0), Vector3.ONE]]), _hausmat, N * N)
	_hausbild.voll = N * N
	add_child(_hausbild)
	for a in 6:
		var b := Bau.Haufen.new(Bau.netz(_teile(a)), holz, PLATZ[a])
		b.voll = PLATZ[a]
		add_child(b)
		_bild.append(b)
		for n in PLATZ[a]:
			_frei[a].append(n)
	var mit := _teile(PUPPE)
	mit.append_array([["cyl", Color("7a4d1a"), Vector3(0.35, 1.5, 0), Vector3(0.05, 1.7, 0.05)], ["keg", Bau.TON, Vector3(0.35, 2.4, 0), Vector3(1.0, 0.6, 1.0)]])
	_schirme = Bau.Haufen.new(Bau.netz(mit), holz, PLATZ[PUPPE], false)
	_schirme.voll = PLATZ[PUPPE]
	add_child(_schirme)
	_spur = Image.create(128, 128, false, Image.FORMAT_R8)
	_spurbild = ImageTexture.create_from_image(_spur)
	_bodenmat = ShaderMaterial.new()
	_bodenmat.shader = load("res://shader/boden.gdshader")
	_bodenmat.set_shader_parameter("spur", _spurbild)
	_bodenmat.set_shader_parameter("feld", FELD)
	_bodenmat.set_shader_parameter("gross", GROSS)
	_boden = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(700, 700)
	_boden.mesh = pm
	_boden.material_override = _bodenmat
	_boden.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_boden)
	for n in N * N:
		var z := Zelle.new()
		z.i = n % N
		z.j = floori(n / float(N))
		_zellen.append(z)


func _teile(a: int) -> Array:
	var t := Bau.TON
	var dunkel := Color("2b2433")
	match a:
		AUTO:
			var l := [["box", t, Vector3(0, 0.55, 0), Vector3(2.3, 0.6, 1.15)], ["box", Color("cfeaf5"), Vector3(-0.1, 1.05, 0), Vector3(1.25, 0.5, 1.0)],
				["box", t, Vector3(-0.1, 1.36, 0), Vector3(1.3, 0.14, 1.05)], ["box", Color("f2b134"), Vector3(-1.4, 0.8, 0), Vector3(0.12, 0.5, 0.12)]]
			for q: Vector2 in [Vector2(-0.7, 0.6), Vector2(0.7, 0.6), Vector2(-0.7, -0.6), Vector2(0.7, -0.6)]:
				l.append(["rad", dunkel, Vector3(q.x, 0.32, q.y), Vector3(0.32, 0.2, 0.32)])
			return l
		KUH:
			var l := [["box", Color("fffaf0"), Vector3(0, 0.95, 0), Vector3(1.6, 0.85, 0.85)], ["box", Color("3b3030"), Vector3(-0.25, 1.02, 0), Vector3(0.5, 0.74, 0.89)],
				["box", Color("fffaf0"), Vector3(1, 1.35, 0), Vector3(0.62, 0.62, 0.62)], ["box", Color("f3a9a9"), Vector3(1.32, 1.2, 0), Vector3(0.25, 0.34, 0.52)]]
			for q: Vector2 in [Vector2(-0.55, 0.25), Vector2(0.55, 0.25), Vector2(-0.55, -0.25), Vector2(0.55, -0.25)]:
				l.append(["box", Color("e9d7c0"), Vector3(q.x, 0.27, q.y), Vector3(0.22, 0.55, 0.22)])
			return l
		BAUM:
			return [["cyl", Color("a8743f"), Vector3(0, 0.6, 0), Vector3(0.18, 1.2, 0.18)], ["kug", t, Vector3(0, 2, 0), Vector3(1.1, 1.1, 1.1)]]
		TANNE:
			return [["cyl", Color("a8743f"), Vector3(0, 0.5, 0), Vector3(0.18, 1, 0.18)], ["keg", Color("4c9a55"), Vector3(0, 1.9, 0), Vector3(1.1, 2, 1.1)], ["keg", Color("5dae5b"), Vector3(0, 2.9, 0), Vector3(0.8, 1.6, 0.8)]]
		PUPPE:
			return [["cyl", t, Vector3(0, 0.45, 0), Vector3(0.26, 0.8, 0.26)], ["kug", Color("f2cfa5"), Vector3(0, 1.08, 0), Vector3(0.3, 0.3, 0.3)]]
	return [["dach", t, Vector3(0, 0.95, 0), Vector3(4.7, 1.9, 4.7)]]


func neu(a: int, nacht: float) -> void:
	art = a
	_hausmat.set_shader_parameter("nacht", nacht)
	_bodenmat.set_shader_parameter("nacht", nacht)
	fliegend.clear()
	for z in _zellen:
		for d in z.dinge:
			d.stand = STEHT
	for n in 6:
		_frei[n].clear()
		for m: int in PLATZ[n]:
			_frei[n].append(m)
			_bild[n].weg(m)
	for m: int in PLATZ[PUPPE]:
		_schirme.weg(m)
	for z in _zellen:
		z.dinge.clear()
		z.haus = null
		z.feld = Vector2i(99999, 99999)
	_spur.fill(Color.BLACK)
	_letzte = Vector2i(99999, 0)
	_wandern()


## Alles, was näher als diese Entfernung vor der Kamera steht, macht Platz
func sichtfrei(weit: float) -> void:
	_hausmat.set_shader_parameter("frei", weit * 0.86)
	_holz.set_shader_parameter("frei", weit * 0.7)


func _wandern() -> void:
	var hier := Vector2i(roundi(sturm.position.x / FELD), roundi(sturm.position.z / FELD))
	if hier == _letzte:
		return
	_letzte = hier
	_boden.position = Vector3(hier.x * FELD, 0, hier.y * FELD)
	# Die Kamera schaut nach hinten (minus z), darum liegt das Raster weiter hinten
	var mitte_ := hier + Vector2i(0, -3)
	var halb := floori(N / 2.0)
	for z in _zellen:
		var f := Vector2i(mitte_.x + posmod(z.i - mitte_.x + halb, N) - halb, mitte_.y + posmod(z.j - mitte_.y + halb, N) - halb)
		if f != z.feld:
			z.feld = f
			_bauen(z)


func _ding(z: Zelle, a: int, o: Vector3, ry: float, c: Color) -> Ding:
	if _frei[a].is_empty():
		return null
	var d := Ding.new()
	d.art = a
	d.nr = _frei[a].pop_back()
	d.ort = o
	d.ry = ry
	d.farbe = c
	d.mass = [1.4, 1.2, 1.0, 1.0, 0.6, 2.4][a]
	z.dinge.append(d)
	_male(d, Basis(Vector3.UP, ry))
	return d


func _male(d: Ding, b: Basis) -> void:
	_bild[d.art].setze(d.nr, b, d.ort, d.farbe)


func _freigeben(d: Ding) -> void:
	_bild[d.art].weg(d.nr)
	if d.art == PUPPE:
		_schirme.weg(d.nr)
	_frei[d.art].append(d.nr)
	d.stand = WEG


func _bauen(z: Zelle) -> void:
	for d in z.dinge:
		if d.stand == STEHT:
			_freigeben(d)
	z.dinge.clear()
	z.haus = null
	var nr := z.j * N + z.i
	_hausbild.weg(nr)
	var m := Vector3(z.feld.x * FELD, 0, z.feld.y * FELD)
	var px := 128.0 / N
	_spur.fill_rect(Rect2i(floori(posmod(z.feld.x + 8, N) * px), floori(posmod(z.feld.y + 8, N) * px), ceili(px) + 1, ceili(px) + 1), Color.BLACK)
	var wurf := randf()
	var haus: float = [0.35, 0.72, 0.82][art]
	if wurf < haus:
		var h := Haus.new()
		h.nr = nr
		h.farbe = randi() % 6
		h.ort = m + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
		if art == 2 and randf() < 0.75:
			h.b = 5
			h.h = randi_range(6, 15)
		else:
			h.h = randi_range(2, 2 if art == 0 else 4)
			h.dach = _ding(z, DACH, h.ort + Vector3(0, h.h, 0), 0.0, Bau.HOLZ[(h.farbe + randi_range(1, 5)) % 6])
		h.h0 = h.h
		z.haus = h
		_male_haus(h)
	for n in ([5, 3, 2][art] if wurf < haus else 7):
		var o := m + Vector3(randf_range(-4.2, 4.2), 0, randf_range(-4.2, 4.2))
		if z.haus and absf(o.x - z.haus.ort.x) < 3.2 and absf(o.z - z.haus.ort.z) < 3.2:
			o.x = m.x + (4.2 if randf() < 0.5 else -4.2)
		if art == 0 and randf() < 0.4:
			_ding(z, KUH, o, randf() * TAU, Color.WHITE)
		elif randf() < 0.5:
			_ding(z, BAUM, o, 0.0, [Color("5dae5b"), Color("4c9a55"), Color("7cc072")][randi() % 3])
		else:
			_ding(z, TANNE, o, 0.0, Color.WHITE)
	if randf() < 0.9:
		_ding(z, PUPPE, m + Vector3(randf_range(-4, 4), 0, 4.6), 0.0, Bau.HOLZ[randi() % 6])
	if art > 0 or randf() < 0.25:
		_ding(z, AUTO, m + Vector3(randf_range(-4, 4), 0, FELD / 2), 0.0 if randf() < 0.5 else PI, Bau.HOLZ[randi() % 6])
		if art > 0:
			_ding(z, AUTO, m + Vector3(FELD / 2, 0, randf_range(-4, 4)), PI / 2, Bau.HOLZ[randi() % 6])


func _male_haus(h: Haus, wackel := 0.0) -> void:
	var b := Basis.from_scale(Vector3(h.b, h.h, h.b))
	var o := h.ort
	if h.stand == KIPPT:
		var dreh := Basis(Vector3.UP.cross(h.kipp).normalized(), h.winkel)
		var fuss := h.kipp * h.b * 0.5
		b = dreh * b
		o += fuss - dreh * fuss
	elif wackel > 0.0:
		b = Basis(Vector3(randf() - 0.5, (randf() - 0.5) * 0.5, randf() - 0.5).normalized(), wackel * 0.05) * b
	_hausbild.setze(h.nr, b, o, Color(h.b, h.h, h.b, h.farbe + 0.3))


## Trifft ein geworfenes Stück an dieser Stelle ein Haus?
func treffer(o: Vector3, wucht: float) -> bool:
	var f := Vector2i(roundi(o.x / FELD), roundi(o.z / FELD))
	var z := _zellen[posmod(f.y, N) * N + posmod(f.x, N)]
	var h := z.haus
	if h == null or z.feld != f or h.stand > BROECKELT:
		return false
	var r := h.b * 0.5 + 0.7
	if absf(o.x - h.ort.x) > r or absf(o.z - h.ort.z) > r or o.y > h.h + 0.7:
		return false
	h.schaden += wucht
	if h.stand == STEHT and h.schaden > h.h0 * 0.8:
		_anbrechen(h, (h.ort - o) * Vector3(1, 0, 1))
	return true


func _anbrechen(h: Haus, richtung: Vector3) -> void:
	h.stand = BROECKELT
	h.uhr = 0.0
	if h.dach:
		_abheben(h.dach)
		h.dach = null
	if h.h >= 6 and randf() < 0.6:
		h.stand = KIPPT
		h.kipp = richtung.normalized() if richtung.length() > 0.1 else Vector3.RIGHT
		h.tempo = 0.25
	gekracht.emit(h.ort, 0.25 + h.h * 0.04)


func _farbe(h: Haus, x: int, y: int, z: int) -> Color:
	return Color("f0dbb5") if (x + y + z) % 5 == 0 else Bau.HOLZ[h.farbe]


func _stock_los(h: Haus) -> void:
	h.h -= 1
	var y := h.h
	for x in h.b:
		for z in h.b:
			if x > 0 and x < h.b - 1 and z > 0 and z < h.b - 1:
				continue
			var o := h.ort + Vector3(x - h.b * 0.5 + 0.5, y + 0.5, z - h.b * 0.5 + 0.5)
			truemmer.los(o, Basis(), Vector3(randf_range(-2, 2), randf_range(1, 5), randf_range(-2, 2)), _farbe(h, x, y, z))


func _zerschellen(h: Haus) -> void:
	# Das gekippte Hochhaus schlägt auf: Klötze entlang der ganzen Länge, Nachbarn fallen mit
	var quer := Vector3.UP.cross(h.kipp).normalized()
	for y in h.h:
		for x in h.b:
			for lage in 2:
				if (x + y + lage) % 2:
					continue
				var o := h.ort + h.kipp * (h.b * 0.5 + y + 0.5) + quer * (x - h.b * 0.5 + 0.5) + Vector3(0, 0.6 + lage * 2.2, 0)
				truemmer.los(o, Basis(quer, PI / 2), h.kipp * randf_range(2, 9) + Vector3(randf_range(-4, 4), randf_range(4, 13), randf_range(-4, 4)), _farbe(h, x, y, lage))
		treffer(h.ort + h.kipp * (h.b * 0.5 + y + 1.0) + Vector3(0, 1, 0), 9.0)
	h.h = 0
	h.stand = WEG
	_hausbild.weg(h.nr)
	zerlegt += 1
	gekracht.emit(h.ort, 1.3)


func _abheben(d: Ding) -> void:
	if d.stand != STEHT:
		return
	if d.art == PUPPE:
		d.stand = SCHWEBT
		_bild[PUPPE].weg(d.nr)
		d.v = Vector3(randf_range(-3, 3), randf_range(4, 6), randf_range(-3, 3))
	else:
		d.stand = KREIST
		var y := clampf(d.ort.y, 0.6, sturm.h * 0.8)
		var m := sturm.mitte(y)
		d.k = randf_range(1.1, 1.4)
		d.w = atan2(d.ort.z - m.y, d.ort.x - m.x)
		var r := sturm.rad(y) * d.k + sturm.fuss * 0.5 + d.mass
		d.v = d.ort - Vector3(m.x + cos(d.w) * r, y, m.y + sin(d.w) * r)
		d.ort.y = y
	d.uhr = 0.0
	fliegend.append(d)


func schleudern(richtung: Vector2) -> int:
	var n := 0
	for d in fliegend:
		if d.stand != KREIST:
			continue
		var a := richtung.angle() + randf_range(-0.3, 0.3)
		d.stand = FLIEGT
		d.uhr = 0.0
		d.v = Vector3(cos(a), 0.1, sin(a)) * randf_range(32, 50) * (0.6 + sturm.h / 60.0)
		d.v.y -= d.ort.y * 0.35
		n += 1
	return n


func lauf(dt: float) -> void:
	_wandern()
	var s := sturm.position
	var weit := sturm.sog * 1.35 + FELD
	for z in _zellen:
		var zx := z.feld.x * FELD - s.x
		var zz := z.feld.y * FELD - s.z
		var h := z.haus
		if h and h.stand == KIPPT:
			h.tempo += 2.6 * sin(h.winkel + 0.12) * dt
			h.winkel += h.tempo * dt
			if h.winkel > 1.5:
				_zerschellen(h)
			else:
				_male_haus(h)
			continue
		if h and h.stand == BROECKELT:
			h.uhr += dt
			_male_haus(h, 1.0)
			if h.uhr > 0.3:
				h.takt -= dt
				if h.takt <= 0.0:
					h.takt = 0.45 / h.h0 + 0.03
					_stock_los(h)
					if h.h <= 0:
						h.stand = WEG
						_hausbild.weg(h.nr)
						zerlegt += 1
						gekracht.emit(h.ort, 0.2 + h.h0 * 0.05)
					else:
						_male_haus(h)
		if zx * zx + zz * zz > weit * weit:
			continue
		if h and h.stand == STEHT:
			var ab := Vector2(h.ort.x - s.x, h.ort.z - s.z).length()
			var nah := 1.0 - (ab - sturm.fuss - h.b * 0.5) / (sturm.sog * 0.55)
			if nah > 0.62 and h.h <= sturm.h * 0.5:
				_anbrechen(h, Vector3(h.ort.x - s.x, 0, h.ort.z - s.z))
			elif nah > 0.0:
				_male_haus(h, nah)
		for d in z.dinge:
			if d.stand != STEHT or d.art == DACH:
				continue
			var dx := d.ort.x - s.x
			var dz := d.ort.z - s.z
			var ab := sqrt(dx * dx + dz * dz)
			if ab > sturm.sog * 1.35:
				continue
			if ab < sturm.sog * 0.62:
				_abheben(d)
				continue
			# Alles neigt sich schon zum Sturm, bevor es fliegt
			var nah := 1.35 - ab / sturm.sog
			var neige := nah * (0.55 + 0.2 * sin(sturm.zeit * 17.0 + d.nr))
			_male(d, Basis(Vector3(-dz, 0, dx) / maxf(ab, 0.1), neige) * Basis(Vector3.UP, d.ry))
	_fliegen(dt)
	_spuruhr += dt
	if _spuruhr > 0.05:
		_spuruhr = 0.0
		_schneise()
	_hausbild.fertig()
	for b in _bild:
		b.fertig()
	_schirme.fertig()


func _fliegen(dt: float) -> void:
	var ab := exp(-3.0 * dt)
	var ueber := fliegend.size() - FLIEGEND_MAX
	var bleibt: Array[Ding] = []
	for d in fliegend:
		d.uhr += dt
		if d.stand == WEG:
			continue
		if d.stand == SCHWEBT:
			d.ort += (d.v + sturm.fahrt * 0.4 + Vector3(sin(d.uhr * 2.0 + d.nr), 0, 0)) * dt
			_schirme.setze(d.nr, Basis(Vector3.BACK, sin(d.uhr * 3.0 + d.nr) * 0.3).scaled(Vector3.ONE * 1.3), d.ort, d.farbe)
			if d.uhr > 7.0:
				_freigeben(d)
				continue
		elif d.stand == KREIST:
			if ueber > 0:
				ueber -= 1
				d.stand = FLIEGT
				d.uhr = 0.0
				d.v = Vector3(sin(d.w), 0.3, -cos(d.w)) * sturm.krone * 1.8
			var y := d.ort.y + sturm.h * 0.09 * dt
			y = minf(y, sturm.h * (0.36 if d.nr % 3 else 0.82))
			var m := sturm.mitte(y)
			var r := sturm.rad(y) * d.k + sturm.fuss * 0.5
			d.w -= dt * (22.0 / (r + 4.0) + 0.8)
			d.v *= ab
			d.ort = Vector3(m.x + cos(d.w) * r, y, m.y + sin(d.w) * r)
			_bild[d.art].setze(d.nr, Basis(Vector3(0.6, 0.64, 0.48), d.uhr * (2.0 + d.k * 2.0) + d.nr), d.ort + d.v, d.farbe)
		else:
			d.v.y -= 30.0 * dt
			d.ort += d.v * dt
			_male(d, Basis(Vector3(0.6, 0.64, 0.48), d.uhr * 9.0 + d.nr))
			if d.ort.y < 0.0 or (d.uhr < 1.5 and treffer(d.ort, 5.0 * d.mass)):
				for n in 4:
					truemmer.los(d.ort + Vector3(randf_range(-1, 1), 1, randf_range(-1, 1)), Basis(), Vector3(randf_range(-7, 7), randf_range(4, 10), randf_range(-7, 7)), d.farbe if d.farbe != Color.WHITE else Color("f6e7cb"))
				gekracht.emit(d.ort, 0.15 * d.mass)
				_freigeben(d)
				continue
		bleibt.append(d)
	fliegend = bleibt


func _schneise() -> void:
	var px := 128.0 / GROSS
	var r := sturm.fuss * 2.0 + 0.6
	var c := Vector2(sturm.position.x, sturm.position.z) * px + Vector2(64, 64)
	var n := ceili(r * px) + 1
	for x in range(-n, n + 1):
		for y in range(-n, n + 1):
			var p := Vector2i(floori(c.x) + x, floori(c.y) + y)
			var s := clampf(1.4 - (Vector2(p) + Vector2(0.5, 0.5) - c).length() / (r * px + 0.6), 0.0, 1.0)
			var q := Vector2i(posmod(p.x, 128), posmod(p.y, 128))
			if s > _spur.get_pixelv(q).r:
				_spur.set_pixelv(q, Color(s, s, s))
	_spurbild.update(_spur)
