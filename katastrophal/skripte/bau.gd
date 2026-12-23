class_name Bau
extends RefCounted
## Baut Netze aus Grundformen und zeichnet viele gleiche Stücke in einem Rutsch.

const HOLZ: Array[Color] = [Color("e4572e"), Color("f2b134"), Color("2e9cca"), Color("f6e7cb"), Color("5dae5b"), Color("e58fb0")]
const TON := Color(1, 1, 1, 0) ## Platzhalter: nimmt die Farbe des einzelnen Stücks


## Teile: [Form, Farbe, Ort, Maß] mit Form "box", "kug", "cyl", "keg", "rad" oder "dach"
static func netz(teile: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t: Array in teile:
		var m := form(t[0])
		var b := Basis.from_scale(t[3])
		if t[0] == "rad":
			b = Basis(Vector3.RIGHT, PI / 2) * b
		var arr := m.get_mesh_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var nb := b.inverse().transposed()
		for i: int in arr[Mesh.ARRAY_INDEX]:
			st.set_color(t[1])
			st.set_normal((nb * n[i]).normalized())
			st.add_vertex(b * v[i] + t[2])
	st.index()
	return st.commit()


static func form(art: String) -> PrimitiveMesh:
	if art == "kug":
		var k := SphereMesh.new()
		k.radius = 1.0
		k.height = 2.0
		k.radial_segments = 10
		k.rings = 5
		return k
	if art == "cyl" or art == "keg" or art == "rad":
		var c := CylinderMesh.new()
		c.top_radius = 0.0 if art == "keg" else 1.0
		c.bottom_radius = 1.0
		c.height = 1.0
		c.radial_segments = 10
		c.rings = 0
		return c
	if art == "dach":
		return PrismMesh.new()
	return BoxMesh.new()


static func klotz() -> ArrayMesh:
	# Quader mit gebrochenen Kanten: sechs Flächen und zwölf schmale Schrägen
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(TON)
	var a := 0.49
	var b := 0.41
	var achsen := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var viereck := func(p: Array, n: Vector3) -> void:
		if (p[1] - p[0]).cross(p[2] - p[0]).dot(n) > 0.0:
			p.reverse()
		st.set_normal(n)
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(p[i])
	for i in 3:
		var u: Vector3 = achsen[(i + 1) % 3]
		var w: Vector3 = achsen[(i + 2) % 3]
		for s: float in [-1.0, 1.0]:
			var n: Vector3 = achsen[i] * s
			viereck.call([n * a - u * b - w * b, n * a + u * b - w * b, n * a + u * b + w * b, n * a - u * b + w * b], n)
			for s2: float in [-1.0, 1.0]:
				var q := u * s2
				viereck.call([n * a + q * b - w * b, n * b + q * a - w * b, n * b + q * a + w * b, n * a + q * b + w * b], (n + q).normalized())
	return st.commit()


## Viele gleiche Stücke. Der Puffer wird jedes Bild als Ganzes übergeben.
class Haufen:
	extends MultiMeshInstance3D
	var puffer := PackedFloat32Array()
	var voll := 0
	var platz: int

	func _init(netz_: Mesh, mat: Material, anzahl: int, schatten := true) -> void:
		platz = anzahl
		puffer.resize(anzahl * 16)
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data = true
		multimesh.mesh = netz_
		multimesh.instance_count = anzahl
		multimesh.visible_instance_count = 0
		multimesh.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 300, 800))
		material_override = mat
		cast_shadow = SHADOW_CASTING_SETTING_ON if schatten else SHADOW_CASTING_SETTING_OFF

	func leer() -> void:
		voll = 0

	func dazu(b: Basis, o: Vector3, c: Color) -> void:
		if voll < platz:
			setze(voll, b, o, c)
			voll += 1

	## Schreibt ein Stück auf einen festen Platz
	func setze(nr: int, b: Basis, o: Vector3, c: Color) -> void:
		var i := nr * 16
		puffer[i] = b.x.x
		puffer[i + 1] = b.y.x
		puffer[i + 2] = b.z.x
		puffer[i + 3] = o.x
		puffer[i + 4] = b.x.y
		puffer[i + 5] = b.y.y
		puffer[i + 6] = b.z.y
		puffer[i + 7] = o.y
		puffer[i + 8] = b.x.z
		puffer[i + 9] = b.y.z
		puffer[i + 10] = b.z.z
		puffer[i + 11] = o.z
		puffer[i + 12] = c.r
		puffer[i + 13] = c.g
		puffer[i + 14] = c.b
		puffer[i + 15] = c.a

	func weg(nr: int) -> void:
		for i in 12:
			puffer[nr * 16 + i] = 0.0

	func fertig() -> void:
		multimesh.buffer = puffer
		multimesh.visible_instance_count = voll
