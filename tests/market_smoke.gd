extends SceneTree
const DATA := preload("res://scripts/market/catalog.gd")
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

func open_site(kind: String) -> bool:
    var p: Vector2=DATA.PLACES[kind].position
    await stop_at(p)
    require(game.market_button.visible,"Roadside action at "+kind)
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
        require(not game.shop_panel.showing(),"Touch closes the shop")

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
        print("MARKET_SMOKE: PASS | earned, spent, equipped, painted, decorated and reloaded")
    quit(1 if failed else 0)
