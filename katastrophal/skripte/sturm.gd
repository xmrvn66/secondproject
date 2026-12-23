class_name Sturm
extends Node3D
## Der Tornado: Trichter, Staub, Flammen, Windbahnen und Gesicht.

const STUFEN := [
	{h = 9.0, fuss = 0.6, krone = 3.2, sog = 6.0, tempo = 9.0},
	{h = 17.0, fuss = 1.1, krone = 6.0, sog = 11.0, tempo = 12.0},
	{h = 34.0, fuss = 2.2, krone = 12.5, sog = 20.0, tempo = 17.0},
	{h = 44.0, fuss = 3.0, krone = 16.5, sog = 26.0, tempo = 20.0},
]

var h := 9.0
var fuss := 0.6
var krone := 3.2
var sog := 6.0
var tempo := 9.0
var zeit := 0.0
var fahrt := Vector3.ZERO
var neigung := Vector2.ZERO
var grimm := 0.0

var _watte: MultiMeshInstance3D
var _flammen: MultiMeshInstance3D
var _mat: ShaderMaterial
var _mat_f: ShaderMaterial
var _bahnen: Array[MeshInstance3D] = []
var _gesicht := Node3D.new()
var _pupillen: Array[Node3D] = []
var _brauen: Array[Node3D] = []
var _tuch: MeshInstance3D
var _zipfel: Array[MeshInstance3D] = []


func _ready() -> void:
	var sh: Shader = load("res://shader/sturm.gdshader")
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat_f = ShaderMaterial.new()
	_mat_f.shader = sh
	_mat_f.set_shader_parameter("flamme", true)
	_watte = _kreis(Bau.form("kug"), _mat)
	_flammen = _kreis(Bau.form("keg"), _mat_f)
	var wm := StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.albedo_color = Color(1, 1, 1)
	for i in 16:
		var b := MeshInstance3D.new()
		b.mesh = _bogen(randf_range(0.8, 2.3))
		b.material_override = wm
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.set_meta("t", randf_range(0.05, 0.85))
		b.set_meta("k", randf_range(1.2, 1.6))
		add_child(b)
		_bahnen.append(b)
	_baue_gesicht()


func _kreis(m: Mesh, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = m
	mm.custom_aabb = AABB(Vector3(-80, -5, -80), Vector3(160, 90, 160))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func menge(watte: int, flammen: int) -> void:
	for paar: Array in [[_watte.multimesh, watte, false], [_flammen.multimesh, flammen, true]]:
		var mm: MultiMesh = paar[0]
		mm.instance_count = paar[1]
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D())
			var t := pow((i + randf()) / float(mm.instance_count), 0.8)
			if not paar[2] and i % 5 == 0:
				t = -randf_range(0.01, 1.0)
			mm.set_instance_custom_data(i, Color(randf() * TAU, t, randf(), randf_range(0.7, 1.25)))


func stufe(n: int, sofort := false) -> void:
	var s: Dictionary = STUFEN[n]
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k: String in s:
		if sofort:
			set(k, s[k])
		else:
			tw.tween_property(self, k, s[k], 0.9)
	if sofort:
		tw.kill()


func stimmung(dunkel: Color, hell: Color, hitze: float) -> void:
	_mat.set_shader_parameter("dunkel", dunkel)
	_mat.set_shader_parameter("hell", hell)
	_mat.set_shader_parameter("hitze", hitze)


## Halbmesser und Mitte in einer Höhe, dieselbe Formel wie im Shader
func rad(y: float) -> float:
	var t := clampf(y / h, 0.0, 1.0)
	return fuss + (krone - fuss) * (t * 0.45 + t * t * 0.55)


func mitte(y: float) -> Vector2:
	var t := clampf(y / h, 0.0, 1.0)
	return Vector2(position.x, position.z) + Vector2(sin(t * 3.2 - zeit * 1.3) * 0.2, cos(t * 2.6 - zeit) * 0.1) * krone * t + neigung * t * t


func lauf(dt: float, wunsch: Vector2) -> void:
	zeit += dt
	fahrt = fahrt.lerp(Vector3(wunsch.x, 0, wunsch.y) * tempo, minf(1.0, dt * 4.0))
	position += fahrt * dt
	neigung = neigung.lerp(-Vector2(fahrt.x, fahrt.z) / tempo * krone * 0.35, minf(1.0, dt * 3.0))
	for m: ShaderMaterial in [_mat, _mat_f]:
		m.set_shader_parameter("zeit", zeit)
		m.set_shader_parameter("hoch", h)
		m.set_shader_parameter("fuss", fuss)
		m.set_shader_parameter("krone", krone)
		m.set_shader_parameter("neigung", neigung)
	for b in _bahnen:
		var y: float = b.get_meta("t") * h
		var r: float = rad(y) * b.get_meta("k") + fuss * 0.5
		var c := mitte(y)
		b.position = Vector3(c.x - position.x, y, c.y - position.z)
		b.rotation.y = zeit * 6.0 / sqrt(r + 0.5) + y * 7.0
		b.scale = Vector3(r, r, r)
	_zeige_gesicht()


func _bogen(laenge: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 18
	for i in n:
		var a0 := laenge * i / n
		var a1 := laenge * (i + 1) / n
		var d0 := 0.012 * sin(PI * i / n)
		var d1 := 0.012 * sin(PI * (i + 1) / n)
		var p0 := Vector3(cos(a0), 0, sin(a0))
		var p1 := Vector3(cos(a1), 0, sin(a1))
		var u := Vector3.UP
		for v: Vector3 in [p0 - u * d0, p0 + u * d0, p1 + u * d1, p0 - u * d0, p1 + u * d1, p1 - u * d1,
				p0 - u * d0, p1 + u * d1, p0 + u * d0, p0 - u * d0, p1 - u * d1, p1 + u * d1]:
			st.add_vertex(v)
	return st.commit()


func _farbe(c: Color, matt := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	if matt:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _teil(m: Mesh, c: Color, eltern: Node3D, matt := false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = _farbe(c, matt)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(n)
	return n


func _baue_gesicht() -> void:
	add_child(_gesicht)
	var kugel := SphereMesh.new()
	kugel.radius = 1.0
	kugel.height = 2.0
	kugel.radial_segments = 24
	kugel.rings = 12
	for d: float in [-1.0, 1.0]:
		var a := _teil(kugel, Color.WHITE, _gesicht, true)
		a.position = Vector3(d * 1.12, 0, 0)
		a.scale = Vector3(1, 1.08, 0.5)
		var p := _teil(kugel, Color("241a35"), _gesicht)
		p.scale = Vector3(0.48, 0.54, 0.2)
		p.set_meta("d", d)
		_pupillen.append(p)
		var b := _teil(BoxMesh.new(), Color("241a35"), _gesicht)
		b.scale = Vector3(1.6, 0.3, 0.3)
		b.position = Vector3(d * 1.2, 1.2, 0.4)
		b.set_meta("d", d)
		_brauen.append(b)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.82
	ring.outer_radius = 1.12
	ring.rings = 28
	ring.ring_segments = 8
	_tuch = _teil(ring, Color("d62839"), self)
	for i in 7:
		_zipfel.append(_teil(BoxMesh.new(), Color("d62839"), self))


func _zeige_gesicht() -> void:
	var y := h * 0.56
	var r := rad(y)
	var c := mitte(y)
	_gesicht.position = Vector3(c.x - position.x, y, c.y - position.z + r * 1.12)
	_gesicht.rotation.x = -0.25
	_gesicht.scale = Vector3.ONE * r * 0.34
	var blick := Vector2(fahrt.x, fahrt.z) / tempo
	for p in _pupillen:
		p.position = Vector3(p.get_meta("d") * 1.05 + blick.x * 0.3, -blick.y * 0.14, 0.45)
	for b in _brauen:
		b.visible = grimm > 0.05
		b.rotation.z = b.get_meta("d") * grimm * 0.5
	y = h * 0.36
	r = rad(y) * 1.1
	c = mitte(y)
	var o := Vector3(c.x - position.x, y, c.y - position.z)
	_tuch.position = o
	_tuch.scale = Vector3(r, r * 1.5, r)
	for i in _zipfel.size():
		var z := _zipfel[i]
		var w := sin(zeit * 9.0 - i * 0.9) * 0.14 * i / 3.0
		z.position = o + Vector3(r * (1.0 + i * 0.17), r * w, r * 0.3)
		z.scale = Vector3(r * 0.2, r * (0.36 - i * 0.02), r * 0.1)
