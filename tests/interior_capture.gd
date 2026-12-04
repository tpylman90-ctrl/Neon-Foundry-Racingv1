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
    for shot in [["craft","02_Talon_Showroom"],["upgrade","03_Forge_Lab"],["paint","04_Prism_Studio"],["decor","05_Bay_And_Beam"]]:
        var id: String=shot[0]
        game._park_at_market(id)
        game.display.hide()
        game.walk_controls.hide()
        if id=="craft":
            var door := STREET.front_door(id)
            var bay := STREET.parking_bay(id)
            photos.position=Vector3(bay.x-5.4,3.16,bay.y+9.4)
            photos.look_at(Vector3(door.x,1.63,door.y+1.0))
            photos.make_current()
            if not await snap(out,"01_Park_And_Enter"):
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
        if not await snap(out,shot[1]):
            quit(5)
            return
        if id=="decor":
            game.player.position=origin+game.interior.counter_point+Vector3.UP*.88
            game._market_action()
            if not game.shop_panel.showing() or not await snap(out,"06_Counter_Menu"):
                quit(6)
                return
            game._close_market()
        game._exit_market()
    DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
    print("INTERIOR_VIEWPORT: 6 engine frames")
    quit()
