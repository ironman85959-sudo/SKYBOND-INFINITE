extends Node3D

const MaxGraphicsPack = preload("res://scripts/max_graphics_pack.gd")

const TERRAIN_LENGTH := 2200.0
var quality := 1
var river_material: ShaderMaterial
var terrain_nodes: Array[GeometryInstance3D] = []
var tree_multimesh: MultiMeshInstance3D
var rock_multimesh: MultiMeshInstance3D
var cloud_nodes: Array[GeometryInstance3D] = []
var max_pack: Node3D
var world_environment: Environment
var world_sky: Sky
var hdri_request: HTTPRequest
var hdri_download_started := false
var sun_light: DirectionalLight3D

func _ready() -> void:
    _build_lighting()
    _build_river()
    _build_terrain_banks()
    _build_tree_belts()
    _build_rock_fields()
    _build_clouds()
    _build_village()
    set_graphics_quality(quality)

func set_graphics_quality(level: int) -> void:
    quality = clampi(level, 0, 4)
    var shadow_enabled := quality >= 2
    if sun_light:
        sun_light.shadow_enabled = quality >= 3
        sun_light.directional_shadow_max_distance = [45.0, 70.0, 110.0, 160.0, 220.0][quality]
    for node in terrain_nodes:
        node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow_enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for node in cloud_nodes:
        node.visible = quality >= 2 or (quality == 1 and int(node.get_meta("cloud_index", 0)) % 2 == 0)
    if tree_multimesh:
        var counts := [90, 150, 220, 300, 360]
        tree_multimesh.multimesh.visible_instance_count = counts[quality]
        tree_multimesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quality >= 3 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if rock_multimesh:
        var rock_counts := [70, 130, 220, 320, 420]
        rock_multimesh.multimesh.visible_instance_count = rock_counts[quality]
        rock_multimesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quality >= 3 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if river_material:
        river_material.set_shader_parameter("detail_strength", [0.18, 0.32, 0.48, 0.72, 0.9][quality])
    if quality == 4 and max_pack == null:
        max_pack = MaxGraphicsPack.new()
        max_pack.name = "OptionalMaxGraphicsPack"
        add_child(max_pack)
    if max_pack:
        max_pack.visible = quality == 4
    _apply_max_hdri()

func _build_lighting() -> void:
    sun_light = DirectionalLight3D.new()
    sun_light.rotation_degrees = Vector3(-48, -28, 0)
    sun_light.light_energy = 1.25
    sun_light.shadow_enabled = true
    add_child(sun_light)
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    world_environment = environment
    environment.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    world_sky = sky
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.055, 0.19, 0.39)
    sky_mat.sky_horizon_color = Color(0.72, 0.84, 0.95)
    sky_mat.ground_bottom_color = Color(0.10, 0.15, 0.12)
    sky_mat.ground_horizon_color = Color(0.48, 0.57, 0.61)
    sky.sky_material = sky_mat
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.ambient_light_energy = 0.8
    environment.fog_enabled = true
    environment.fog_light_color = Color(0.48, 0.66, 0.79)
    environment.fog_density = 0.0018
    environment.fog_sky_affect = 0.72
    environment.adjustment_enabled = true
    environment.adjustment_brightness = 1.04
    environment.adjustment_contrast = 1.12
    environment.adjustment_saturation = 1.18
    env.environment = environment
    add_child(env)

func _apply_max_hdri() -> void:
    if world_sky == null:
        return
    if quality == 4:
        _set_procedural_sky_fallback()
        var cache_path := "user://max_graphics/rocky_ridge_puresky_4k.exr"
        if FileAccess.file_exists(cache_path):
            _load_hdri_bytes(FileAccess.get_file_as_bytes(cache_path))
        elif not hdri_download_started:
            _download_max_hdri()
    else:
        _set_procedural_sky_fallback()

func _set_procedural_sky_fallback() -> void:
    var fallback := ProceduralSkyMaterial.new()
    fallback.sky_top_color = Color(0.055, 0.19, 0.39)
    fallback.sky_horizon_color = Color(0.72, 0.84, 0.95)
    fallback.ground_bottom_color = Color(0.10, 0.15, 0.12)
    fallback.ground_horizon_color = Color(0.48, 0.57, 0.61)
    world_sky.sky_material = fallback
    world_sky.process_mode = Sky.PROCESS_MODE_QUALITY

func _download_max_hdri() -> void:
    hdri_download_started = true
    hdri_request = HTTPRequest.new()
    hdri_request.timeout = 90.0
    hdri_request.body_size_limit = 120 * 1024 * 1024
    add_child(hdri_request)
    hdri_request.request_completed.connect(_on_hdri_download_completed, CONNECT_ONE_SHOT)
    var url := "https://dl.polyhaven.org/file/ph-assets/HDRIs/exr/4k/rocky_ridge_puresky_4k.exr"
    var err := hdri_request.request(url)
    if err != OK:
        hdri_download_started = false

func _on_hdri_download_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
    hdri_download_started = false
    if result != HTTPRequest.RESULT_SUCCESS or response_code != 200 or body.is_empty():
        return
    var directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://max_graphics"))
    if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
        return
    var file := FileAccess.open("user://max_graphics/rocky_ridge_puresky_4k.exr", FileAccess.WRITE)
    if file:
        file.store_buffer(body)
        file.close()
    _load_hdri_bytes(body)

func _load_hdri_bytes(bytes: PackedByteArray) -> void:
    var image := Image.new()
    var error: Error = image.load_exr_from_buffer(bytes)
    if error != OK:
        return
    var panorama := PanoramaSkyMaterial.new()
    panorama.panorama = ImageTexture.create_from_image(image)
    world_sky.sky_material = panorama
    world_sky.process_mode = Sky.PROCESS_MODE_REALTIME
    if world_environment:
        world_environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
        world_environment.ambient_light_energy = 1.0

func _build_river() -> void:
    var river := MeshInstance3D.new()
    var mesh := PlaneMesh.new()
    mesh.size = Vector2(78, TERRAIN_LENGTH)
    mesh.subdivide_width = 32
    mesh.subdivide_depth = 260
    river.mesh = mesh
    river.position = Vector3(0, 1, -TERRAIN_LENGTH * 0.5 + 40.0)
    river.rotation_degrees.x = -90
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 deep_water : source_color = vec4(0.008, 0.075, 0.15, 1.0);
uniform vec4 shallow_water : source_color = vec4(0.035, 0.34, 0.43, 1.0);
uniform vec4 foam_color : source_color = vec4(0.72, 0.91, 0.94, 1.0);
uniform float detail_strength = 0.32;
uniform float wave_scale = 1.0;
uniform float flow_speed = 1.0;
void vertex() {
    vec3 p = VERTEX;
    float t = TIME * flow_speed;
    float a = sin(p.x * 0.19 + p.z * 0.035 + t * 1.1);
    float b = cos(p.x * 0.41 - p.z * 0.052 - t * 0.83);
    float c = sin((p.x + p.z) * 0.72 + t * 1.65);
    float h = (a * 0.16 + b * 0.075 + c * 0.022) * detail_strength * wave_scale;
    VERTEX.y += h;
}
void fragment() {
    vec2 uv = UV;
    float t = TIME * flow_speed;
    float long_wave = sin(uv.x * 42.0 + uv.y * 7.0 + t * 0.85);
    float cross_wave = cos(uv.y * 115.0 - t * 1.35 + sin(uv.x * 25.0));
    float micro_ripple = sin(uv.x * 310.0 + uv.y * 245.0 + t * 2.8);
    float ripple = long_wave * 0.5 + cross_wave * 0.28 + micro_ripple * 0.12;
    float bank = smoothstep(0.0, 0.19, uv.x) * (1.0 - smoothstep(0.81, 1.0, uv.x));
    float depth_mix = clamp(0.2 + bank * 0.42 + ripple * 0.11, 0.0, 0.82);
    vec3 water = mix(deep_water.rgb, shallow_water.rgb, depth_mix);
    float foam = smoothstep(0.76, 0.96, micro_ripple + cross_wave * 0.22) * bank * 0.16;
    ALBEDO = mix(water, foam_color.rgb, foam);
    float slope_x = cos(uv.x * 42.0 + t) * 0.08 + sin(uv.y * 115.0 - t) * 0.035;
    float slope_y = sin(uv.y * 115.0 - t) * 0.09 + cos(uv.x * 310.0 + t) * 0.025;
    NORMAL = normalize(vec3(-slope_x * detail_strength, 1.0, -slope_y * detail_strength));
    float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 4.0);
    ROUGHNESS = mix(0.22, 0.075, clamp(detail_strength, 0.0, 1.0));
    METALLIC = 0.22;
    SPECULAR = 0.9;
    EMISSION = shallow_water.rgb * (0.025 + fresnel * 0.08);
}
"""
    river_material = ShaderMaterial.new()
    river_material.shader = shader
    river.material_override = river_material
    add_child(river)

func _build_terrain_banks() -> void:
    var noise := FastNoiseLite.new()
    noise.seed = 72631
    noise.frequency = 0.012
    noise.fractal_octaves = 4
    for side in [-1.0, 1.0]:
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        var rows := 220
        var cols := 28
        for z in range(rows):
            var z0 := -float(z) * (TERRAIN_LENGTH / float(rows))
            var z1 := -float(z + 1) * (TERRAIN_LENGTH / float(rows))
            for x in range(cols):
                var x0 := 40.0 + float(x) * 5.5
                var x1 := x0 + 5.5
                var a := _terrain_point(side, x0, z0, noise)
                var b := _terrain_point(side, x1, z0, noise)
                var c := _terrain_point(side, x0, z1, noise)
                var d := _terrain_point(side, x1, z1, noise)
                st.add_vertex(a)
                st.add_vertex(c)
                st.add_vertex(b)
                st.add_vertex(b)
                st.add_vertex(c)
                st.add_vertex(d)
        st.generate_normals()
        var terrain := MeshInstance3D.new()
        terrain.mesh = st.commit()
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.16, 0.29, 0.16) if side < 0 else Color(0.19, 0.32, 0.18)
        material.roughness = 1.0
        terrain.material_override = material
        terrain_nodes.append(terrain)
        add_child(terrain)

func _terrain_point(side: float, distance: float, z: float, noise: FastNoiseLite) -> Vector3:
    var ridge := noise.get_noise_2d(distance * side, z) * 25.0
    var slope := maxf(distance - 42.0, 0.0) * 0.16
    return Vector3(side * distance, -3.0 + ridge + slope, z)

func _build_tree_belts() -> void:
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.0
    mesh.bottom_radius = 2.2
    mesh.height = 10.0
    mesh.radial_segments = 5
    mesh.rings = 1
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.075, 0.22, 0.105)
    mat.roughness = 1.0
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = mesh
    multi.instance_count = 360
    for i in range(360):
        var side := -1.0 if i % 2 == 0 else 1.0
        var distance := randf_range(58.0, 155.0)
        var z := -randf_range(25.0, TERRAIN_LENGTH - 30.0)
        var height := randf_range(0.7, 1.8)
        var transform := Transform3D(Basis().scaled(Vector3(height, height, height)), Vector3(side * distance, 3.0, z))
        multi.set_instance_transform(i, transform)
    tree_multimesh = MultiMeshInstance3D.new()
    tree_multimesh.multimesh = multi
    tree_multimesh.material_override = mat
    add_child(tree_multimesh)

func _build_rock_fields() -> void:
    # Procedural low-poly rock asset, instanced hundreds of times to keep draw calls low.
    var rock_mesh := SphereMesh.new()
    rock_mesh.radius = 1.0
    rock_mesh.height = 2.0
    rock_mesh.radial_segments = 8
    rock_mesh.rings = 4
    var rock_mat := StandardMaterial3D.new()
    rock_mat.albedo_color = Color(0.24, 0.28, 0.29)
    rock_mat.roughness = 1.0
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = rock_mesh
    multi.instance_count = 420
    for i in range(420):
        var side := -1.0 if i % 2 == 0 else 1.0
        var x := randf_range(44.0, 138.0)
        var z := -randf_range(20.0, TERRAIN_LENGTH - 20.0)
        var scale := Vector3(randf_range(1.5, 5.0), randf_range(1.0, 4.0), randf_range(1.5, 5.0))
        var basis := Basis().rotated(Vector3.UP, randf_range(0.0, TAU)).scaled(scale)
        multi.set_instance_transform(i, Transform3D(basis, Vector3(side * x, -1.0, z)))
    rock_multimesh = MultiMeshInstance3D.new()
    rock_multimesh.multimesh = multi
    rock_multimesh.material_override = rock_mat
    add_child(rock_multimesh)

func _build_clouds() -> void:
    for i in range(32):
        var cloud := MeshInstance3D.new()
        var mesh := SphereMesh.new()
        mesh.radius = randf_range(8.0, 18.0)
        mesh.radial_segments = 8
        mesh.rings = 4
        cloud.mesh = mesh
        cloud.scale = Vector3(2.5, 0.62, 1.2)
        cloud.position = Vector3(randf_range(-230.0, 230.0), randf_range(105.0, 170.0), -i * 75.0 - 20.0)
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.91, 0.96, 1.0)
        material.roughness = 1.0
        cloud.material_override = material
        cloud.set_meta("cloud_index", i)
        cloud_nodes.append(cloud)
        add_child(cloud)

func _build_village() -> void:
    for i in range(20):
        var side := -1.0 if i % 2 == 0 else 1.0
        var house := Node3D.new()
        house.position = Vector3(side * randf_range(48.0, 75.0), 2.0, -i * 104.0 - 55.0)
        var base := MeshInstance3D.new()
        var box := BoxMesh.new()
        box.size = Vector3(9, 5.5, 7)
        base.mesh = box
        var wall := StandardMaterial3D.new()
        wall.albedo_color = [Color(0.78,0.63,0.42), Color(0.72,0.74,0.67), Color(0.63,0.48,0.36)][i % 3]
        base.material_override = wall
        house.add_child(base)
        var roof := MeshInstance3D.new()
        var roof_mesh := PrismMesh.new()
        roof_mesh.size = Vector3(10, 3.5, 8)
        roof.mesh = roof_mesh
        roof.position = Vector3(0, 3.8, 0)
        var roof_mat := StandardMaterial3D.new()
        roof_mat.albedo_color = Color(0.34, 0.16, 0.11)
        roof.material_override = roof_mat
        house.add_child(roof)
        add_child(house)
