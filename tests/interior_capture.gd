extends SceneTree
const STREET := preload("res://scripts/market/street_shops.gd")
const ROOM := preload("res://scripts/market/shop_interior.gd")

func _initialize() -> void:
    run.call_deferred()

func snap(dir: String,file: String) -> bool:
    for i in 11:
        await RenderingServer.frame_post_draw
    var im := root.get_texture().get_image()
    return not im.is_empty() and im.get_width()>=850 and im.save_jpg(dir.path_join(file+".jpg"),.91)==OK

func run() -> void:
    var out := OS.get_environment("INTERIOR_CAPTURE_DIR")
    if out.is_empty() or DisplayServer.get_name()=="headless":
        quit(1)
        return
    var save := "user://interior_shots_%d.cfg"%Time.get_ticks_usec()
    OS.set_environment("FOUNDRY_SAVE_PATH",save)
    DirAccess.make_dir_recursive_absolute(out)
    root.size=Vector2i(1280,720)
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    var game := current_scene
    if game==null or game.get("profile")==null:
        quit(2)
        return
    game.profile.earn(650)
    game.set_physics_process(false)
    game._set_look(false)
    var photos := Camera3D.new()
    photos.fov=66.
    game.add_child(photos)
    # Each pair is a full-room establishing angle plus an eye-level walk-up.
    var close: Dictionary={
        "craft":[Vector3(-.70,1.73,-3.25),Vector3(-4.68,1.19,-5.30)],
        "upgrade":[Vector3(4.02,1.72,.68),Vector3(5.66,1.14,-2.45)],
        "paint":[Vector3(2.64,1.75,3.48),Vector3(4.91,1.08,1.74)],
        "decor":[Vector3(.66,1.77,4.6),Vector3(2.93,1.22,2.31)],
    }
    for shot in [["craft","Talon_Showroom"],["upgrade","Forge_Lab"],["paint","Prism_Studio"],["decor","Bay_And_Beam"]]:
        var id: String=shot[0]
        game._park_at_market(id)
        game.display.hide()
        game.walk_controls.hide()
        var door := STREET.front_door(id)
        var bay := STREET.parking_bay(id)
        var side: float=STREET.SIDES[id]
        photos.position=Vector3(bay.x-6.5*side,3.20,bay.y+10.5*side)
        photos.look_at(Vector3(door.x,2.14,door.y+1.0*side))
        photos.make_current()
        if not await snap(out,shot[1]+"_1_Exterior"):
            quit(3)
            return
        game._enter_market(id)
        if game.inside_shop!=id:
            quit(4)
            return
        game.display.hide()
        game.walk_controls.hide()
        var origin: Vector3=game.interior.position
        photos.position=origin+Vector3(.25,2.24,6.51)
        photos.look_at(origin+Vector3(-.28,1.60,-3.33))
        photos.make_current()
        if not await snap(out,shot[1]+"_2_Interior"):
            quit(5)
            return
        var view: Array=close[id]
        photos.fov=51.
        photos.position=origin+view[0]
        photos.look_at(origin+view[1])
        if not await snap(out,shot[1]+"_3_Detail"):
            quit(7)
            return
        photos.fov=66.
        if id=="decor":
            photos.position=origin+Vector3(.25,2.24,6.51)
            photos.look_at(origin+Vector3(-.28,1.60,-3.33))
            game.player.position=origin+game.interior.counter_point+Vector3.UP*.88
            game._market_action()
            if not game.shop_panel.showing() or not await snap(out,"Bay_And_Beam_4_Counter"):
                quit(6)
                return
            game._close_market()
        game._exit_market()
    DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
    print("INTERIOR_VIEWPORT: 13 engine frames")
    quit()
