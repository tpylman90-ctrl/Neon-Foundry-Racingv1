shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D surface_pack : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 base_tint : source_color = vec4(1.0);
varying vec3 world_pos;
varying vec3 model_normal;

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    model_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
    vec2 uv = world_pos.xz;
    vec4 grit = texture(surface_pack, uv * 0.27);
    vec4 broad = texture(surface_pack, uv * 0.038);
    float var_sat = mix(0.75, 1.23, broad.g);
    float patch = smoothstep(0.46, 0.83, broad.r * 0.65 + broad.g * 0.35);
    float fiber = mix(0.83, 1.18, grit.r);
    float side = smoothstep(0.23, 0.95, abs(model_normal.y));
    ALBEDO = COLOR.rgb * base_tint.rgb * var_sat * fiber * mix(0.72, 1.0, side);
    METALLIC = 0.04;
    ROUGHNESS = clamp(0.91 - patch * 0.24 + (grit.a - 0.5) * 0.19, 0.57, 0.98);
}
