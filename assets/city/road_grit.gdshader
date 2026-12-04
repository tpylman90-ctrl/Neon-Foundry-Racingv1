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
    // Subtle rubber falloff at Press Row. Avoid raised, razor-edged decal strips.
    float chase_lane = 1.0 - smoothstep(0.18, 0.95, abs(abs(uv.x) - 4.4));
    float starts = smoothstep(24.0, 50.0, uv.y) * (1.0 - smoothstep(140.0, 162.0, uv.y));
    float wear = mix(1.0, 0.89, chase_lane * starts * mix(0.35, 1.0, broad.r));
    ALBEDO = COLOR.rgb * base_tint.rgb * var_sat * fiber * mix(0.72, 1.0, side) * wear;
    METALLIC = 0.04;
    ROUGHNESS = clamp(0.91 - patch * 0.24 + (grit.a - 0.5) * 0.19, 0.57, 0.98);
}
