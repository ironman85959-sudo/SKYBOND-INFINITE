extends Node3D

var quality := 1
var river_material: ShaderMaterial

func _ready() -> void:
    _build_lighting()
    _build_river()
    _build_mountains()
    _build_clouds()
    _build_village()

func set_graphics_quality(level: int) -> void:
    quality = clampi(level, 0, 3)
    for child in get_children():
        if child is GeometryInstance3D:
            child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if quality == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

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
    sky_mat.sky_top_color = Color(0.10, 0.27, 0.52)
    sky_mat.sky_horizon_color = Color(0.70, 0.82, 0.93)
    sky.sky_material = sky_mat
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.environment = environment
    add_child(env)

func _build_river() -> void:
    var river := MeshInstance3D.new()
    var mesh := PlaneMesh.new()
    mesh.size = Vector2(76, 2100)
    mesh.subdivide_width = 24
    mesh.subdivide_depth = 220
    river.mesh = mesh
    river.position = Vector3(0, 1, -980)
    river.rotation_degrees.x = -90
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 deep_water : source_color = vec4(0.015, 0.19, 0.31, 1.0);
uniform vec4 shallow_water : source_color = vec4(0.08, 0.48, 0.58, 1.0);
uniform float wave_speed = 0.55;
void fragment() {
    vec2 uv = UV;
    float a = sin(uv.x * 92.0 + TIME * wave_speed) * 0.025;
    float b = cos(uv.y * 135.0 - TIME * wave_speed * 0.8) * 0.025;
    float ripples = sin((uv.x + uv.y) * 210.0 + TIME * 1.8) * 0.5 + 0.5;
    float banks = smoothstep(0.0, 0.12, uv.x) * (1.0 - smoothstep(0.88, 1.0, uv.x));
    ALBEDO = mix(deep_water.rgb, shallow_water.rgb, clamp(ripples * 0.24 + banks * 0.18 + a + b, 0.0, 0.7));
    ROUGHNESS = 0.19;
    METALLIC = 0.28;
}
"""
    river_material = ShaderMaterial.new()
    river_material.shader = shader
    river.material_override = river_material
    add_child(river)

func _build_mountains() -> void:
    for side in [-1.0, 1.0]:
        for i in range(22):
            var mountain := MeshInstance3D.new()
            var mesh := SphereMesh.new()
            mesh.radius = randf_range(38.0, 68.0)
            mesh.height = mesh.radius * 2.0
            mountain.mesh = mesh
            mountain.scale = Vector3(1.0, randf_range(1.2, 2.2), randf_range(1.1, 1.8))
            mountain.position = Vector3(side * randf_range(105.0, 180.0), -15, -i * 112.0 - 80.0)
            var material := StandardMaterial3D.new()
            material.albedo_color = Color(0.10, randf_range(0.22, 0.36), 0.17)
            material.roughness = 1.0
            mountain.material_override = material
            add_child(mountain)

func _build_clouds() -> void:
    var count := 30 if quality >= 2 else 18
    for i in range(count):
        var cloud := MeshInstance3D.new()
        var mesh := SphereMesh.new()
        mesh.radius = randf_range(8.0, 18.0)
        cloud.mesh = mesh
        cloud.scale = Vector3(2.4, 0.58, 1.2)
        cloud.position = Vector3(randf_range(-220.0, 220.0), randf_range(105.0, 165.0), -i * 105.0 - 30.0)
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.92, 0.96, 1.0)
        material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        cloud.material_override = material
        add_child(cloud)

func _build_village() -> void:
    for i in range(16):
        var side := -1.0 if i % 2 == 0 else 1.0
        var house := Node3D.new()
        house.position = Vector3(side * randf_range(46.0, 76.0), 2.0, -i * 112.0 - 90.0)
        var base := MeshInstance3D.new()
        var box := BoxMesh.new()
        box.size = Vector3(10, 6, 8)
        base.mesh = box
        var wall := StandardMaterial3D.new()
        wall.albedo_color = [Color(0.78,0.63,0.42), Color(0.72,0.74,0.67), Color(0.63,0.48,0.36)][i % 3]
        base.material_override = wall
        house.add_child(base)
        var roof := MeshInstance3D.new()
        var roof_mesh := PrismMesh.new()
        roof_mesh.size = Vector3(11, 4, 9)
        roof.mesh = roof_mesh
        roof.position = Vector3(0, 4.2, 0)
        var roof_mat := StandardMaterial3D.new()
        roof_mat.albedo_color = Color(0.34, 0.16, 0.11)
        roof.material_override = roof_mat
        house.add_child(roof)
        add_child(house)
