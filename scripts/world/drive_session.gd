extends Node3D

const MAP := preload("res://scripts/world/practice_world.gd")
const CATALOG := preload("res://scripts/market/catalog.gd")
const PROFILE := preload("res://scripts/market/progress.gd")
const CONTRACT := preload("res://scripts/market/courier.gd")
const SHOP := preload("res://scripts/market/shop_panel.gd")
const SHOP_WORLD := preload("res://scripts/market/street_shops.gd")
const SHOP_TRANSITION := preload("res://scripts/market/shop_transition.gd")
const INTERIOR := preload("res://scripts/market/shop_interior.gd")
const DECOR := preload("res://scripts/market/garage_decor.gd")
const KITE := preload("res://assets/craft/Kite_S2.glb")
const DUSK := preload("res://scripts/world/city_dusk.gd")
const MINIMAP := preload("res://scripts/world/city_minimap.gd")
const STARTER_VISUAL := preload("res://assets/craft/Yardbird_01.glb")
const PARK := Vector3(0,.65,-.46)
const EXIT := Vector3(-1.45,.89,1.20)
const TOP_SPEED := 42.0

@onready var player: CharacterBody3D = $Player
@onready var walk_controls: Node2D = $TouchControls
var world: Node3D
var craft := CharacterBody3D.new()
var cockpit := Camera3D.new()
var chase := Camera3D.new()
var display: CanvasLayer
var message: Label
var metrics: Label
var action: Button
var view: Button
var throttle_pad: Button
var brake_pad: Button
var steer_pad: Button
var profile
var courier := CONTRACT.new()
var shop_panel: CanvasLayer
var shop_street: Node3D
var furniture: Node3D
var parked_shop := ""
var inside_shop := ""
var interior: Node3D
var market_button: Button
var market_status: Label
var notice := ""
var notice_time := 0.0
var old_mouse := Input.MOUSE_MODE_VISIBLE
var return_button: Button
var look_button: Button
var mood: Node3D
var dusk_on := true
var neutral_env: Environment
var dusk_env: Environment
var timing: Array[float] = []
var sample_cursor := 0
var warm_frames := 0
var minimap: Control
var driving := false
var near_craft := false
var throttle_finger := -1
var brake_finger := -1
var steer_finger := -1
var steer_start := 0.0
var touch_steer := 0.0
var speed := 0.0
var display_timer := 0.0
var garage_lights: Array[OmniLight3D]=[]
var garage_lights_on := true
var shop_transition: CanvasLayer
var entering_shop := ""
var last_door_sample := Vector3.ZERO


func _ready() -> void:
    for candidate in get_children():
        if candidate is OmniLight3D:
            garage_lights.append(candidate)
    world = MAP.new()
    world.name = "PracticeWorld"
    add_child(world)
    var test_path := OS.get_environment("FOUNDRY_SAVE_PATH")
    profile = PROFILE.new() if test_path.is_empty() else PROFILE.new(test_path)
    _make_craft()
    _make_display()
    shop_transition=SHOP_TRANSITION.new()
    add_child(shop_transition)
    shop_street=SHOP_WORLD.new()
    shop_street.name="CityMarketDestinations"
    add_child(shop_street)
    furniture=DECOR.new()
    furniture.name="PlayerDecor"
    add_child(furniture)
    furniture.update_placements(profile)
    shop_panel=SHOP.new()
    shop_panel.touch_mode=walk_controls.touch_mode
    add_child(shop_panel)
    shop_panel.closed.connect(_close_market)
    shop_panel.item_clicked.connect(_buy_market_item)
    shop_panel.delivery_clicked.connect(_begin_delivery)
    var env: Environment = $Environment.environment.duplicate()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color("#4b6184")
    sky_material.sky_horizon_color = Color("#e6bdae")
    sky_material.ground_horizon_color = Color("#758784")
    var sky := Sky.new()
    sky.sky_material = sky_material
    env.sky = sky
    env.background_mode = Environment.BG_SKY
    env.fog_enabled = true
    env.fog_light_color = Color("#a6a8bd")
    env.fog_density = .00115
    env.ambient_light_color = Color("#cbd4e2")
    neutral_env = env
    env.ambient_light_energy = .87
    dusk_env = neutral_env.duplicate()
    var sunset := ProceduralSkyMaterial.new()
    sunset.sky_top_color = Color("#0d1630")
    sunset.sky_horizon_color = Color("#564863")
    sunset.sky_curve = .21
    sunset.ground_horizon_color = Color("#282f51")
    sunset.ground_bottom_color = Color("#151b30")
    var sky_evening := Sky.new()
    sky_evening.sky_material = sunset
    dusk_env.sky = sky_evening
    dusk_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    dusk_env.ambient_light_color = Color("#a5bce8")
    dusk_env.ambient_light_energy = .58
    dusk_env.fog_light_color = Color("#414869")
    dusk_env.fog_density = .0018
    mood = DUSK.new()
    mood.name = "DuskLook"
    add_child(mood)
    mood.configure(craft)
    _set_look(true)

func _set_look(on: bool) -> void:
    dusk_on = on
    $Environment.environment = dusk_env if on else neutral_env
    $Sun.rotation_degrees = Vector3(-18,-51,0) if on else Vector3(-26,-62,0)
    $Sun.light_color = Color("#b6c7f8") if on else Color("#ffe2c0")
    $Sun.light_energy = .53 if on else 1.10
    $Sun.directional_shadow_max_distance = 68.0 if on else 77.0
    world.set_dusk(on)
    mood.set_active(on)
    mood.set_craft_at(craft.position,craft.rotation.y,world.elevation(craft.position))
    look_button.text = "Look: Night" if on else "Look: Original"
    timing.clear()
    sample_cursor = 0
    warm_frames = 24

func _toggle_look() -> void:
    _set_look(not dusk_on)

func _make_craft() -> void:
    craft.name = "StarterCraft"
    craft.position = PARK
    craft.rotation.y = PI
    craft.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
    add_child(craft)
    var collision := CollisionShape3D.new()
    var hull := BoxShape3D.new()
    hull.size = Vector3(1.36,.55,2.60)
    collision.shape = hull
    craft.add_child(collision)
    _apply_craft()
    cockpit.position = Vector3(0,.62,.12)
    cockpit.fov = 78
    craft.add_child(cockpit)
    chase.position = Vector3(0,2.1,4.25)
    chase.rotation.x = -.27
    chase.fov = 75
    craft.add_child(chase)

func _apply_craft() -> void:
    var old := craft.get_node_or_null("StarterCraftVisual")
    if old:
        craft.remove_child(old)
        old.queue_free()
    var pack: PackedScene = KITE if profile.craft=="kite" else STARTER_VISUAL
    var visual := pack.instantiate() as Node3D
    visual.name = "StarterCraftVisual"
    visual.set_meta("owned_craft",profile.craft)
    craft.add_child(visual)
    for leaf in visual.find_children("*","MeshInstance3D",true,false):
        var mesh_node := leaf as MeshInstance3D
        mesh_node.layers=8
        if profile.paint=="factory":
            continue
        for i in mesh_node.mesh.get_surface_count():
            var mat := mesh_node.mesh.surface_get_material(i) as StandardMaterial3D
            if mat and (mat.resource_name.begins_with("Burnt saffron") or mat.resource_name.begins_with("Paint |")):
                var revised := mat.duplicate() as StandardMaterial3D
                revised.albedo_color=CATALOG.ITEMS[profile.paint].color
                revised.metallic=.54
                revised.roughness=.25
                mesh_node.set_surface_override_material(i,revised)

func _make_display() -> void:
    display = CanvasLayer.new()
    display.layer = 4
    add_child(display)
    message = Label.new()
    message.position = Vector2(24,57)
    message.add_theme_font_size_override("font_size",20)
    display.add_child(message)
    metrics = Label.new()
    metrics.position = Vector2(24,18)
    metrics.add_theme_font_size_override("font_size",20)
    display.add_child(metrics)
    action = _button("Enter Cockpit",Vector2(2,-90),Vector2(182,59))
    action.pressed.connect(_interact)
    view = _button("Camera",Vector2(2,12),Vector2(132,50))
    view.pressed.connect(_switch_camera)
    return_button = _button("Return to Garage",Vector2(2,212),Vector2(218,42))
    return_button.pressed.connect(_return_to_garage)
    look_button = _button("Look: Dusk",Vector2(0,84),Vector2(172,42))
    look_button.pressed.connect(_toggle_look)
    market_status=Label.new()
    market_status.position=Vector2(24,131)
    market_status.add_theme_font_size_override("font_size",17)
    market_status.add_theme_color_override("font_color",Color("#f4ce9a"))
    display.add_child(market_status)
    market_button=_button("Decorate garage",Vector2(0,162),Vector2(232,48))
    market_button.pressed.connect(_market_action)
    minimap = MINIMAP.new()
    minimap.anchor_left = 1
    minimap.anchor_right = 1
    minimap.offset_left = -249
    minimap.offset_right = -25
    # Leave the existing right-side throttle and brake areas unobstructed.
    minimap.offset_top = 65
    minimap.offset_bottom = 245
    return_button.offset_top = 253
    return_button.offset_bottom = 294
    display.add_child(minimap)
    steer_pad = _button("Drag to steer",Vector2(0,-112),Vector2(180,73))
    brake_pad = _button("Brake / Reverse",Vector2(2,-185),Vector2(182,68))
    throttle_pad = _button("Throttle",Vector2(2,-271),Vector2(182,72))
    if walk_controls.touch_mode:
        # ScreenTouch handles these buttons. Ignore its emulated mouse events.
        action.mouse_filter = Control.MOUSE_FILTER_IGNORE
        view.mouse_filter = Control.MOUSE_FILTER_IGNORE
        return_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
        look_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
        market_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
    for pad in [steer_pad,brake_pad,throttle_pad]:
        pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _set_drive_ui(false)

func _button(title: String, offset: Vector2, dimensions: Vector2) -> Button:
    var button := Button.new()
    button.text = title
    button.focus_mode = Control.FOCUS_NONE
    button.add_theme_font_size_override("font_size",21)
    display.add_child(button)
    var right := offset.x>0
    var bottom := offset.y<0
    button.anchor_left = float(right)
    button.anchor_right = float(right)
    button.anchor_top = float(bottom)
    button.anchor_bottom = float(bottom)
    button.offset_left = -dimensions.x-24 if right else 24
    button.offset_top = offset.y
    button.offset_right = button.offset_left+dimensions.x
    button.offset_bottom = button.offset_top+dimensions.y
    return button

func is_board_button_at(point: Vector2) -> bool:
    if driving:
        return false
    return (is_instance_valid(action) and action.visible and action.get_global_rect().has_point(point)) or (
        is_instance_valid(market_button) and market_button.visible and market_button.get_global_rect().has_point(point))

func _input(event: InputEvent) -> void:
    if not entering_shop.is_empty():
        get_viewport().set_input_as_handled()
        return
    if is_instance_valid(shop_panel) and shop_panel.showing():
        if shop_panel.touch_event(event):
            get_viewport().set_input_as_handled()
            return
        if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:
            _close_market()
            get_viewport().set_input_as_handled()
        return
    if not driving and walk_controls.touch_mode and event is InputEventScreenTouch and event.pressed and not event.canceled:
        if market_button.visible and market_button.get_global_rect().has_point(event.position):
            _market_action()
            get_viewport().set_input_as_handled()
            return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.physical_keycode == KEY_F:
            _market_action()
        if event.physical_keycode == KEY_E:
            _interact()
        if event.physical_keycode == KEY_C and driving:
            _switch_camera()
        if event.physical_keycode == KEY_G and driving:
            _toggle_look()
        if event.physical_keycode == KEY_R and driving:
            _return_to_garage()
    if not walk_controls.touch_mode or not (event is InputEventScreenTouch or event is InputEventScreenDrag):
        return
    if event is InputEventScreenTouch:
        if event.pressed and not event.canceled:
            if action.visible and action.get_global_rect().has_point(event.position):
                _interact()
            elif driving and view.get_global_rect().has_point(event.position):
                _switch_camera()
            elif driving and return_button.visible and return_button.get_global_rect().has_point(event.position):
                _return_to_garage()
            elif driving and look_button.visible and look_button.get_global_rect().has_point(event.position):
                _toggle_look()
            elif driving and market_button.visible and market_button.get_global_rect().has_point(event.position):
                _market_action()
            elif driving and throttle_finger == -1 and throttle_pad.get_global_rect().has_point(event.position):
                throttle_finger = event.index
            elif driving and brake_finger == -1 and brake_pad.get_global_rect().has_point(event.position):
                brake_finger = event.index
            elif driving and steer_finger == -1 and event.position.x < get_viewport().get_visible_rect().size.x*.5:
                steer_finger = event.index
                steer_start = event.position.x
            else:
                return
        else:
            if event.index == throttle_finger:
                throttle_finger = -1
            elif event.index == brake_finger:
                brake_finger = -1
            elif event.index == steer_finger:
                steer_finger = -1
                touch_steer = 0
            else:
                return
    elif driving and event.index == steer_finger:
        touch_steer = clampf((event.position.x-steer_start)/62.0,-1,1)
    else:
        return
    get_viewport().set_input_as_handled()

func _market_target() -> String:
    if not entering_shop.is_empty():
        return ""
    if not inside_shop.is_empty() and interior:
        var feet := player.position-interior.position
        var point := Vector2(feet.x,feet.z)
        var exit_at: Vector3 = INTERIOR.EXIT
        if point.distance_to(Vector2(exit_at.x,exit_at.z))<1.52:
            return "exit"
        var desk: Vector3 = interior.counter_point
        if point.distance_to(Vector2(desk.x,desk.z))<1.52:
            return "counter:"+inside_shop
        return ""
    if not driving:
        if not parked_shop.is_empty():
            return ""
        return "garage" if player.position.z>-6.7 and player.position.z<7.1 and absf(player.position.x)<5.15 else ""
    if courier.running or absf(speed)>2.6:
        return ""
    var pos := Vector2(craft.position.x,craft.position.z)
    if pos.distance_to(CATALOG.PLACES.courier.position)<15.0:
        return "courier"
    for id in SHOP_WORLD.SIDES:
        var bay := SHOP_WORLD.parking_bay(id)
        if pos.distance_to(bay)<3.15:
            return "park:"+id
    return ""

func _market_action() -> void:
    if not is_instance_valid(shop_panel) or shop_panel.showing():
        return
    var target := _market_target()
    if target.is_empty():
        return
    if target.begins_with("park:"):
        _park_at_market(target.get_slice(":",1))
        return
    if target=="exit":
        _exit_market()
        return
    if target.begins_with("counter:"):
        target=target.get_slice(":",1)
    speed=0.
    craft.velocity=Vector3.ZERO
    throttle_finger=-1
    brake_finger=-1
    steer_finger=-1
    touch_steer=0.
    walk_controls.set_process_input(false)
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    old_mouse=Input.mouse_mode
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    display.hide()
    shop_panel.open_panel(target,profile)

func _park_at_market(id: String) -> void:
    var bay := SHOP_WORLD.parking_bay(id)
    var side: float = SHOP_WORLD.SIDES[id]
    craft.position=Vector3(bay.x,.65,bay.y)
    craft.rotation.y=PI
    speed=0.0
    craft.velocity=Vector3.ZERO
    parked_shop=id
    _put_player_on_foot(Vector3(bay.x+side*1.32,.91,bay.y-.36),-side*PI*.5)
    notice="Parked. Walk through the lit doorway."
    notice_time=4.0

func _put_player_on_foot(at: Vector3,yaw: float) -> void:
    driving=false
    player.position=at
    last_door_sample=at
    player.rotation.y=yaw
    player.velocity=Vector3.ZERO
    var eye := player.get_node("Camera3D") as Camera3D
    eye.rotation.x=0.
    eye.make_current()
    player.get_node("Capsule").set_deferred("disabled",false)
    player.set_physics_process(true)
    player.set_process_unhandled_input(true)
    walk_controls._reset_center()
    walk_controls.set_process_input(true)
    walk_controls.visible=walk_controls.touch_mode
    $Controls.visible=not walk_controls.touch_mode
    _set_drive_ui(false)

func _begin_shop_entry(id: String) -> void:
    if driving or parked_shop!=id or not inside_shop.is_empty() or not entering_shop.is_empty():
        return
    entering_shop=id
    var place: Dictionary=CATALOG.PLACES[id]
    player.velocity=Vector3.ZERO
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    walk_controls._reset_center()
    walk_controls.set_process_input(false)
    walk_controls.hide()
    $Controls.hide()
    display.hide()
    shop_transition.open(place.name,place.color)
    # Let the loading veil paint before synchronous room construction.
    await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().create_timer(.33).timeout
    _enter_market(id)
    walk_controls.set_process_input(false)
    # Give the new room a frame behind the veil so we don't flash the old exterior.
    await get_tree().process_frame
    shop_transition.hide()
    entering_shop=""
    walk_controls.set_process_input(true)
    display.show()
    _refresh_market_hud()

func _enter_market(id: String) -> void:
    if driving or parked_shop!=id or not inside_shop.is_empty():
        return
    interior=INTERIOR.new()
    add_child(interior)
    interior.build(id)
    inside_shop=id
    _sync_garage_lights()
    world.hide()
    shop_street.hide()
    $Garage.hide()
    craft.hide()
    mood.set_active(false)
    $Sun.hide()
    $Environment.environment=interior.camera_environment()
    _put_player_on_foot(interior.position+INTERIOR.SPAWN,0.)
    notice=""
    notice_time=0.
    _refresh_market_hud()

func _exit_market() -> void:
    if inside_shop.is_empty() or interior==null:
        return
    var door := SHOP_WORLD.front_door(inside_shop)
    var side: float=SHOP_WORLD.SIDES[inside_shop]
    var old := interior
    interior=null
    inside_shop=""
    remove_child(old)
    old.queue_free()
    world.show()
    shop_street.show()
    $Garage.show()
    craft.show()
    $Sun.show()
    $Environment.environment=dusk_env if dusk_on else neutral_env
    mood.set_active(dusk_on)
    _put_player_on_foot(Vector3(door.x-side*.88,.91,door.y),side*PI*.5)
    _refresh_market_hud()

func _close_market() -> void:
    if not shop_panel.showing():
        return
    shop_panel.shut()
    display.show()
    if not driving:
        walk_controls._reset_center()
        walk_controls.set_process_input(true)
        player.set_physics_process(true)
        player.set_process_unhandled_input(true)
    Input.mouse_mode=old_mouse
    _refresh_market_hud()

func _buy_market_item(id: String) -> void:
    var tab: String = shop_panel.kind
    if not shop_panel.showing() or not CATALOG.STOCK.get(tab,[]).has(id):
        return
    var before_craft: String = profile.craft
    var before_paint: String = profile.paint
    var result: Dictionary = profile.use_item(id,tab!="garage")
    if result.ok:
        if before_craft!=profile.craft or before_paint!=profile.paint:
            _apply_craft()
        if CATALOG.ITEMS[id].kind=="decor":
            furniture.update_placements(profile)
        notice=result.message
        notice_time=4.5
    shop_panel.refresh(result.message)

func _begin_delivery() -> void:
    if shop_panel.kind!="courier" or not driving:
        return
    if courier.start(Vector2(craft.position.x,craft.position.z)):
        notice="Courier started. Follow the gold gate."
        notice_time=4.0
        _close_market()

func _refresh_market_hud() -> void:
    var target := _market_target()
    market_button.visible=not target.is_empty()
    if target=="garage":
        market_button.text="Decorate garage"
    elif target=="courier":
        market_button.text="Start courier • 650 CR"
    elif target.begins_with("park:"):
        market_button.text="Park & exit craft"
    elif target.begins_with("counter:"):
        market_button.text="Browse at counter"
    elif target=="exit":
        market_button.text="Exit to parking"
    if not driving and target.is_empty() and parked_shop.is_empty():
        market_status.text=""
        return
    var line := "%d CR"%profile.balance
    if courier.running:
        line+="   ·   Gate %d/4: %s   ·   %ds"%[courier.stage+1,CATALOG.DELIVERY_NAMES[courier.stage],ceili(courier.remaining)]
    elif notice_time>0.:
        line+="   ·   "+notice
    elif driving and target.is_empty():
        var p := Vector2(craft.position.x,craft.position.z)
        for id in CATALOG.PLACES:
            if p.distance_to(CATALOG.PLACES[id].position)<30.:
                line+="   ·   "+("Slow down to start Ion Courier" if id=="courier"
                    else "Pull into the gold bay: "+CATALOG.PLACES[id].name)
                break
    market_status.text=line

func _can_park() -> bool:
    return Vector2(craft.position.x-PARK.x,craft.position.z-PARK.z).length()<2.65 and absf(speed)<1.05

func _interact() -> void:
    if not driving and inside_shop.is_empty() and player.position.distance_to(craft.position)<2.65:
        parked_shop=""
        driving = true
        player.set_physics_process(false)
        player.set_process_unhandled_input(false)
        player.get_node("Capsule").set_deferred("disabled",true)
        walk_controls.set_process_input(false)
        walk_controls.hide()
        $Controls.hide()
        cockpit.make_current()
        _set_drive_ui(true)
    elif driving and _can_park():
        driving = false
        speed = 0
        craft.velocity = Vector3.ZERO
        craft.position = PARK
        craft.rotation.y = PI
        player.position = EXIT
        player.rotation.y = -.45
        player.velocity = Vector3.ZERO
        player.get_node("Capsule").set_deferred("disabled",false)
        player.get_node("Camera3D").make_current()
        player.set_physics_process(true)
        player.set_process_unhandled_input(true)
        walk_controls._reset_center()
        walk_controls.set_process_input(true)
        walk_controls.visible = walk_controls.touch_mode
        $Controls.visible = not walk_controls.touch_mode
        _set_drive_ui(false)

func _switch_camera() -> void:
    if cockpit.current:
        chase.make_current()
    else:
        cockpit.make_current()

func _set_drive_ui(enabled: bool) -> void:
    throttle_finger = -1
    brake_finger = -1
    steer_finger = -1
    touch_steer = 0.0
    for button in [view,steer_pad,brake_pad,throttle_pad]:
        button.visible = enabled
    action.text = "Park & Exit" if enabled else "Enter Cockpit"
    action.offset_top = -90 if enabled or not walk_controls.touch_mode else -168
    action.offset_bottom = action.offset_top + 59
    action.visible = not enabled and player.position.distance_to(craft.position) < 2.65
    metrics.visible = enabled
    minimap.visible = enabled
    return_button.visible = enabled
    look_button.visible = enabled
    if not enabled:
        message.text = ""

func _return_to_garage() -> void:
    if not driving:
        return
    # Recovery returns the same vehicle to the cradle without scene reload.
    if courier.running:
        courier.abort()
        notice="Delivery canceled on garage return."
        notice_time=4.0
    craft.position = PARK
    craft.rotation.y = PI
    craft.velocity = Vector3.ZERO
    speed = 0.
    throttle_finger = -1
    brake_finger = -1
    steer_finger = -1
    touch_steer = 0.
    action.visible = true

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        throttle_finger = -1
        brake_finger = -1
        steer_finger = -1
        touch_steer = 0.0

func _sync_garage_lights() -> void:
    var at: Vector3=craft.position if driving else player.position
    var radius: float=25.0 if garage_lights_on else 22.0
    var enabled: bool=inside_shop.is_empty() and Vector2(at.x,at.z).length_squared()<radius*radius
    if garage_lights_on!=enabled:
        garage_lights_on=enabled
        for bulb in garage_lights:
            bulb.visible=enabled

func _physics_process(delta: float) -> void:
    _sync_garage_lights()
    if not entering_shop.is_empty() or shop_panel.showing():
        return
    if not driving:
        near_craft = inside_shop.is_empty() and player.position.distance_to(craft.position)<2.65
        action.visible = near_craft
        if not inside_shop.is_empty():
            message.text="Walk to the lit counter to shop"
            return
        var at: Vector3=player.position
        var previous:=last_door_sample
        last_door_sample=at
        if not parked_shop.is_empty() and SHOP_WORLD.crossed_door(parked_shop,previous,at):
            _begin_shop_entry(parked_shop)
            return
        message.text = "" if near_craft else ("Walk through the lit doorway to enter" if not parked_shop.is_empty() else "Approach the craft to board")
        world.update_streaming(player.position,Vector3.ZERO)
        return

    var throttle := throttle_finger>=0 or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
    var brake := brake_finger>=0 or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
    var steer := touch_steer+float(Input.is_physical_key_pressed(KEY_D))+float(Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A))-float(Input.is_physical_key_pressed(KEY_LEFT))
    var speed_limit: float = 10.0 if craft.position.z<17 and absf(craft.position.x)<10 else TOP_SPEED*profile.speed_factor()
    if brake:
        speed = move_toward(speed,-7.0,(28.0 if speed>0.0 else 6.5)*delta)
    elif throttle:
        speed = move_toward(speed,speed_limit,11.0*profile.acceleration_factor()*delta)
    else:
        speed = move_toward(speed,0.0,4.3*delta)
    if speed>speed_limit:
        speed = move_toward(speed,speed_limit,18.0*delta)
    if absf(speed)>.22:
        craft.rotate_y(-clampf(steer,-1,1)*clampf(absf(speed)*.22,.16,1.48)*profile.steering_factor()*signf(speed)*delta)
    var target_elevation: float = world.elevation(craft.position)
    craft.position.y = move_toward(craft.position.y,.65+target_elevation,9.0*delta)
    craft.velocity = -craft.basis.z*speed
    if craft.move_and_slide():
        speed *= -.17
    var info := courier.tick(Vector2(craft.position.x,craft.position.z),delta,profile)
    if not info.is_empty():
        notice=info
        notice_time=5.0
    var next_gate := courier.target()
    shop_street.set_gate(next_gate,courier.running,world.elevation(Vector3(next_gate.x,0,next_gate.y)))
    world.update_streaming(craft.position, -craft.basis.z*speed)
    action.visible = _can_park()
    if action.visible:
        message.text = "Free Drive · explore any road"
    elif craft.position.z < 17.:
        message.text = "Exit the garage and choose your route"
    else:
        message.text = ""

func _process(delta: float) -> void:
    if not entering_shop.is_empty() or shop_panel.showing():
        return
    notice_time=maxf(0.,notice_time-delta)
    _refresh_market_hud()
    if not driving:
        return
    mood.set_craft_at(craft.position,craft.rotation.y,world.elevation(craft.position))
    if warm_frames > 0:
        warm_frames -= 1
    else:
        if timing.size()<240:
            timing.append(delta*1000.)
        else:
            timing[sample_cursor] = delta*1000.
            sample_cursor = (sample_cursor+1)%240
    display_timer += delta
    if display_timer >= .18:
        display_timer = 0.0
        minimap.set_vehicle(craft.position,-craft.basis.z)
        minimap.show_gate(courier.target(),courier.running)
        var suffix := ""
        if timing.size()>=60:
            var ordered := timing.duplicate()
            ordered.sort()
            suffix = "   ·   p95 %.1f ms"%ordered[clampi(ceili(.95*ordered.size())-1,0,ordered.size()-1)]
        metrics.text = "%s   ·   %d km/h   ·   %d FPS%s"%[
            world.district(craft.position),roundi(absf(speed)*3.6),Engine.get_frames_per_second(),suffix]
