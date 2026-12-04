extends RefCounted
const DATA := preload("res://scripts/market/catalog.gd")
const DEFAULT_SAVE := "user://foundry_progress_v1.cfg"
const CREDIT_CAP := 9999999
var path: String
var balance := 0
var owns := {"yardbird":true,"factory":true}
var craft := "yardbird"
var paint := "factory"
var mods := {"drive":0,"stability":0}
var placements := {"wall":"","pad":"","corner":""}

func _init(save_path: String = DEFAULT_SAVE) -> void:
    path = save_path
    reload()

func reload() -> void:
    balance = 0
    owns = {"yardbird":true,"factory":true}
    craft = "yardbird"
    paint = "factory"
    mods = {"drive":0,"stability":0}
    placements = {"wall":"","pad":"","corner":""}
    var c := ConfigFile.new()
    if c.load(path)!=OK or int(c.get_value("profile","version",0))!=1:
        return
    balance = clampi(int(c.get_value("profile","credits",0)),0,CREDIT_CAP)
    var stock = c.get_value("profile","owned",[])
    if stock is Array:
        for id in stock:
            if id is String and DATA.ITEMS.has(id) and DATA.ITEMS[id].kind!="upgrade":
                owns[id] = true
    var target := str(c.get_value("profile","craft","yardbird"))
    if is_owned(target) and DATA.ITEMS[target].kind=="craft":
        craft = target
    target = str(c.get_value("profile","paint","factory"))
    if is_owned(target) and DATA.ITEMS[target].kind=="paint":
        paint = target
    for mod in mods:
        mods[mod] = clampi(int(c.get_value("upgrades",mod,0)),0,2)
    for slot in placements:
        var item := str(c.get_value("garage",slot,""))
        if is_owned(item) and DATA.ITEMS[item].get("slot","")==slot:
            placements[slot] = item

func is_owned(id: String) -> bool:
    return owns.has(id)

func price(id: String) -> int:
    if not DATA.ITEMS.has(id):
        return -1
    var base: int = DATA.ITEMS[id].price
    return base+120*int(mods.get(id,0)) if DATA.ITEMS[id].kind=="upgrade" else base

func _snapshot() -> Dictionary:
    return {"balance":balance,"owns":owns.duplicate(),"craft":craft,"paint":paint,
        "mods":mods.duplicate(),"placements":placements.duplicate()}

func _commit(next: Dictionary) -> bool:
    var file := ConfigFile.new()
    file.set_value("profile","version",1)
    file.set_value("profile","credits",next.balance)
    file.set_value("profile","owned",next.owns.keys())
    file.set_value("profile","craft",next.craft)
    file.set_value("profile","paint",next.paint)
    for mod in next.mods:
        file.set_value("upgrades",mod,next.mods[mod])
    for slot in next.placements:
        file.set_value("garage",slot,next.placements[slot])
    var tmp := path+".tmp"
    if file.save(tmp)!=OK:
        return false
    if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(path))!=OK:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
        return false
    balance=next.balance
    owns=next.owns
    craft=next.craft
    paint=next.paint
    mods=next.mods
    placements=next.placements
    return true

func earn(amount: int) -> bool:
    if amount<=0:
        return false
    var next := _snapshot()
    next.balance = mini(CREDIT_CAP,balance+amount)
    return _commit(next)

func use_item(id: String, allow_buy: bool) -> Dictionary:
    if not DATA.ITEMS.has(id):
        return {"ok":false,"message":"Item not found."}
    var item: Dictionary = DATA.ITEMS[id]
    var next := _snapshot()
    var charge := 0
    if item.kind=="upgrade":
        if not allow_buy or int(mods[id])>=2:
            return {"ok":false,"message":"Upgrade already at its maximum."}
        charge = price(id)
        next.mods[id] = int(mods[id])+1
    elif not is_owned(id):
        if not allow_buy:
            return {"ok":false,"message":"Buy this at Bay & Beam first."}
        charge = price(id)
        next.owns[id] = true
    if charge>balance:
        return {"ok":false,"message":"You need %d more credits."%(charge-balance)}
    next.balance = balance-charge
    var verb := "Equipped"
    match item.kind:
        "craft": next.craft=id
        "paint": next.paint=id
        "upgrade": verb="Installed"
        "decor":
            var slot: String = item.slot
            if next.placements[slot]==id:
                next.placements[slot]=""
                verb="Stored"
            else:
                next.placements[slot]=id
                verb="Placed"
    if not _commit(next):
        return {"ok":false,"message":"Couldn’t save. No credits were spent."}
    var suffix := " · −%d CR"%charge if charge>0 else ""
    return {"ok":true,"message":"%s %s%s."%[verb,item.name,suffix]}

func speed_factor() -> float:
    return 1.+.09*int(mods.drive)

func acceleration_factor() -> float:
    return 1.+.13*int(mods.drive)

func steering_factor() -> float:
    return 1.+.075*int(mods.stability)
