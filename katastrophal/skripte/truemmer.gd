class_name Truemmer
extends Node3D
## Klötze in zwei Klassen: wenige mit echter Physik (Jolt), viele auf einfachen Bahnen.

const FLUG := 1 ## fliegt nach einem Wurf frei durch die Luft
const KREIS := 2 ## kreist im Sturm
const LIEGT := 3 ## liegt am Boden

var sturm: Sturm
var stadt: Stadt
var max_echt := 100
var max_einfach := 500
var echt := 0
var einfach := 0

var _echt_bild: Bau.Haufen
var _einfach_bild: Bau.Haufen
var _form: RID
var _boden: RID
var _boden_form: RID
# Klötze mit echter Physik
var _rid: Array[RID] = []
var _e_an := PackedByteArray()
var _e_zeit := PackedFloat32Array()
var _e_wurf := PackedByteArray()
var _e_farbe := PackedColorArray()
var _frei: Array[int] = []
# Klötze auf einfachen Bahnen
var _art := PackedByteArray()
var _ort := PackedVector3Array()
var _v := PackedVector3Array() ## Flug: Geschwindigkeit. Kreis: Rest-Abstand zur Bahn
var _w := PackedFloat32Array() ## Winkel auf der Bahn
var _k := PackedFloat32Array() ## Bahnweite
var _dreh := PackedFloat32Array()
var _groesse := PackedFloat32Array()
var _uhr := PackedFloat32Array()
var _farbe := PackedColorArray()
var _zeiger := 0


func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shader/holz.gdshader")
	_echt_bild = Bau.Haufen.new(Bau.klotz(), mat, 600)
	_einfach_bild = Bau.Haufen.new(Bau.klotz(), mat, 3000, false)
	add_child(_echt_bild)
	add_child(_einfach_bild)
	var raum := get_world_3d().space
	_form = PhysicsServer3D.box_shape_create()
	PhysicsServer3D.shape_set_data(_form, Vector3(0.48, 0.48, 0.48))
	_boden_form = PhysicsServer3D.world_boundary_shape_create()
	PhysicsServer3D.shape_set_data(_boden_form, Plane(Vector3.UP, 0.0))
	_boden = PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(_boden, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_add_shape(_boden, _boden_form)
	PhysicsServer3D.body_set_space(_boden, raum)
	for i in 600:
		var b := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_RIGID)
		PhysicsServer3D.body_add_shape(b, _form)
		PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_BOUNCE, 0.25)
		PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_FRICTION, 0.6)
		_rid.append(b)
	_e_an.resize(600)
	_e_zeit.resize(600)
	_e_wurf.resize(600)
	_e_farbe.resize(600)
	grenzen(100, 500)


func _exit_tree() -> void:
	for r in _rid:
		PhysicsServer3D.free_rid(r)
	for r: RID in [_boden, _form, _boden_form]:
		PhysicsServer3D.free_rid(r)


func grenzen(n_echt: int, n_einfach: int) -> void:
	for i in 600:
		if _e_an[i]:
			PhysicsServer3D.body_set_space(_rid[i], RID())
			_e_an[i] = 0
	max_echt = n_echt
	max_einfach = n_einfach
	_frei.clear()
	for i in n_echt:
		_frei.append(i)
	_art.resize(n_einfach)
	_ort.resize(n_einfach)
	_v.resize(n_einfach)
	_w.resize(n_einfach)
	_k.resize(n_einfach)
	_dreh.resize(n_einfach)
	_groesse.resize(n_einfach)
	_uhr.resize(n_einfach)
	_farbe.resize(n_einfach)
	_art.fill(0)
	echt = 0
	_zeiger = 0


## Ein Klotz löst sich. Bekommt echte Physik, solange Platz ist.
func los(ort: Vector3, dreh: Basis, v: Vector3, c: Color, wurf := false) -> void:
	if _frei.is_empty():
		_flug(ort, v, c, 1.0)
		return
	var i: int = _frei.pop_back()
	var b := _rid[i]
	PhysicsServer3D.body_set_space(b, get_world_3d().space)
	PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(dreh, ort))
	PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, v)
	PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 9.0)
	PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_SLEEPING, false)
	_e_an[i] = 1
	_e_zeit[i] = 0.0
	_e_wurf[i] = 1 if wurf else 0
	_e_farbe[i] = c
	echt += 1


func _naechster() -> int:
	# Bevorzugt leere und liegende Plätze, sonst wird das älteste Stück ersetzt
	for n in 24:
		_zeiger = (_zeiger + 1) % max_einfach
		if _art[_zeiger] == 0 or _art[_zeiger] == LIEGT:
			break
	return _zeiger


func _flug(ort: Vector3, v: Vector3, c: Color, gr: float) -> void:
	var i := _naechster()
	_art[i] = FLUG
	_ort[i] = ort
	_v[i] = v
	_dreh[i] = randf() * TAU
	_groesse[i] = gr
	_uhr[i] = 0.0
	_farbe[i] = c


func kreisen(ort: Vector3, c: Color, gr: float) -> void:
	var i := _naechster()
	var y := clampf(ort.y, 0.5, sturm.h * 0.9)
	var m := sturm.mitte(y)
	var k := randf_range(1.03, 1.45)
	var w := atan2(ort.z - m.y, ort.x - m.x)
	var r := sturm.rad(y) * k + sturm.fuss * 0.5
	_art[i] = KREIS
	_ort[i] = Vector3(0, y, 0)
	_v[i] = ort - Vector3(m.x + cos(w) * r, y, m.y + sin(w) * r)
	_w[i] = w
	_k[i] = k
	_dreh[i] = randf() * TAU
	_groesse[i] = gr
	_uhr[i] = 0.0
	_farbe[i] = c


## Finger losgelassen: alles, was kreist, fliegt in eine Richtung
func schleudern(richtung: Vector2) -> int:
	var n := 0
	for i in max_einfach:
		if _art[i] != KREIS or _groesse[i] < 0.6:
			continue
		var y := _ort[i].y
		var m := sturm.mitte(y)
		var r := sturm.rad(y) * _k[i]
		var o := Vector3(m.x + cos(_w[i]) * r, y, m.y + sin(_w[i]) * r)
		var a := richtung.angle() + randf_range(-0.38, 0.38)
		var v := Vector3(cos(a), randf_range(-0.05, 0.3), sin(a)) * randf_range(32, 55) * (0.6 + sturm.h / 60.0)
		v.y -= y * 0.35
		_art[i] = 0
		if _frei.size() > 20 and n % 3 == 0:
			los(o, Basis(), v, _farbe[i], true)
		else:
			_flug(o, v, _farbe[i], _groesse[i])
		n += 1
		if n >= 260:
			break
	return n


func _physics_process(dt: float) -> void:
	for i in max_echt:
		if not _e_an[i]:
			continue
		var b := _rid[i]
		var t: Transform3D = PhysicsServer3D.body_get_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM)
		var o := t.origin
		_e_zeit[i] += dt
		var alt := _e_zeit[i]
		var y := maxf(o.y, 0.0)
		var m := sturm.mitte(y)
		var dx := o.x - m.x
		var dz := o.z - m.y
		var d := maxf(sqrt(dx * dx + dz * dz), 0.1)
		if _e_wurf[i] and alt < 1.6:
			if stadt.treffer(o, 2.2):
				_e_wurf[i] = 0
			continue
		var r := sturm.rad(y)
		if alt > 0.5 and d < r * 1.35 + 1.0 and y > 1.0:
			_weg(i)
			kreisen(o, _e_farbe[i], 1.0)
			continue
		var kraft := clampf(1.25 - (d - r) / (sturm.sog * 1.3), 0.0, 1.0)
		if alt > 5.0 or (kraft <= 0.0 and alt > 3.0):
			_weg(i)
			_liegen(o, _e_farbe[i])
			continue
		if kraft > 0.0:
			var f := 62.0 * kraft
			PhysicsServer3D.body_apply_central_force(b, Vector3((dz * 0.9 - dx * 0.95) / d * f, f * 0.62, (-dx * 0.9 - dz * 0.95) / d * f))


func _weg(i: int) -> void:
	PhysicsServer3D.body_set_space(_rid[i], RID())
	_e_an[i] = 0
	_frei.append(i)
	echt -= 1


func _liegen(o: Vector3, c: Color) -> void:
	var i := _naechster()
	_art[i] = LIEGT
	_ort[i] = Vector3(o.x, 0.42, o.z)
	_dreh[i] = randf() * TAU
	_groesse[i] = 1.0
	_uhr[i] = 0.0
	_farbe[i] = c


## Füllt den Sturm vom Boden aus auf, damit jede Messstufe wirklich ausgelastet ist
func auffuellen(n: int, ueberall: bool) -> void:
	for j in n:
		var a := randf() * TAU
		var y := randf() * sturm.h * 0.8 if ueberall else 0.5
		var m := sturm.mitte(y)
		var r := sturm.rad(y) * 1.2 + sturm.fuss
		kreisen(Vector3(m.x + cos(a) * r, y, m.y + sin(a) * r), Bau.HOLZ[randi() % 6], randf_range(0.35, 1.0))


func bild(dt: float) -> void:
	_echt_bild.leer()
	for i in max_echt:
		if _e_an[i]:
			var t: Transform3D = PhysicsServer3D.body_get_state(_rid[i], PhysicsServer3D.BODY_STATE_TRANSFORM)
			_echt_bild.dazu(t.basis, t.origin, _e_farbe[i])
	_echt_bild.fertig()
	# Mitte und Halbmesser des Sturms je Höhe einmal vorrechnen
	var mx := PackedFloat32Array()
	var mz := PackedFloat32Array()
	var mr := PackedFloat32Array()
	mx.resize(34)
	mz.resize(34)
	mr.resize(34)
	for j in 34:
		var yy := sturm.h * j / 32.0
		var c := sturm.mitte(yy)
		mx[j] = c.x
		mz[j] = c.y
		mr[j] = sturm.rad(yy)
	var je := 32.0 / sturm.h
	var buf := _einfach_bild.puffer
	var n := 0
	var ab := exp(-3.5 * dt)
	var auf := sturm.h * 0.13
	einfach = 0
	for i in max_einfach:
		var art := _art[i]
		if art == 0:
			continue
		var o := _ort[i]
		var verdeckt := false
		_uhr[i] += dt
		if art == KREIS:
			o.y += auf * dt * (0.6 + _k[i] * 0.3)
			_ort[i] = o
			if o.y > sturm.h * 0.93:
				_art[i] = FLUG
				var q := _w[i]
				var v0 := sturm.krone * 1.6
				_v[i] = Vector3(sin(q) * v0, 3.0, -cos(q) * v0)
				_ort[i] = Vector3(mx[30] + cos(q) * mr[30], o.y, mz[30] + sin(q) * mr[30])
				continue
			var f := o.y * je
			var a := int(f)
			f -= a
			var r := lerpf(mr[a], mr[a + 1], f)
			_w[i] -= dt * (26.0 / (r + 4.0) + 1.0)
			r = r * _k[i] + sturm.fuss * 0.5
			_v[i] *= ab
			o = Vector3(lerpf(mx[a], mx[a + 1], f) + cos(_w[i]) * r, o.y, lerpf(mz[a], mz[a + 1], f) + sin(_w[i]) * r) + _v[i]
			_dreh[i] += dt * 5.0
			# Vor dem Gesicht werden Trümmer klein, damit man es immer sieht
			verdeckt = f + a > 13.0 and f + a < 23.0 and sin(_w[i]) > 0.25
			einfach += 1
		elif art == FLUG:
			_v[i].y -= 30.0 * dt
			o += _v[i] * dt
			_dreh[i] += dt * 11.0
			einfach += 1
			if o.y < 0.4:
				o.y = 0.4
				if _v[i].y < -9.0:
					_v[i] = Vector3(_v[i].x * 0.55, -_v[i].y * 0.35, _v[i].z * 0.55)
				else:
					_art[i] = LIEGT
					_uhr[i] = 0.0
			elif _groesse[i] > 0.6 and _uhr[i] < 1.5 and (i + Engine.get_process_frames()) % 2 == 0 and stadt.treffer(o, 1.0):
				_v[i] = Vector3(-_v[i].x * 0.25, 6.0, -_v[i].z * 0.25)
				_uhr[i] = 2.0
			_ort[i] = o
		elif _uhr[i] > 6.0:
			_art[i] = 0
			continue
		var gr := _groesse[i] * (minf(1.0, (6.0 - _uhr[i]) * 2.0) if art == LIEGT else 1.0)
		if verdeckt:
			gr *= 0.3
		var cs := cos(_dreh[i]) * gr
		var sn := sin(_dreh[i]) * gr
		var g2 := 1.0 / maxf(gr, 0.01)
		var p := n * 16
		buf[p] = cs
		buf[p + 1] = sn * sn * g2
		buf[p + 2] = sn * cs * g2
		buf[p + 3] = o.x
		buf[p + 4] = 0.0
		buf[p + 5] = cs
		buf[p + 6] = -sn
		buf[p + 7] = o.y
		buf[p + 8] = -sn
		buf[p + 9] = cs * sn * g2
		buf[p + 10] = cs * cs * g2
		buf[p + 11] = o.z
		var c2 := _farbe[i]
		buf[p + 12] = c2.r
		buf[p + 13] = c2.g
		buf[p + 14] = c2.b
		n += 1
	_einfach_bild.puffer = buf
	_einfach_bild.voll = n
	_einfach_bild.fertig()
