extends RefCounted
## Spatial callers use one instance group per block/material, not per facade piece.
const SURFACE := preload("res://assets/city/foundry_surface_pack.png")
const DUSK_FIELD := preload("res://assets/city/dusk/dusk_road_field.png")
const ASPHALT := preload("res://assets/city/road_grit.gdshader")
const CITY_SURFACE := preload("res://assets/city/city_surface.gdshader")
const ASPHALT_SCAN := preload("res://assets/city/materials/asphalt.png")
const CONCRETE_SCAN := preload("res://assets/city/materials/concrete.png")
const PAVER_SCAN := preload("res://assets/city/materials/pavers.png")
const METAL_SCAN := preload("res://assets/city/materials/metal.png")
const MASONRY_SCAN := preload("res://assets/city/materials/masonry.png")
const GRAVEL_SCAN := preload("res://assets/city/materials/gravel.png")
const PALETTES := ["metal","masonry","cast","cast","cast"]
const GRASS_SCAN := preload("res://assets/city/materials/grass.png")
const SCANS := {
    "stone":CONCRETE_SCAN,"cast":CONCRETE_SCAN,"metal":METAL_SCAN,"masonry":MASONRY_SCAN,
    "grass":GRASS_SCAN,"ground":GRAVEL_SCAN,"shop_cast":CONCRETE_SCAN,"shop_metal":METAL_SCAN,
    "shop_smooth":CONCRETE_SCAN,"shop_block":MASONRY_SCAN
}
static var meshes := {}
static var dusk_enabled := false

static func _mesh(material: String, glow: bool) -> BoxMesh:
    var key := material if not glow else "glow"
    if meshes.has(key):
        return meshes[key]
    var mesh := BoxMesh.new()
    mesh.size = Vector3.ONE
    if (material=="asphalt" or SCANS.has(material)) and not glow:
        var mat := ShaderMaterial.new()
        mat.shader = ASPHALT if material=="asphalt" else CITY_SURFACE
        mat.set_shader_parameter("surface_pack",SURFACE)
        mat.set_shader_parameter("dusk_road_field",DUSK_FIELD)
        mat.set_shader_parameter("dusk_mix",float(dusk_enabled))
        if material=="asphalt":
            mat.set_shader_parameter("scan_asphalt",ASPHALT_SCAN)
        else:
            mat.set_shader_parameter("scan_wall",SCANS[material])
            mat.set_shader_parameter("scan_pavers",PAVER_SCAN)
            mat.set_shader_parameter("scan_gravel",GRASS_SCAN if material=="grass" else GRAVEL_SCAN)
            mat.set_shader_parameter("bare_ground",material in ["ground","grass"])
            mat.set_shader_parameter("interior",material.begins_with("shop_"))
            mat.set_shader_parameter("wall_period",{
                "cast":8.1,"masonry":4.25,"metal":6.7,"shop_metal":3.7,"shop_smooth":3.2,
                "shop_cast":4.4,"shop_block":3.8
            }.get(material,5.6))
            mat.set_shader_parameter("wall_strength",.43 if material=="shop_smooth" else .64)
            mat.set_shader_parameter("material_metal",.37 if material.ends_with("metal") else 0.)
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

static func material_for(material: String) -> Material:
    return _mesh(material,false).material

static func set_dusk(active: bool) -> void:
    dusk_enabled = active
    for key in meshes:
        if key=="asphalt" or SCANS.has(key):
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
