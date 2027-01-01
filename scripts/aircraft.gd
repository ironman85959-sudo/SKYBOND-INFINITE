extends CharacterBody3D

@export var cruise_speed: float = 48.0
@export var boost_speed: float = 82.0
@export var acceleration: float = 18.0
@export var pitch_rate: float = 0.9
@export var roll_rate: float = 1.35
@export var turn_rate: float = 0.65

var throttle: float = 0.0
var pitch_input: float = 0.0
var roll_input: float = 0.0
var yaw_input: float = 0.0
var camera_pivot: Node3D

func _ready() -> void:
    _build_aircraft_visual()
    _build_camera()
    position = Vector3(0, 95, 0)

func _physics_process(delta: float) -> void:
    _read_controls()
    var target_speed := boost_speed if Input.is_key_pressed(KEY_SHIFT) else cruise_speed
    throttle = move_toward(throttle, target_speed, acceleration * delta)
    rotate_object_local(Vector3.RIGHT, pitch_input * pitch_rate * delta)
    rotate_object_local(Vector3.FORWARD, -roll_input * roll_rate * delta)
    rotate_y(yaw_input * turn_rate * delta)
    var forward := -global_transform.basis.z
    velocity = velocity.lerp(forward * throttle, minf(delta * 2.2, 1.0))
    move_and_slide()

func _read_controls() -> void:
    pitch_input = Input.get_axis("pitch_down", "pitch_up")
    roll_input = Input.get_axis("roll_left", "roll_right")
    yaw_input = roll_input * 0.35

func _build_aircraft_visual() -> void:
    var body_mesh := MeshInstance3D.new()
    var body := CapsuleMesh.new()
    body.radius = 0.8
    body.height = 8.0
    body_mesh.mesh = body
    body_mesh.rotation_degrees.x = 90
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.82, 0.88, 0.94)
    mat.metallic = 0.35
    mat.roughness = 0.32
    body_mesh.material_override = mat
    add_child(body_mesh)

    var wing := MeshInstance3D.new()
    var wing_mesh := BoxMesh.new()
    wing_mesh.size = Vector3(13, 0.22, 2.3)
    wing.mesh = wing_mesh
    wing.position = Vector3(0, -0.15, 0.6)
    wing.material_override = mat
    add_child(wing)

    var tail := MeshInstance3D.new()
    var tail_mesh := BoxMesh.new()
    tail_mesh.size = Vector3(4.2, 0.18, 1.3)
    tail.mesh = tail_mesh
    tail.position = Vector3(0, 0.1, 3.1)
    tail.material_override = mat
    add_child(tail)

func _build_camera() -> void:
    camera_pivot = Node3D.new()
    camera_pivot.position = Vector3(0, 3.8, 13)
    add_child(camera_pivot)
    var camera := Camera3D.new()
    camera.position = Vector3(0, 1.2, 8)
    camera.rotation_degrees.x = -9
    camera.current = true
    camera_pivot.add_child(camera)
