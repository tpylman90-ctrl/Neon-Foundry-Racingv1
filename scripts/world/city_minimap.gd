extends Control

const PLAN := preload("res://scripts/world/city_layout.gd")
const W := 224.0
const H := 180.0
const PAD := 18.0
var roads: Array[Dictionary] = []
var car := Vector2.ZERO
var road_heading := Vector2(0,1)

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    custom_minimum_size = Vector2(W,H)
    roads = PLAN.edges()

func set_vehicle(p: Vector3, forward: Vector3) -> void:
    car = Vector2(p.x,p.z)
    road_heading = Vector2(forward.x,forward.z).normalized()
    queue_redraw()

func _project(p: Vector2) -> Vector2:
    var pos := Vector2(inverse_lerp(-560,555,p.x),inverse_lerp(5,1125,p.y))
    return Vector2(PAD+pos.x*(size.x-PAD*2),size.y-PAD-pos.y*(size.y-PAD*2-9))

func _draw() -> void:
    var panel := Rect2(Vector2.ZERO,size)
    draw_rect(panel,Color("#12202be8"))
    draw_rect(panel,Color("#526579"),false,1)
    var top := _project(Vector2(PLAN.CANAL_L,PLAN.Z[-1]))
    var bottom := _project(Vector2(PLAN.CANAL_R,PLAN.Z[0]))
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
    var home := _project(PLAN.GARAGE)
    draw_rect(Rect2(home-Vector2(4,4),Vector2(8,8)),Color("#f8d08b"))
    var p := _project(car)
    var f := Vector2(road_heading.x,-road_heading.y)
    var side := Vector2(-f.y,f.x)
    draw_circle(p,8.4,Color("#132430"))
    draw_colored_polygon(PackedVector2Array([p+f*8.4,p-f*5.5+side*5,p-f*5.5-side*5]),Color("#77f0ef"))
    draw_string(ThemeDB.fallback_font,Vector2(11,16),"CITY MAP    /    FREE DRIVE",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("#deebf3"))
