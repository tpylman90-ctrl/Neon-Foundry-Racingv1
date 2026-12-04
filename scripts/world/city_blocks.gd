extends RefCounted
const PLAN := preload("res://scripts/world/city_layout.gd")
const BATCH := preload("res://scripts/world/city_batch.gd")
const KIT := preload("res://scripts/world/city_street_library.gd")
const ART := preload("res://scripts/world/city_art.gd")
const WALLS := [Color("#926653"),Color("#b5a689"),Color("#6f6889"),Color("#547579"),Color("#8e9eaf")]
const GLAZING := [Color("#324350"),Color("#35584e"),Color("#373555"),Color("#224f56"),Color("#334e6c")]

static func profile(c: Vector2i) -> Dictionary:
    var center := PLAN.cell_center(c)
    var d := PLAN.district(center)
    var rng := RandomNumberGenerator.new()
    rng.seed = 37017+c.x*2557+c.y*7919
    var lo := Vector2(PLAN.X[c.x]+17,PLAN.Z[c.y]+17)
    var hi := Vector2(PLAN.X[c.x+1]-17,PLAN.Z[c.y+1]-17)
    var lots: Array[Rect2] = []
    if c.x==4:
        lots.append(Rect2(lo.x+3,lo.y+4,PLAN.CANAL_L-lo.x-15,hi.y-lo.y-8))
        lots.append(Rect2(PLAN.CANAL_R+12,lo.y+4,hi.x-PLAN.CANAL_R-15,hi.y-lo.y-8))
    else:
        var half := (hi-lo)*.5
        for oz in range(2):
            for ox in range(2):
                lots.append(Rect2(lo+Vector2(ox,oz)*half+Vector2(6,6),half-Vector2(12,12)))
    var far: Array = []
    var turf: Array = []
    var details: Array = []
    var lights: Array = []
    var props := {}
    var hulls: Array[Array] = []
    for i in lots.size():
        var lot := lots[i]
        var pos := lot.get_center()
        if d==1 and (i==1 or (i==2 and c.y%2==0)):
            _park(far,turf,props,pos,lot.size,c,i)
            continue
        var w := lot.size.x*rng.randf_range(.52,.88)
        var l := lot.size.y*rng.randf_range(.48,.78)
        var h := rng.randf_range(8,22)
        if d==2 or d==4:
            h = rng.randf_range(26,69)
        if d==3:
            h = rng.randf_range(9,28)
        var tint: Color = WALLS[d].lightened(rng.randf_range(0,.15))
        var trim: Color = PLAN.COLORS[d]
        var at := Vector3(pos.x,0,pos.y)
        BATCH.add(far,at+Vector3.UP*h*.5,Vector3(w,h,l),tint)
        hulls.append([at+Vector3.UP*h*.5,Vector3(w,h,l)])
        BATCH.add(far,at+Vector3.UP*(h+.45),Vector3(w*.93,1,l*.94),tint.darkened(.24))
        if h>30:
            var crown_h := h*rng.randf_range(.15,.25)
            BATCH.add(far,at+Vector3.UP*(h+crown_h*.5),Vector3(w*.66,crown_h,l*.70),tint.lightened(.13))
            BATCH.add(far,at+Vector3.UP*(h+crown_h+.2),Vector3(w*.59,.7,l*.63),trim.darkened(.20))
        ART.facade(d,far,details,lights,at,w,h,l,tint,rng,i)
        if d==3 and c.y%2==0:
            for n in 3:
                BATCH.add(details,at+Vector3((n-1)*4,1, l*.5+4),Vector3(3.5,2.0,5.4),trim.darkened(n*.12))
    if c.x==4:
        for x in [PLAN.CANAL_L-5.5, PLAN.CANAL_R+5.5]:
            _walkway(far,details,lights,Vector2(x,center.y),Vector2(9,hi.y-lo.y),PLAN.COLORS[d],d)
        ART.waterside(details,lights,center.y,lo.y,hi.y,c.y)
    else:
        _walkway(far,details,lights,center,hi-lo,PLAN.COLORS[d],d)
        ART.block_street(c,d,center,lo,hi,far,details,lights)
    KIT.apply_cell(props,c,d)
    return {"far":far,"detail":details,"light":lights,"hulls":hulls,"turf":turf,"props":props}

static func _walkway(far: Array, details: Array, lights: Array, p: Vector2, size: Vector2, color: Color, d: int) -> void:
    var at := Vector3(p.x,0,p.y)
    BATCH.add(far,at+Vector3.DOWN*.035,Vector3(size.x,.13,size.y),KIT.CURB_TONES[d])
    for s in [-1.,1.]:
        for f in [-.38,.0,.38]:
            var post := at+Vector3(s*(size.x*.5-1.6),0,f*size.y)
            BATCH.add(details,post+Vector3.UP*2.3,Vector3(.15,4.6,.15),Color("#242e36"))
            BATCH.add(lights,post+Vector3.UP*4.6,Vector3(1.2,.13,.27),color.lightened(.46))

static func _park(far: Array, turf: Array, props: Dictionary, p: Vector2, size: Vector2, c: Vector2i, lot: int) -> void:
    var at := Vector3(p.x,.055,p.y)
    BATCH.add(turf,at,Vector3(size.x*.91,.2,size.y*.84),Color("#58724c"))
    BATCH.add(far,at+Vector3.UP*.12,Vector3(4.4,.1,size.y*.73),Color("#a89b7d"))
    BATCH.add(far,at+Vector3.UP*.12,Vector3(size.x*.75,.1,4.4),Color("#a89b7d"))
    # Mixed canopy at the outer planting beds and a clear cross path through the green.
    for sx in [-1.,1.]:
        for dz in [-.29,.25]:
            var seed := int(c.x*9+c.y*19+sx*3+lot)
            var p0 := at+Vector3(sx*size.x*.31,.10,dz*size.y)
            KIT.place(props,"canopy" if (seed+int(dz*10))%3==0 else "tree",p0,seed*.71,.70+float(posmod(seed,5))*.077)
        KIT.place(props,"bench",at+Vector3(sx*5.8,.109,3.28),PI if sx<0. else 0.,1.)
        KIT.place(props,"planter",at+Vector3(sx*5.8,.108,-2.68),.15*sx,1.)
        KIT.place(props,"shrub",at+Vector3(sx*5.8,.46,-2.68),.21*sx,.72)
