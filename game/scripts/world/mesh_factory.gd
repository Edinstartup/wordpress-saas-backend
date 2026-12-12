class_name MeshFactory
extends RefCounted
## Procedural meshes with cartoon bevels (rounded boxes, rounded cylinders),
## cached by dimensions so identical platforms share one mesh resource.

static var _cache: Dictionary = {}


static func rounded_box(size: Vector3, radius: float = 0.18, segs: int = 3) -> ArrayMesh:
	var r: float = minf(radius, minf(size.x, minf(size.y, size.z)) * 0.45)
	var key: String = "rb_%.2f_%.2f_%.2f_%.2f_%d" % [size.x, size.y, size.z, r, segs]
	if _cache.has(key):
		return _cache[key]
	var half: Vector3 = size * 0.5
	var inner: Vector3 = half - Vector3(r, r, r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Samples along an axis: corner region subdivided, flat middle as one span.
	var axis_samples := func(h: float, inn: float) -> PackedFloat32Array:
		var a := PackedFloat32Array()
		for k: int in segs + 1:
			a.append(-h + (h - inn) * float(k) / float(segs))
		for k: int in range(0, segs + 1):
			a.append(inn + (h - inn) * float(k) / float(segs))
		return a
	var xs: PackedFloat32Array = axis_samples.call(half.x, inner.x)
	var ys: PackedFloat32Array = axis_samples.call(half.y, inner.y)
	var zs: PackedFloat32Array = axis_samples.call(half.z, inner.z)
	# 6 faces: (normal axis, sign, u samples, v samples)
	var faces: Array = [
		[0, 1.0, zs, ys], [0, -1.0, zs, ys],
		[1, 1.0, xs, zs], [1, -1.0, xs, zs],
		[2, 1.0, xs, ys], [2, -1.0, xs, ys],
	]
	for f: Array in faces:
		var ax: int = f[0]
		var sgn: float = f[1]
		var us: PackedFloat32Array = f[2]
		var vs: PackedFloat32Array = f[3]
		for i: int in us.size() - 1:
			for j: int in vs.size() - 1:
				var quad: Array[Vector3] = []
				for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
					var p := Vector3.ZERO
					var u: float = us[c.x]
					var v: float = vs[c.y]
					match ax:
						0: p = Vector3(half.x * sgn, v, u)
						1: p = Vector3(u, half.y * sgn, v)
						2: p = Vector3(u, v, half.z * sgn)
					quad.append(p)
				var verts: Array[Vector3] = []
				var norms: Array[Vector3] = []
				for p: Vector3 in quad:
					var q: Vector3 = p.clamp(-inner, inner)
					var d: Vector3 = p - q
					var n: Vector3 = d.normalized() if d.length() > 0.0001 else Vector3.ZERO
					verts.append(q + n * r)
					norms.append(n)
				# Winding so faces point outward.
				var order: Array[int] = [0, 1, 2, 0, 2, 3]
				var e1: Vector3 = verts[1] - verts[0]
				var e2: Vector3 = verts[2] - verts[0]
				var face_n: Vector3 = Vector3.ZERO
				face_n[ax] = sgn
				if e1.cross(e2).dot(face_n) > 0.0:
					order = [0, 2, 1, 0, 3, 2]
				for idx: int in order:
					st.set_normal(norms[idx])
					st.set_uv(Vector2(verts[idx].x + verts[idx].y, verts[idx].z + verts[idx].y) * 0.5)
					st.add_vertex(verts[idx])
	st.index()
	var mesh: ArrayMesh = st.commit()
	_cache[key] = mesh
	return mesh


static func rounded_cylinder(radius: float, height: float, bevel: float = 0.15, sides: int = 24) -> ArrayMesh:
	var key: String = "rc_%.2f_%.2f_%.2f_%d" % [radius, height, bevel, sides]
	if _cache.has(key):
		return _cache[key]
	var b: float = minf(bevel, minf(radius * 0.5, height * 0.45))
	# Profile from bottom centre to top centre: (r, y, normal_r, normal_y)
	var prof: Array = []
	prof.append([0.0, 0.0, 0.0, -1.0])
	var steps: int = 3
	for k: int in steps + 1:
		var a: float = PI * 0.5 * float(k) / float(steps)
		prof.append([radius - b + sin(a) * b, b - cos(a) * b, sin(a), -cos(a)])
	for k: int in steps + 1:
		var a: float = PI * 0.5 * float(k) / float(steps)
		prof.append([radius - b + cos(a) * b, height - b + sin(a) * b, cos(a), sin(a)])
	prof.append([0.0, height, 0.0, 1.0])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: int in sides:
		var a0: float = TAU * float(s) / float(sides)
		var a1: float = TAU * float(s + 1) / float(sides)
		for k: int in prof.size() - 1:
			var p0: Array = prof[k]
			var p1: Array = prof[k + 1]
			var pts: Array = [[p0, a0], [p0, a1], [p1, a1], [p1, a0]]
			var vs: Array[Vector3] = []
			var ns: Array[Vector3] = []
			for e: Array in pts:
				var pr: Array = e[0]
				var ang: float = e[1]
				vs.append(Vector3(cos(ang) * float(pr[0]), float(pr[1]), sin(ang) * float(pr[0])))
				ns.append(Vector3(cos(ang) * float(pr[2]), float(pr[3]), sin(ang) * float(pr[2])).normalized())
			for idx: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(ns[idx])
				st.set_uv(Vector2(float(idx), vs[idx].y))
				st.add_vertex(vs[idx])
	st.index()
	var mesh: ArrayMesh = st.commit()
	_cache[key] = mesh
	return mesh


static func clear_cache() -> void:
	_cache.clear()
