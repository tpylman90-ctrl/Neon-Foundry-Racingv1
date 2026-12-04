extends Node3D
const DRESS := preload("res://scripts/market/shop_dressing.gd")
const B := preload("res://scripts/world/city_batch.gd")
const ART := preload("res://scripts/world/city_art.gd")
const DATA := preload("res://scripts/market/catalog.gd")
const KITE := preload("res://assets/craft/Kite_S2.glb")
const FIXTURES := {
    "counter":preload("res://assets/interiors/library/Service_Counter.glb"),
    "console":preload("res://assets/interiors/library/Counter_Console.glb"),
    "plinth":preload("res://assets/interiors/library/Showroom_Plinth.glb"),
    "lift":preload("res://assets/interiors/library/Twin_Rail_Lift.glb"),
    "cart":preload("res://assets/interiors/library/Mechanic_Cart.glb"),
    "swatches":preload("res://assets/interiors/library/Finish_Library.glb"),
    "shelf":preload("res://assets/interiors/library/Display_Shelf.glb"),
    "bench":preload("res://assets/interiors/library/Transit_Bench.glb"),
    "plant":preload("res://assets/interiors/library/Atrium_Planter.glb"),
}
const INK := Color("#24303b")
const ALLOY := Color("#849aa7")
const CREAM := Color("#d9ccb8")
const AMBER := Color("#ffcb96")
const AQUA := Color("#8ee2e9")
const SPARE := Vector3(3060.0,0.,3060.0)
const SPAWN := Vector3(0,.88,6.21)
const EXIT := Vector3(0,0.,6.58)
const DESKS := {"craft":Vector3(3.85,0,-4.63),"upgrade":Vector3(-3.72,0,-4.67),
    "paint":Vector3(3.82,0,-4.61),"decor":Vector3(-3.72,0,-4.65)}

var kind := ""
var counter_point := Vector3.ZERO
var body: StaticBody3D
var features: Node3D
var detail: Array = []
var glow: Array = []

func build(id: String) -> void:
    kind=id
    position=SPARE
    name="ShopInterior"
    body=StaticBody3D.new()
    body.name="Interior collision"
    add_child(body)
    features=Node3D.new()
    features.name="Original fixture library"
    add_child(features)
    var info: Dictionary = DATA.PLACES[kind]
    var accent: Color = info.color
    _shell(accent)
    _counter(DESKS[kind],accent)
    match kind:
        "craft": _talon(accent)
        "upgrade": _forge(accent)
        "paint": _prism(accent)
        "decor": _bay(accent)
    DRESS.interior(self,kind,accent)
    var finish: String={"craft":"shop_cast","upgrade":"shop_metal","paint":"shop_smooth","decor":"shop_block"}[kind]
    B.build(self,detail,"Room architecture",false,finish)
    B.build(self,glow,"Architectural lighting",true)

func _size(p: Vector3, s: Vector3, c: Color) -> void:
    B.add(detail,p,s,c)

func _shine(p: Vector3, s: Vector3, c: Color) -> void:
    B.add(glow,p,s,c)

func _stop(p: Vector3, s: Vector3) -> void:
    B.solid(body,p,s)

func _frame(id: String,p: Vector3,a: float = 0.,scale_factor: float = 1.,blocking: Vector3 = Vector3.ZERO) -> Node3D:
    var pack: PackedScene=FIXTURES[id]
    var prop := pack.instantiate() as Node3D
    prop.position=p
    prop.rotation.y=a
    prop.scale=Vector3.ONE*scale_factor
    features.add_child(prop)
    if blocking != Vector3.ZERO:
        B.solid(body,p+Vector3.UP*blocking.y*.5,blocking,Basis(Vector3.UP,a))
    return prop

func _light(p: Vector3,c: Color,e: float,r: float) -> void:
    var l := OmniLight3D.new()
    l.position=p
    l.light_color=c
    l.light_energy=e
    l.omni_range=r
    l.omni_attenuation=1.24
    l.shadow_enabled=false
    add_child(l)

func _text(value: String,p: Vector3,c: Color,meters: float,yaw: float = 0.) -> void:
    var t := Label3D.new()
    t.text=value
    t.position=p
    t.font_size=84
    t.pixel_size=meters/84.
    t.rotation.y=yaw
    t.modulate=c
    t.outline_size=1
    add_child(t)

func _shell(accent: Color) -> void:
    var floor_color: Color={"craft":Color("#828892"),"upgrade":Color("#697476"),"paint":Color("#7a7487"),
        "decor":Color("#877361")}[kind]
    var wall_color: Color={"craft":Color("#52616d"),"upgrade":Color("#485b62"),"paint":Color("#62596c"),
        "decor":Color("#66574b")}[kind]
    _size(Vector3(0,-.16,0),Vector3(13.6,.32,16.0),floor_color)
    _stop(Vector3(0,-.15,0),Vector3(13.7,.30,16.2))
    _size(Vector3(0,4.65,0),Vector3(13.6,.25,16.),Color("#35424c"))
    for x in [-6.76,6.76]:
        _size(Vector3(x,2.27,0),Vector3(.28,4.55,16.),wall_color)
        _stop(Vector3(x,2.35,0),Vector3(.30,4.7,16.3))
        _size(Vector3(x*.97,.19,0),Vector3(.105,.38,15.7),INK)
        _size(Vector3(x*.97,3.72,0),Vector3(.18,.42,15.7),ALLOY.darkened(.3))
        _shine(Vector3(x*.955,3.66,0),Vector3(.024,.055,15.2),accent)
        for j in 7:
            var z: float = (j-3)*2.24
            _size(Vector3(x*.97,2.04,z),Vector3(.25,3.78,.10),INK)
            _size(Vector3(x*.962,.87,z+.76),Vector3(.08,.038,1.45),ALLOY)
        for i in 8:
            _size(Vector3(x*.877,.018,(i-3.5)*1.86),Vector3(.19,.030,.36),accent.darkened(.31))
    for z in [-7.91,7.91]:
        _size(Vector3(0,2.29,z),Vector3(13.55,4.58,.23),wall_color)
        _stop(Vector3(0,2.35,z),Vector3(13.7,4.7,.32))
    for z in [-6.3,-3.2,0.,3.2,6.3]:
        _size(Vector3(0,4.44,z),Vector3(13.26,.31,.41),INK)
        for x in ([-4.34,0.,4.34] if kind=="upgrade" else [-4.34,4.34]):
            _size(Vector3(x,4.37,z),Vector3(1.25,.11,.40),ALLOY)
            _shine(Vector3(x,4.30,z),Vector3(1.11,.050,.31),Color("#eff7e7"))
    for z in ([-6.,-3.,0.,3.,6.] if kind in ["upgrade","paint"] else []):
        _size(Vector3(0,.004,z),Vector3(13.25,.008,.045),floor_color.darkened(.31))
    for x in ([-4.,-2.,0.,2.,4.] if kind in ["upgrade","paint"] else []):
        _size(Vector3(x,.005,0),Vector3(.039,.008,15.7),floor_color.darkened(.26))
    # An exit portal and arrows, never an invisible menu zone.
    _size(Vector3(0,1.43,7.75),Vector3(2.46,2.84,.11),INK)
    _size(Vector3(0,1.39,7.67),Vector3(1.98,2.57,.066),Color("#3e5965"))
    for x in [-1.07,1.07]:
        _shine(Vector3(x,1.43,7.60),Vector3(.061,2.51,.060),AQUA)
    _shine(Vector3(0,2.79,7.60),Vector3(2.17,.065,.061),AQUA)
    _text("EXIT TO PARKING",Vector3(0,3.12,7.61),AQUA,.34,PI)
    _size(Vector3(0,.020,7.0),Vector3(2.54,.038,1.29),INK)
    _light(Vector3(-3.8,3.85,3.8),Color("#fbe1c8"),1.20,9.3)
    _light(Vector3(3.8,3.9,2.1),Color("#c0dcef"),1.10,8.9)
    _light(Vector3(0.7,3.9,-5.1),accent.lightened(.34),1.53,9.8)

func _counter(p: Vector3,accent: Color) -> void:
    _frame("counter",p,0.,1.,Vector3(3.10,1.08,.95))
    _frame("console",p+Vector3(.73,1.112,-.024))
    counter_point=p+Vector3(0,0,1.17)
    _size(p+Vector3(0,.022,1.06),Vector3(2.5,.038,1.13),INK)
    _shine(p+Vector3(0,.043,1.59),Vector3(2.35,.014,.043),accent)
    var dept: String = {"craft":"SALES / HANDOVER","upgrade":"SERVICE / TUNING",
        "paint":"FINISH ORDERS","decor":"GARAGE ORDERS"}[kind]
    _text(dept,p+Vector3(0,2.14,0),accent,.32)
    _text("ACT TO BROWSE",p+Vector3(0,1.80,.015),CREAM,.19)

func _vehicle(at: Vector3,yaw: float,scale_factor: float,paint: Color = Color.TRANSPARENT) -> void:
    var concept := KITE.instantiate() as Node3D
    concept.position=at
    concept.rotation.y=yaw
    concept.scale=Vector3.ONE*scale_factor
    concept.name="Kite S2 floor sample"
    features.add_child(concept)
    if paint.a>0.:
        for item in concept.find_children("*","MeshInstance3D",true,false):
            var m := item as MeshInstance3D
            for j in m.mesh.get_surface_count():
                var source := m.mesh.surface_get_material(j) as StandardMaterial3D
                if source and source.resource_name.begins_with("Paint |"):
                    var colored := source.duplicate() as StandardMaterial3D
                    colored.albedo_color=paint
                    m.set_surface_override_material(j,colored)

func _talon(c: Color) -> void:
    _size(Vector3(-1.3,2.32,-7.7),Vector3(10.6,4.28,.12),Color("#263e4a"))
    for x in [-5.7,-4.43,-3.16,-1.89,-.62,.65,1.92,3.19]:
        _shine(Vector3(x,2.22,-7.606),Vector3(.059,3.33,.033),c.darkened(.26))
    _text("TALON  /  MOTOR HOUSE",Vector3(-1.20,3.28,-7.56),c,.74)
    _text("KITE S2   /   SHOWROOM FLOOR",Vector3(-1.20,2.62,-7.55),CREAM,.25)
    var at := Vector3(-2.12,0,-.82)
    _frame("plinth",at,0.,1.,Vector3(3.60,.36,3.82))
    _vehicle(at+Vector3(0,1.155,0),.43,1.32)
    _text("KITE S2",at+Vector3(0,.58,2.29),c,.40)
    _frame("plant",Vector3(-5.37,0,3.97))
    _frame("plant",Vector3(5.43,0,5.09))
    _frame("plant",Vector3(-5.60,0,-5.82))
    _light(Vector3(-2.17,3.5,-1.4),Color("#eff7ff"),2.05,6.9)

func _forge(c: Color) -> void:
    _size(Vector3(0,2.75,-7.70),Vector3(12.35,3.75,.105),Color("#30484d"))
    for x in [-5.6,-3.2,3.2,5.6]:
        ART.bar(detail,Vector3(x,1.12,-7.55),Vector3(x+.95,3.72,-7.55),.17,ALLOY)
    _text("FORGE DYNAMICS",Vector3(0,3.57,-7.56),c,.79)
    _text("TUNING LAB  /  FLUX DRIVE & VECTOR SYSTEMS",Vector3(0,2.93,-7.55),CREAM,.26)
    var at:=Vector3(2.5,0,-.63)
    _frame("lift",at,0.,1.2,Vector3(2.77,.65,4.86))
    _vehicle(at+Vector3(0,1.40,-.10),.0,1.29)
    _text("FLUX DRIVE STATION",at+Vector3(0,.59,3.08),c,.36)
    _frame("cart",Vector3(4.60,0,1.74),.36,1.05,Vector3(1.25,1.02,.70))
    _frame("shelf",Vector3(5.31,0,-4.15),-PI*.5,1.,Vector3(2.53,2.2,.73))
    _frame("shelf",Vector3(-4.64,0,3.47),PI*.5,1.,Vector3(2.53,2.2,.73))
    _size(Vector3(4.95,.196,3.4),Vector3(1.44,.29,1.47),dark_metal())
    for i in 6:
        var x := 4.51+i*.177
        _size(Vector3(x,.68,3.41),Vector3(.106,.77,.89),ALLOY)
        _shine(Vector3(x,1.06,3.41),Vector3(.085,.03,.75),AMBER)
    _stop(Vector3(4.94,.56,3.41),Vector3(1.30,1.13,1.3))
    _text("DRIVE CUTAWAY",Vector3(4.96,1.43,3.76),AMBER,.24)
    _light(Vector3(2.6,3.3,-1.9),Color("#8df1df"),1.67,6.6)

func dark_metal() -> Color:
    return Color("#343844")

func _prism(c: Color) -> void:
    _size(Vector3(0.,2.42,-7.69),Vector3(12.1,3.87,.12),Color("#4c3b55"))
    _text("PRISM FINISH",Vector3(0,3.65,-7.54),c,.82)
    _text("SURFACE STUDIO  /  COLOUR & CLEAR COAT",Vector3(0,2.99,-7.53),CREAM,.25)
    _frame("swatches",Vector3(-3.88,0,-6.51),0.,1.08,Vector3(3.8,2.59,.54))
    _frame("swatches",Vector3(-5.53,0,3.9),PI*.5,0.82,Vector3(3.0,2.04,.49))
    var at:=Vector3(-1.65,0,-.89)
    _frame("plinth",at,0.,.79,Vector3(2.81,.31,3.02))
    _vehicle(at+Vector3(0,.99,0),.31,1.15,Color("#b16aae"))
    for z in [-3.35,-1.9,-.45,1.0]:
        for x in [-4.0,.55]:
            _size(Vector3(x,1.93,z),Vector3(.14,3.76,.19),ALLOY)
            _shine(Vector3(x+(0.093 if x<0 else -.093),2.15,z),Vector3(.047,2.35,.095),c.lightened(.40))
        _size(Vector3(-1.73,3.91,z),Vector3(4.85,.20,.19),ALLOY)
        _shine(Vector3(-1.74,3.78,z),Vector3(4.53,.07,.13),Color("#fae7ee"))
    _text("OPEN FINISH CELL",Vector3(-1.71,.47,2.19),c,.31)
    _light(Vector3(-1.78,3.25,.25),Color("#ffc4ea"),1.46,6.05)

func _bay(c: Color) -> void:
    _size(Vector3(.3,2.65,-7.68),Vector3(11.94,3.96,.14),Color("#675343"))
    for i in 27:
        _size(Vector3((i-13)*.402,2.49,-7.55),Vector3(.063,3.63,.065),Color("#a68063"))
    _text("BAY & BEAM",Vector3(0,3.54,-7.45),c,.84)
    _text("FURNITURE AND LIGHTING FOR THE FOUNDRY GARAGE",Vector3(0,2.91,-7.45),CREAM,.24)
    _frame("shelf",Vector3(4.92,0,-4.93),-PI*.5,1.,Vector3(2.55,2.18,.77))
    _frame("shelf",Vector3(4.94,0,-1.82),-PI*.5,1.,Vector3(2.55,2.18,.77))
    _frame("shelf",Vector3(-5.70,0,1.78),PI*.5,.86,Vector3(2.29,1.96,.69))
    _frame("bench",Vector3(2.18,0,1.96),-.26,1.04,Vector3(1.98,.96,.81))
    _frame("plant",Vector3(4.92,0,3.16))
    _frame("plant",Vector3(-4.67,0,4.96))
    _size(Vector3(2.29,.023,2.13),Vector3(3.89,.038,3.21),Color("#9f795d"))
    for x in [0.57,3.98]:
        _shine(Vector3(x,.056,2.13),Vector3(.068,.021,3.01),AMBER)
    _size(Vector3(3.40,1.76,-4.70),Vector3(.18,1.29,2.26),INK)
    for j in 11:
        _size(Vector3(3.29,1.76,-5.61+j*.18),Vector3(.058,1.08,.067),Color("#c48760"))
    _text("COPPER TOOL WALL",Vector3(3.21,2.57,-4.71),c,.28,-PI*.5)
    _light(Vector3(2.7,3.4,1.4),Color("#ffdbab"),1.62,7.0)

func camera_environment() -> Environment:
    var env := Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("#141d27")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("#ced4da")
    env.ambient_light_energy=.69
    return env
