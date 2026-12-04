extends Node3D

const PLAN := preload("res://scripts/world/city_layout.gd")
const BATCH := preload("res://scripts/world/city_batch.gd")
const BLOCK := preload("res://scripts/world/city_blocks.gd")
const NIGHT := preload("res://scripts/world/afterdark_circuit.gd")
const LIBRARY := preload("res://scripts/world/city_street_library.gd")
const HERO := preload("res://scripts/world/city_hero.gd")
const SHOPS := preload("res://scripts/market/street_shops.gd")
const PRESS := preload("res://assets/city/press/Foundry_Press_Row.glb")
const WATER := preload("res://assets/city/canal_water.gdshader")
const ROAD_SHADER := preload("res://assets/city/road_grit.gdshader")
const NEAR := 144.0
const KEEP := 197.0
const LOOKAHEAD := 1.6
const ROAD := Color("#404955")
const MAIN_ROAD := Color("#464c56")
const GOLD := Color("#e3b36c")
const WHITE := Color("#a9bac4")
const RAIL := Color("#768d98")

var roads: Array[Dictionary] = PLAN.edges()
var block_data := {}
var resident := {}
var current := Vector2i(-1,-1)
var crossings := 0
var late_crossings := 0
var crossing_ready := true
var last_attach_ms := 0.0
var peak_attach_ms := 0.0
var static_body: StaticBody3D
var ground_body: StaticBody3D
var water_shader: ShaderMaterial
var apron_shader: ShaderMaterial
var ground_materials: Array[ShaderMaterial] = []

func _ready() -> void:
    static_body = StaticBody3D.new()
    static_body.name = "CityBounds"
    add_child(static_body)
    ground_body = StaticBody3D.new()
    ground_body.name = "CityGroundCollision"
    add_child(ground_body)
    _ground()
    _streets()
    NIGHT.setup()
    _create_blocks()
    _landmarks()
    update_streaming(Vector3.ZERO,Vector3.ZERO)
    if current in block_data and not resident.has(current):
        _enable(current)

func set_dusk(on: bool) -> void:
    BATCH.set_dusk(on)
    NIGHT.set_dusk(on)
    if water_shader != null:
        water_shader.set_shader_parameter("dusk_mix",float(on))
    if apron_shader != null:
        apron_shader.set_shader_parameter("dusk_mix",float(on))
    for material in ground_materials:
        material.set_shader_parameter("dusk_mix",float(on))

func _bare_mesh(title: String, center: Vector3, dimensions: Vector3, color: Color, shader: Shader = null, surface: ShaderMaterial = null) -> void:
    var m := MeshInstance3D.new()
    m.name = title
    var b := BoxMesh.new()
    b.size = dimensions
    if surface != null:
        b.material = surface
    elif shader != null:
        var material := ShaderMaterial.new()
        material.shader = shader
        material.set_shader_parameter("afterdark_field",BATCH.CIRCUIT)
        if shader==WATER:
            water_shader=material
        if shader == ROAD_SHADER:
            material.set_shader_parameter("scan_asphalt",BATCH.ASPHALT_SCAN)
            material.set_shader_parameter("scan_repairs",BATCH.DIRT_ROAD)
            material.set_shader_parameter("surface_pack",BATCH.SURFACE)
            material.set_shader_parameter("dusk_road_field",BATCH.DUSK_FIELD)
            apron_shader = material
            material.set_shader_parameter("base_tint",color)
        b.material = material
    else:
        var mat := StandardMaterial3D.new()
        mat.albedo_color = color
        mat.roughness = .85
        b.material = mat
    m.mesh = b
    m.position = center
    m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(m)

func _slab(title: String, west: float, east: float, near_z: float, far_z: float, tone: Color) -> void:
    var at := Vector3((west+east)*.5,-.34,(near_z+far_z)*.5)
    var size := Vector3(east-west,.50,far_z-near_z)
    var finish := BATCH.material_for("ground").duplicate() as ShaderMaterial
    finish.set_shader_parameter("tint_color",tone)
    ground_materials.append(finish)
    _bare_mesh(title,at,size,tone,null,finish)
    BATCH.solid(ground_body,at,size)

func _ground() -> void:
    _slab("Ground", -570.,PLAN.CANAL_L,PLAN.START.y,1140.,Color("#59686c"))
    _slab("East bank",PLAN.CANAL_R,565.,PLAN.START.y,1140.,Color("#53656a"))
    _bare_mesh("Apron link",Vector3(0,-.048,(PLAN.START.y+PLAN.Z[0]-PLAN.JUNCTION)*.5),
        Vector3(11.,.106,PLAN.Z[0]-PLAN.JUNCTION-PLAN.START.y),ROAD,ROAD_SHADER)
    _bare_mesh("Canal water",Vector3((PLAN.CANAL_R+PLAN.CANAL_L)*.5,-.38,575.),
        Vector3(PLAN.CANAL_R-PLAN.CANAL_L,.075,1127.0),Color("#266279"),WATER)

func _span(parts: Array, a: Vector3, b: Vector3, w: float, thickness: float, c: Color) -> Basis:
    var line := b-a
    var z := line.normalized()
    var x := Vector3.UP.cross(z).normalized()
    var up := z.cross(x).normalized()
    var basis := Basis(x,up,z)
    BATCH.add(parts,(a+b)*.5,Vector3(w,thickness,line.length()),c,basis)
    return basis

func _road_span(paving: Array, paint: Array, rail: Array, a: Vector2, b: Vector2,
        width: float, kind: String, h0: float = 0., h1: float = 0.) -> void:
    var pa := Vector3(a.x,h0-.08,a.y)
    var pb := Vector3(b.x,h1-.08,b.y)
    var thickness := .18
    var basis := _span(paving,pa,pb,width,thickness,MAIN_ROAD if kind=="boulevard" else ROAD)
    if kind=="canal" or kind=="skyway":
        BATCH.solid(ground_body,(pa+pb)*.5,Vector3(width,thickness,pa.distance_to(pb)),basis)
        for side in [-1.,1.]:
            var shift: Vector3 = basis.x*side*(width*.5-.35)
            var from := pa+shift+Vector3.UP*.70
            var to := pb+shift+Vector3.UP*.70
            var rail_basis := _span(rail,from,to,.24,.38,RAIL)
            BATCH.solid(static_body,(from+to)*.5,Vector3(.28,1.18,from.distance_to(to)),rail_basis)
            for i in maxi(1,int(pa.distance_to(pb)/12)):
                BATCH.add(rail,from.lerp(to,(i+.5)/maxi(1,int(pa.distance_to(pb)/12)))+Vector3.DOWN*.29,
                    Vector3(.29,.79,.24),RAIL.darkened(.25))
    var distance := pa.distance_to(pb)
    if distance<3:
        return
    var top := Vector3.UP*.108
    for side in [-1.,1.]:
        var side_factor := float(side)
        var shift: Vector3 = basis.x*(width*.5-.75)*side_factor
        _span(paint,pa+top+shift,pb+top+shift,.14,.012,WHITE)
        var drains := maxi(1,floori(distance/33.))
        for j in drains:
            var drain := pa.lerp(pb,(j+.5)/drains)+shift*.91+top
            BATCH.add(paint,drain,Vector3(.48,.018,1.03),Color("#273641"),basis)
            for rib in 4:
                BATCH.add(paint,drain+basis.z*((rib-1.5)*.18)+Vector3.UP*.012,
                    Vector3(.37,.009,.044),RAIL.darkened(.38),basis)
    var marks := maxi(1,floori(distance/8.))
    for i in marks:
        var center := pa.lerp(pb,(float(i)+.5)/marks)+top
        BATCH.add(paint,center,Vector3(.19,.012,minf(3.3,distance*.42)),GOLD,basis)

func _streets() -> void:
    var rails: Array = []
    var junctions: Array = []
    var crossings_paint: Array = []
    for zi in PLAN.Z.size():
        for xi in PLAN.X.size():
            var p := Vector3(PLAN.X[xi],-.092,PLAN.Z[zi])
            BATCH.add(junctions,p,Vector3(2.*PLAN.JUNCTION,.20,2.*PLAN.JUNCTION),MAIN_ROAD)
            if zi in [0,3,6] and xi in [1,2,3,5]:
                for stripe in range(7):
                    BATCH.add(crossings_paint,p+Vector3((stripe-3)*1.33,.121,-8.8),Vector3(.55,.013,1.35),WHITE)
    BATCH.build(self,junctions,"Shared intersections",false,"asphalt")
    BATCH.build(self,crossings_paint,"Boulevard crossings")
    # One draw batch per axis row, keeping large roads cullable in bands.
    var asphalt := {}
    var paint := {}
    for e in roads:
        if e.kind=="garage":
            continue
        var a: Vector2 = e.a
        var b: Vector2 = e.b
        var d := (b-a).normalized()
        var key := ("street_z_" + str(a.y)) if absf(d.x)>.1 else ("street_x_" + str(a.x))
        if not asphalt.has(key):
            asphalt[key] = []
            paint[key] = []
        a += d*PLAN.JUNCTION
        b -= d*PLAN.JUNCTION
        if e.kind=="skyway":
            var y_points: Array = [a.y,PLAN.SKYWAY_Z[1],PLAN.SKYWAY_Z[2],PLAN.SKYWAY_Z[3],PLAN.SKYWAY_Z[4],b.y]
            for i in range(y_points.size()-1):
                var s0 := Vector2(a.x,y_points[i])
                var s1 := Vector2(a.x,y_points[i+1])
                _road_span(asphalt[key],paint[key],rails,s0,s1,e.width,e.kind,PLAN.elevation(s0),PLAN.elevation(s1))
        else:
            _road_span(asphalt[key],paint[key],rails,a,b,e.width,e.kind)
    for key in asphalt:
        BATCH.build(self,asphalt[key],"Pavement_"+key,false,"asphalt")
        BATCH.build(self,paint[key],"Paint_"+key)
    var banks: Array = []
    for i in PLAN.Z.size()-1:
        var a: float = PLAN.Z[i]+PLAN.JUNCTION
        var b: float = PLAN.Z[i+1]-PLAN.JUNCTION
        for x in [PLAN.CANAL_L-.26, PLAN.CANAL_R+.26]:
            var p := Vector3(x,.45,(a+b)*.5)
            BATCH.add(banks,p,Vector3(.28,.9,b-a),RAIL)
            BATCH.solid(static_body,p,Vector3(.3,1.25,b-a))
    BATCH.build(self,rails,"Bridge and skyway safety rails",false,"metal")
    for skipped in PLAN.H_CUT:
        if skipped.x==4:
            for x in [PLAN.CANAL_L-.26, PLAN.CANAL_R+.26]:
                var at := Vector3(x,.45,PLAN.Z[skipped.y])
                var size := Vector3(.30,1.22,PLAN.JUNCTION*2.0+.2)
                BATCH.add(banks,at,size,RAIL)
                BATCH.solid(static_body,at,size)
    BATCH.build(self,banks,"Canal bank barriers",false,"cast")
    var boundary: Array = []
    var edges := [
        [Vector3(-555,.52,569),Vector3(.75,1.22,1115)],
        [Vector3(550,.52,569),Vector3(.75,1.22,1115)],
        [Vector3(-286,.52,13.7),Vector3(540,1.22,.65)],
        [Vector3(284,.52,13.7),Vector3(536,1.22,.65)],
        [Vector3(-2.5,.52,1125),Vector3(1105,1.22,.65)],
    ]
    for e in edges:
        BATCH.add(boundary,e[0],e[1],RAIL.darkened(.25))
        BATCH.solid(static_body,e[0],e[1])
    BATCH.build(self,boundary,"City edge barriers",false,"cast")

func _create_blocks() -> void:
    for z in range(PLAN.Z.size()-1):
        for x in range(PLAN.X.size()-1):
            var c := Vector2i(x,z)
            var data: Dictionary = BLOCK.profile(c)
            if c.y==0 and c.x in [2,3]:
                # Do not stack procedural facades and their collision over the hero street.
                # Keep only background buildings and curb props outside its footprint.
                data.far = data.far.filter(func(item): return absf(item[0].origin.x)>80.)
                data.detail = data.detail.filter(func(item): return absf(item[0].origin.x)>80.)
                data.light = data.light.filter(func(item): return absf(item[0].origin.x)>80.)
                data.hulls = data.hulls.filter(func(item): return absf(item[0].x)>80.)
            data.far = data.far.filter(func(item): return SHOPS.outside_shops(item[0].origin))
            data.detail = data.detail.filter(func(item): return SHOPS.outside_shops(item[0].origin))
            data.light = data.light.filter(func(item): return SHOPS.outside_shops(item[0].origin))
            data.hulls = data.hulls.filter(func(item): return SHOPS.outside_shops(item[0],item[1].x*.5,item[1].z*.5))
            var finish: String = BATCH.PALETTES[PLAN.district(PLAN.cell_center(c))]
            LIBRARY.platforms(data.far,c)
            BATCH.build(self,data.far,"Skyline_%s_%s"%[x,z],false,finish)
            BATCH.build(self,data.turf,"Planted ground_%s_%s"%[x,z],false,"grass")
            if not data.hulls.is_empty():
                var buildings := StaticBody3D.new()
                buildings.name = "BuildingCollision_%s_%s"%[x,z]
                add_child(buildings)
                for bounds in data.hulls:
                    BATCH.solid(buildings,bounds[0],bounds[1])
            block_data[c] = {"detail":data.detail,"light":data.light,"finish":finish,"props":data.props,"night":NIGHT.plan(c)}

func _enable(c: Vector2i) -> void:
    if resident.has(c):
        return
    var begin := Time.get_ticks_usec()
    var parent := Node3D.new()
    parent.name = "Detail_%s_%s"%[c.x,c.y]
    add_child(parent)
    BATCH.build(parent,block_data[c].detail,"Street facade",false,block_data[c].finish)
    BATCH.build(parent,block_data[c].light,"Signs and markers",true)
    LIBRARY.build(parent,block_data[c].props)
    NIGHT.build(parent,block_data[c].night,block_data[c].finish)
    resident[c] = parent
    last_attach_ms = (Time.get_ticks_usec()-begin)/1000.0
    peak_attach_ms = maxf(peak_attach_ms,last_attach_ms)

func update_streaming(pos: Vector3, speed: Vector3) -> void:
    var point := Vector2(pos.x,pos.z)
    var ahead := point+Vector2(speed.x,speed.z)*LOOKAHEAD
    var next := PLAN.cell_for(point)
    if next != current:
        if current.x>=0:
            crossings += 1
            crossing_ready = resident.has(next)
            if not crossing_ready:
                late_crossings += 1
        current = next
    var best := Vector2i(-1,-1)
    var best_score := INF
    var evict := Vector2i(-1,-1)
    var farthest := 0.0
    for key in block_data:
        var c: Vector2i = key
        var actual: float = PLAN.cell_distance(point,c)
        var projected: float = PLAN.cell_distance(ahead,c)
        if resident.has(c):
            if minf(actual,projected)>KEEP and actual>farthest:
                farthest = actual
                evict = c
        elif actual<=NEAR or projected<=NEAR:
            var score := minf(actual,projected)*3.0+PLAN.cell_center(c).distance_to(ahead)*.13
            if c==current:
                score = -1.0
            if score<best_score:
                best_score = score
                best = c
    if evict.x>=0:
        resident[evict].queue_free()
        resident.erase(evict)
    if best.x>=0:
        _enable(best)

func elevation(p: Vector3) -> float:
    return PLAN.elevation(Vector2(p.x,p.z))

func district(p: Vector3) -> String:
    return PLAN.LABELS[PLAN.district(Vector2(p.x,p.z))]

func _sign(line: String, p: Vector3, color: Color, yaw: float = 0.) -> void:
    var signboard: Array = []
    var b := Basis(Vector3.UP,yaw)
    for x in [-3.2,3.2]:
        BATCH.add(signboard,p+b.x*x+Vector3.UP*1.8,Vector3(.15,3.6,.15),Color("#303942"),b)
    BATCH.add(signboard,p+Vector3.UP*3.45,Vector3(6.70,1.13,.14),Color("#182732"),b)
    BATCH.build(self,signboard,"Street sign")
    for s in [-1,1]:
        var label := Label3D.new()
        label.text = line
        label.font_size = 76
        label.pixel_size = .011
        label.outline_size = 3
        label.modulate = color
        label.position = p+Vector3.UP*3.47+b.z*.09*s
        label.rotation.y = yaw if s==1 else yaw+PI
        add_child(label)

func _landmarks() -> void:
    var street := PRESS.instantiate() as Node3D
    street.name = "Foundry01"
    add_child(street)
    # Intentionally outside the 20 m boulevard, without collider spikes on trim.
    for hull in [
        [Vector3(-36.8,10.8,86.7),Vector3(37.2,21.6,59.6)],
        [Vector3(34.0,20.7,108.5),Vector3(28.,41.4,31.)],
        [Vector3(32.,8.1,65.),Vector3(8.,16.2,8.)],
        [Vector3(46.,10.5,71.),Vector3(9.5,21.,9.5)],
        [Vector3(49.,6.3,52.),Vector3(6.,12.6,6.)],
        [Vector3(-13.25,3.0,57.),Vector3(4.05,6.0,5.2)],
        [Vector3(13.25,3.0,57.),Vector3(4.05,6.0,5.2)],
    ]:
        BATCH.solid(static_body,hull[0],hull[1])
    HERO.gantry(self,Vector3(-355,0,359),17.4,"CITY SKYWAY","ELEVATED ROUTE   /   MERIDIAN",Color("#b8c5f2"))
    HERO.gantry(self,Vector3(0,0,378),22.2,"NEON EXCHANGE","SIGNAL PLAZA   /   MARKET DISTRICT",Color("#e9a2e7"))
    HERO.gantry(self,Vector3(201,0,540),17.4,"CANALWORKS","BRIDGE 03   /   QUAYS",Color("#86e0e1"),PI*.5)
    HERO.gantry(self,Vector3(0,0,764),22.2,"SKYLINE HEIGHTS","RIDGE LOOP   /   NORTH DISTRICT",Color("#bad8ed"))
    HERO.exchange(self,Vector3(-24,0,578))
    BATCH.solid(static_body,Vector3(-24,6.8,578),Vector3(22.0,13.6,18.5))
    for edge in roads:
        if edge.kind=="canal":
            HERO.bridge(self,float(edge.a.y),is_equal_approx(float(edge.a.y),540.0))
    _sign("NEON EXCHANGE",Vector3(14,0,356),PLAN.COLORS[2].lightened(.28))
    _sign("SKYWAY",Vector3(-367,0,365),PLAN.COLORS[4].lightened(.26))
    _sign("CANALWORKS",Vector3(218,0,552),PLAN.COLORS[3].lightened(.30),PI*.5)
    _sign("MERIDIAN GARDENS",Vector3(-372,0,182),PLAN.COLORS[1].lightened(.35))
    _sign("SKYLINE HEIGHTS",Vector3(-151,0,749),PLAN.COLORS[4].lightened(.35))
