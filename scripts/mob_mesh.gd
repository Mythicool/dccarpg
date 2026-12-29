extends Node3D
## Geometry helpers for small skinned creatures. Color, bone ID + weight (UV)
## and material response (UV2) travel with the indexed mesh.

const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
var _size := 1.
var _st: SurfaceTool
var _offset := 0
var _joint := 0

func _begin_mesh() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_offset = 0

func _end_mesh() -> ArrayMesh:
	_st.generate_normals()
	var mesh := _st.commit()
	_st = null
	return mesh

func _attach(label: String, mesh: ArrayMesh, material: ShaderMaterial, margin: float) -> void:
	var body := MeshInstance3D.new()
	body.name = label
	body.mesh = mesh
	body.material_override = material
	body.extra_cull_margin = margin
	add_child(body)

func _part(id: int, sheen := 0., glow := 0.) -> void:
	_joint = id
	_st.set_uv2(Vector2(sheen,glow))

func _face(a: int,b: int,c: int) -> void:
	_st.add_index(a)
	_st.add_index(b)
	_st.add_index(c)

# Join elliptical cross sections. Parallel transport keeps the tail bands aligned.
func _sweep(points: Array, radii: Array, colors: Variant, sides := 8, weights := [], axis := X) -> void:
	var u := axis
	for i in points.size():
		var t: Vector3 = (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		if absf(u.dot(t)) > .99:
			u = Y if absf(t.y) < .99 else Z
		u = (u-t*u.dot(t)).normalized()
		var v := u.cross(t)
		var r: Vector2 = radii[i] if radii[i] is Vector2 else Vector2.ONE*radii[i]
		_st.set_uv(Vector2(_joint,1. if weights.is_empty() else weights[i]))
		_st.set_color(colors[i] if colors is Array else colors)
		for j in sides:
			var a := TAU*j/sides
			_st.add_vertex((points[i]+u*cos(a)*r.x+v*sin(a)*r.y)*_size)
			if i:
				var l := _offset+(i-1)*sides+j
				var h := _offset+(i-1)*sides+(j+1)%sides
				_face(l,h,l+sides)
				_face(h,h+sides,l+sides)
	var last := _offset+(points.size()-1)*sides
	for j in range(1,sides-1):
		_face(_offset,_offset+j+1,_offset+j)
		_face(last,last+j,last+j+1)
	_offset += sides*points.size()

func _oval(center: Vector3, size: Vector3, color: Color, sides := 8, rows := 5) -> void:
	var points := []
	var radii := []
	for i in rows:
		var a := .15+(PI-.3)*i/(rows-1)
		points.append(center-Y*size.y*cos(a))
		radii.append(Vector2(size.x,size.z)*sin(a))
	_sweep(points,radii,color,sides)
