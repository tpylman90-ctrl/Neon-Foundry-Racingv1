extends Node3D

const MAP := preload("res://scripts/world/practice_world.gd")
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


func _ready() -> void:
    world = MAP.new()
    world.name = "PracticeWorld"
    add_child(world)
    _make_craft()
    _make_display()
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
    sunset.sky_top_color = Color("#243450")
    sunset.sky_horizon_color = Color("#9f777f")
    sunset.sky_curve = .21
    sunset.ground_horizon_color = Color("#53677f")
    sunset.ground_bottom_color = Color("#38464f")
    var sky_evening := Sky.new()
    sky_evening.sky_material = sunset
    dusk_env.sky = sky_evening
    dusk_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    dusk_env.ambient_light_color = Color("#a2b9dd")
    dusk_env.ambient_light_energy = .73
    dusk_env.fog_light_color = Color("#75839d")
    dusk_env.fog_density = .0019
    mood = DUSK.new()
    mood.name = "DuskLook"
    add_child(mood)
    mood.configure(craft)
    _set_look(true)

func _set_look(on: bool) -> void:
    dusk_on = on
    $Environment.environment = dusk_env if on else neutral_env
    $Sun.rotation_degrees = Vector3(-13,-51,0) if on else Vector3(-26,-62,0)
    $Sun.light_color = Color("#ffc795") if on else Color("#ffe2c0")
    $Sun.light_energy = .77 if on else 1.10
    $Sun.directional_shadow_max_distance = 68.0 if on else 77.0
    world.set_dusk(on)
    mood.set_active(on)
    mood.set_craft_at(craft.position,craft.rotation.y,world.elevation(craft.position))
    look_button.text = "Look: Dusk" if on else "Look: Original"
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
    # The model is visual only: preserve the original collider, pivot and cameras.
    var visual := STARTER_VISUAL.instantiate() as Node3D
    visual.name = "StarterCraftVisual"
    craft.add_child(visual)
    cockpit.position = Vector3(0,.62,.12)
    cockpit.fov = 78
    craft.add_child(cockpit)
    chase.position = Vector3(0,2.1,4.25)
    chase.rotation.x = -.27
    chase.fov = 75
    craft.add_child(chase)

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
    return is_instance_valid(action) and action.visible and not driving and action.get_global_rect().has_point(point)

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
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

func _can_park() -> bool:
    return Vector2(craft.position.x-PARK.x,craft.position.z-PARK.z).length()<2.65 and absf(speed)<1.05

func _interact() -> void:
    if not driving and player.position.distance_to(craft.position)<2.65:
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

func _physics_process(delta: float) -> void:
    if not driving:
        near_craft = player.position.distance_to(craft.position)<2.65
        action.visible = near_craft
        message.text = "" if near_craft else "Approach the craft to board"
        world.update_streaming(player.position,Vector3.ZERO)
        return

    var throttle := throttle_finger>=0 or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
    var brake := brake_finger>=0 or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
    var steer := touch_steer+float(Input.is_physical_key_pressed(KEY_D))+float(Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A))-float(Input.is_physical_key_pressed(KEY_LEFT))
    var speed_limit := 10.0 if craft.position.z<17 and absf(craft.position.x)<10 else TOP_SPEED
    if brake:
        speed = move_toward(speed,-7.0,(28.0 if speed>0.0 else 6.5)*delta)
    elif throttle:
        speed = move_toward(speed,speed_limit,11.0*delta)
    else:
        speed = move_toward(speed,0.0,4.3*delta)
    if speed>speed_limit:
        speed = move_toward(speed,speed_limit,18.0*delta)
    if absf(speed)>.22:
        craft.rotate_y(-clampf(steer,-1,1)*clampf(absf(speed)*.22,.16,1.48)*signf(speed)*delta)
    var target_elevation: float = world.elevation(craft.position)
    craft.position.y = move_toward(craft.position.y,.65+target_elevation,9.0*delta)
    craft.velocity = -craft.basis.z*speed
    if craft.move_and_slide():
        speed *= -.17
    world.update_streaming(craft.position, -craft.basis.z*speed)
    action.visible = _can_park()
    if action.visible:
        message.text = "Free Drive · explore any road"
    elif craft.position.z < 17.:
        message.text = "Exit the garage and choose your route"
    else:
        message.text = ""

func _process(delta: float) -> void:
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
        var suffix := ""
        if timing.size()>=60:
            var ordered := timing.duplicate()
            ordered.sort()
            suffix = "   ·   p95 %.1f ms"%ordered[clampi(ceili(.95*ordered.size())-1,0,ordered.size()-1)]
        metrics.text = "%s   ·   %d km/h   ·   %d FPS%s"%[
            world.district(craft.position),roundi(absf(speed)*3.6),Engine.get_frames_per_second(),suffix]
