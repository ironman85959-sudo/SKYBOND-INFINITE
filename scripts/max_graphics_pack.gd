extends Node3D
## Optional, runtime-generated scenery for the MAX graphics preset.
## Geometry is generated locally; no large texture download is required.

const WORLD_LENGTH := 2200.0
var _noise := FastNoiseLite.new()

func _ready() -> void:
    _noise.seed = 904217
    _noise.frequency = 0.018
    _noise.fractal_octaves = 5
    _build_high_detail_ridges()
    _build_dense_forest()
    _build_layered_clouds()

func _build_high_detail_ridges() -> void:
    var material := ShaderMaterial.new()
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
void fragment() {
    vec3 p = VERTEX;
    float strata = sin(p.x * 0.16 + sin(p.z * 0.012) * 2.0) * 0.045;
    float grain = sin(p.x * 0.83 + p.z * 0.19) * sin(p.z * 0.61) * 0.025;
    float height_tint = clamp((p.y + 12.0) / 85.0, 0.0, 1.0);
    vec3 forest = vec3(0.075, 0.19, 0.12);
    vec3 stone = vec3(0.31, 0.34, 0.33);
    ALBEDO = mix(forest, stone, height_tint) + strata + grain;
    ROUGHNESS = 0.94;
}
"""
    material.shader = shader
    for side in [-1.0, 1.0]:
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        var rows := 220
        var cols := 24
        for z in range(rows):
            var z0 := -float(z) * WORLD_LENGTH / float(rows)
            var z1 := -float(z + 1) * WORLD_LENGTH / float(rows)
            for x in range(cols):
                var d0 := 62.0 + float(x) * 5.4
                var d1 := d0 + 5.4
                var a := _ridge_point(side, d0, z0)
                var b := _ridge_point(side, d1, z0)
                var c := _ridge_point(side, d0, z1)
                var d := _ridge_point(side, d1, z1)
                st.add_vertex(a)
                st.add_vertex(c)
                st.add_vertex(b)
                st.add_vertex(b)
                st.add_vertex(c)
                st.add_vertex(d)
        st.generate_normals()
        var ridge := MeshInstance3D.new()
        ridge.mesh = st.commit()
        ridge.material_override = material
        ridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
        add_child(ridge)

func _ridge_point(side: float, distance: float, z: float) -> Vector3:
    var broad := _noise.get_noise_2d(distance * side, z) * 30.0
    var detail := _noise.get_noise_2d(distance * side * 2.7, z * 2.7) * 8.0
    var shelf := maxf(distance - 65.0, 0.0) * 0.22
    return Vector3(side * distance, -2.0 + broad + detail + shelf, z)

func _build_dense_forest() -> void:
    var trunk := CylinderMesh.new()
    trunk.top_radius = 0.0
    trunk.bottom_radius = 1.25
    trunk.height = 8.0
    trunk.radial_segments = 7
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.055, 0.17, 0.085)
    mat.roughness = 1.0
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = trunk
    multi.instance_count = 720
    for i in range(720):
        var side := -1.0 if i % 2 == 0 else 1.0
        var x := randf_range(72.0, 174.0)
        var z := -randf_range(35.0, WORLD_LENGTH - 35.0)
        var h := randf_range(0.8, 2.0)
        var s := randf_range(0.65, 1.35)
        var basis := Basis().rotated(Vector3.UP, randf_range(0.0, TAU)).scaled(Vector3(s, h, s))
        multi.set_instance_transform(i, Transform3D(basis, Vector3(side * x, 1.0, z)))
    var forest := MultiMeshInstance3D.new()
    forest.multimesh = multi
    forest.material_override = mat
    forest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    add_child(forest)

func _build_layered_clouds() -> void:
    var cloud_shader := Shader.new()
    cloud_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled, unshaded;
uniform float cloud_opacity = 0.78;
uniform float cloud_scale = 3.2;
float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}
float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
               mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 5; i++) {
        v += noise2(p) * a;
        p = p * 2.03 + vec2(13.7, 7.1);
        a *= 0.5;
    }
    return v;
}
void fragment() {
    vec2 p = (UV - vec2(0.5)) * cloud_scale;
    float edge = smoothstep(0.02, 0.28, 1.0 - length((UV - vec2(0.5)) * vec2(1.0, 1.22)));
    float n = fbm(p * 3.0 + vec2(TIME * 0.012, TIME * 0.004));
    float billow = smoothstep(0.28, 0.76, n + edge * 0.28);
    float density = billow * edge;
    float silver = smoothstep(0.42, 0.9, n + UV.y * 0.18);
    ALBEDO = mix(vec3(0.48, 0.61, 0.72), vec3(0.97, 0.99, 1.0), silver);
    ALPHA = density * cloud_opacity;
    ROUGHNESS = 1.0;
}
"""
    var cloud_material := ShaderMaterial.new()
    cloud_material.shader = cloud_shader
    for i in range(22):
        var center := Vector3(randf_range(-250.0, 250.0), randf_range(112.0, 180.0), -i * 102.0 - 45.0)
        for j in range(7):
            var puff := MeshInstance3D.new()
            var sphere := SphereMesh.new()
            sphere.radial_segments = 20
            sphere.rings = 12
            sphere.radius = randf_range(8.0, 17.0)
            puff.mesh = sphere
            var layer := 1.0 + float(j % 3) * 0.13
            puff.scale = Vector3(randf_range(1.35, 2.25) * layer, randf_range(0.48, 0.82), randf_range(0.9, 1.55))
            puff.position = center + Vector3(randf_range(-21.0, 21.0), randf_range(-5.0, 6.0), randf_range(-16.0, 16.0))
            puff.material_override = cloud_material
            puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            add_child(puff)
