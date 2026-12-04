extends RefCounted
const PLAN := preload("res://scripts/world/city_layout.gd")
const BATCH := preload("res://scripts/world/city_batch.gd")
const WALLS := [Color("#655b54"),Color("#5e6f65"),Color("#485363"),Color("#526c74"),Color("#67778a")]
const GLAZING := [Color("#263a44"),Color("#304e4e"),Color("#213349"),Color("#28464e"),Color("#293b56")]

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
    var details: Array = []
    var lights: Array = []
    var hulls: Array[Array] = []
    for i in lots.size():
        var lot := lots[i]
        var pos := lot.get_center()
        if d==1 and (i==1 or (i==2 and c.y%2==0)):
            _park(far,details,pos,lot.size)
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
        var levels := mini(8,int(h/5.0))
        for level in levels:
            var y := 4.0+level*(h-4.6)/levels
            # Continuous glazing is broken up by repeated vertical mullions.
            for s in [-1.,1.]:
                BATCH.add(details,at+Vector3(s*(w*.5+.08),y,0),Vector3(.24,1.45,l*.91),GLAZING[d])
                BATCH.add(details,at+Vector3(0,y,s*(l*.5+.08)),Vector3(w*.91,1.45,.24),GLAZING[d])
        for s in [-1.,1.]:
            for f in [-.34,0.,.34]:
                BATCH.add(details,at+Vector3(s*(w*.50+.18),h*.51,f*l),Vector3(.40,h*.91,.52),tint.lightened(.16))
                BATCH.add(details,at+Vector3(f*w,h*.51,s*(l*.50+.18)),Vector3(.55,h*.91,.4),tint.lightened(.16))
            BATCH.add(details,at+Vector3(0,3.0,s*(l*.5+.38)),Vector3(w*.43,3.3,.85),GLAZING[d])
            BATCH.add(lights,at+Vector3(0,5.1,s*(l*.5+.55)),Vector3(w*.49,.27,.34),trim.lightened(.20))
            BATCH.add(lights,at+Vector3(s*(w*.50+.32),h-.9,0),Vector3(.25,.25,l*.90),trim.lightened(.16))
        if d==3 and c.y%2==0:
            for n in 3:
                BATCH.add(details,at+Vector3((n-1)*4,1, l*.5+4),Vector3(3.5,2.0,5.4),trim.darkened(n*.12))
    # Waterfront blocks have two independent quays, not one slab covering the canal.
    if c.x==4:
        for x in [PLAN.CANAL_L-5.5, PLAN.CANAL_R+5.5]:
            _walkway(far,details,lights,Vector2(x,center.y),Vector2(9,hi.y-lo.y),PLAN.COLORS[d])
    else:
        _walkway(far,details,lights,center,hi-lo,PLAN.COLORS[d])
    if c==Vector2i(2,3):
        var landmark := Vector3(lo.x+9,0,lo.y+9)
        BATCH.add(far,landmark+Vector3.UP*46,Vector3(8,92,8),Color("#a67fbc"))
        BATCH.add(far,landmark+Vector3.UP*80,Vector3(18,6,18),Color("#ceb5dc"))
        BATCH.add(lights,landmark+Vector3.UP*94,Vector3(2,5,2),Color("#f6b8ee"))
        hulls.append([landmark+Vector3.UP*46,Vector3(8,92,8)])
    return {"far":far,"detail":details,"light":lights,"hulls":hulls}

static func _walkway(far: Array, details: Array, lights: Array, p: Vector2, size: Vector2, color: Color) -> void:
    var at := Vector3(p.x,0,p.y)
    BATCH.add(far,at+Vector3.DOWN*.035,Vector3(size.x,.13,size.y),Color("#62656a"))
    for s in [-1.,1.]:
        for f in [-.38,.0,.38]:
            var post := at+Vector3(s*(size.x*.5-1.6),0,f*size.y)
            BATCH.add(details,post+Vector3.UP*2.3,Vector3(.15,4.6,.15),Color("#242e36"))
            BATCH.add(lights,post+Vector3.UP*4.6,Vector3(1.2,.13,.27),color.lightened(.46))

static func _park(far: Array, details: Array, p: Vector2, size: Vector2) -> void:
    var at := Vector3(p.x,.055,p.y)
    BATCH.add(far,at,Vector3(size.x*.91,.2,size.y*.84),Color("#4f7457"))
    BATCH.add(far,at+Vector3.UP*.12,Vector3(3.8,.1,size.y*.73),Color("#a9a695"))
    for sx in [-1.,1.]:
        for sz in [-1.,0.,1.]:
            var p0 := at+Vector3(sx*size.x*.28,0,sz*size.y*.27)
            BATCH.add(details,p0+Vector3.UP*2.6,Vector3(.42,5.2,.42),Color("#585040"))
            BATCH.add(far,p0+Vector3.UP*5.45,Vector3(5.5,4.3,5.5),Color("#658962"))
            BATCH.add(details,p0+Vector3(-.8,7,1.1),Vector3(3.5,2.5,3.9),Color("#7e9a6e"))
