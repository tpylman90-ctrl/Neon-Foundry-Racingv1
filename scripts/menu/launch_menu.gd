extends Control

const GARAGE := "res://scenes/garage/Walkthrough.tscn"
const BACKDROP := preload("res://assets/menu/garage_title.jpg")
const GOLD := Color("#efad59")
const INK := Color("#11171b")
const PAPER := Color("#f3eddf")

var enter_button: Button
var status: Label
var menu: Control
var loading := false

func _ready() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    set_process(false)
    menu = Control.new()
    menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(menu)

    var backdrop := TextureRect.new()
    backdrop.texture = BACKDROP
    backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
    menu.add_child(backdrop)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var stack := VBoxContainer.new()
    stack.position = Vector2(78, 159)
    stack.custom_minimum_size.x = 430
    stack.add_theme_constant_override("separation", 13)
    menu.add_child(stack)

    _text(stack, "NEON FOUNDRY", 47, PAPER)
    _text(stack, "RACING", 68, GOLD)
    _text(stack, "Foundry / 01  ·  Starter Garage", 22, PAPER)

    enter_button = Button.new()
    enter_button.text = "Enter Garage"
    enter_button.custom_minimum_size = Vector2(242, 62)
    enter_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    enter_button.add_theme_font_size_override("font_size", 24)
    for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
        enter_button.add_theme_color_override(state, INK)
    enter_button.add_theme_stylebox_override("normal", _style(GOLD))
    enter_button.add_theme_stylebox_override("hover", _style(Color("#ffc781")))
    enter_button.add_theme_stylebox_override("pressed", _style(Color("#d18c43")))
    enter_button.add_theme_stylebox_override("disabled", _style(Color("#5d5750")))
    var focus := _style(Color.TRANSPARENT)
    focus.set_border_width_all(2)
    focus.border_color = PAPER
    enter_button.add_theme_stylebox_override("focus", focus)
    enter_button.pressed.connect(_enter_garage)
    stack.add_child(enter_button)
    status = _text(stack, "", 18, PAPER)

    var splash := ColorRect.new()
    splash.color = INK
    add_child(splash)
    splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var center := CenterContainer.new()
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    splash.add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var mark := VBoxContainer.new()
    center.add_child(mark)
    var logo := _text(mark, "N F R", 66, GOLD)
    logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _text(mark, "NEON FOUNDRY RACING", 20, PAPER)

    enter_button.disabled = true
    await get_tree().create_timer(0.8).timeout
    var fade := create_tween()
    fade.tween_property(splash, "modulate:a", 0.0, 0.26)
    await fade.finished
    splash.queue_free()
    enter_button.disabled = false
    if not OS.has_feature("mobile"):
        enter_button.grab_focus()

func _text(parent: Control, content: String, points: int, color: Color) -> Label:
    var label := Label.new()
    label.text = content
    label.add_theme_font_size_override("font_size", points)
    label.add_theme_color_override("font_color", color)
    parent.add_child(label)
    return label

func _style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(3)
    return style

func _enter_garage() -> void:
    if enter_button.disabled or loading:
        return
    var result := ResourceLoader.load_threaded_request(GARAGE)
    if result != OK:
        status.text = "Garage could not open. Try again."
        return
    loading = true
    enter_button.disabled = true
    status.text = "Loading garage…"
    set_process(true)

func _process(_delta: float) -> void:
    match ResourceLoader.load_threaded_get_status(GARAGE):
        ResourceLoader.THREAD_LOAD_LOADED:
            var garage := ResourceLoader.load_threaded_get(GARAGE) as PackedScene
            if garage != null and get_tree().change_scene_to_packed(garage) == OK:
                set_process(false)
                return
            _garage_load_failed()
        ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
            _garage_load_failed()

func _garage_load_failed() -> void:
    set_process(false)
    loading = false
    enter_button.disabled = false
    status.text = "Garage could not open. Try again."
