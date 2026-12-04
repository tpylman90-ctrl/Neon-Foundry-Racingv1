extends RefCounted
## Spatial callers use one instance group per block/material, not per facade piece.
const SURFACE := preload("res://assets/city/foundry_surface_pack.png")
const DUSK_FIELD := preload("res://assets/city/dusk/dusk_road_field.png")
const ASPHALT := preload("res://assets/city/road_grit.gdshader")
const STONE := preload("res://assets/city/block_material.gdshader")
static var meshes := {}
static var dusk_enabled := false

static func _mesh(material: String, glow: bool) -> BoxMesh:
    var key := material if not glow else "glow"
    if meshes.has(key):
        return meshes[key]
    var mesh := BoxMesh.new()
    mesh.size = Vector3.ONE
    if material in ["asphalt","stone"] and not glow:
        var mat := ShaderMaterial.new()
        mat.shader = ASPHALT if material=="asphalt" else STONE
        mat.set_shader_parameter("surface_pack",SURFACE)
        mat.set_shader_parameter("dusk_road_field",DUSK_FIELD)
        mat.set_shader_parameter("dusk_mix",float(dusk_enabled))
        mesh.material = mat
    else:
        var mat := StandardMaterial3D.new()
        mat.vertex_color_use_as_albedo = true
        mat.roughness = .86
        if glow:
            mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mesh.material = mat
    meshes[key] = mesh
    return mesh

static func set_dusk(active: bool) -> void:
    dusk_enabled = active
    for key in ["asphalt","stone"]:
        if meshes.has(key):
            var mat := (meshes[key] as BoxMesh).material as ShaderMaterial
            mat.set_shader_parameter("dusk_mix",float(active))

static func add(items: Array, center: Vector3, dimensions: Vector3, color: Color, basis: Basis = Basis.IDENTITY) -> void:
    items.append([Transform3D(basis.scaled_local(dimensions),center),color])

static func build(parent: Node3D, items: Array, title: String, glow: bool = false, material: String = "flat") -> MultiMeshInstance3D:
    if items.is_empty():
        return null
    var mesh := _mesh(material,glow)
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
