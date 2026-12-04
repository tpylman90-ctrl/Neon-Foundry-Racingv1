extends Control

const SHOPS := preload("res://scripts/market/street_shops.gd")
const CATALOG := preload("res://scripts/market/catalog.gd")
const PLAN := preload("res://scripts/world/city_layout.gd")
const W := 224.0
const H := 180.0
const PAD := 18.0
var roads: Array[Dictionary] = []
var car := Vector2.ZERO
var road_heading := Vector2(0,1)
var gate_active := false
var gate_position := Vector2.ZERO

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    custom_minimum_size = Vector2(W,H)
    roads = PLAN.edges()

func set_vehicle(p: Vector3, forward: Vector3) -> void:
    car = Vector2(p.x,p.z)
    road_heading = Vector2(forward.x,forward.z).normalized()
    queue_redraw()

func show_gate(p: Vector2, active: bool) -> void:
    gate_position=p
    gate_active=active
    queue_redraw()

func _project(p: Vector2) -> Vector2:
    var pos := Vector2(inverse_lerp(-560,555,p.x),inverse_lerp(5,1125,p.y))
    return Vector2(PAD+pos.x*(size.x-PAD*2),PAD+9.0+pos.y*(size.y-PAD*2-9))

static func pin_world(id: String) -> Vector2:
    if id=="courier":
        return CATALOG.PLACES[id].position
    return SHOPS.parking_bay(id)

static func pin_offset(id: String) -> Vector2:
    if id=="courier":
        return Vector2(-9,-1)
    # The Canal Road pull-off is narrow on the map: move the badge along the bank
    # rather than drawing its center in the water. The leader remains at the bay.
    if id=="decor":
        return Vector2(3.,9.)
    return Vector2(8.*float(SHOPS.SIDES[id]),0.)

func _draw() -> void:
    var panel := Rect2(Vector2.ZERO,size)
    draw_rect(panel,Color("#12202be8"))
    draw_rect(panel,Color("#526579"),false,1)
    var top := _project(Vector2(PLAN.CANAL_L,PLAN.Z[0]))
    var bottom := _project(Vector2(PLAN.CANAL_R,PLAN.Z[-1]))
    draw_rect(Rect2(top,bottom-top),Color("#286376"))
    for e in roads:
        var a: Vector2 = _project(e.a)
        var b: Vector2 = _project(e.b)
        var c := Color("#778da0")
        if e.kind=="boulevard":
            c = Color("#d9ae73")
        elif e.kind=="canal":
            c = Color("#7ac6c6")
        elif e.kind=="skyway":
            c = Color("#c6ace5")
        draw_line(a,b,c,2.1 if e.kind!="street" else 1.25,true)
    for id in CATALOG.PLACES:
        var place: Dictionary = CATALOG.PLACES[id]
        var q := _project(pin_world(id))
        var h := q + pin_offset(id)
        draw_line(q,h,place.color,1.,true)
        draw_circle(q,1.45,place.color)
        draw_circle(h,5.7,Color("#1d2633"))
        draw_circle(h,5.1,place.color,false,1.)
        draw_string(ThemeDB.fallback_font,h+Vector2(-3.2,3.45),place.short,HORIZONTAL_ALIGNMENT_LEFT,-1,8,place.color)
    if gate_active:
        var g := _project(gate_position)
        draw_circle(g,7.2,Color("#fff0a4"),false,1.9,true)
    var home := _project(PLAN.GARAGE)
    draw_rect(Rect2(home-Vector2(4,4),Vector2(8,8)),Color("#f8d08b"))
    var p := _project(car)
    var f := road_heading
    var side := Vector2(-f.y,f.x)
    draw_circle(p,8.4,Color("#132430"))
    draw_colored_polygon(PackedVector2Array([p+f*8.4,p-f*5.5+side*5,p-f*5.5-side*5]),Color("#77f0ef"))
    draw_string(ThemeDB.fallback_font,Vector2(11,16),"CITY MAP   /   SHOPS & COURIER",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("#deebf3"))
