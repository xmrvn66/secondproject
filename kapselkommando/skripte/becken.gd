class_name Becken
extends Node3D
## Greifbecken: hoechstens 80 Kugeln mit echter Physik, ein Kran, gezeichnet in einem Aufruf.

signal gegriffen(art: String, menge: int, dreifach: bool)

const MAX_KAPSELN := 80
const R := 0.5
const BX := 4.8
const BZ := 3.3
const GRIFF_WEITE := 1.35
const GRIFF_MENGE := 5
const ROT := "#ff4d4d"
const GRUEN := "#3fbf5a"
const BLAU := "#2fa8ff"
## Reihenfolge = Feld im Symbolbild. Wert = [Farbe, Haeufigkeit]
const ARTEN := {
	"tempo": [ROT, 2.6], "wucht": [ROT, 2.4], "streu": [ROT, 1.4], "durch": [ROT, 1.6],
	"mann": [GRUEN, 2.4], "panzer": [GRUEN, 1.3], "flug": [GRUEN, 1.3], "eis": [BLAU, 1.6],
	"blitz": [BLAU, 1.6], "bombe": ["#3a3f52", 1.4], "herz": ["#ff8b2b", 1.6], "muenz": ["#ffc21f", 1.8],
}

var kapseln: Array[RigidBody3D] = []
var _arten: Array = ARTEN.keys()
var _mm: MultiMesh
var _kran: Node3D
var _finger: Array[Node3D] = []
var _kamera: Camera3D
var _form := SphereShape3D.new()
var _stoff := PhysicsMaterial.new()
var _phase := "frei"
var _t := 0.0
var _hand: Array[RigidBody3D] = []
var _ziel := Vector3.ZERO
var _ruhe := 0.0  # Sekunden seit der letzten Beruehrung
var selbst := false  # Kran greift allein, wenn niemand spielt


func _ready() -> void:
	_form.radius = R
	_stoff.bounce = 0.2
	_stoff.friction = 0.4
	var u := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#2c2450")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#cfc4ff")
	e.ambient_light_energy = 0.8
	u.environment = e
	add_child(u)
	var l := DirectionalLight3D.new()
	l.light_color = Color("#fff0d8")
	l.light_energy = 1.1
	l.rotation_degrees = Vector3(-64, -32, 0)
	l.shadow_enabled = true
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	l.directional_shadow_max_distance = 40.0
	add_child(l)
	_kamera = Camera3D.new()
	_kamera.keep_aspect = Camera3D.KEEP_WIDTH
	_kamera.fov = 38.0
	add_child(_kamera)
	_kamera.position = Vector3(0, 15.6, 8.6)
	_kamera.look_at(Vector3(0, 0, 0.35))
	Bau.figur(self, [
		["box", "#6a55b8", Vector3(0, -0.25, 0), Vector3(BX * 2, 0.5, BZ * 2)],
		["box", "#2f7d47", Vector3(0, 0.6, -BZ - 0.25), Vector3(BX * 2 + 1, 2.2, 0.5)],
		["box", "#2f7d47", Vector3(-BX - 0.25, 0.6, 0), Vector3(0.5, 2.2, BZ * 2)],
		["box", "#2f7d47", Vector3(BX + 0.25, 0.6, 0), Vector3(0.5, 2.2, BZ * 2)],
		["box", "#ffc21f", Vector3(0, 0.1, BZ + 0.25), Vector3(BX * 2 + 1, 1.2, 0.5)],
	])
	for w: Array in [
		[Vector3(0, -1, 0), Vector3(14, 2, 12)],
		[Vector3(0, 6, -BZ - 1), Vector3(14, 16, 2)], [Vector3(0, 6, BZ + 1), Vector3(14, 16, 2)],
		[Vector3(-BX - 1, 6, 0), Vector3(2, 16, 12)], [Vector3(BX + 1, 6, 0), Vector3(2, 16, 12)],
	]:
		var k := StaticBody3D.new()
		var s := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = w[1]
		s.shape = b
		k.position = w[0]
		k.add_child(s)
		add_child(k)
	var kugel := SphereMesh.new()
	kugel.radius = R
	kugel.height = R * 2
	kugel.radial_segments = 20
	kugel.rings = 10
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shader/kapsel.gdshader")
	mat.set_shader_parameter("symbole", preload("res://bilder/symbole.png"))
	_mm = Bau.vielfach(self, kugel, MAX_KAPSELN, mat, true)
	(get_child(-1) as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_baue_kran()


func _baue_kran() -> void:
	_kran = Node3D.new()
	add_child(_kran)
	Bau.figur(_kran, [
		["rolle", "#dfe6f2", Vector3(0, 7.2, 0), Vector3(0.1, 0.1, 14)],
		["rolle", "#ff4d4d", Vector3(0, 0.28, 0), Vector3(0.55, 0.68, 0.56)],
	])
	for i in 4:
		var p := Node3D.new()
		p.rotation.y = i * PI / 2 + PI / 4
		_kran.add_child(p)
		var f := Bau.figur(p, [
			["box", "#dfe6f2", Vector3(0, -0.42, 0), Vector3(0.17, 0.96, 0.24)],
			["box", "#dfe6f2", Vector3(-0.17, -1.06, 0), Vector3(0.17, 0.62, 0.24), Vector3(0, 0, -0.6)],
		])
		f.position.x = 0.55
		_finger.append(f)
	_kran.position.y = 2.6


func neu(ort := Vector3.INF, art := "") -> void:
	if kapseln.size() >= MAX_KAPSELN:
		return
	var k := RigidBody3D.new()
	var s := CollisionShape3D.new()
	s.shape = _form
	k.add_child(s)
	k.physics_material_override = _stoff
	k.linear_damp = 0.2
	k.angular_damp = 1.5
	k.set_meta("art", art if art else _zufall())
	k.position = ort if ort != Vector3.INF else Vector3(randf_range(-BX + 1, BX - 1), randf_range(4, 9), randf_range(-BZ + 1, BZ - 1))
	add_child(k)
	kapseln.append(k)


func fuellen(n: int) -> void:
	while kapseln.size() < mini(n, MAX_KAPSELN):
		neu()


func _zufall() -> String:
	var summe := 0.0
	for a: String in _arten:
		summe += ARTEN[a][1]
	var w := randf() * summe
	for a: String in _arten:
		w -= ARTEN[a][1]
		if w < 0.0:
			return a
	return "tempo"


func zeigen(punkt: Vector2) -> void:
	_ruhe = 0.0
	var a := _kamera.project_ray_origin(punkt)
	var r := _kamera.project_ray_normal(punkt)
	var p := a + r * ((0.7 - a.y) / r.y)
	_ziel = Vector3(clampf(p.x, -BX + 0.6, BX - 0.6), 0, clampf(p.z, -BZ + 0.5, BZ - 0.5))


func loslassen() -> void:
	_ruhe = 0.0
	if _phase == "frei":
		_phase = "runter"
		_t = 0.0
		Ton.spiel("kran")


func _physics_process(dt: float) -> void:
	_t += dt
	_ruhe += dt
	if selbst and _phase == "frei" and _ruhe > 2.0 and _t > 0.7 and not kapseln.is_empty():
		var ruhe := _ruhe
		_ziel = kapseln.pick_random().position * Vector3(1, 0, 1)
		_kran.position.x = _ziel.x
		_kran.position.z = _ziel.z
		loslassen()
		_ruhe = ruhe
	_kran.position.x = lerpf(_kran.position.x, _ziel.x, 0.4)
	_kran.position.z = lerpf(_kran.position.z, _ziel.z, 0.4)
	var auf := 0.62
	match _phase:
		"frei":
			_kran.position.y = lerpf(_kran.position.y, 2.9, 0.3)
		"runter":
			_kran.position.y = lerpf(2.9, 1.5, minf(1.0, _t / 0.15))
			if _t > 0.15:
				_packen()
				_phase = "zu"
				_t = 0.0
		"zu":
			auf = 0.1
			if _t > 0.1:
				_phase = "hoch"
				_t = 0.0
		"hoch":
			auf = 0.1
			_kran.position.y = lerpf(1.5, 8.5, pow(minf(1.0, _t / 0.28), 2.0))
			if _t > 0.28:
				_auswerten()
				_phase = "frei"
				_t = 0.0
				_kran.position.y = 5.0
	for f in _finger:
		f.rotation.z = lerpf(f.rotation.z, auf, 0.4)
	for i in _hand.size():
		var w := i * TAU / _hand.size()
		var weit := 0.45 if _hand.size() > 1 else 0.0
		_hand[i].position = _kran.position + Vector3(cos(w) * weit, -0.85, sin(w) * weit)


func _packen() -> void:
	var nah: Array[RigidBody3D] = []
	for k in kapseln:
		if Vector2(k.position.x - _kran.position.x, k.position.z - _kran.position.z).length() < GRIFF_WEITE:
			nah.append(k)
	nah.sort_custom(func(a: RigidBody3D, b: RigidBody3D) -> bool: return a.position.y > b.position.y)
	_hand.assign(nah.slice(0, GRIFF_MENGE))
	for k in _hand:
		k.freeze = true
		k.collision_layer = 0
		k.collision_mask = 0
	if not _hand.is_empty():
		Input.vibrate_handheld(18)


func _auswerten() -> void:
	var farben := {}
	for k in _hand:
		var f: String = ARTEN[k.get_meta("art")][0]
		farben[f] = farben.get(f, 0) + 1
	for k in _hand:
		var art: String = k.get_meta("art")
		var drei: bool = farben[ARTEN[art][0]] >= 3
		gegriffen.emit(art, 2 if drei else 1, drei)
		kapseln.erase(k)
		k.queue_free()
	if not _hand.is_empty():
		Ton.spiel("griff", 0.0, 1.0 + _hand.size() * 0.06)
	_hand.clear()


func _process(_dt: float) -> void:
	for i in kapseln.size():
		var k := kapseln[i]
		var art: String = k.get_meta("art")
		var f := Color(str(ARTEN[art][0])).srgb_to_linear()
		_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, k.position))
		_mm.set_instance_custom_data(i, Color(f.r, f.g, f.b, _arten.find(art)))
	_mm.visible_instance_count = kapseln.size()


func bildort(ort: Vector3) -> Vector2:
	return _kamera.unproject_position(ort)
