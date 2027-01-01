extends Node3D

const AircraftScript = preload("res://scripts/aircraft.gd")
const WorldScript = preload("res://scripts/world.gd")
const QUALITY_NAMES := ["SMOOTH", "MEDIUM", "HIGH", "ULTRA", "MAX"]

var aircraft: CharacterBody3D
var hud: CanvasLayer
var speed_label: Label
var mission_label: Label
var menu_panel: PanelContainer
var checkpoint_index := 0
var score := 0
var paused := false
var checkpoints: Array[Area3D] = []
var graphics_mode := 1

func _ready() -> void:
    _load_settings()
    _build_environment()
    _build_aircraft()
    _build_checkpoints()
    _build_hud()
    _apply_graphics()
    _show_message("FLY THROUGH THE GATES")

func _build_environment() -> void:
    var world := Node3D.new()
    world.name = "ProceduralWorld"
    world.set_script(WorldScript)
    add_child(world)

func _build_aircraft() -> void:
    aircraft = CharacterBody3D.new()
    aircraft.name = "PlayerAircraft"
    aircraft.set_script(AircraftScript)
    add_child(aircraft)

func _build_checkpoints() -> void:
    for i in range(8):
        var gate := Area3D.new()
        gate.name = "Checkpoint_%02d" % (i + 1)
        gate.position = Vector3(sin(float(i) * 0.8) * 17.0, 90.0 + sin(float(i) * 1.3) * 12.0, -230.0 - i * 205.0)
        gate.collision_layer = 0
        gate.collision_mask = 1
        var shape := CollisionShape3D.new()
        var sphere := SphereShape3D.new()
        sphere.radius = 13.0
        shape.shape = sphere
        gate.add_child(shape)
        var ring := MeshInstance3D.new()
        var torus := TorusMesh.new()
        torus.inner_radius = 5.4
        torus.outer_radius = 6.0
        ring.mesh = torus
        ring.rotation_degrees.x = 90
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.15, 0.9, 1.0)
        material.emission_enabled = true
        material.emission = Color(0.05, 0.65, 1.0)
        ring.material_override = material
        gate.add_child(ring)
        gate.body_entered.connect(_on_checkpoint_entered.bind(i))
        add_child(gate)
        checkpoints.append(gate)

func _on_checkpoint_entered(body: Node3D, index: int) -> void:
    if body != aircraft or index != checkpoint_index:
        return
    score += 100
    checkpoint_index += 1
    checkpoints[index].queue_free()
    if checkpoint_index >= checkpoints.size():
        _show_message("MISSION COMPLETE  +800")
        mission_label.text = "MISSION COMPLETE  |  SCORE %d" % score
    else:
        mission_label.text = "CHECKPOINT %d / 8   |   SCORE %d" % [checkpoint_index + 1, score]
        _show_message("CHECKPOINT %d CLEARED" % checkpoint_index)

func _build_hud() -> void:
    hud = CanvasLayer.new()
    hud.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(hud)
    var top := PanelContainer.new()
    top.position = Vector2(14, 12)
    hud.add_child(top)
    var info := VBoxContainer.new()
    top.add_child(info)
    speed_label = Label.new()
    speed_label.text = "SKYBOND INFINITE  |  SPEED 000"
    info.add_child(speed_label)
    mission_label = Label.new()
    mission_label.text = "CHECKPOINT 1 / 8  |  SCORE 0"
    info.add_child(mission_label)

    _add_touch_button("▲ PITCH", Vector2(22, -148), "pitch_up", Vector2(116, 58))
    _add_touch_button("▼ PITCH", Vector2(22, -78), "pitch_down", Vector2(116, 58))
    _add_touch_button("◀ ROLL", Vector2(150, -78), "roll_left", Vector2(116, 58))
    _add_touch_button("ROLL ▶", Vector2(278, -78), "roll_right", Vector2(116, 58))
    _add_touch_button("BOOST", Vector2(-142, -82), "boost", Vector2(124, 58))
    _add_touch_button("BRAKE", Vector2(-142, -12), "brake", Vector2(124, 58))
    _add_action_button("PAUSE", Vector2(-132, 12), Vector2(112, 48), _toggle_pause)
    _add_action_button("CAMERA", Vector2(-132, 68), Vector2(112, 48), _toggle_camera)
    _add_action_button("GRAPHICS", Vector2(-132, 124), Vector2(112, 48), _toggle_graphics_menu)
    _build_graphics_panel()

func _build_graphics_panel() -> void:
    menu_panel = PanelContainer.new()
    menu_panel.anchor_left = 1.0
    menu_panel.anchor_right = 1.0
    menu_panel.position = Vector2(-238, 12)
    menu_panel.custom_minimum_size = Vector2(220, 0)
    menu_panel.visible = false
    hud.add_child(menu_panel)
    var column := VBoxContainer.new()
    menu_panel.add_child(column)
    var heading := Label.new()
    heading.text = "GRAPHICS QUALITY"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(heading)
    for i in range(QUALITY_NAMES.size()):
        var option := Button.new()
        option.text = QUALITY_NAMES[i]
        option.pressed.connect(_set_graphics.bind(i))
        column.add_child(option)
    var close := Button.new()
    close.text = "CLOSE"
    close.pressed.connect(func(): menu_panel.visible = false)
    column.add_child(close)

func _add_touch_button(caption: String, offset: Vector2, action: String, button_size: Vector2) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = button_size
    button.anchor_left = 0.0 if offset.x >= 0 else 1.0
    button.anchor_right = button.anchor_left
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = offset
    button.add_theme_font_size_override("font_size", 16)
    hud.add_child(button)
    button.button_down.connect(func(): Input.action_press(action))
    button.button_up.connect(func(): Input.action_release(action))
    button.mouse_exited.connect(func():
        if Input.is_action_pressed(action):
            Input.action_release(action)
    )

func _add_action_button(caption: String, offset: Vector2, button_size: Vector2, callback: Callable) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = button_size
    button.anchor_left = 1.0
    button.anchor_right = 1.0
    button.anchor_top = 0.0
    button.anchor_bottom = 0.0
    button.position = offset
    button.add_theme_font_size_override("font_size", 15)
    hud.add_child(button)
    button.pressed.connect(callback)

func _toggle_pause() -> void:
    paused = not paused
    get_tree().paused = paused
    _show_message("PAUSED" if paused else "RESUMED")

func _toggle_camera() -> void:
    if aircraft and aircraft.has_method("toggle_camera"):
        aircraft.toggle_camera()

func _toggle_graphics_menu() -> void:
    menu_panel.visible = not menu_panel.visible

func _set_graphics(level: int) -> void:
    graphics_mode = clampi(level, 0, QUALITY_NAMES.size() - 1)
    _apply_graphics()
    _save_settings()
    menu_panel.visible = false
    _show_message("GRAPHICS: " + QUALITY_NAMES[graphics_mode])

func _apply_graphics() -> void:
    var viewport := get_viewport()
    viewport.msaa_3d = Viewport.MSAA_DISABLED if graphics_mode < 2 else (Viewport.MSAA_2X if graphics_mode < 4 else Viewport.MSAA_4X)
    viewport.scaling_3d_scale = [0.70, 0.82, 0.95, 1.0, 1.15][graphics_mode]
    viewport.use_taa = graphics_mode >= 3
    var world := get_node_or_null("ProceduralWorld")
    if world and world.has_method("set_graphics_quality"):
        world.set_graphics_quality(graphics_mode)

func _save_settings() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("graphics", "quality", graphics_mode)
    cfg.save("user://settings.cfg")

func _load_settings() -> void:
    var cfg := ConfigFile.new()
    if cfg.load("user://settings.cfg") == OK:
        graphics_mode = clampi(int(cfg.get_value("graphics", "quality", 1)), 0, 4)

func _show_message(message: String) -> void:
    var notice := Label.new()
    notice.text = message
    notice.position = Vector2(0, 86)
    notice.anchor_left = 0.5
    notice.anchor_right = 0.5
    notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    notice.add_theme_font_size_override("font_size", 24)
    hud.add_child(notice)
    get_tree().create_timer(1.8).timeout.connect(notice.queue_free)

func _process(_delta: float) -> void:
    if is_instance_valid(aircraft) and is_instance_valid(speed_label):
        speed_label.text = "SKYBOND INFINITE  |  SPEED %03d" % int(aircraft.velocity.length())
