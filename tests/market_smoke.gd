extends SceneTree
const DATA := preload("res://scripts/market/catalog.gd")
const STREETS := preload("res://scripts/market/street_shops.gd")
const MINIMAP := preload("res://scripts/world/city_minimap.gd")
const ROOM := preload("res://scripts/market/shop_interior.gd")
const PROFILE := preload("res://scripts/market/progress.gd")
var failed := false
var game: Node
var profile_path := ""

func _initialize() -> void:
    run.call_deferred()

func require(ok: bool, msg: String) -> void:
    if not ok:
        failed=true
        push_error("Market regression: "+msg)

func tap(p: Vector2) -> void:
    var a := InputEventScreenTouch.new()
    a.index=0
    a.pressed=true
    a.position=p
    root.push_input(a,true)
    var b := InputEventScreenTouch.new()
    b.index=0
    b.pressed=false
    b.position=p
    root.push_input(b,true)

func stop_at(p: Vector2) -> void:
    game.craft.position=Vector3(p.x,.65,p.y)
    game.speed=0.
    game.craft.velocity=Vector3.ZERO
    await physics_frame
    await process_frame
    await process_frame

func walk_to(where: Vector3) -> void:
    var target := Vector2(where.x,where.z)
    for i in 255:
        var v := target-Vector2(game.player.position.x,game.player.position.z)
        if v.length()<.56:
            break
        game.player.rotation.y=atan2(-v.x,-v.y)
        game.walk_controls.movement=Vector2(0,-1)
        await physics_frame
    game.walk_controls.movement=Vector2.ZERO
    await process_frame
    require(target.distance_to(Vector2(game.player.position.x,game.player.position.z))<.85,"Walkable aisle reached %s from %s"%[where,game.player.position])

func cross_on_touch(id: String, door: Vector2, side: float) -> bool:
    var target:=Vector2(door.x+side*.80,door.y)
    var angle:=target-Vector2(game.player.position.x,game.player.position.z)
    game.player.rotation.y=atan2(-angle.x,-angle.y)
    var stick:=Vector2(126,root.get_visible_rect().size.y-126)
    var finger:=InputEventScreenTouch.new()
    finger.index=0
    finger.position=stick
    finger.pressed=true
    root.push_input(finger,true)
    var drag:=InputEventScreenDrag.new()
    drag.index=0
    drag.position=stick+Vector2(0,-65)
    drag.relative=Vector2(0,-65)
    root.push_input(drag,true)
    require(game.walk_controls.movement.y<-.5,"Joystick delivers forward movement")
    var saw_overlay:=false
    for i in range(110):
        await physics_frame
        if game.shop_transition.visible:
            saw_overlay=true
        if game.inside_shop==id and not game.shop_transition.visible:
            break
    var release:=InputEventScreenTouch.new()
    release.index=0
    release.position=drag.position
    release.pressed=false
    root.push_input(release,true)
    require(saw_overlay,"Door paints a named loading card")
    require(game.walk_controls.move_finger==-1 and game.walk_controls.movement.is_zero_approx(),"Walking input is reset through the load")
    return game.inside_shop==id and not game.shop_transition.visible

func open_site(kind: String) -> bool:
    var p: Vector2=DATA.PLACES[kind].position
    await stop_at(p)
    if kind=="courier":
        tap(game.market_button.get_global_rect().get_center())
    else:
        require(not game.market_button.visible and not game.shop_panel.showing(),"No vendor shortcut from the road")
        var bay := STREETS.parking_bay(kind)
        var approach := STREETS.road_approach(kind)
        var side: float=STREETS.SIDES[kind]
        require(STREETS.valid_approach(kind),"Shop entrance is on a connected road: "+kind)
        require(MINIMAP.pin_world(kind)==bay and signf(MINIMAP.pin_offset(kind).x)==side,"Pin marks the real bay on the correct road side: "+kind)
        await physics_frame
        var space: PhysicsDirectSpaceState3D=game.craft.get_world_3d().direct_space_state
        for z: float in [-1.30,0.,1.30]:
            var from:=Vector3(approach.x,.62,approach.y+z)
            var to:=Vector3(bay.x+side*.60,.62,bay.y+z)
            var ray:=PhysicsRayQueryParameters3D.create(from,to,1,[game.craft.get_rid(),game.player.get_rid()])
            require(space.intersect_ray(ray).is_empty(),"Road-to-bay drive entrance is unblocked: "+kind)
        await stop_at(bay)
        require(game.market_button.visible,"Marked parking action at "+kind)
        tap(game.market_button.get_global_rect().get_center())
        await physics_frame
        await process_frame
        require(not game.driving and game.parked_shop==kind and game.inside_shop.is_empty(),"Parking spawns the player outside, not in the shop")
        var door := STREETS.front_door(kind)
        var plane:=door.x-side*STREETS.DOOR_INSET
        require(not STREETS.crossed_door(kind,Vector3(plane-side*.28,.9,door.y+1.25),Vector3(plane+side*.22,.9,door.y+1.25)),"Walking beside the doorway cannot load")
        require(not STREETS.crossed_door(kind,Vector3(plane+side*.19,.9,door.y),Vector3(plane-side*.20,.9,door.y)),"The outward crossing cannot reload the room")
        await walk_to(Vector3(door.x-side*.97,.9,door.y))
        require(not game.market_button.visible and not game.shop_transition.visible and game.inside_shop.is_empty(),"Waiting near the door does not load or reveal the old button")
        require(await cross_on_touch(kind,door,side),"Touch-stick crossing enters the showroom without tapping")
        require(is_instance_valid(game.interior) and game.inside_shop==kind and not game.shop_panel.showing(),"Door opens a free-walk interior")
        if not is_instance_valid(game.interior):
            return false
        require(game._market_target()=="exit","Counter cannot be used from the door")
        var o: Vector3=game.interior.position
        var desk: Vector3=game.interior.counter_point
        require(game.interior.find_children("*","Light3D",true,false).is_empty(),"Every shop uses the pre-baked light rig")
        var fixtures := game.interior.features.get_node_or_null("Retail asset library") as Node3D
        var counts := {"craft":4,"upgrade":4,"paint":5,"decor":6}
        require(fixtures!=null and fixtures.get_child_count()==counts[kind],"The correct shop's retail models are present")
        if fixtures:
            for node in fixtures.find_children("*","MeshInstance3D",true,false):
                var shader := node.get_active_material(0) as ShaderMaterial
                require(shader!=null and shader.get_shader_parameter("has_diffuse"),"Vendor model keeps its texture under baked light")
        require(not game.garage_lights_on,"No garage fill lamps render during the shop visit")
        require(game.mood.extras.find_children("*","OmniLight3D",true,false).is_empty(),"City fixture lamps use the baked road field")
        if kind=="decor":
            require(game.interior.features.get_node("Fitted merchandise samples").get_child_count()==4,"All four true product samples are present")
            for point: Vector2 in [Vector2(0,3.75),Vector2(3.67,3.06),Vector2(3.67,.58),Vector2(3.67,-2.57),Vector2(-.5,-2.57),Vector2(-3.72,-2.57)]:
                await walk_to(o+Vector3(point.x,.88,point.y))
        await walk_to(o+Vector3(desk.x,.88,4.32))
        await walk_to(o+Vector3(desk.x,.88,desk.z))
        require(game._market_target()=="counter:"+kind,"Counter reached through the actual room collision")
        tap(game.market_button.get_global_rect().get_center())
    await process_frame
    await process_frame
    var ok: bool=game.shop_panel.showing() and game.shop_panel.kind==kind
    require(ok,"Touch opened "+kind)
    return ok

func close() -> void:
    if game.shop_panel.showing():
        tap(game.shop_panel.close_button.get_global_rect().get_center())
        await process_frame
        require(not game.shop_panel.showing(),"Touch closes the shop menu")
    if is_instance_valid(game.interior):
        var spot: String=game.inside_shop
        var parked: Vector3=game.craft.position
        var o: Vector3=game.interior.position
        var desk: Vector3=game.interior.counter_point
        await walk_to(o+Vector3(desk.x,.88,4.31))
        await walk_to(o+ROOM.SPAWN)
        require(game._market_target()=="exit","The exit is walkable")
        tap(game.market_button.get_global_rect().get_center())
        await physics_frame
        await process_frame
        for i in 36:
            await physics_frame
        require(game.entering_shop.is_empty() and not game.shop_transition.visible,"Returning to the street never triggers the door again")
        require(game.inside_shop.is_empty() and not game.driving and game.craft.position.is_equal_approx(parked),"Door returns next to the same parked craft")
        var bay := STREETS.parking_bay(spot)
        var side: float=STREETS.SIDES[spot]
        await walk_to(Vector3(bay.x+side*1.31,.91,bay.y))
        require(game.action.visible,"Player can reboard the parked craft")
        tap(game.action.get_global_rect().get_center())
        await physics_frame
        await process_frame
        require(game.driving,"One touch reboards after a shop visit")

func tap_first() -> void:
    var button: Button=game.shop_panel.first_action
    if not is_instance_valid(button):
        require(false,"Scrollable action exists")
        return
    var view := game.shop_panel.rows.get_parent() as ScrollContainer
    view.ensure_control_visible(button)
    await process_frame
    tap(button.get_global_rect().get_center())
    await process_frame
    await process_frame

func run_delivery() -> void:
    if not await open_site("courier"):
        return
    var before: int=game.profile.balance
    await tap_first()
    require(game.courier.running and not game.shop_panel.showing(),"Touch starts a free courier run")
    # This fixture advances through the real checkpoint coordinates continuously.
    for z in range(143,415,3):
        game.craft.position=Vector3(0,.65,z)
        await physics_frame
    require(not game.courier.running and game.profile.balance==before+650,"Completing all gates credits once")

func run() -> void:
    root.size=Vector2i(1280,720)
    profile_path="user://market_test_%d.cfg"%Time.get_ticks_usec()
    OS.set_environment("FOUNDRY_SAVE_PATH",profile_path)
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    game=current_scene
    if game==null or game.get("profile")==null:
        require(false,"Gameplay ready with economy profile")
        quit(1)
        return
    require(game.profile.balance==0 and not game.profile.is_owned("kite"),"First session starts with no currency")
    game.player.position=Vector3(-1.45,.89,1.2)
    await physics_frame
    await process_frame
    tap(game.action.get_global_rect().get_center())
    await process_frame
    require(game.driving,"Touch boards starting craft")
    if await open_site("craft"):
        await tap_first()
        require(game.profile.balance==0 and game.profile.craft=="yardbird","Insufficient funds prevent the sale")
        await close()
    await run_delivery()
    if await open_site("craft"):
        await tap_first()
        require(game.profile.balance==230 and game.craft.get_node("StarterCraftVisual").get_meta("owned_craft")=="kite","Paid showroom purchase equips a new model")
        await close()
    if await open_site("upgrade"):
        await tap_first()
        require(game.profile.balance==10 and is_equal_approx(game.profile.speed_factor(),1.09),"Upgrade consumes earned credits and changes the speed limit factor")
        await close()
    await run_delivery()
    if await open_site("paint"):
        await tap_first()
        var overrides := 0
        for visual in game.craft.get_node("StarterCraftVisual").find_children("*","MeshInstance3D",true,false):
            for k in visual.mesh.get_surface_count():
                if visual.get_surface_override_material(k):
                    overrides+=1
        require(game.profile.balance==585 and game.profile.paint=="petrol" and overrides>0,"Paint purchase recolors the craft")
        await close()
    if await open_site("decor"):
        await tap_first()
        require(game.profile.balance==460 and game.furniture.has_node("toolwall"),"Garage store purchase places the owned object")
        await close()
    game._return_to_garage()
    await physics_frame
    await process_frame
    tap(game.action.get_global_rect().get_center())
    await physics_frame
    await process_frame
    require(not game.driving and game.furniture.has_node("toolwall"),"Furniture is present when returning to the garage")
    tap(game.market_button.get_global_rect().get_center())
    await process_frame
    await process_frame
    require(game.shop_panel.kind=="garage","Decorate spot is reachable on foot")
    await tap_first()
    require(not game.furniture.has_node("toolwall") and game.profile.balance==460 and game.profile.is_owned("toolwall"),"Storing décor is free and preserves ownership")
    await tap_first()
    require(game.furniture.has_node("toolwall") and game.profile.balance==460,"Placing owned décor again does not recharge")
    await close()
    var reloaded := PROFILE.new(profile_path)
    require(reloaded.balance==460 and reloaded.craft=="kite" and reloaded.paint=="petrol"
        and reloaded.placements.wall=="toolwall" and reloaded.mods.drive==1,"A fresh profile loads purchases, wallet and placement")
    var invalid: Dictionary = reloaded.use_item("not-an-item",true)
    require(not invalid.ok and reloaded.balance==460,"Invalid purchase cannot alter wallet")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_path))
    if not failed:
        print("MARKET_SMOKE: PASS | four automatic touch-stick entries, safe exits, purchases, and save/reload")
    quit(1 if failed else 0)
