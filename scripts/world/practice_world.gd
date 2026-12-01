extends Node3D

const GARAGE_APRON_END := 10.70
const WORLD_GROUND_END := 413.0
const BOUNDARY := 165.0
const PREFETCH := 105.0
const EVICT_DISTANCE := 135.0
const DISTRICTS := ["res://scenes/world/FoundryBlocks.tscn", "res://scenes/world/ViaductBlocks.tscn"]

var active: Array[Node3D] = [null, null]
var pending := [false, false]
var stream_failures := [false, false]
var crossing_ready := false
var crossings := 0
var previous_district := 0

func _ready() -> void:
    _attach_district(0, load(DISTRICTS[0]) as PackedScene)
    # The garage supplies both the surface and the collision up to the apron seam.
    var ground_length := WORLD_GROUND_END - GARAGE_APRON_END
    _solid("Ground", Vector3(34, -.30, GARAGE_APRON_END + ground_length / 2),
        Vector3(270, .60, ground_length), Color("#485758"), true)
    const LINK_END := 22.50
    _solid("Apron link", Vector3(0, .015, (GARAGE_APRON_END + LINK_END) / 2),
        Vector3(12, .03, LINK_END - GARAGE_APRON_END), Color("#303b42"))
    _lane(0,22,368,true)
    _lane(72,22,368,false)
    for z in [22.0,368.0]:
        _solid("Cross street",Vector3(36,.022,z),Vector3(84,.04,13),Color("#303a42"))
        for x in range(9,65,7):
            _solid("Cross street marking",Vector3(x,.046,z),Vector3(3,.02,.20),Color("#d29a57"))
    for x in [-24.0,97.0]:
        _solid("Practice boundary",Vector3(x,.65,195),Vector3(.9,1.3,361),Color("#55616b"),true)
    for z in [13.0,382.0]:
        if z == 13.0:
            for x in [-17.0,54.0]:
                _solid("End wall",Vector3(x,.65,z),Vector3(18 if x<0 else 94,1.3,1),Color("#55616b"),true)
        else:
            _solid("End wall",Vector3(36,.65,z),Vector3(122,1.3,1),Color("#55616b"),true)
    for i in range(22):
        var height := float(16+(i*19)%44)
        var x := float(-109 if i%2==0 else 143)
        _solid("Distant skyline",Vector3(x,height/2,20+float(i/2)*38),Vector3(15+(i*9)%12,height,16),Color("#586873"))
    _sign("FOUNDRY",Vector3(-7,2.35,28))
    _sign("VIADUCT",Vector3(-7,2.35,BOUNDARY+8))
    _sign("←  RETURN",Vector3(10,2.35,362))
    _sign("←  GARAGE",Vector3(65,2.35,20), PI)

func elevation(p: Vector3) -> float:
    if absf(p.x)>7.2:
        return 0.0
    if p.z<73.0 or p.z>305.0:
        return 0.0
    if p.z<142.0:
        return (p.z-73.0)*11.0/69.0
    if p.z>236.0:
        return (305.0-p.z)*11.0/69.0
    return 11.0

func update_streaming(position_z: float) -> void:
    var current := 0 if position_z<BOUNDARY else 1
    if current != previous_district:
        crossings += 1
        crossing_ready = is_instance_valid(active[current])
        previous_district = current
    for i in range(2):
        var distance := (BOUNDARY-position_z) if i==1 else (position_z-BOUNDARY)
        if distance <= PREFETCH and not is_instance_valid(active[i]) and not pending[i] and not stream_failures[i]:
            pending[i] = ResourceLoader.load_threaded_request(DISTRICTS[i]) == OK
            stream_failures[i] = not pending[i]
        if pending[i]:
            var state := ResourceLoader.load_threaded_get_status(DISTRICTS[i])
            if state == ResourceLoader.THREAD_LOAD_LOADED:
                pending[i] = false
                _attach_district(i,ResourceLoader.load_threaded_get(DISTRICTS[i]) as PackedScene)
            elif state == ResourceLoader.THREAD_LOAD_FAILED or state == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
                pending[i] = false
                stream_failures[i] = true
        if distance > EVICT_DISTANCE and is_instance_valid(active[i]):
            active[i].queue_free()
            active[i] = null

func _attach_district(index: int, packed: PackedScene) -> void:
    if packed != null:
        active[index] = packed.instantiate() as Node3D
        add_child(active[index])

func _lane(x: float, start: float, end: float, raised: bool) -> void:
    var cuts := [start,73.0,142.0,236.0,305.0,end] if raised else [start,end]
    for i in range(cuts.size()-1):
        var a := Vector3(x,.025,cuts[i])
        var b := Vector3(x,.025,cuts[i+1])
        a.y += elevation(a)
        b.y += elevation(b)
        _span("Road deck",a,b,14,.12,Color("#303a42"))
        if raised and i in [1,2,3]:
            for side in [-1.0,1.0]:
                var offset := Vector3(side*7.0,.29,0)
                _span("Viaduct edge",a+offset,b+offset,.22,.64,Color("#b48454"))
    for z in range(int(start)+6,int(end)-2,8):
        var a := Vector3(x,.11,z)
        var b := Vector3(x,.11,z+3)
        a.y += elevation(a)
        b.y += elevation(b)
        _span("Center stripe",a,b,.22,.018,Color("#d3a766"))
    if raised:
        for z in range(105,281,22):
            var h := elevation(Vector3(x,0,z))
            _solid("Viaduct support",Vector3(x,h/2,z),Vector3(2.6,h+.05,1.5),Color("#677579"))

func _span(label: String, a: Vector3, b: Vector3, width: float, height: float, color: Color) -> void:
    var mesh := _solid(label,(a+b)/2,Vector3(width,height,a.distance_to(b)),color)
    mesh.look_at(b,Vector3.UP)

var materials: Dictionary = {}
func _solid(label: String, center: Vector3, size: Vector3, color: Color, collision := false) -> MeshInstance3D:
    var mesh := MeshInstance3D.new()
    mesh.name = label
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    if not materials.has(color):
        var mat := StandardMaterial3D.new()
        mat.albedo_color = color
        mat.roughness = .92
        materials[color] = mat
    mesh.material_override = materials[color]
    mesh.position = center
    mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(mesh)
    if collision:
        var body := StaticBody3D.new()
        var shape := CollisionShape3D.new()
        var bounds := BoxShape3D.new()
        bounds.size = size
        shape.shape = bounds
        body.add_child(shape)
        mesh.add_child(body)
    return mesh

func _sign(title: String, at: Vector3, yaw := 0.0) -> void:
    _solid("Route sign backing",at,Vector3(3.4,1.2,.12),Color("#172a32"))
    _solid("Route sign pole",at-Vector3(0,1.4,0),Vector3(.12,2.8,.12),Color("#7a858b"))
    var text := Label3D.new()
    text.text = title
    text.font_size = 46
    text.pixel_size = .012
    text.modulate = Color("#eab264")
    text.position = at+Vector3(0,0,-.074 if yaw==0.0 else .074)
    text.rotation.y = PI+yaw
    add_child(text)
