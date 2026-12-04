extends RefCounted
## Spatial callers use one instance group per block/material, not per facade piece.
static func add(items: Array, center: Vector3, dimensions: Vector3, color: Color, basis: Basis = Basis.IDENTITY) -> void:
    items.append([Transform3D(basis.scaled_local(dimensions),center),color])

static func build(parent: Node3D, items: Array, title: String, glow: bool = false) -> MultiMeshInstance3D:
    if items.is_empty():
        return null
    var mat := StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo = true
    mat.roughness = .84
    if glow:
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var mesh := BoxMesh.new()
    mesh.size = Vector3.ONE
    mesh.material = mat
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.use_colors = true
    multi.mesh = mesh
    multi.instance_count = items.size()
    for i in items.size():
        multi.set_instance_transform(i,items[i][0])
        multi.set_instance_color(i,items[i][1])
    var view := MultiMeshInstance3D.new()
    view.name = title
    view.multimesh = multi
    view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(view)
    return view

static func solid(parent: Node3D, center: Vector3, dimensions: Vector3, basis: Basis = Basis.IDENTITY) -> void:
    var collider := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collider.shape = shape
    collider.transform = Transform3D(basis,center)
    parent.add_child(collider)
