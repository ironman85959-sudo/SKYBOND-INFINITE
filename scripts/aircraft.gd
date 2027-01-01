extends CharacterBody3D

@export var cruise_speed: float = 52.0
@export var boost_speed: float = 88.0
@export var acceleration: float = 20.0
@export var pitch_rate: float = 0.82
@export var roll_rate: float = 1.15
@export var yaw_rate: float = 0.55
@export var lift_strength: float = 0.10

var throttle := 0.0
var pitch_input := 0.0
var roll_input := 0.0
var yaw_input := 0.0
var camera: Camera3D
var cockpit_camera: Camera3D
var cockpit_view := false
var bank_angle := 0.0

func _ready() -> void:
    _build_aircraft_visual()
    _build_cameras()
    position = Vector3(0, 96, 0)
    for action in ["pitch_up", "pitch_down", "roll_left", "roll_right", "boost", "brake"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)

func _physics_process(delta: float) -> void:
    _read_controls()
    var target_speed := boost_speed if Input.is_action_pressed("boost") or Input.is_key_pressed(KEY_SHIFT) else cruise_speed
    if Input.is_action_pressed("brake"):
        target_speed = 24.0
    throttle = move_toward(throttle, target_speed, acceleration * delta)
    bank_angle = lerpf(bank_angle, -roll_input * 0.72, delta * 2.8)
    rotate_object_local(Vector3.RIGHT, pitch_input * pitch_rate * delta)
    rotate_object_local(Vector3.FORWARD, -roll_input * roll_rate * delta)
    rotate_y(yaw_input * yaw_rate * delta)
    var forward := -global_transform.basis.z.normalized()
    var lift := maxf(throttle - 18.0, 0.0) * lift_strength
    var desired_velocity := forward * throttle + Vector3.UP * (lift - 4.0 + pitch_input * 10.0)
    velocity = velocity.lerp(desired_velocity, clampf(delta * 1.8, 0.0, 1.0))
    if global_position.y < 8.0:
        velocity.y = maxf(velocity.y, 2.0)
    move_and_slide()
    if camera:
        camera.position = camera.position.lerp(Vector3(0, 4.2, 15.0), delta * 2.0)

func _read_controls() -> void:
    pitch_input = Input.get_axis("pitch_down", "pitch_up")
    roll_input = Input.get_axis("roll_left", "roll_right")
    yaw_input = roll_input * 0.42

func _build_aircraft_visual() -> void:
    var collision := CollisionShape3D.new()
    var hitbox := SphereShape3D.new()
    hitbox.radius = 3.5
    collision.shape = hitbox
    add_child(collision)

    var body_mesh := MeshInstance3D.new()
    var body := CapsuleMesh.new()
    body.radius = 0.72
    body.height = 9.0
    body_mesh.mesh = body
    body_mesh.rotation_degrees.x = 90
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.78, 0.86, 0.94)
    mat.metallic = 0.42
    mat.roughness = 0.28
    body_mesh.material_override = mat
    add_child(body_mesh)

    var wing := MeshInstance3D.new()
    var wing_mesh := BoxMesh.new()
    wing_mesh.size = Vector3(15, 0.24, 2.5)
    wing.mesh = wing_mesh
    wing.position = Vector3(0, -0.18, 0.5)
    wing.material_override = mat
    add_child(wing)

    var tail := MeshInstance3D.new()
    var tail_mesh := BoxMesh.new()
    tail_mesh.size = Vector3(4.8, 0.2, 1.6)
    tail.mesh = tail_mesh
    tail.position = Vector3(0, 0.12, 3.2)
    tail.material_override = mat
    add_child(tail)

    var fin := MeshInstance3D.new()
    var fin_mesh := BoxMesh.new()
    fin_mesh.size = Vector3(0.22, 2.0, 2.0)
    fin.mesh = fin_mesh
    fin.position = Vector3(0, 0.9, 3.2)
    fin.material_override = mat
    add_child(fin)

func _build_cameras() -> void:
    camera = Camera3D.new()
    camera.position = Vector3(0, 4.5, 16)
    camera.rotation_degrees.x = -10
    camera.current = true
    add_child(camera)
    cockpit_camera = Camera3D.new()
    cockpit_camera.position = Vector3(0, 1.1, -1.0)
    cockpit_camera.rotation_degrees.x = -2
    add_child(cockpit_camera)

func toggle_camera() -> void:
    cockpit_view = not cockpit_view
    camera.current = not cockpit_view
    cockpit_camera.current = cockpit_view
