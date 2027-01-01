extends Node3D

func _ready() -> void:
    _build_lighting()
    _build_river()
    _build_mountains()
    _build_clouds()

func _build_lighting() -> void:
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)

    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.12, 0.34, 0.62)
    sky_mat.sky_horizon_color = Color(0.72, 0.82, 0.91)
    sky.sky_material = sky_mat
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.environment = environment
    add_child(env)

func _build_river() -> void:
    var river := MeshInstance3D.new()
    var mesh := PlaneMesh.new()
    mesh.size = Vector2(62, 1800)
    river.mesh = mesh
    river.position = Vector3(0, 0, -820)
    river.rotation_degrees.x = -90
    var water := StandardMaterial3D.new()
    water.albedo_color = Color(0.035, 0.32, 0.48, 0.88)
    water.metallic = 0.42
    water.roughness = 0.16
    water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    water.cull_mode = BaseMaterial3D.CULL_DISABLED
    river.material_override = water
    add_child(river)

func _build_mountains() -> void:
    for side in [-1.0, 1.0]:
        for i in range(18):
            var mountain := MeshInstance3D.new()
            var mesh := SphereMesh.new()
            mesh.radius = randf_range(42.0, 75.0)
            mesh.height = mesh.radius * 2.0
            mountain.mesh = mesh
            mountain.scale = Vector3(1.0, randf_range(1.1, 2.0), randf_range(1.2, 2.0))
            mountain.position = Vector3(side * randf_range(90.0, 155.0), -12, -i * 105.0 - 70.0)
            var material := StandardMaterial3D.new()
            material.albedo_color = Color(0.12, randf_range(0.24, 0.34), 0.19)
            material.roughness = 1.0
            mountain.material_override = material
            add_child(mountain)

func _build_clouds() -> void:
    for i in range(24):
        var cloud := MeshInstance3D.new()
        var mesh := SphereMesh.new()
        mesh.radius = randf_range(8.0, 18.0)
        cloud.mesh = mesh
        cloud.scale = Vector3(2.2, 0.55, 1.0)
        cloud.position = Vector3(randf_range(-210.0, 210.0), randf_range(95.0, 155.0), -i * 95.0 - 30.0)
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.92, 0.96, 1.0, 0.82)
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        cloud.material_override = material
        add_child(cloud)
