class_name Bau
## Setzt Spielzeug aus Grundformen zu einem einzigen Mesh mit Eckpunktfarben zusammen.
## Teil = [Form, Farbe, Position, Masse]. Farbe null = Farbe kommt spaeter von der Instanz.


static func mesh(teile: Array) -> ArrayMesh:
	var punkte := PackedVector3Array()
	var normalen := PackedVector3Array()
	var farben := PackedColorArray()
	var indizes := PackedInt32Array()
	for t: Array in teile:
		var form := _form(t[0], t[3])
		var a := form.get_mesh_arrays()
		var versatz := punkte.size()
		var farbe := Color(1, 1, 1, 0) if t[1] == null else Color(str(t[1])).srgb_to_linear()
		var dreh := Basis.from_euler(t[4]) if t.size() > 4 else Basis.IDENTITY
		for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
			punkte.append(dreh * p + t[2])
			farben.append(farbe)
		for n: Vector3 in a[Mesh.ARRAY_NORMAL]:
			normalen.append(dreh * n)
		for i: int in a[Mesh.ARRAY_INDEX]:
			indizes.append(i + versatz)
	var daten := []
	daten.resize(Mesh.ARRAY_MAX)
	daten[Mesh.ARRAY_VERTEX] = punkte
	daten[Mesh.ARRAY_NORMAL] = normalen
	daten[Mesh.ARRAY_COLOR] = farben
	daten[Mesh.ARRAY_INDEX] = indizes
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten)
	return m


static func _form(art: String, g: Vector3) -> PrimitiveMesh:
	match art:
		"kugel":
			var k := SphereMesh.new()
			k.radius = g.x
			k.height = g.x * 2.0
			k.radial_segments = 14 if g.x < 1.0 else 28
			k.rings = 7 if g.x < 1.0 else 16
			return k
		"rolle":
			var r := CylinderMesh.new()
			r.top_radius = g.x
			r.bottom_radius = g.y
			r.height = g.z
			r.radial_segments = 14
			r.rings = 0
			return r
	var b := BoxMesh.new()
	b.size = g
	return b


static func material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


static func leucht(farbe: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(farbe, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


static func figur(eltern: Node3D, teile: Array) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh(teile)
	i.material_override = material()
	eltern.add_child(i)
	return i


static func vielfach(eltern: Node3D, m: Mesh, anzahl: int, mat: Material, eigen: bool, farbig := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = eigen
	mm.use_colors = farbig
	mm.mesh = m
	mm.instance_count = anzahl
	mm.visible_instance_count = 0
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3(-40, -5, -60), Vector3(80, 60, 90))
	eltern.add_child(i)
	return mm
