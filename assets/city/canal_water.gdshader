shader_type spatial;
render_mode cull_back;
varying vec3 world_pos;
void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    float t = TIME * 0.64;
    float wave = sin(world_pos.z * 1.2 + world_pos.x * 0.42 + t) * 0.52;
    wave += sin(world_pos.z * 2.6 - world_pos.x * 0.18 - t * 0.7) * 0.31;
    wave += sin(world_pos.z * 0.38 + world_pos.x * 0.31 - t * 1.5) * 0.17;
    float mica = pow(clamp(0.5 + wave * 0.5, 0.0, 1.0), 6.0);
    float bank = 1.0 - smoothstep(0.0, 6.0, min(world_pos.x - 236.0, 282.0 - world_pos.x));
    ALBEDO = mix(vec3(0.021, 0.105, 0.145), vec3(0.10, 0.27, 0.32), mica);
    ALBEDO *= 1.0 - bank * .58;
    EMISSION = vec3(.013, .035, .042) * mica;
    ROUGHNESS = 0.28 + bank * 0.2;
    METALLIC = 0.32;
}
