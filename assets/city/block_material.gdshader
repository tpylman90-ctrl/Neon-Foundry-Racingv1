shader_type spatial;
uniform sampler2D surface_pack : filter_linear_mipmap, repeat_enable;
varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
    vec3 n = abs(world_normal);
    vec2 uv = n.y > 0.7 ? world_pos.xz : vec2(n.x > n.z ? world_pos.z : world_pos.x, world_pos.y);
    vec4 high = texture(surface_pack, uv * 0.21);
    vec4 low = texture(surface_pack, uv * 0.041);
    float grain = mix(0.87, 1.15, high.b);
    float mottled = mix(0.79, 1.24, low.g);
    float base_grime = mix(0.73,1.0,smoothstep(0.0,2.35,world_pos.y));
    ALBEDO = COLOR.rgb * grain * mottled * base_grime;
    ROUGHNESS = mix(0.72, 0.94, low.a);
}
