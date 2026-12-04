extends Node3D
const DRESS := preload("res://scripts/market/shop_dressing.gd")
const DATA := preload("res://scripts/market/catalog.gd")
const B := preload("res://scripts/world/city_batch.gd")
const ART := preload("res://scripts/world/city_art.gd")
const KITE := preload("res://assets/craft/Kite_S2.glb")
const PLAN := preload("res://scripts/world/city_layout.gd")
const WINDOW_SAMPLES := {
    "craft":preload("res://assets/interiors/fitted_market/Talon_Hover_Module_Display.glb"),
    "upgrade":preload("res://assets/interiors/fitted_market/Forge_Pressure_Trolley.glb"),
    "paint":preload("res://assets/interiors/fitted_market/Prism_Test_Coupon_Stand.glb"),
    "decor":preload("res://assets/interiors/signature/Bay_Opal_Task_Lamp.glb")
}
const SIDES := {"craft":1.,"upgrade":-1.,"paint":-1.,"decor":1.}
const DOOR_INSET := .17
const DOOR_HALF_WIDTH := .78
const DARK := Color("#253640")
const STEEL := Color("#657d89")
const STONE := Color("#8c8780")
const AMBER := Color("#ffd39a")
const CYAN := Color("#8ae6e6")

static func parking_bay(id: String) -> Vector2:
    var p: Vector2 = DATA.PLACES[id].position
    return p+Vector2(SIDES[id]*12.1,5.2)

static func road_approach(id: String) -> Vector2:
    var p: Vector2=DATA.PLACES[id].position
    return Vector2(p.x,parking_bay(id).y)

static func valid_approach(id: String) -> bool:
    var p:=road_approach(id)
    for e in PLAN.edges():
        if absf(e.a.x-p.x)<.10 and absf(e.b.x-p.x)<.10:
            if p.y>minf(e.a.y,e.b.y)+PLAN.JUNCTION and p.y<maxf(e.a.y,e.b.y)-PLAN.JUNCTION:
                return true
    return false

static func front_door(id: String) -> Vector2:
    var p: Vector2 = DATA.PLACES[id].position
    return p+Vector2(SIDES[id]*16.02,1.6)

static func crossed_door(id: String, previous: Vector3, current: Vector3) -> bool:
    var door := front_door(id)
    var side: float=SIDES[id]
    var plane := door.x-side*DOOR_INSET
    var a := (previous.x-plane)*side
    var b := (current.x-plane)*side
    if a>=0. or b<0. or previous.distance_squared_to(current)>1.0:
        return false
    var at := previous.lerp(current,-a/(b-a))
    return absf(at.z-door.y)<=DOOR_HALF_WIDTH and at.y>.42 and at.y<1.65

static func footprint(id: String) -> Rect2:
    var p: Vector2 = DATA.PLACES[id].position
    return Rect2(p+Vector2(SIDES[id]*22.-7.6,-12.0),Vector2(15.2,24.0))

static func outside_shops(p: Vector3, padding_x: float = 0., padding_z: float = 0.) -> bool:
    var area := Rect2(Vector2(p.x-padding_x,p.z-padding_z),Vector2(padding_x*2.+.1,padding_z*2.+.1))
    for id in SIDES:
        if footprint(id).intersects(area):
            return false
    return true

func _ready() -> void:
    for id in SIDES:
        _site(id)
    var location: Vector2 = DATA.PLACES.courier.position
    _road_marker(Vector3(-10.75,0,location.y),Color("#f6d694"),"ION COURIER","650 CR PER RUN")
    var marker := Node3D.new()
    marker.name="GatePreview"
    add_child(marker)
    var gate: Array = []
    for s in [-1.,1.]:
        B.add(gate,Vector3(s*8.9,1.10,0),Vector3(.12,2.2,.12),Color("#efc67a"))
        B.add(gate,Vector3(s*8.9,2.25,0),Vector3(.37,.18,.27),AMBER)
    for j in 13:
        B.add(gate,Vector3((j-6)*1.25,.06,0),Vector3(.59,.025,.58),Color("#fde297"))
    B.build(marker,gate,"Courier route gate",true)
    marker.hide()

func set_gate(p: Vector2, enabled: bool, y: float = 0.) -> void:
    var marker := get_node_or_null("GatePreview") as Node3D
    if marker:
        marker.visible=enabled
        if enabled:
            marker.position=Vector3(p.x,y,p.y)

func _site(id: String) -> void:
    var place: Dictionary = DATA.PLACES[id]
    var s: float = SIDES[id]
    var tint: Color = place.color
    var node := Node3D.new()
    node.name = {"craft":"TalonMotors","upgrade":"ForgeDynamics","paint":"PrismFinish","decor":"BayAndBeam"}[id]
    node.position = Vector3(place.position.x+s*22.,0,place.position.y)
    node.rotation.y = 0.0 if s>0 else PI
    add_child(node)
    # Local -X is the shop front. The pull-off remains clear all the way to the road.
    var b: Array = []
    var lights: Array = []
    var collision := StaticBody3D.new()
    node.add_child(collision)
    B.add(b,Vector3(-.6,.04,0),Vector3(14.8,.19,23.6),STONE)
    B.add(b,Vector3(-7.3,.089,0),Vector3(.19,.094,23.3),tint)
    B.add(b,Vector3(6.6,2.78,0),Vector3(.65,5.52,20.55),DARK)
    B.solid(collision,Vector3(6.6,2.76,0),Vector3(.63,5.45,20.5))
    for z in [-10.,10.]:
        B.add(b,Vector3(.65,2.8,z),Vector3(12.55,5.60,.58),DARK)
        B.solid(collision,Vector3(.65,2.8,z),Vector3(12.55,5.45,.59))
        B.add(lights,Vector3(-5.65,2.85,z),Vector3(.14,4.66,.17),tint)
    for z in [-8.95,-3.05,3.05,8.95]:
        B.add(b,Vector3(-5.74,2.88,z),Vector3(.48,5.75,.48),STEEL)
        B.add(lights,Vector3(-6.03,2.98,z),Vector3(.105,2.25,.18),tint)
    match id:
        "craft": _showroom(node,b,lights,tint)
        "upgrade": _upgrade(b,lights,tint)
        "paint": _paint(b,lights,tint)
        "decor": _decor(b,lights,tint)
    DRESS.exterior(b,lights,id,tint)
    _window_stock(node,id,b,lights,tint)
    var finish: String={"craft":"cast","upgrade":"metal","paint":"cast","decor":"masonry"}[id]
    B.build(node,b,"Shop architecture",false,finish)
    B.build(node,lights,"Lit accents",true)
    _letters(node,str(place.name).to_upper(),Vector3(-6.81,5.37,0),tint,PI*-.5,1.0)
    _letters(node,str(place.hint),Vector3(-6.82,4.99,0),Color("#c2d4da"),PI*-.5,.43)
    _road_marker(Vector3(place.position.x+s*10.8,0,place.position.y-5.*s),tint,str(place.name).to_upper(),"PULL INTO GOLD BAY")
    _pull_off(id,tint)

func _window_stock(parent: Node3D,id: String,b: Array,lights: Array,c: Color) -> void:
    var shelf: Vector3={"craft":Vector3(-3.57,.147,5.50),"upgrade":Vector3(-4.37,.147,-4.57),
        "paint":Vector3(-3.78,.147,-6.34),"decor":Vector3(-3.83,.147,4.03)}[id]
    var merch: PackedScene=WINDOW_SAMPLES[id]
    var sample:=merch.instantiate() as Node3D
    sample.position=shelf
    sample.rotation.y=-PI*.5
    parent.add_child(sample)
    for item in sample.find_children("*","MeshInstance3D",true,false):
        item.visibility_range_end=81.
        item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var sub: String={"craft":"MODEL & TRIM","upgrade":"PARTS DESK","paint":"FINISH SAMPLES","decor":"GARAGE GOODS"}[id]
    _letters(parent,sub,shelf+Vector3(-.67,1.94,0),c,-PI*.5,.41)
    B.add(b,shelf+Vector3(0,2.23,0),Vector3(.63,.12,2.84),DARK)
    B.add(lights,shelf+Vector3(0,2.14,0),Vector3(.13,.035,2.56),AMBER)

func _pull_off(id: String, accent: Color) -> void:
    var pad := parking_bay(id)
    var entrance := front_door(id)
    var sign: float=SIDES[id]
    var b: Array=[]
    var lamps: Array=[]
    # Paint and doorstep lie above the carriageway, without a hidden curb collider.
    B.add(b,Vector3(pad.x,-.015,pad.y),Vector3(3.05,.060,6.5),Color("#4d5961"))
    for s in [-1.,1.]:
        B.add(lamps,Vector3(pad.x+float(s)*1.37,.041,pad.y),Vector3(.103,.017,6.1),Color("#f7cb8c"))
        B.add(lamps,Vector3(pad.x,.042,pad.y+float(s)*3.05),Vector3(2.78,.017,.105),Color("#f7cb8c"))
    for j in 5:
        B.add(lamps,Vector3(pad.x+sign*(1.79+j*.38),.045,pad.y-1.02-j*.47),Vector3(.29,.019,.18),accent)
    for off in [-.93,.93]:
        B.add(b,Vector3(entrance.x,1.21,entrance.y+float(off)),Vector3(.15,2.42,.17),Color("#1c2e39"))
        B.add(lamps,Vector3(entrance.x-sign*.091,1.37,entrance.y+float(off)),Vector3(.084,1.74,.105),accent)
    B.add(b,Vector3(entrance.x,2.46,entrance.y),Vector3(.27,.25,2.05),Color("#2b3d4b"))
    B.add(lamps,Vector3(entrance.x-sign*.16,2.48,entrance.y),Vector3(.059,.089,1.76),Color("#fbe2af"))
    B.add(b,Vector3(entrance.x-.27*sign,.032,entrance.y),Vector3(.88,.062,1.85),Color("#647684"))
    var trigger_x := entrance.x-sign*DOOR_INSET
    B.add(lamps,Vector3(trigger_x,.073,entrance.y),Vector3(.075,.017,1.62),accent)
    for off: float in [-.54,0.,.54]:
        for diag: float in [-1.,1.]:
            var point:=Vector3(trigger_x-sign*.28,.072,entrance.y+off+diag*.092)
            B.add(lamps,point,Vector3(.26,.015,.037),accent,Basis(Vector3.UP,sign*diag*.66))
    for off: float in [-1.10,1.10]:
        B.add(b,Vector3(entrance.x+.19*sign,1.37,entrance.y+off),Vector3(.38,2.73,.29),DARK)
    B.build(self,b,"Parking pad and entry",false,"cast")
    B.build(self,lamps,"Bay and door markers",true)
    _letters(self,"WALK IN",Vector3(entrance.x-sign*.19,2.85,entrance.y),accent,-sign*PI*.5,.64)

func _showroom(parent: Node3D,b: Array,l: Array,c: Color) -> void:
    var raise_roof := Basis(Vector3.BACK,.104)
    B.add(b,Vector3(0,5.98,0),Vector3(13.4,.59,21.6),Color("#607986"),raise_roof)
    B.add(b,Vector3(-6.45,5.24,0),Vector3(.37,1.12,20.0),DARK)
    B.add(l,Vector3(-6.68,5.93,0),Vector3(.21,.096,20.4),c)
    for z in [-6.8,-4.6,-2.4,2.4,4.6,6.8]:
        B.add(b,Vector3(3.73,2.7,z),Vector3(.32,4.78,.25),STEEL)
        B.add(l,Vector3(3.49,3.06,z),Vector3(.091,2.36,.099),c)
    var stage := MeshInstance3D.new()
    var stage_mesh := CylinderMesh.new()
    stage_mesh.top_radius=3.10
    stage_mesh.bottom_radius=3.22
    stage_mesh.height=.34
    stage_mesh.radial_segments=24
    var mat := StandardMaterial3D.new()
    mat.albedo_color=Color("#637781")
    mat.metallic=.38
    stage_mesh.material=mat
    stage.mesh=stage_mesh
    stage.position=Vector3(.0,.30,0)
    parent.add_child(stage)
    var demo := KITE.instantiate() as Node3D
    demo.name="Kite S2 display"
    demo.position=Vector3(0,1.24,0)
    demo.rotation.y=1.14
    demo.scale=Vector3.ONE*1.45
    parent.add_child(demo)
    _letters(parent,"KITE S2",Vector3(-3.6,1.07,3.76),c,-PI*.5,.65)
    for z in [-7.0,7.0]:
        B.add(b,Vector3(1.7,.88,z),Vector3(2.1,1.48,1.25),DARK)
        B.add(l,Vector3(.59,1.40,z),Vector3(.115,.15,1.10),CYAN)

func _upgrade(b: Array,l: Array,c: Color) -> void:
    B.add(b,Vector3(.0,5.87,0),Vector3(14.25,.64,21.45),STEEL)
    B.add(b,Vector3(-6.47,5.32,0),Vector3(.54,1.07,20.9),DARK)
    for z in [-6.1,0.,6.1]:
        B.add(b,Vector3(2.5,4.65,z),Vector3(6.9,.44,4.9),DARK)
        for j in 10:
            B.add(b,Vector3(2.5,2.22+j*.247,z),Vector3(.20,.066,4.16),STEEL)
        for s in [-1.,1.]:
            ART.bar(b,Vector3(-1.0,2.2,z+s*2.35),Vector3(-1.,4.42,z+s*.75),.17,c)
        B.add(l,Vector3(-3.26,4.66,z),Vector3(.34,.066,4.07),AMBER)
        for i in range(7):
            B.add(b,Vector3(-3.14,.145,z+(i-3)*.64),Vector3(1.4,.024,.14),c)
    B.add(l,Vector3(-6.78,5.84,0),Vector3(.10,.11,20.0),c)

func _paint(b: Array,l: Array,c: Color) -> void:
    B.add(b,Vector3(.5,5.99,0),Vector3(13.7,.75,21.8),Color("#534b67"))
    B.add(b,Vector3(-6.42,5.35,0),Vector3(.60,1.14,21.0),DARK)
    var samples := [Color("#88ceca"),Color("#45788a"),Color("#b38887"),Color("#c15992"),Color("#bba8ce"),Color("#e9ceae")]
    for i in samples.size():
        var z := (i-2.5)*2.94
        var lean := Basis(Vector3.BACK,-.115)
        B.add(b,Vector3(4.6,2.43,z),Vector3(.46,4.7,2.85),samples[i],lean)
        B.add(l,Vector3(4.18,3.88,z),Vector3(.09,.155,2.45),samples[i].lightened(.57),lean)
        B.add(l,Vector3(-4.5,4.68,z),Vector3(2.96,.10,.38),Color("#f2eee1"))
    for z in [-4.0,4.0]:
        B.add(b,Vector3(-1.04,.72,z),Vector3(1.34,1.21,4.19),STEEL)
        B.add(l,Vector3(-1.75,1.06,z),Vector3(.11,.10,3.88),c)
    B.add(l,Vector3(-6.76,5.86,0),Vector3(.13,.14,20.25),c)

func _decor(b: Array,l: Array,c: Color) -> void:
    B.add(b,Vector3(.05,5.71,0),Vector3(13.8,.62,21.4),Color("#789285"))
    B.add(b,Vector3(-6.38,5.34,0),Vector3(.55,1.05,21.05),DARK)
    for z in [-6.1,0.,6.1]:
        B.add(b,Vector3(1.65,.55,z),Vector3(4.9,.86,4.25),STEEL)
        B.add(l,Vector3(-.86,.86,z),Vector3(.10,.074,3.96),c)
        for j in 5:
            B.add(b,Vector3(2.6,1.39,z+(j-2)*.72),Vector3(.82,1.36,.59),
                [Color("#925f4d"),Color("#7c978b"),Color("#b8a488")][j%3])
        B.add(b,Vector3(3.8,3.14,z),Vector3(.30,1.62,3.99),DARK)
        for j in 10:
            B.add(b,Vector3(3.60,3.18,z+(j-4.5)*.31),Vector3(.13,1.22,.054),STEEL)
        B.add(l,Vector3(3.51,3.89,z),Vector3(.13,.10,3.4),AMBER)
    B.add(l,Vector3(-6.72,5.84,0),Vector3(.13,.115,20.22),c)

func _road_marker(at: Vector3,tint: Color,title: String,subtitle: String) -> void:
    var sign := Node3D.new()
    sign.position=at
    add_child(sign)
    var b: Array=[]
    B.add(b,Vector3(0,1.45,0),Vector3(.27,2.90,.26),DARK)
    B.add(b,Vector3(0,3.08,0),Vector3(5.55,1.06,.23),Color("#172331"))
    B.build(sign,b,"Wayfinding pole")
    for d in [-1.,1.]:
        var yaw := 0. if d>0 else PI
        _letters(sign,title,Vector3(0,3.27,d*.13),tint,yaw,.71)
        _letters(sign,subtitle,Vector3(0,2.94,d*.131),Color("#cad8dd"),yaw,.40)

static func _letters(parent: Node3D,value: String,at: Vector3,tint: Color,yaw: float,scale_factor: float) -> void:
    var l := Label3D.new()
    l.text=value
    l.font_size=76
    l.pixel_size=.0079*scale_factor
    l.modulate=tint
    l.outline_size=1
    l.position=at
    l.rotation.y=yaw
    l.visibility_range_end=142.
    parent.add_child(l)
