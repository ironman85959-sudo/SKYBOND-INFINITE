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
var flight_velocity := Vector3.ZERO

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
    bank_angle = lerpf(bank_angle, -roll_input * 0.72, 1.0 - exp(-3.4 * delta))
    rotate_object_local(Vector3.RIGHT, pitch_input * pitch_rate * delta)
    rotate_object_local(Vector3.FORWARD, -roll_input * roll_rate * delta)
    rotate_y(yaw_input * yaw_rate * delta)
    var forward := -global_transform.basis.z.normalized()
    var lift := maxf(throttle - 18.0, 0.0) * lift_strength
    var desired_velocity := forward * throttle + Vector3.UP * (lift - 4.0 + pitch_input * 10.0)
    var response := 1.0 - exp(-2.8 * delta)
    flight_velocity = flight_velocity.lerp(desired_velocity, response)
    velocity = flight_velocity
    if global_position.y < 8.0:
        velocity.y = maxf(velocity.y, 2.0)
    move_and_slide()
    flight_velocity = velocity
    if camera:
        camera.position = camera.position.lerp(Vector3(0, 4.2, 15.0), 1.0 - exp(-2.0 * delta))

func _read_controls() -> void:
    pitch_input = Input.get_axis("pitch_down", "pitch_up")
    roll_input = Input.get_axis("roll_left", "roll_right")
    yaw_input = roll_input * 0.42

func _add_mesh(mesh: Mesh, material: Material) -> void:
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = material
    add_child(instance)

func _pbr(color: Color, metal: float, rough: float, coat: float = 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.metallic = metal
    m.roughness = rough
    m.metallic_specular = 0.8
    m.clearcoat_enabled = coat > 0.0
    m.clearcoat = coat
    m.clearcoat_roughness = 0.16
    return m

func _build_aircraft_visual() -> void:
    var collision := CollisionShape3D.new()
    var hitbox := CapsuleShape3D.new()
    hitbox.radius = 2.4
    hitbox.height = 10.0
    collision.shape = hitbox
    collision.rotation_degrees.x = 90
    add_child(collision)
    var airframe := _pbr(Color(0.68, 0.78, 0.84), 0.72, 0.24, 0.72)
    var dark_metal := _pbr(Color(0.075, 0.105, 0.13), 0.82, 0.3, 0.25)
    var canopy_mat := _pbr(Color(0.035, 0.19, 0.28), 0.58, 0.12, 1.0)
    var accent := _pbr(Color(0.88, 0.31, 0.075), 0.38, 0.3, 0.35)
    _add_mesh(_make_fuselage(), airframe)
    _add_wing(Vector3.ZERO, 15.5, 4.1, airframe)
    _add_wing(Vector3(0, 0.18, 3.65), 5.1, 1.85, airframe)
    _add_mesh(_make_fin(), airframe)
    var canopy := MeshInstance3D.new()
    var canopy_mesh := SphereMesh.new()
    canopy_mesh.radius = 1.0
    canopy_mesh.height = 2.0
    canopy_mesh.radial_segments = 24
    canopy_mesh.rings = 12
    canopy.mesh = canopy_mesh
    canopy.scale = Vector3(0.66, 0.53, 2.05)
    canopy.position = Vector3(0, 0.77, -1.35)
    canopy.material_override = canopy_mat
    add_child(canopy)
    for side in [-1.0, 1.0]:
        _add_engine(side, dark_metal, accent)
        _add_control_surface(side, airframe)
        _add_detail_line(side, accent)
    _add_nose_cone(dark_metal)
    _add_tail_detail(dark_metal)

func _make_fuselage() -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rings := 22
    var segments := 24
    for r in range(rings):
        var t0 := float(r) / float(rings)
        var t1 := float(r + 1) / float(rings)
        var z0 := lerpf(4.8, -5.7, t0)
        var z1 := lerpf(4.8, -5.7, t1)
        var radius0 := _body_radius(t0)
        var radius1 := _body_radius(t1)
        for s in range(segments):
            var a0 := TAU * float(s) / float(segments)
            var a1 := TAU * float(s + 1) / float(segments)
            var p00 := Vector3(cos(a0) * radius0, sin(a0) * radius0 * 0.82, z0)
            var p01 := Vector3(cos(a1) * radius0, sin(a1) * radius0 * 0.82, z0)
            var p10 := Vector3(cos(a0) * radius1, sin(a0) * radius1 * 0.82, z1)
            var p11 := Vector3(cos(a1) * radius1, sin(a1) * radius1 * 0.82, z1)
            st.add_vertex(p00); st.add_vertex(p10); st.add_vertex(p01)
            st.add_vertex(p01); st.add_vertex(p10); st.add_vertex(p11)
    st.generate_normals()
    return st.commit()

func _body_radius(t: float) -> float:
    return 0.18 + 0.78 * pow(maxf(sin(PI * pow(t, 0.82)), 0.0), 0.72)

func _make_fin() -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var a := Vector3(0, 0.15, 2.5)
    var b := Vector3(0, 2.45, 4.35)
    var c := Vector3(0, 0.18, 5.15)
    st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
    st.add_vertex(c); st.add_vertex(b); st.add_vertex(a)
    st.generate_normals()
    return st.commit()

func _add_wing(origin: Vector3, span: float, chord: float, mat: Material) -> void:
    var root_le := Vector3(0, 0, -chord * 0.48)
    var root_te := Vector3(0, 0, chord * 0.52)
    var tip_le := Vector3(span * 0.5, 0, -chord * 0.12)
    var tip_te := Vector3(span * 0.5, 0, chord * 0.48)
    var thick := 0.18
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var p := [root_le, root_te, tip_te, tip_le]
    var top := p.duplicate()
    var bottom := p.duplicate()
    for i in range(4):
        top[i] += Vector3(0, thick * 0.5, 0)
        bottom[i] -= Vector3(0, thick * 0.5, 0)
    _quad(st, top[0], top[1], top[2], top[3])
    _quad(st, bottom[3], bottom[2], bottom[1], bottom[0])
    for i in range(4):
        var j := (i + 1) % 4
        _quad(st, top[i], bottom[i], bottom[j], top[j])
    st.generate_normals()
    var left := MeshInstance3D.new()
    left.mesh = st.commit()
    left.position = origin
    left.material_override = mat
    add_child(left)
    var right := MeshInstance3D.new()
    right.mesh = left.mesh
    right.position = origin
    right.rotation_degrees.y = 180
    right.material_override = mat
    add_child(right)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
    st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
    st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)

func _add_engine(side: float, metal: Material, accent: Material) -> void:
    var pod := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.48
    cylinder.bottom_radius = 0.62
    cylinder.height = 3.8
    cylinder.radial_segments = 20
    pod.mesh = cylinder
    pod.rotation_degrees.x = 90
    pod.position = Vector3(side * 4.3, -0.48, 0.35)
    pod.material_override = metal
    add_child(pod)
    var intake := MeshInstance3D.new()
    var ring := TorusMesh.new()
    ring.inner_radius = 0.39
    ring.outer_radius = 0.52
    intake.mesh = ring
    intake.position = Vector3(side * 4.3, -0.48, -1.58)
    intake.material_override = accent
    add_child(intake)

func _add_control_surface(side: float, mat: Material) -> void:
    var flap := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(3.4, 0.12, 0.72)
    flap.mesh = box
    flap.position = Vector3(side * 5.7, -0.02, 1.55)
    flap.material_override = mat
    add_child(flap)

func _add_detail_line(side: float, mat: Material) -> void:
    var stripe := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(0.12, 0.035, 2.1)
    stripe.mesh = box
    stripe.position = Vector3(side * 5.3, 0.115, 0.05)
    stripe.material_override = mat
    add_child(stripe)

func _add_nose_cone(mat: Material) -> void:
    var nose := MeshInstance3D.new()
    var cone := CylinderMesh.new()
    cone.top_radius = 0.02
    cone.bottom_radius = 0.34
    cone.height = 1.35
    cone.radial_segments = 24
    nose.mesh = cone
    nose.rotation_degrees.x = -90
    nose.position = Vector3(0, 0, -5.55)
    nose.material_override = mat
    add_child(nose)

func _add_tail_detail(mat: Material) -> void:
    var exhaust := MeshInstance3D.new()
    var tube := CylinderMesh.new()
    tube.top_radius = 0.3
    tube.bottom_radius = 0.42
    tube.height = 0.55
    tube.radial_segments = 20
    exhaust.mesh = tube
    exhaust.rotation_degrees.x = 90
    exhaust.position = Vector3(0, 0, 5.55)
    exhaust.material_override = mat
    add_child(exhaust)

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
