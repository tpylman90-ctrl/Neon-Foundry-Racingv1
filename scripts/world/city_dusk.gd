extends Node3D
const KIT := preload("res://assets/city/dusk/Foundry_Dusk_Street_Kit.glb")
const SPILL := preload("res://assets/city/dusk/ion_spill.gdshader")
const GROUND_OFFSET := .061
const VEHICLE_LAYER := 8
var ground_spill: MeshInstance3D
var headlamp: SpotLight3D
var extras: Node3D
var collision: StaticBody3D
var probe: ReflectionProbe
var active := false

func configure(craft: Node3D) -> void:
    extras = KIT.instantiate() as Node3D
    extras.name = "Ion Court and Exchange Transit"
    add_child(extras)
    collision = StaticBody3D.new()
    collision.name = "Dusk roadside collision"
    add_child(collision)
    for p in [Vector3(18.5,2.63,131.7),Vector3(29.2,2.63,131.7),Vector3(18.5,2.63,148.0),Vector3(31.2,2.63,148.)]:
        _box(p,Vector3(.91,5.1,.88))
    _box(Vector3(22.3,1.60,136),Vector3(2.1,2.80,2.12))
    _box(Vector3(22.3,1.60,144.1),Vector3(2.1,2.80,2.12))
    _box(Vector3(-25.83,1.85,316),Vector3(3.2,2.50,26.1))
    _fixture(Vector3(.2,9.4,106.3),Color("#ffc690"),2.7,21.,.70)
    _fixture(Vector3(17.1,5.1,139.2),Color("#ffd3aa"),3.2,20.,.70)
    _fixture(Vector3(-15.0,4.9,314.0),Color("#82e8f1"),3.0,23.,.75)
    for v in craft.find_children("*","MeshInstance3D",true,false):
        if v is MeshInstance3D:
            v.layers = VEHICLE_LAYER
    ground_spill = MeshInstance3D.new()
    ground_spill.name = "Yardbird ion spill"
    var plane := PlaneMesh.new()
    plane.size = Vector2(3.25,4.25)
    ground_spill.mesh = plane
    var sm := ShaderMaterial.new()
    sm.shader = SPILL
    ground_spill.material_override = sm
    ground_spill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ground_spill.layers = VEHICLE_LAYER
    add_child(ground_spill)
    headlamp = SpotLight3D.new()
    headlamp.name = "Yardbird forward projector"
    headlamp.light_color = Color("#fadcac")
    headlamp.light_energy = 2.25
    headlamp.spot_range = 16.
    headlamp.spot_angle = 42.
    headlamp.spot_attenuation = 1.15
    headlamp.shadow_enabled = false
    headlamp.position = Vector3(0,.06,-1.27)
    headlamp.rotation.x = -.26
    craft.add_child(headlamp)
    probe = ReflectionProbe.new()
    probe.name = "Press light reflected on Yardbird"
    probe.position = Vector3(0,2.55,104.)
    probe.size = Vector3(45,22,150)
    probe.max_distance = 88.
    probe.intensity = 1.22
    probe.box_projection = true
    probe.update_mode = ReflectionProbe.UPDATE_ONCE
    probe.enable_shadows = false
    probe.cull_mask = 1
    probe.reflection_mask = VEHICLE_LAYER
    add_child(probe)

func _box(p: Vector3, size: Vector3) -> void:
    var shape := BoxShape3D.new()
    shape.size = size
    var node := CollisionShape3D.new()
    node.shape = shape
    node.position = p
    collision.add_child(node)

func _fixture(p: Vector3, color: Color, watts: float, range_m: float, attenuation: float) -> void:
    var lamp := OmniLight3D.new()
    lamp.position = p
    lamp.light_color = color
    lamp.light_energy = watts
    lamp.omni_range = range_m
    lamp.omni_attenuation = attenuation
    lamp.shadow_enabled = false
    extras.add_child(lamp)

func set_active(on: bool) -> void:
    active = on
    extras.visible = on
    probe.visible = on
    collision.collision_layer = 1 if on else 0
    collision.collision_mask = 1 if on else 0
    headlamp.visible = on
    ground_spill.visible = on

func set_craft_at(p: Vector3, yaw: float, road_height: float) -> void:
    # Only the comparison corridor has a solid underglow surface; no decal flying over water.
    var within := p.z > 17. and p.z < 415. and absf(p.x)<10.3
    ground_spill.visible = active and within
    headlamp.visible = active and p.z>17.
    if ground_spill.visible:
        ground_spill.position = Vector3(p.x,road_height+GROUND_OFFSET,p.z)
        ground_spill.rotation.y = yaw
